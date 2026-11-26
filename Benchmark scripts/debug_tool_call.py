import json, sys, urllib.request

TOK = open(r"owui_token.txt").read().strip()
body = {"model": "local-assistant", "stream": False, "session_id": "test-local", "tool_ids": ["local_files"],
        "messages": [{"role": "user", "content": r"What files are in C:\Users\Owner\llm\report ?"}]}
req = urllib.request.Request("http://127.0.0.1:3000/api/chat/completions", method="POST", data=json.dumps(body).encode(),
                             headers={"Authorization": "Bearer " + TOK, "Content-Type": "application/json"})
out = json.loads(urllib.request.urlopen(req, timeout=300).read())
sys.stdout.buffer.write(json.dumps(out, indent=1)[:3000].encode("utf-8", "replace"))
