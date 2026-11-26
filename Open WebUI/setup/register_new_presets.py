import json, urllib.request

TOK = open(r"owui_token.txt").read().strip()
D = r"C:\Users\Owner\llm\openwebui-tools"
BASE = open(D + r"\system_prompt.md", encoding="utf-8").read().strip()
FILES = open(D + r"\files_addendum.md", encoding="utf-8").read().rstrip()
CODER = open(D + r"\coder_addendum.md", encoding="utf-8").read().rstrip()
CAPS = {"builtin_tools": False, "file_upload": True, "web_search": True, "citations": True, "vision": False, "usage": True}


def call(method, url, body=None):
    req = urllib.request.Request("http://127.0.0.1:3000" + url, method=method, data=json.dumps(body).encode() if body is not None else None,
                                 headers={"Authorization": "Bearer " + TOK, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return r.status, json.loads(r.read() or b"null")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()[:300]


coder_sys = BASE.replace("Qwen3-30B-A3B (2507 release)", "Qwen3-Coder-30B-A3B-Instruct") + FILES + CODER
long_sys = BASE.replace("Your context window is 32,768 tokens", "Your context window is 65,536 tokens (this is the long-document variant; it runs a little slower)") + FILES
for body in [
    {"id": "qwen3-coder-30b", "base_model_id": None, "name": "Qwen3 Coder 30B (files)",
     "meta": {"description": "Programming specialist with access to your files (writes need your confirmation).", "capabilities": CAPS, "toolIds": ["local_files"]},
     "params": {"system": coder_sys, "function_calling": "native"}},
    {"id": "qwen3-30b-instruct-64k", "base_model_id": None, "name": "Qwen3 30B Instruct 64k (long documents)",
     "meta": {"description": "Double context (65,536 tokens) for long documents and codebases; ~45-70 tok/s.", "capabilities": CAPS, "toolIds": ["local_files"]},
     "params": {"system": long_sys, "function_calling": "native"}},
]:
    s, r = call("POST", "/api/v1/models/create", body)
    print(body["id"], "->", s, r.get("id") if isinstance(r, dict) else r)
    if s != 200:  # already exists -> update
        s, r = call("POST", f"/api/v1/models/model/update?id={body['id']}", body)
        print("   update ->", s, r.get("id") if isinstance(r, dict) else r)
