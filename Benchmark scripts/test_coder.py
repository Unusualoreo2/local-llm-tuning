import json, re, sys, time, urllib.request

TOK = open(r"owui_token.txt").read().strip()
out = []


def post(url, body, auth=True):
    h = {"Content-Type": "application/json"}
    if auth:
        h["Authorization"] = "Bearer " + TOK
    req = urllib.request.Request(url, method="POST", data=json.dumps(body).encode(), headers=h)
    t0 = time.time()
    with urllib.request.urlopen(req, timeout=600) as r:
        return time.time() - t0, json.loads(r.read())


# 1) Tool-call emission through Open WebUI (non-stream returns the call without executing it)
dt, r = post("http://127.0.0.1:3000/api/chat/completions", {"model": "qwen3-coder-30b", "stream": False, "session_id": "t", "tool_ids": ["local_files"],
             "messages": [{"role": "user", "content": r"Read C:\Users\Owner\llm\bench\owui_latency.ps1 and explain what it measures."}]})
msg = r["choices"][0]["message"]
out.append(f"1) tool call ({dt:.1f} s incl. model swap): " + json.dumps(msg.get("tool_calls"))[:300] + (" | content: " + (msg.get("content") or "")[:150]))

# 2) Speed, direct to the router (no Open WebUI), short and ~3k-token prompts
for label, prompt in [("short", "Write a Python function that checks if a string is a palindrome, ignoring case and punctuation. Code only."),
                      ("3k", ("# existing module\n" + "\n".join(f"def helper_{i}(x):\n    return x * {i} + {i % 7}\n" for i in range(220))) + "\n\nAdd type hints and docstrings to helper_0 and helper_1 only. Code only.")]:
    dt, r = post("http://127.0.0.1:8080/v1/chat/completions", {"model": "qwen3-coder-30b", "max_tokens": 400, "messages": [{"role": "user", "content": prompt}]}, auth=False)
    t = r["timings"]
    out.append(f"2) speed {label}: prompt {t['prompt_n']} tok at {t['prompt_per_second']:.0f} tok/s, gen {t['predicted_per_second']:.1f} tok/s ({t['predicted_n']} tok), {dt:.1f} s")

# 3) Code quality smoke test: generate, then compile and run the given asserts
task = ("Write a Python function jacobi_2d(a, iters) that applies a 5-point Jacobi stencil to a 2D numpy array for iters iterations, "
        "keeping the boundary fixed and using vectorised numpy (no Python loops over cells). Return only one ```python code block.")
dt, r = post("http://127.0.0.1:8080/v1/chat/completions", {"model": "qwen3-coder-30b", "max_tokens": 600, "messages": [{"role": "user", "content": task}]}, auth=False)
code = (re.findall(r"```(?:python)?\n(.*?)```", r["choices"][0]["message"]["content"], re.S) or [""])[0]
test = code + """
import numpy as np
a = np.zeros((6, 6)); a[0, :] = 1.0
b = jacobi_2d(a.copy(), 1)
assert b.shape == a.shape and np.allclose(b[0], 1.0) and np.allclose(b[-1], 0.0)
assert np.isclose(b[1, 2], 0.25), b[1, 2]
c = jacobi_2d(a.copy(), 200)
assert 0 < c[2, 2] < 1
print('PASS')
"""
open(r".\coder_test.py", "w", encoding="utf-8").write(test)
out.append(f"3) generated jacobi_2d in {dt:.1f} s ({len(code.splitlines())} lines); test script written")
sys.stdout.buffer.write(("\n".join(out) + "\n").encode("utf-8", "replace"))
