from flask import Flask

app = Flask(__name__)


@app.get("/")
def index():
    return """<!doctype html>
<html lang="en">
<head><meta charset="utf-8"><title>Lab 13</title></head>
<body>
  <h1>Flask + Nginx</h1>
  <p>Dmitrii Deruzhinskii, group pmi</p>
  <p>Image: pr13-pmi-deruzh</p>
</body>
</html>
"""


@app.get("/health")
def health():
    return {"status": "ok"}
