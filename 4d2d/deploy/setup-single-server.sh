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
