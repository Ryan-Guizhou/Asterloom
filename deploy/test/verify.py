"""针对全新、隔离的验收实例，验证数据库、模型协议及会话。"""

import http.cookiejar
import json
import os
import urllib.error
import urllib.request
import uuid

s = urllib.request.build_opener(
    urllib.request.ProxyHandler({}),
    urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()),
)
headers = {"Content-Type": "application/json"}
base = "http://127.0.0.1:8080/"


def api(path, data=None, status=200, method=None):
    req = urllib.request.Request(
        base + "api/" + path,
        data=json.dumps(data).encode() if data is not None else None,
        headers=headers,
        method=method,
    )
    try:
        r = s.open(req, timeout=30)
    except urllib.error.HTTPError as e:
        r = e
    body = r.read()
    assert r.status == status, (r.status, path, body[:300])
    return json.loads(body) if body else None


assert "Asterloom" in s.open(base, timeout=10).read().decode()
api("settings", status=403)
headers["X-Asterloom"] = "1"
api("documents", status=401)
api("login", {"password": "wrong"}, 401)
api("login", {"password": os.environ["ADMIN_PASSWORD"]})
assert api("settings")["models"] == ["demo", "second"]


def uid():
    return str(uuid.uuid4())


name = uid()
doc = {"name": name, "text": "库存不足应先确认仓库可用数量。"}
docid = api("documents", doc)
api("documents", doc, 409)
assert api("search", {"question": "库存"})[0]["documentId"] == docid
flow = {"name": name, "definition": {"retrieval": True, "prompts": ["整理", "概括"]}}
wid = api("workflows", flow)
api("workflows", flow)
assert api("workflows")[0]["version"] == 2
thread = uid()
request = {
    "id": uid(),
    "conversationId": thread,
    "model": "demo",
    "workflowId": wid,
    "question": "库存",
}
api("runs", request)
api("runs", request, 409)
run = api("conversations/" + thread)[0]
assert len(run["steps"]) == 3 and run["evidence"] and run["state"] == "SUCCEEDED"
api("runs", dict(request, id=uid(), question="invalid-ref"))
assert "未通过" in api("conversations/" + thread)[-1]["answer"]
api("runs", dict(request, id=uid(), question="model-error"), 502)
assert api("conversations/" + thread)[-1]["state"] == "FAILED"
api("documents/" + docid, method="DELETE")
api("conversations/" + thread, method="DELETE")
assert not api("conversations/" + thread)
api("logout", {})
api("settings", status=401)
print("API PASS", flush=True)
