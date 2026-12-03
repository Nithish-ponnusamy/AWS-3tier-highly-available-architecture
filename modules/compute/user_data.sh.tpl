#!/bin/bash
dnf install -y python3-pip
pip3 install flask gunicorn pymysql boto3

mkdir -p /opt/app
cat > /etc/app.env << 'EOF'
DB_HOST=__DB_HOST__
SECRET_ARN=__SECRET_ARN__
AWS_REGION=__REGION__
EOF

cat > /opt/app/app.py << 'EOF'
import os, json, time, urllib.request, boto3, pymysql
from flask import Flask, render_template_string

app = Flask(__name__)
_cache = {"t": 0, "v": None}

def imds(path):
    t = urllib.request.urlopen(urllib.request.Request(
        "http://169.254.169.254/latest/api/token", method="PUT",
        headers={"X-aws-ec2-metadata-token-ttl-seconds": "60"})).read().decode()
    return urllib.request.urlopen(urllib.request.Request(
        "http://169.254.169.254/latest/meta-data/" + path,
        headers={"X-aws-ec2-metadata-token": t})).read().decode()

def creds():
    if time.time() - _cache["t"] > 300:
        sm = boto3.client("secretsmanager", region_name=os.environ["AWS_REGION"])
        _cache["v"] = json.loads(sm.get_secret_value(SecretId=os.environ["SECRET_ARN"])["SecretString"])
        _cache["t"] = time.time()
    return _cache["v"]

def db():
    s = creds()
    return pymysql.connect(host=os.environ["DB_HOST"], user=s["username"],
                           password=s["password"], database="appdb", connect_timeout=5)

PAGE = """<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>3-Tier AWS App</title>
<style>
:root{--bg:#f2f5f9;--card:#fff;--ink:#14233b;--mute:#5d6b82;--line:#dde4ee;--aws:#ff9900;--ok:#12805c;--okbg:#e3f5ee;--bad:#b42318;--badbg:#fdeceb;--blue:#2457c5}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.55 ui-sans-serif,system-ui,-apple-system,"Segoe UI",Roboto,sans-serif}
.wrap{max-width:1040px;margin:0 auto;padding:32px 20px 48px}
header{display:flex;flex-wrap:wrap;justify-content:space-between;align-items:flex-end;gap:12px;margin-bottom:28px}
h1{margin:0;font-size:30px;line-height:1.2;letter-spacing:-.01em}
.sub{margin:4px 0 0;color:var(--mute)}
.pill{display:inline-flex;align-items:center;gap:8px;padding:6px 14px;border-radius:99px;font-weight:600;font-size:14px}
.pill.ok{background:var(--okbg);color:var(--ok)}
.pill.bad{background:var(--badbg);color:var(--bad)}
.dot{width:9px;height:9px;border-radius:50%;background:currentColor;animation:pulse 2s infinite}
@keyframes pulse{50%{opacity:.35}}
.panel{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:22px;margin-bottom:18px}
h2{margin:0 0 4px;font-size:18px}
.hint{margin:0 0 18px;color:var(--mute);font-size:14px}
.flow{display:grid;grid-template-columns:repeat(4,1fr);gap:26px}
.node{position:relative;border:1px solid var(--line);border-radius:10px;padding:14px;background:#fafbfd}
.node b{display:block;font-size:15px}
.node span{display:block;color:var(--mute);font-size:13px}
.node:not(:last-child)::after{content:"";position:absolute;right:-26px;top:50%;width:26px;border-top:2px dashed #9fb0c8}
.node.here{border:2px solid var(--aws);background:#fff7e8}
.node.here em{display:inline-block;margin-top:6px;padding:1px 9px;border-radius:99px;background:var(--aws);color:#1a1200;font-style:normal;font-size:12px;font-weight:700}
.grid{display:grid;grid-template-columns:1fr 1fr;gap:18px}
dl{margin:0;display:grid;grid-template-columns:auto 1fr;gap:10px 18px}
dt{color:var(--mute)}
dd{margin:0;font-weight:600;text-align:right;word-break:break-all}
code,.mono{font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;font-size:14px}
.stat{display:flex;gap:28px;margin-bottom:14px}
.stat div b{display:block;font-size:30px;line-height:1.1}
.stat div span{color:var(--mute);font-size:13px}
.bar{margin:10px 0}
.bar .top{display:flex;justify-content:space-between;font-size:14px}
.track{height:10px;border-radius:99px;background:#e8edf5;margin-top:5px;overflow:hidden}
.fill{height:100%;border-radius:99px;background:#9fb0c8}
.bar.me .fill{background:var(--aws)}
table{width:100%;border-collapse:collapse;font-size:14px}
th{text-align:left;color:var(--mute);font-weight:600;padding:8px 6px;border-bottom:1px solid var(--line)}
td{padding:8px 6px;border-bottom:1px solid #eef2f7}
tr.me td{background:#fff7e8}
.err{background:var(--badbg);color:var(--bad);border-radius:10px;padding:14px;font-size:14px;word-break:break-word}
button{font:inherit;font-weight:600;border:0;border-radius:10px;padding:10px 18px;background:var(--blue);color:#fff;cursor:pointer}
button:hover{background:#1c47a3}
button:focus-visible{outline:3px solid var(--aws);outline-offset:2px}
.foot{display:flex;flex-wrap:wrap;justify-content:space-between;align-items:center;gap:12px;color:var(--mute);font-size:14px}
@media(max-width:760px){.flow{grid-template-columns:1fr;gap:22px}.node:not(:last-child)::after{right:auto;left:50%;top:auto;bottom:-22px;width:0;height:22px;border-top:0;border-left:2px dashed #9fb0c8}.grid{grid-template-columns:1fr}}
@media(prefers-reduced-motion:reduce){.dot{animation:none}}
</style></head><body><div class="wrap">

<header>
  <div>
    <h1>3-Tier Web App on AWS</h1>
    <p class="sub">Each reload is a real request through the load balancer to a server in a private subnet, saved in an RDS database.</p>
  </div>
  {% if ok %}<div class="pill ok"><span class="dot"></span>All tiers working</div>
  {% else %}<div class="pill bad"><span class="dot"></span>Database unreachable</div>{% endif %}
</header>

<section class="panel">
  <h2>Your request path</h2>
  <p class="hint">The orange box is the server that answered you. Reload to see if another server answers.</p>
  <div class="flow">
    <div class="node"><b>Your browser</b><span>Sends the request</span></div>
    <div class="node"><b>Load balancer</b><span>Public subnets, 2 zones</span></div>
    <div class="node here"><b>Web server</b><span>Private subnet, {{ az }}</span><em>You are here</em></div>
    <div class="node"><b>MySQL database</b><span>Private subnet, no public access</span></div>
  </div>
</section>

<div class="grid">
  <section class="panel">
    <h2>This server</h2>
    <p class="hint">The EC2 instance that handled this request.</p>
    <dl>
      <dt>Instance ID</dt><dd class="mono">{{ iid }}</dd>
      <dt>Availability Zone</dt><dd>{{ az }}</dd>
      <dt>Instance type</dt><dd>{{ itype }}</dd>
      <dt>Private IP</dt><dd class="mono">{{ ip }}</dd>
      <dt>Region</dt><dd>{{ region }}</dd>
    </dl>
  </section>

  <section class="panel">
    <h2>Database</h2>
    <p class="hint">Every reload adds one row to the visits table.</p>
    {% if ok %}
    <div class="stat">
      <div><b>{{ total }}</b><span>total visits</span></div>
      <div><b>{{ ms }} ms</b><span>query time</span></div>
    </div>
    <dl><dt>Engine</dt><dd>MySQL {{ version }}</dd></dl>
    {% else %}
    <div class="err"><b>The app could not reach the database.</b><br>{{ error }}<br><br>Check that the database security group allows port 3306 from the app security group, and that the server role can read the secret.</div>
    {% endif %}
  </section>
</div>

{% if ok %}
<div class="grid">
  <section class="panel">
    <h2>Traffic across servers</h2>
    <p class="hint">A healthy load balancer shares requests between servers.</p>
    {% for s in servers %}
    <div class="bar {{ 'me' if s[0] == iid else '' }}">
      <div class="top"><span><code>{{ s[0][-8:] }}</code> in {{ s[1] }}{% if s[0] == iid %} (this server){% endif %}</span><b>{{ s[2] }}</b></div>
      <div class="track"><div class="fill" style="width:{{ (s[2] * 100 / total)|round|int }}%"></div></div>
    </div>
    {% endfor %}
  </section>

  <section class="panel">
    <h2>Latest requests</h2>
    <p class="hint">The 8 most recent visits, newest first.</p>
    <table>
      <tr><th>Time (UTC)</th><th>Server</th><th>Zone</th></tr>
      {% for r in recent %}
      <tr class="{{ 'me' if r[0] == iid else '' }}"><td class="mono">{{ r[2] }}</td><td class="mono">{{ r[0][-8:] }}</td><td>{{ r[1] }}</td></tr>
      {% endfor %}
    </table>
  </section>
</div>
{% endif %}

<div class="foot">
  <span>Built with VPC, ALB, Auto Scaling, EC2, RDS and Secrets Manager by Nithish P.</span>
  <button onclick="location.reload()">Reload and send a new request</button>
</div>

</div></body></html>"""

@app.route("/health")
def health():
    return "ok", 200

@app.route("/")
def home():
    ctx = dict(ok=False, error="", total=0, ms=0, version="", servers=[], recent=[])
    ctx["iid"] = imds("instance-id")
    ctx["az"] = imds("placement/availability-zone")
    ctx["itype"] = imds("instance-type")
    ctx["ip"] = imds("local-ipv4")
    ctx["region"] = os.environ["AWS_REGION"]
    try:
        t0 = time.time()
        c = db(); cur = c.cursor()
        cur.execute("CREATE TABLE IF NOT EXISTS visits_v2 (id INT AUTO_INCREMENT PRIMARY KEY, instance_id VARCHAR(30), az VARCHAR(20), ts TIMESTAMP DEFAULT CURRENT_TIMESTAMP)")
        cur.execute("INSERT INTO visits_v2 (instance_id, az) VALUES (%s, %s)", (ctx["iid"], ctx["az"]))
        c.commit()
        cur.execute("SELECT COUNT(*) FROM visits_v2")
        ctx["total"] = cur.fetchone()[0]
        cur.execute("SELECT instance_id, az, COUNT(*) FROM visits_v2 GROUP BY instance_id, az ORDER BY COUNT(*) DESC")
        ctx["servers"] = [tuple(r) for r in cur.fetchall()]
        cur.execute("SELECT instance_id, az, DATE_FORMAT(ts, '%H:%i:%S') FROM visits_v2 ORDER BY id DESC LIMIT 8")
        ctx["recent"] = [tuple(r) for r in cur.fetchall()]
        cur.execute("SELECT VERSION()")
        ctx["version"] = cur.fetchone()[0]
        c.close()
        ctx["ms"] = int((time.time() - t0) * 1000)
        ctx["ok"] = True
    except Exception as e:
        ctx["error"] = str(e)
    return render_template_string(PAGE, **ctx)
EOF

cat > /etc/systemd/system/app.service << 'EOF'
[Unit]
Description=Flask app
After=network-online.target
[Service]
WorkingDirectory=/opt/app
EnvironmentFile=/etc/app.env
ExecStart=/usr/local/bin/gunicorn -w 2 -b 0.0.0.0:8080 app:app
Restart=always
[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now app
