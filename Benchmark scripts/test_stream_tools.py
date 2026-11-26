import json, sys, time, urllib.request

TOK = open(r"owui_token.txt").read().strip()


def ask_stream(question, model="local-assistant", tools=("local_files",)):
    body = {"model": model, "stream": True, "session_id": "test-local", "messages": [{"role": "user", "content": question}]}
    if tools:
        body["tool_ids"] = list(tools)
    req = urllib.request.Request("http://127.0.0.1:3000/api/chat/completions", method="POST", data=json.dumps(body).encode(),
                                 headers={"Authorization": "Bearer " + TOK, "Content-Type": "application/json"})
    t0, text, events = time.time(), [], []
    with urllib.request.urlopen(req, timeout=300) as r:
        for raw in r:
            line = raw.decode("utf-8", "replace").strip()
            if not line.startswith("data:") or line == "data: [DONE]":
                continue
            try:
                d = json.loads(line[5:])
            except ValueError:
                continue
            for ch in d.get("choices", []):
                delta = ch.get("delta") or {}
                if delta.get("content"):
                    text.append(delta["content"])
                if delta.get("tool_calls"):
                    events.append("tool_call")
            if "event" in d or "type" in d:
                events.append(str(d.get("type") or d.get("event"))[:40])
    return time.time() - t0, "".join(text), events


for q, model, tools in [
    (r"What files are in C:\Users\Owner\llm\report ? List them with sizes.", "local-assistant", ("local_files",)),
    (r"Find models.ini under C:\Users\Owner\llm and tell me which KV cache type it sets.", "local-assistant", ("local_files",)),
    ("Where are you running, and on what GPU? One sentence.", "qwen3-30b-instruct", ()),
]:
    dt, text, ev = ask_stream(q, model, tools)
    sys.stdout.buffer.write(f"\n=== [{model}] {q}\n({dt:.1f} s, events: {sorted(set(ev))})\n{text.strip()[:900]}\n".encode("utf-8", "replace"))
