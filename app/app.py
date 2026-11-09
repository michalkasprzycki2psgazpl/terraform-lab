import os

from flask import (
  Flask,
  abort,
  make_response,
  redirect,
  render_template_string,
  request,
  url_for,
)

app = Flask(__name__)
# in-memory list
items = []

HTML = """
<!doctype html>
<title>Shopping List</title>
<h1>Shopping List</h1>
<form method=post action="/add">
  <input name=item placeholder="Add item" required>
  <button type=submit>Add</button>
</form>

<form method=post action="/reveal-budget">
  <button type=submit>Reveal budget</button>
</form>

{% if budget is not none %}
  <p id="budget">Budget: <strong>{{ budget }}</strong></p>
{% endif %}
{% if message %}
  <p role="status">{{ message }}</p>
{% endif %}

<ul>
  {% for i in items %}
    <li>{{i}}</li>
  {% endfor %}
</ul>
"""

@app.route("/")
def index():
    return render_template_string(HTML, items=items, budget=None, message=None)

@app.route("/add", methods=["POST"])
def add():
    item = request.form.get("item", "").strip()
    if item:
        items.append(item)
    return redirect(url_for("index"))

@app.route("/reveal-budget", methods=["POST"])
def reveal_budget():
  # App Service resolves the Key Vault reference and exposes the value here.
    budget = os.environ.get("TRAINING_SECRET", "")
  # Never display a literal Key Vault reference if resolution has not completed.
    if not budget or budget.startswith("@Microsoft.KeyVault("):
        abort(503)

    response = make_response(
        render_template_string(HTML, items=items, budget=budget, message=None)
    )
    response.headers["Cache-Control"] = "no-store"
    return response

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)