import json, sqlite3, time

db = sqlite3.connect(r"C:\Users\Owner\llm\openwebui-data\webui.db")
row = db.execute("select value from config where key = 'models.default_params'").fetchone()
params = json.loads(row[0]) if row and row[0] else {}
params = params or {}
params["function_calling"] = "legacy"  # stop attaching ~7,200 tokens of built-in tool definitions to every message
db.execute(
    "update config set value = ?, updated_at = ? where key = 'models.default_params'",
    (json.dumps(params), str(int(time.time()))),
)
db.commit()
print("models.default_params =", db.execute("select value from config where key = 'models.default_params'").fetchone()[0])
