import json, sqlite3, time

db = sqlite3.connect(r"C:\Users\Owner\llm\openwebui-data\webui.db")
base = open(r"C:\Users\Owner\llm\openwebui-tools\system_prompt.md", encoding="utf-8").read().strip()
now = str(int(time.time()))

row = db.execute("select value from config where key = 'models.default_params'").fetchone()
params = (json.loads(row[0]) if row and row[0] else {}) or {}
params["function_calling"] = "legacy"  # keep: stops ~8k tokens of built-in tool definitions on plain chats
params["system"] = base                # every model knows it runs locally
db.execute("update config set value = ?, updated_at = ? where key = 'models.default_params'", (json.dumps(params), now))
db.execute("update config set value = ?, updated_at = ? where key = 'ui.default_models'", (json.dumps("local-assistant"), now))
db.commit()
print("default_params keys:", list(json.loads(db.execute("select value from config where key='models.default_params'").fetchone()[0]).keys()))
print("default model:", db.execute("select value from config where key='ui.default_models'").fetchone()[0])
