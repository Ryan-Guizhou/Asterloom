"""仅在隔离的验收网络内提供模型协议测试。"""

import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


class Model(BaseHTTPRequestHandler):
    def do_POST(self):
        req = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        if self.path == "/v1/embeddings":
            payload = {
                "data": [
                    {"index": i, "embedding": [1.0, 0.0, 0.0]}
                    for i, _ in enumerate(req["input"])
                ]
            }
        elif self.path == "/v1/chat/completions":
            msg = req["messages"][-1]["content"]
            if "model-error" in msg:
                self.send_error(503)
                return
            text = "测试回答 [1]" if "invalid-ref" not in msg else "fake [99]"
            payload = {
                "choices": [{"message": {"content": text}}],
                "usage": {"total_tokens": 22},
            }
        else:
            self.send_error(404)
            return
        self.send_response(200)
        self.end_headers()
        self.wfile.write(json.dumps(payload).encode())


ThreadingHTTPServer(("0.0.0.0", 9998), Model).serve_forever()
