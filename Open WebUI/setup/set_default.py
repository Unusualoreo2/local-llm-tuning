import json, sqlite3, time

db = sqlite3.connect(r"C:\Users\Owner\llm\openwebui-data\webui.db")
db.execute(
    "update config set value = ?, updated_at = ? where key = ?",
    (json.dumps("qwen3-30b-instruct"), str(int(time.time())), "ui.default_models"),
)
db.commit()
print("ui.default_models =", db.execute("select value from config where key = 'ui.default_models'").fetchone()[0])
