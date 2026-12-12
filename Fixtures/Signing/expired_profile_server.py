"""Loopback S3 fixture for match install. Generates disposable assets in the test directory."""
import datetime
import http.server
import pathlib
import plistlib
import subprocess
import sys
import urllib.parse


def openssl(*args, data=None):
    return subprocess.check_output(["/usr/bin/openssl", *args], input=data, stderr=subprocess.PIPE)


def encrypt(data):
    return openssl("enc", "-aes-256-cbc", "-pbkdf2", "-a", "-md", "md5", "-pass", "pass:fixture", data=data)


openssl("req", "-x509", "-newkey", "rsa:2048", "-nodes", "-subj", "/CN=Fixture",
        "-keyout", "key.pem", "-out", "cert.pem", "-days", "1")
p12 = openssl("pkcs12", "-export", "-inkey", "key.pem", "-in", "cert.pem", "-passout", "pass:fixture")
profile = plistlib.dumps({
    "Name": "Expired fixture",
    "UUID": "invalid" if "invalid-uuid" in sys.argv else "00000000-0000-0000-0000-000000000001",
    "TeamIdentifier": ["TEAM"],
    "Entitlements": {"application-identifier": "TEAM.com.example.app", "get-task-allow": False},
    "ExpirationDate": datetime.datetime(2000, 1, 1),
    "DeveloperCertificates": [openssl("x509", "-in", "cert.pem", "-outform", "DER")],
})
cms = openssl("smime", "-sign", "-nodetach", "-binary", "-outform", "DER",
              "-signer", "cert.pem", "-inkey", "key.pem", data=profile)
pathlib.Path("key.pem").unlink()
objects = {
    "TEAM/certs/AppStore/distribution.p12": encrypt(p12),
    "TEAM/AppStore/com.example.app/expired.mobileprovision": encrypt(cms),
}


if "missing-cert" in sys.argv:
    del objects["TEAM/certs/AppStore/distribution.p12"]
if "missing-profile" in sys.argv:
    del objects["TEAM/AppStore/com.example.app/expired.mobileprovision"]


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        url = urllib.parse.urlsplit(self.path)
        query = urllib.parse.parse_qs(url.query)
        with open("requests.txt", "a", encoding="utf-8") as log:
            print("LIST" if "list-type" in query else "GET", file=log)
        if "list-type" in query:
            prefix = query.get("prefix", [""])[0]
            contents = "".join(f"<Contents><Key>{k}</Key></Contents>" for k in objects if k.startswith(prefix))
            data = f"<ListBucketResult><IsTruncated>false</IsTruncated>{contents}</ListBucketResult>".encode()
        else:
            data = objects.get(url.path.removeprefix("/fixture/"))
            if data is None:
                self.send_error(404)
                return
        self.send_response(200)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


with http.server.HTTPServer(("127.0.0.1", 0), Handler) as server:
    print(server.server_port, flush=True)
    server.serve_forever()
