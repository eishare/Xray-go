
cat << 'EOF' > /tmp/show_deploy_links.sh
#!/bin/sh

# ==========================================================
# Multi-Protocol Node Link Scanner
# Ubuntu / Debian / Alpine
# ==========================================================

set -u

NAIVE_DOMAIN="strom1.reunited.dpdns.org"
XHTTP_DOMAIN="strom2.reunited.dpdns.org"
ARGO_DOMAIN="storm.fastflight.dpdns.org"

CFIP_H2="www.visa.com.hk"
CFIP_H3="www.teamviewer.com"
CFPORT="443"

SERVER_IP=$(
    curl -s4m 3 https://api.ipify.org 2>/dev/null ||
    wget -qO- -T 3 https://api.ipify.org 2>/dev/null ||
    true
)

[ -z "$SERVER_IP" ] && SERVER_IP="38.97.62.211"

# ISP
ISP=$(curl -s4m 3 https://ipinfo.io/org 2>/dev/null |
      sed 's/^AS[0-9]*[[:space:]]*//' |
      head -n 1)

[ -z "$ISP" ] && ISP="VPS"

# ESS
ESS=""

# Export
export NAIVE_DOMAIN XHTTP_DOMAIN ARGO_DOMAIN
export CFIP_H2 CFIP_H3 CFPORT SERVER_IP ISP ESS

# ==========================================================
# Python dependency
# ==========================================================

if ! command -v python3 >/dev/null 2>&1; then
    echo "错误：未安装 Python3"
    exit 1
fi

python3 - <<'PYEOF'
import os
import json
import glob
import urllib.parse
import subprocess
import ipaddress

# ==========================================================
# Parameters
# ==========================================================

NAIVE_DOMAIN = os.environ["NAIVE_DOMAIN"]
XHTTP_DOMAIN = os.environ["XHTTP_DOMAIN"]
ARGO_DOMAIN = os.environ["ARGO_DOMAIN"]

CFIP_H2 = os.environ["CFIP_H2"]
CFIP_H3 = os.environ["CFIP_H3"]
CFPORT = os.environ["CFPORT"]

SERVER_IP = os.environ["SERVER_IP"]
ISP = os.environ["ISP"]
ESS = os.environ["ESS"]

# ==========================================================
# Output
# ==========================================================

GREEN = "\033[32m"
YELLOW = "\033[1;33m"
CYAN = "\033[36m"
RED = "\033[31m"
RESET = "\033[0m"

def title(s):
    print(f"\n{GREEN}{'='*65}\n{s}\n{'='*65}{RESET}")

def link(s):
    if s:
        print(f"{YELLOW}{s}{RESET}")

def warning(s):
    print(f"{RED}[!] {s}{RESET}")

def quote(s):
    return urllib.parse.quote(str(s), safe="")

def tag(name):
    name = f"{ISP} {name}"
    if ESS:
        name += f" {ESS}"
    return "#" + quote(name)

def make_url(params):
    return urllib.parse.urlencode(
        params,
        quote_via=urllib.parse.quote
    )

def safe_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except Exception as e:
        warning(f"读取失败 {path}: {e}")
        return None

# ==========================================================
# Locate configurations
# ==========================================================

naive_paths = [
    "/usr/local/singbox_naive/config.json",
    "/etc/sing-box/config.json",
    "/etc/singbox/config.json",
    "/usr/local/etc/sing-box/config.json",
]

xray_paths = [
    "/etc/xray/config.json",
    "/usr/local/etc/xray/config.json",
    "/usr/local/xray/config.json",
    "/usr/local/etc/v2ray/config.json",
]

def find_configs(paths):
    result = []
    for p in paths:
        if os.path.isfile(p) and p not in result:
            result.append(p)
    return result

# ==========================================================
# NaiveProxy
# ==========================================================

def show_naive():
    found = 0

    for path in find_configs(naive_paths):
        data = safe_json(path)
        if not data:
            continue

        for ib in data.get("inbounds", []):
            if ib.get("type") != "naive":
                continue

            port = ib.get("listen_port")
            users = ib.get("users", [])
            network = ib.get("network", "tcp")
            name = ib.get("tag", "").lower()

            if not port or not users:
                continue

            for user in users:
                uid = user.get("username", "")
                pwd = user.get("password", "")

                if not uid or not pwd:
                    continue

                auth = (
                    urllib.parse.quote(uid, safe="") +
                    ":" +
                    urllib.parse.quote(pwd, safe="")
                )

                if network == "udp" or "h3" in name:
                    url = (
                        f"naive+quic://{auth}@"
                        f"{NAIVE_DOMAIN}:{port}"
                        f"?congestion_control=bbr"
                        f"&security=tls&sni={NAIVE_DOMAIN}"
                        f"{tag('Naive-H3')}"
                    )
                    label = "Naive H3"
                else:
                    url = (
                        f"naive+https://{auth}@"
                        f"{NAIVE_DOMAIN}:{port}"
                        f"?security=tls&sni={NAIVE_DOMAIN}"
                        f"{tag('Naive-H2')}"
                    )
                    label = "Naive H2"

                if found == 0:
                    title("[sing-box] NaiveProxy")

                found += 1
                print(f"{CYAN}{label}{RESET}")
                link(url)

    if not found:
        print("[sing-box] 未发现 NaiveProxy inbound")

# ==========================================================
# Reality public key
# ==========================================================

def get_reality_public_key(private_key):
    if not private_key:
        return ""

    binaries = [
        "/etc/xray/xray",
        "/usr/local/bin/xray",
        "/usr/bin/xray",
    ]

    for binary in binaries:
        if not os.path.isfile(binary):
            continue

        try:
            out = subprocess.check_output(
                [binary, "x25519", "-i", private_key],
                stderr=subprocess.STDOUT,
                text=True,
                timeout=5
            )

            for line in out.splitlines():
                if ":" not in line:
                    continue

                k, v = line.split(":", 1)
                k = k.lower().strip()

                if "public" in k or "password" in k:
                    return v.strip()

        except Exception:
            continue

    return ""

# ==========================================================
# Xray
# ==========================================================

def show_xray():
    total = 0

    for path in find_configs(xray_paths):
        data = safe_json(path)
        if not data:
            continue

        for ib in data.get("inbounds", []):
            tag_name = ib.get("tag", "")
            port = ib.get("port")

            settings = ib.get("settings", {})
            clients = settings.get("clients", [])

            ss = ib.get("streamSettings", {})
            net = ss.get("network", "")
            sec = ss.get("security", "")

            if not port:
                continue

            for client in clients:
                uid = client.get("id", "")
                flow = client.get("flow", "")

                if not uid:
                    continue

                # ------------------------------------------
                # xHTTP TLS direct
                # ------------------------------------------

                if net == "xhttp" and sec == "tls":

                    xs = ss.get("xhttpSettings", {})
                    path_value = xs.get("path", "/")

                    if not path_value.startswith("/"):
                        path_value = "/" + path_value

                    h3 = (
                        "h3" in tag_name.lower()
                        or "h3" in path_value.lower()
                    )

                    host = XHTTP_DOMAIN
                    alpn = "h3" if h3 else "h2"

                    params = {
                        "encryption": "none",
                        "security": "tls",
                        "sni": host,
                        "alpn": alpn,
                        "fp": "chrome",
                        "type": "xhttp",
                        "mode": xs.get("mode", "auto"),
                        "path": path_value,
                        "allowInsecure": "0",
                    }

                    url = (
                        f"vless://{uid}@{host}:{port}?"
                        f"{make_url(params)}"
                        f"{tag('XHTTP-H3' if h3 else 'XHTTP-H2')}"
                    )

                    if total == 0:
                        title("[Xray] xHTTP 直连")

                    total += 1
                    link(url)

                # ------------------------------------------
                # xHTTP Argo
                # ------------------------------------------

                elif net == "xhttp" and sec == "none":

                    xs = ss.get("xhttpSettings", {})
                    path_value = xs.get("path", "/")

                    if not path_value.startswith("/"):
                        path_value = "/" + path_value

                    mode = xs.get("mode", "auto")

                    for cfip, alpn, label in [
                        (CFIP_H2, "h2", "Argo-H2"),
                        (CFIP_H3, "h3", "Argo-H3"),
                    ]:

                        params = {
                            "encryption": "none",
                            "security": "tls",
                            "alpn": alpn,
                            "sni": ARGO_DOMAIN,
                            "fp": "chrome",
                            "type": "xhttp",
                            "mode": mode,
                            "host": ARGO_DOMAIN,
                            "path": path_value,
                        }

                        url = (
                            f"vless://{uid}@{cfip}:{CFPORT}?"
                            f"{make_url(params)}"
                            f"{tag(label)}"
                        )

                        if total == 0:
                            title("[Xray] xHTTP Argo")

                        total += 1
                        print(f"{CYAN}{label}{RESET}")
                        link(url)

                # ------------------------------------------
                # VLESS TCP Reality
                # ------------------------------------------

                elif sec == "reality" and net == "tcp":

                    rs = ss.get("realitySettings", {})

                    sni = (rs.get("serverNames") or [""])[0]
                    sid = (rs.get("shortIds") or [""])[0]

                    priv = rs.get("privateKey", "")
                    pbk = get_reality_public_key(priv)

                    if not pbk:
                        warning(
                            f"Reality 公钥无法提取，"
                            f"请检查 Xray 版本和私钥：{tag_name}"
                        )

                    params = {
                        "encryption": "none",
                        "security": "reality",
                        "sni": sni,
                        "fp": "chrome",
                        "pbk": pbk,
                        "sid": sid,
                        "type": "tcp",
                    }

                    if flow:
                        params["flow"] = flow

                    url = (
                        f"vless://{uid}@{SERVER_IP}:{port}?"
                        f"{make_url(params)}"
                        f"{tag('Reality-Vision')}"
                    )

                    title("[Xray] VLESS TCP Reality")
                    total += 1
                    link(url)

    if total == 0:
        print("[Xray] 未发现可识别的节点")

# ==========================================================
# Main
# ==========================================================

print(f"{CYAN}")
print("       Multi-Protocol Node Link Scanner")
print("       Naive / xHTTP / Argo / Reality")
print(f"       Server IP: {SERVER_IP}")
print(f"       ISP: {ISP}")
print(f"{RESET}")

show_naive()
show_xray()

title("扫描完成")
print(f"{GREEN}所有已识别配置均已扫描。{RESET}")

PYEOF
EOF

chmod +x /tmp/show_deploy_links.sh
sh /tmp/show_deploy_links.sh
