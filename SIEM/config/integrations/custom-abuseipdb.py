#!/var/ossec/framework/python/bin/python3
import ipaddress
import json
import sys
from socket import AF_UNIX, SOCK_DGRAM, socket
import requests

with open(sys.argv[1], "r", encoding="utf-8") as f:
    alert = json.load(f)

api_key = sys.argv[2]
data_field = alert.get("data", {})
srcip = (
    data_field.get("srcip")
    or data_field.get("win", {}).get("eventdata", {}).get("ipAddress")
)
if not srcip or srcip in ("-", "::1"):
    sys.exit(0)

try:
    ip_obj = ipaddress.ip_address(srcip)
except ValueError:
    sys.exit(0)

if ip_obj.is_private or ip_obj.is_loopback or ip_obj.is_link_local or ip_obj.is_multicast or ip_obj.is_unspecified:
    sys.exit(0)

url = "https://api.abuseipdb.com/api/v2/check"
headers = {"Accept": "application/json", "Key": api_key}
params = {"ipAddress": srcip, "maxAgeInDays": "90"}

try:
    response = requests.get(url, headers=headers, params=params, timeout=10)
except requests.RequestException as exc:
    print(f"abuseipdb request failed: {exc}", file=sys.stderr)
    sys.exit(1)

if response.status_code != 200:
    print(f"abuseipdb HTTP {response.status_code}: {response.text}", file=sys.stderr)
    sys.exit(1)

payload = response.json().get("data", {})
score = payload.get("abuseConfidenceScore", 0)
if score > 25:
    msg = json.dumps({
        "integration": "abuseipdb",
        "abuseipdb": {
            "found": 1,
            "source_ip": srcip,
            "abuse_confidence_score": score,
            "country": payload.get("countryCode"),
            "isp": payload.get("isp"),
        },
    })
    with socket(AF_UNIX, SOCK_DGRAM) as sock:
        sock.connect("/var/ossec/queue/sockets/queue")
        sock.send(f"1:abuseipdb:{msg}".encode("utf-8"))
