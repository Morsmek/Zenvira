#!/bin/bash
# Sets up the message, file and call servers of 4D2D on one new Ubuntu or Debian server, see docs/4d2d/SERVERS.md
#
#   sudo bash setup-single-server.sh
#
# It can be run again: the keys of the servers in /opt/4d2d are kept.
set -euo pipefail

DOMAIN=${DOMAIN:-4d2d.me}
DIR=${DIR:-/opt/4d2d}
QUOTA=${QUOTA:-20gb}
CADDY_OPTS=${CADDY_OPTS:-}
CERT_PATH=${CERT_PATH:-acme-v02.api.letsencrypt.org-directory}
# It is also in the apps, so it is public: the limits below restrict what it can be used for
TURN_CREDENTIAL=77c0f91e44646a3e2445e7b842a549f9
APK_CERT=${APK_CERT:-02:B5:D3:C1:C6:D3:D2:B5:79:CF:86:F5:51:5E:D6:7A:86:61:D5:15:47:A4:BA:BD:73:16:B9:E0:1A:C8:12:9E}
SMP=smp1.$DOMAIN XFTP=xftp1.$DOMAIN TURN=turn.$DOMAIN

fail() { echo; echo "ERROR: $*" >&2; exit 1; }

[ "$(id -u)" = 0 ] || fail "run it as root: sudo bash $0"

[ -e /proc/net/if_inet6 ] || [ -n "${SKIP_IPV6_CHECK:-}" ] || fail "IPv6 is disabled in this system, and the servers do not start without it. Enable it, a public IPv6 address is not needed."

if [ -z "${SKIP_DNS_CHECK:-}" ]; then
  ip=$(curl -4fsS -m 10 https://api.ipify.org) || fail "no internet access"
  for h in "$SMP" "$XFTP" "$TURN"; do
    found=$(getent ahostsv4 "$h" | awk 'NR == 1 {print $1}' || true)
    [ "$found" = "$ip" ] || fail "$h points to '${found:-nothing}', and this server is $ip.
Add an A record for $h with the value $ip where you manage the domain (in Cloudflare: 'DNS only', grey cloud).
Then wait a few minutes and run this script again."
  done
fi

if ! docker compose version >/dev/null 2>&1; then
  echo "Installing Docker..."
  curl -fsSL https://get.docker.com | sh >/dev/null
fi

if command -v ufw >/dev/null && ufw status | grep -q "Status: active"; then
  for p in 80/tcp 443/tcp 5223/tcp 5443/tcp 3478 5349 49152:50175/udp; do ufw allow "$p" >/dev/null; done
fi

umask 077
mkdir -p "$DIR"
cd "$DIR"

cat > Caddyfile <<EOF
$CADDY_OPTS
http://$SMP, http://$TURN {
	redir https://{host}{uri} permanent
}
$SMP:8443, $TURN:8443 {
	tls {
		key_type rsa4096
	}
}
EOF

cat > turnserver.conf <<EOF
listening-port=3478
tls-listening-port=5349
min-port=49152
max-port=50175
fingerprint
lt-cred-mech
user=fourd2d:$TURN_CREDENTIAL
server-name=$TURN
realm=$TURN
cert=/data/caddy/certificates/$CERT_PATH/$TURN/$TURN.crt
pkey=/data/caddy/certificates/$CERT_PATH/$TURN/$TURN.key
log-file=stdout
no-tlsv1
no-tlsv1_1
no-cli
user-quota=0
total-quota=500
max-bps=512000
no-multicast-peers
denied-peer-ip=0.0.0.0-0.255.255.255
denied-peer-ip=10.0.0.0-10.255.255.255
denied-peer-ip=100.64.0.0-100.127.255.255
denied-peer-ip=127.0.0.0-127.255.255.255
denied-peer-ip=169.254.0.0-169.254.255.255
denied-peer-ip=172.16.0.0-172.31.255.255
denied-peer-ip=192.168.0.0-192.168.255.255
denied-peer-ip=::1
denied-peer-ip=fc00::-fdff:ffff:ffff:ffff:ffff:ffff:ffff:ffff
denied-peer-ip=fe80::-febf:ffff:ffff:ffff:ffff:ffff:ffff:ffff
EOF

mkdir -p web/well-known
LOGO='<svg role="img" aria-label="4D2D" xmlns="http://www.w3.org/2000/svg" width="768" height="189" viewBox="0 0 768 189"><defs><linearGradient id="n" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#A9B8EE"/><stop offset="1" stop-color="#7488CF"/></linearGradient><linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F0F1F4"/><stop offset="1" stop-color="#BFC2CA"/></linearGradient></defs><g transform="translate(384 94.5) scale(0.51598) translate(-756 -239)"><path fill-rule="evenodd" fill="url(#s)" d="M313 76H378V277H414V339H378V402H311V339H124V277ZM311 172L208 277H311Z" transform="translate(0 0)"/><path fill-rule="evenodd" fill="url(#n)" d="M440 76H603A162 163 0 0 1 603 402H440ZM503 139V297L458 379L541 339H603A101 100 0 0 0 603 139Z" transform="translate(0 0)"/><path fill-rule="evenodd" fill="url(#s)" d="M514.5 239A16.5 16.5 0 1 1 547.5 239A16.5 16.5 0 1 1 514.5 239ZM560.5 239A16.5 16.5 0 1 1 593.5 239A16.5 16.5 0 1 1 560.5 239ZM605.5 239A16.5 16.5 0 1 1 638.5 239A16.5 16.5 0 1 1 605.5 239ZM651.0 239A16.5 16.5 0 1 1 684.0 239A16.5 16.5 0 1 1 651.0 239Z" transform="translate(0 0)"/><path fill-rule="evenodd" fill="url(#s)" d="M897 75.5C888.8 75.8 880.7 76.8 870.3 78.7C863.8 79.7 856.5 81.8 851 84.2C849.5 84.8 847.7 85.7 846.7 86C839 88.8 827.7 95.2 821.7 100C820.8 100.7 819.2 102 818 103C815.2 105.3 808.8 111.5 805.8 115C804.7 116.5 803 118.3 802.2 119.2C795.2 127.2 789.5 137 785.7 148.5C783.2 155.7 781.5 161.7 780.7 166.3C780.5 167.2 780.2 168.3 780 169C777.5 179.2 778 183.5 781.7 184.5C784.2 185.2 790.8 185.7 812.2 186.2C815.7 186.3 819.2 186.3 820 186.3C823.8 186.7 841 186.5 842 186.3C845 185.5 846.7 183.3 848.3 178.2C848.7 177.3 849.2 175.7 849.7 174.7C850.2 173.5 851 171.5 851.3 170.2C851.8 168.7 852.7 166.8 853 166C853.5 165.2 854 163.7 854.5 162.8C856.5 158 861.2 153 869.8 146.5C875 142.7 881.7 140.3 893 138.2L895.7 137.7L903.5 137.8C938.3 137.8 958.2 157.3 953.2 186.5C951 199.2 942.3 211.3 924 227.3C922.8 228.5 920.8 230.2 919.8 231.2C914.3 236 908 241.3 900.2 248C898.3 249.5 895.7 251.8 894.2 253C891.8 255 885.8 260 880 264.8C878.8 265.7 877.3 267 876.7 267.5C876 268 874.8 269 874.3 269.5C873.7 270 871.3 272 869.3 273.7C867.2 275.3 864.5 277.5 863.5 278.5C862.3 279.3 860.5 280.8 859.3 281.8C858 282.7 856 284.2 854.8 285.3C853.5 286.3 851.7 287.7 850.7 288.5C843.5 294 840.3 296.7 836.5 299.8C834.8 301.3 832.5 303.2 831.5 303.8C830.5 304.7 829 306 828.2 306.5C827.3 307.2 825.7 308.7 824.3 309.7C823 310.8 821.2 312.3 820.2 313.2C819 314.2 817.3 315.5 816.3 316.3C815.2 317.2 812.8 319.2 811 320.7C809.2 322 807 323.7 806.3 324.3C804.8 325.3 800.2 329 797.7 331C796.8 331.7 795.2 333 793.8 334C787.5 338.8 782.8 343.3 781.7 345.8C780.5 348.7 780.2 354.5 780 373.8C779.8 401.3 779.8 401.2 786.5 402C789.8 402.5 1012.3 402.7 1020.3 402.2C1029.2 401.7 1029.8 400.8 1029 390.3C1028.8 387 1028.8 378.2 1029.2 374.8C1029.3 373.2 1029.3 372.2 1029.2 370.2C1028.8 365.5 1028.8 364.2 1029 361.8C1029.3 359.2 1029.3 355.8 1029.2 353.2C1029 352 1028.8 349.8 1028.8 348.5C1028.8 341.7 1027.8 340 1023 339.3C1022 339.2 1006.2 339.2 962.8 339C892.2 339 896.7 339.2 896.7 336.8C896.7 335.7 902.3 330.2 908.3 325.8C911.3 323.3 913.8 321.5 916.8 318.7C918.2 317.5 920.5 315.5 922 314.3C923.3 313.2 925.3 311.7 926.2 311C926.8 310.3 928.7 308.8 930 307.7C931.3 306.7 933.3 304.8 934.5 303.8C936.5 301.8 940.5 298.5 944.7 295.2C946.8 293.5 954.5 286.8 960.3 281.5C961.7 280.3 964.5 277.7 966.8 275.7C991.7 253.2 1006.2 236 1012.7 221.2C1013 220.3 1013.8 218.5 1014.5 217C1017.8 209.8 1020.2 201.3 1021.5 190.3C1021.7 188.8 1022 186.8 1022.2 185.8C1022.5 183.2 1022.5 170 1022.2 167.7C1022 166.8 1021.7 165.3 1021.5 164.2C1018.5 139.2 1010.3 122.7 992.7 105.8C983.7 97.3 973.8 90.8 961 85.2C954.5 82.3 946 79.8 938.8 78.5C937 78.3 934.3 77.8 933 77.7C924 76 906.8 75 897 75.5Z " transform="translate(0 0)"/><path fill-rule="evenodd" fill="url(#n)" d="M440 76H603A162 163 0 0 1 603 402H440ZM503 139V297L458 379L541 339H603A101 100 0 0 0 603 139Z" transform="translate(622 0)"/><path fill-rule="evenodd" fill="url(#s)" d="M538.5 239A25.5 25.5 0 1 1 589.5 239A25.5 25.5 0 1 1 538.5 239ZM612.5 239A25.5 25.5 0 1 1 663.5 239A25.5 25.5 0 1 1 612.5 239Z" transform="translate(622 0)"/></g></svg>'
cat > web/link.html <<EOF
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'">
<title>4D2D invitation</title>
<style>
:root{color-scheme:dark}
body{margin:0;min-height:100vh;box-sizing:border-box;padding:40px 24px;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;background:#141a33;color:#fff;font:17px/1.55 Inter,system-ui,sans-serif}
svg{width:220px;height:auto;margin-bottom:32px}
h1{font-size:30px;line-height:1.2;margin:0 0 12px}
p{margin:0 0 20px;max-width:36ch;color:#c3c6cf}
a{color:#a9b8ee}
.button{display:inline-block;box-sizing:border-box;width:100%;max-width:320px;margin:0 0 14px;padding:15px 26px;border:0;border-radius:999px;background:#fff;color:#141a33;font:inherit;font-weight:700;text-decoration:none;cursor:pointer}
.second{background:#2f3e70;color:#fff}
</style>
</head>
<body>
$LOGO
<h1 id="title">You are invited to chat</h1>
<p>Open the invitation in the 4D2D app.</p>
<a class="button" id="open" href="#">Open 4D2D</a>
<button class="button second" id="copy" type="button">Copy the link</button>
<p>Nothing happens? In the app tap "I have a code" and paste the link there. If you do not have the app yet, ask the person who invited you for it.</p>
<script>
// The part of the link after # has the keys: browsers do not send it to the server
const url = new URL(location.href)
const page = url.pathname.split("/").filter(Boolean)[0] || ""
if (page === "g") document.getElementById("title").textContent = "You are invited to a group"
if (page === "c") document.getElementById("title").textContent = "You are invited to a channel"
const path = "/" + page
let hash = url.hash
if (page.length === 1) { // a short link has the host of its server only in the address, or also its other hosts in h
  if (/[?&]h=/.test(hash)) hash = hash.replace(/([?&])h=/, (_, c) => c + "h=" + url.hostname + ",")
  else hash += (hash.includes("?") ? "&" : "?") + "h=" + url.hostname
}
document.getElementById("open").href = /Android/.test(navigator.userAgent)
  ? "intent://" + url.host + path + url.hash + "#Intent;scheme=https;package=com.fourd2d.app;end"
  : "simplex:" + path + hash
document.getElementById("copy").onclick = async e => {
  await navigator.clipboard.writeText("https://" + url.host + path + url.hash)
  e.target.textContent = "Copied"
}
</script>
</body>
</html>
EOF
cat > web/index.html <<EOF
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'">
<title>4D2D message server</title>
<style>
:root{color-scheme:dark}
body{margin:0;min-height:100vh;box-sizing:border-box;padding:40px 24px;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;background:#141a33;color:#fff;font:17px/1.55 Inter,system-ui,sans-serif}
svg{width:220px;height:auto;margin-bottom:32px}
h1{font-size:30px;line-height:1.2;margin:0 0 12px}
p{margin:0 0 20px;max-width:36ch;color:#c3c6cf}
a{color:#a9b8ee}
.button{display:inline-block;box-sizing:border-box;width:100%;max-width:320px;margin:0 0 14px;padding:15px 26px;border:0;border-radius:999px;background:#fff;color:#141a33;font:inherit;font-weight:700;text-decoration:none;cursor:pointer}
.second{background:#2f3e70;color:#fff}
</style>
</head>
<body>
$LOGO
<h1>4D2D message server</h1>
<p>It passes on encrypted messages of the 4D2D app and cannot read them.</p>
<p>It runs the unmodified <a href="https://github.com/simplex-chat/simplexmq">SimpleXMQ server</a>, which is free software (AGPL-3.0).</p>
</body>
</html>
EOF
# The certificate of the APK files, see docs/4d2d/SIGNING.md
cat > web/well-known/assetlinks.json <<EOF
[{"relation": ["delegate_permission/common.handle_all_urls"], "target": {"namespace": "android_app", "package_name": "com.fourd2d.app", "sha256_cert_fingerprints": ["$APK_CERT"]}}]
EOF
# The message server writes its own pages at each start, so they are replaced after it
cat > web/replace.sh <<'EOF'
put() { cmp -s "$1" "$2" || { cp "$1" "$2.new" && chmod 644 "$2.new" && mv "$2.new" "$2"; }; }
while :; do
  if [ -d /www/well-known ]; then
    put /web/index.html /www/index.html
    put /web/well-known/assetlinks.json /www/well-known/assetlinks.json
    for page in contact invitation a c g r i; do
      if [ -d "/www/$page" ]; then put /web/link.html "/www/$page/index.html"; fi
    done
  fi
  sleep 5
done
EOF

cat > compose.yml <<EOF
name: 4d2d
services:
  caddy:
    image: caddy:2.11.9
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - caddy_data:/data
    ports: ["80:80"]
    restart: unless-stopped
    healthcheck:
      test: "test -f /data/caddy/certificates/$CERT_PATH/$SMP/$SMP.crt && test -f /data/caddy/certificates/$CERT_PATH/$TURN/$TURN.crt"
      interval: 2s
      retries: 60
  smp-server:
    image: simplexchat/smp-server:v7.1.0
    depends_on: {caddy: {condition: service_healthy}}
    environment: {ADDR: $SMP, PASS: "", WEB_MANUAL: ""}
    volumes:
      - ./smp_configs:/etc/opt/simplex
      - ./smp_state:/var/opt/simplex
      - type: volume
        source: caddy_data
        target: /certificates
        volume: {subpath: "caddy/certificates/$CERT_PATH/$SMP"}
    ports: ["443:443", "5223:5223"]
    stop_signal: SIGINT
    stop_grace_period: 2m
    restart: unless-stopped
  web-pages:
    image: caddy:2.11.9
    command: sh /web/replace.sh
    volumes:
      - ./web:/web:ro
      - ./smp_state/www:/www
    init: true
    restart: unless-stopped
  xftp-server:
    image: simplexchat/xftp-server:v7.1.0
    environment: {ADDR: $XFTP, QUOTA: $QUOTA, PASS: ""}
    volumes:
      - ./xftp_configs:/etc/opt/simplex-xftp
      - ./xftp_state:/var/opt/simplex-xftp
      - ./xftp_files:/srv/xftp
    ports: ["5443:443"]
    stop_signal: SIGINT
    stop_grace_period: 2m
    restart: unless-stopped
  turn:
    image: coturn/coturn:4.19.2
    depends_on: {caddy: {condition: service_healthy}}
    user: root
    network_mode: host
    volumes:
      - ./turnserver.conf:/etc/coturn/turnserver.conf:ro
      - caddy_data:/data:ro
    restart: unless-stopped
volumes:
  caddy_data:
EOF

echo "Starting the servers, it takes a few minutes the first time..."
docker compose up -d --quiet-pull || {
  docker compose logs --tail 20 caddy
  fail "the servers did not start. If the log above is about certificates, check the DNS records and that port 80 is open."
}

# the servers read the certificates only when they start, and Caddy renews them
if [ -d /etc/cron.d ]; then
  echo "17 4 * * 0 root cd $DIR && docker compose restart smp-server turn >/dev/null 2>&1" > /etc/cron.d/4d2d
  chmod 644 /etc/cron.d/4d2d
fi

address() { # <service> <scheme>
  local a
  for _ in $(seq 30); do
    a=$(docker compose logs --no-log-prefix "$1" 2>/dev/null | grep -oE "$2://[A-Za-z0-9_=-]+@[^ ,]+" | tail -1 || true)
    if [ -n "$a" ]; then echo "$a"; return; fi
    sleep 1
  done
  docker compose logs --tail 20 "$1" >&2
  return 1
}
smp=$(address smp-server smp) || fail "the message server did not start"
smp=${smp%:5223}
xftp=$(address xftp-server xftp) || fail "the file server did not start"
xftp=${xftp%:443}
# a server that fails is restarted by Docker, so it can look as running for a moment
restarts() { docker inspect -f '{{.RestartCount}} {{.State.Status}}' $(docker compose ps -aq caddy smp-server xftp-server turn); }
sleep 3
before=$(restarts)
sleep 7
after=$(restarts)
if [ "$before" != "$after" ] || [ "$(grep -c ' running$' <<<"$after")" != 4 ]; then
  docker compose ps -a
  docker compose logs --tail 5
  fail "some servers do not run, see the log above"
fi

cat <<EOF

The servers are running. Their addresses, to be put in the app (they are not secret):

$smp
$xftp:5443

Now copy $DIR/smp_configs and $DIR/xftp_configs to a safe place that is not on this server, and keep them secret:
if they are lost, all users lose their connections.
EOF
