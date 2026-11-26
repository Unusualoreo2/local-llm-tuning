import json, urllib.request

TOK = open(r"owui_token.txt").read().strip()
BASE = open(r"C:\Users\Owner\llm\openwebui-tools\system_prompt.md", encoding="utf-8").read().strip()


def call(method, url, body=None):
    req = urllib.request.Request("http://127.0.0.1:3000" + url, method=method, data=json.dumps(body).encode() if body is not None else None,
                                 headers={"Authorization": "Bearer " + TOK, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return r.status, json.loads(r.read() or b"null")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()[:300]


models = {
    "qwen3-30b-instruct": ("Qwen3 30B Instruct (fast, no thinking)", "Instant answers; no reasoning step."),
    "qwen3-30b-think": ("Qwen3 30B Thinking", "Reasons before answering (capped at 4,096 thinking tokens). Best for hard problems."),
    "qwen3-30b-think-fast": ("Qwen3 30B Thinking (fast)", "Reasons briefly (capped at 1,024 thinking tokens)."),
}
for mid, (name, desc) in models.items():
    body = {"id": mid, "base_model_id": None, "name": name,
            "meta": {"description": desc, "capabilities": {"builtin_tools": False, "file_upload": True, "web_search": True, "citations": True, "vision": False, "usage": True}},
            "params": {"system": BASE}}
    s, r = call("POST", "/api/v1/models/create", body)
    print(mid, "->", s, r.get("id") if isinstance(r, dict) else r)
