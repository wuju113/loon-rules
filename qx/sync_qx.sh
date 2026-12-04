#!/usr/bin/env bash
# 拉取墨鱼 QuantumultX 配置，生成干净版 qx/QuantumultX.conf
# 改动：关闭网上免费公共节点订阅、关闭 Spotify 会员解锁重写；其余与上游一致
set -u
OUT="qx/QuantumultX.conf"
TMP="$(mktemp)"
ok=0
for url in \
  "https://ddgksf2013.top/Profile/QuantumultX.conf" \
  "https://cdn.jsdelivr.net/gh/ddgksf2013/Profile/QuantumultX.conf" \
  "https://raw.githubusercontent.com/ddgksf2013/Profile/master/QuantumultX.conf"; do
  if curl -fsSL --max-time 60 "$url" -o "$TMP" && grep -q '^\[general\]' "$TMP" && grep -q '^\[filter_remote\]' "$TMP"; then
    ok=1; echo "QX 上游: $url"; break
  fi
done
if [ "$ok" != 1 ]; then echo "QX 上游拉取失败，保留旧文件"; rm -f "$TMP"; exit 0; fi
# 关闭免费公共节点订阅（freeSub）和 Spotify 解锁
sed -i -E '/freeSub/ s/enabled=true/enabled=false/' "$TMP"
sed -i -E '/spotify\.conf/ s/enabled=true/enabled=false/' "$TMP"
mv "$TMP" "$OUT"
