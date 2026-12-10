#!/bin/bash

yellow() { echo -e "\e[1;33m$1\033[0m"; }

ip=$(curl -4 -sm 2 ip.sb || curl -6 -sm 2 ip.sb)
[[ "$ip" =~ : ]] && ip="[$ip]"

if [ -f /usr/local/singbox_naive/config.json ]; then
  dom=$(openssl x509 -in /root/easyshare/naive/fullchain.cer -noout -subject 2>/dev/null | sed -n "s/.*CN *= *//p")
  while IFS= read -r line; do
    [ -n "$line" ] && yellow "$line"
  done < <(
    jq -r --arg dom "$dom" '.inbounds[] |
      if .network=="tcp" then
        "naive+https://"+.users[0].username+":"+.users[0].password+"@"+$dom+":"+(.listen_port|tostring)+"?security=tls&sni="+$dom+"#Naive-H2"
      else
        "naive+quic://"+.users[0].username+":"+.users[0].password+"@"+$dom+":"+(.listen_port|tostring)+"?congestion_control=bbr&security=tls&sni="+$dom+"#Naive-H3"
      end' /usr/local/singbox_naive/config.json
  )
fi

if [ -f /etc/xray/config.json ]; then
  xhttp_dom=$(openssl x509 -in /root/easyshare/xhttp/fullchain.cer -noout -subject 2>/dev/null | sed -n "s/.*CN *= *//p")
  priv_key=$(jq -r '.inbounds[] | select(.tag=="tcp-reality") | .streamSettings.realitySettings.privateKey' /etc/xray/config.json | head -n 1)
  pbk=""
  if [ -n "$priv_key" ] && [ -x /etc/xray/xray ]; then
    pbk=$(/etc/xray/xray x25519 -i "$priv_key" 2>/dev/null | awk -F: '/Password|Public key/ {print $2}' | xargs | head -n 1)
  fi
  [ -z "$pbk" ] && pbk="【未能自动算得PBK】"

  while IFS= read -r line; do
    [ -n "$line" ] && yellow "$line"
  done < <(
    jq -r --arg ip "$ip" --arg xdom "$xhttp_dom" --arg pbk "$pbk" '.inbounds[] |
      if .tag=="tcp-reality" then
        "vless://"+.settings.clients[0].id+"@"+$ip+":"+(.port|tostring)+"?encryption=none&security=reality&sni="+.streamSettings.realitySettings.serverNames[0]+"&fp=chrome&pbk="+$pbk+"&sid="+.streamSettings.realitySettings.shortIds[0]+"&type=tcp&flow=xtls-rprx-vision#Reality-Vision"
      elif (.tag=="xhttp-h2" or .tag=="xhttp-h3") then
        (.streamSettings.tlsSettings.alpn[0]) as $alpn |
        (if ($xdom != "") then $xdom else $ip end) as $host |
        (if ($xdom != "") then $xdom else "bing.com" end) as $sni |
        (if ($xdom != "") then "0" else "1" end) as $inc |
        "vless://"+.settings.clients[0].id+"@"+$host+":"+(.port|tostring)+"?encryption=none&security=tls&sni="+$sni+"&alpn="+$alpn+"&fp=chrome&type=xhttp&mode=auto&path="+.streamSettings.xhttpSettings.path+"&allowInsecure="+$inc+"#XHTTP-"+($alpn|ascii_upcase)
      elif .tag=="xhttp-argo" then
        "vless://"+.settings.clients[0].id+"@www.visa.com.hk:443?encryption=none&security=tls&alpn=h2&sni=【填入Argo域名】&fp=chrome&type=xhttp&mode=auto&host=【填入Argo域名】&path="+.streamSettings.xhttpSettings.path+"#Argo-H2",
        "vless://"+.settings.clients[0].id+"@www.teamviewer.com:443?encryption=none&security=tls&alpn=h3&sni=【填入Argo域名】&fp=chrome&type=xhttp&mode=auto&host=【填入Argo域名】&path="+.streamSettings.xhttpSettings.path+"#Argo-H3"
      else empty end' /etc/xray/config.json
  )
fi
