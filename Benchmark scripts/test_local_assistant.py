import json, sys, time, urllib.request

TOK = open(r"owui_token.txt").read().strip()


def ask(question, model="local-assistant", tools=("local_files",)):
    body = {"model": model, "stream": False, "session_id": "test-local", "messages": [{"role": "user", "content": question}]}
    if tools:
        body["tool_ids"] = list(tools)
    req = urllib.request.Request("http://127.0.0.1:3000/api/chat/completions", method="POST", data=json.dumps(body).encode(),
                                 headers={"Authorization": "Bearer " + TOK, "Content-Type": "application/json"})
    t0 = time.time()
    with urllib.request.urlopen(req, timeout=300) as r:
        out = json.loads(r.read())
    msg = out["choices"][0]["message"]
    return time.time() - t0, msg.get("content") or "", msg


for q, model, tools in [
    ("Are you running in the cloud or on my computer? What hardware and model are you? Two sentences.", "local-assistant", ("local_files",)),
    ("What files are in C:\\Users\\Owner\\llm\\report ? List them with sizes.", "local-assistant", ("local_files",)),
    ("Find the file models.ini under C:\\Users\\Owner\\llm and tell me which KV cache type it sets.", "local-assistant", ("local_files",)),
    ("Are you a cloud service? One sentence.", "qwen3-30b-instruct", ()),
]:
    dt, text, msg = ask(q, model, tools)
    sys.stdout.buffer.write(f"\n=== [{model}] {q}\n({dt:.1f} s)\n{text.strip()[:900]}\n".encode("utf-8", "replace"))
