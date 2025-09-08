from flask import Flask, jsonify
import os

app = Flask(__name__)

@app.get("/")
def index():
    name = os.getenv("APP_NAME", "Flask in Docker")
    return f"Merhaba! {name} çalışıyor. Bu değişiklik otomatik olarak yayınlandı!"

@app.get("/healthz")
def healthz():
    return jsonify({"status": "ok"})

# Not: Geliştirmede debug için bu koşul kullanılabilir;
# container'da prod için gunicorn çalıştıracağız.
if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.getenv("PORT", 5000)), debug=True)
