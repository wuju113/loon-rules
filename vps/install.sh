#!/bin/bash
# VLESS-Reality (tcp 443) + Hysteria2 (udp 443) one-click for IPv6-only Debian VPS
set -e
[ "$(id -u)" = 0 ] || { echo "请用 root 运行"; exit 1; }
[ "$(uname -m)" = x86_64 ] || { echo "只支持 x86_64"; exit 1; }
BASE=https://raw.githubusercontent.com/wuju113/loon-rules/main/vps/bin
command -v curl >/dev/null && command -v openssl >/dev/null || { apt-get update -y >/dev/null; apt-get install -y curl openssl ca-certificates >/dev/null; }
echo "下载 xray / hysteria ..."
curl -fsSL "$BASE/xray.gz" | gunzip > /usr/local/bin/xray
curl -fsSL "$BASE/hysteria.gz" | gunzip > /usr/local/bin/hysteria
chmod +x /usr/local/bin/xray /usr/local/bin/hysteria

IP6=$(ip -6 addr show scope global | awk '/inet6/{print $2}' | cut -d/ -f1 | head -1)
UUID=$(cat /proc/sys/kernel/random/uuid)
KEYS=$(/usr/local/bin/xray x25519)
PRIV=$(echo "$KEYS" | grep -i 'private' | awk -F': *' '{print $2}' | tr -d ' ')
PUB=$(echo "$KEYS" | grep -iE 'public|password' | head -1 | awk -F': *' '{print $2}' | tr -d ' ')
SID=$(openssl rand -hex 8)
HYPW=$(openssl rand -hex 12)
OBFS=$(openssl rand -hex 12)

mkdir -p /etc/xray /etc/hysteria
cat > /etc/xray/config.json <<EOF
{"log":{"loglevel":"warning"},
 "inbounds":[{"listen":"::","port":443,"protocol":"vless",
  "settings":{"clients":[{"id":"$UUID","flow":"xtls-rprx-vision"}],"decryption":"none"},
  "streamSettings":{"network":"tcp","security":"reality",
   "realitySettings":{"dest":"www.microsoft.com:443","serverNames":["www.microsoft.com"],"privateKey":"$PRIV","shortIds":["$SID"]}}}],
 "outbounds":[{"protocol":"freedom"}]}
EOF
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 3650 \
  -keyout /etc/hysteria/key.pem -out /etc/hysteria/cert.pem -subj "/CN=bing.com" 2>/dev/null
cat > /etc/hysteria/config.yaml <<EOF
listen: :443
tls:
  cert: /etc/hysteria/cert.pem
  key: /etc/hysteria/key.pem
auth:
  type: password
  password: $HYPW
obfs:
  type: salamander
  salamander:
    password: $OBFS
masquerade:
  type: proxy
  proxy:
    url: https://www.bing.com
    rewriteHost: true
EOF
cat > /etc/systemd/system/xray.service <<EOF
[Unit]
Description=Xray
After=network-online.target
[Service]
ExecStart=/usr/local/bin/xray run -c /etc/xray/config.json
Restart=always
LimitNOFILE=65535
[Install]
WantedBy=multi-user.target
EOF
cat > /etc/systemd/system/hysteria-server.service <<EOF
[Unit]
Description=Hysteria2
After=network-online.target
[Service]
ExecStart=/usr/local/bin/hysteria server -c /etc/hysteria/config.yaml
Restart=always
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now xray hysteria-server
sleep 2
echo "xray: $(systemctl is-active xray)  hysteria: $(systemctl is-active hysteria-server)"
LINKS=/root/links.txt
{
echo "vless://$UUID@[$IP6]:443?encryption=none&flow=xtls-rprx-vision&security=reality&sni=www.microsoft.com&fp=chrome&pbk=$PUB&sid=$SID&type=tcp#lshii-neo-Reality"
echo "hysteria2://$HYPW@[$IP6]:443?sni=bing.com&insecure=1&obfs=salamander&obfs-password=$OBFS#lshii-neo-HY2"
} > $LINKS
echo; echo "====== 节点链接（也存在 /root/links.txt）======"; cat $LINKS
