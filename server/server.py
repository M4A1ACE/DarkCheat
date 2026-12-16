import os, sqlite3, secrets, time
from flask import Flask, request, jsonify

app = Flask(__name__)
DB = os.environ.get("DB_PATH", "keys.db")
ADMIN_TOKEN = os.environ.get("ADMIN_TOKEN", "")  # set this!

def db():
    c = sqlite3.connect(DB)
    c.execute("""CREATE TABLE IF NOT EXISTS keys(
        key TEXT PRIMARY KEY, device TEXT, expires INTEGER, days INTEGER)""")
    return c

@app.post("/api/validate")
def validate():
    d = request.get_json(silent=True) or {}
    key, device = d.get("key", ""), d.get("device", "")
    if not key or not device:
        return jsonify(valid=False), 400
    c = db()
    row = c.execute("SELECT device, expires, days FROM keys WHERE key=?", (key,)).fetchone()
    if not row:
        return jsonify(valid=False), 200
    bound, expires, days = row
    now = int(time.time())
    if expires is None:                      # first use: start the clock, bind device
        expires = now + days * 86400
        c.execute("UPDATE keys SET device=?, expires=? WHERE key=?", (device, expires, key))
        c.commit()
    elif bound != device or expires < now:
        return jsonify(valid=False), 200
    return jsonify(valid=True, expires=expires), 200

@app.post("/admin/create")
def create():
    if not ADMIN_TOKEN or request.headers.get("X-Admin-Token") != ADMIN_TOKEN:
        return jsonify(error="unauthorized"), 401
    d = request.get_json(silent=True) or {}
    count, days = int(d.get("count", 1)), int(d.get("days", 30))
    c, out = db(), []
    for _ in range(min(count, 100)):
        k = "-".join(secrets.token_hex(2).upper() for _ in range(3))
        c.execute("INSERT INTO keys(key, days) VALUES(?,?)", (k, days))
        out.append(k)
    c.commit()
    return jsonify(keys=out, days=days)

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", 8000)))
