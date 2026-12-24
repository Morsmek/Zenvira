# Servers

4D2D uses the servers of SimpleXMQ without changes, except for the notification server. The addresses compiled into the app have the domain `4d2d.me`, but placeholders in place of the key hashes: **until they are replaced, a new profile cannot connect to anybody**, unless the user adds servers in Settings - Network & servers.

| Server | Purpose | Needed for | Files |
|---|---|---|---|
| SMP | passes on messages | everything; at least 2, better 3, at different providers | `4d2d/deploy/smp` |
| XFTP | stores encrypted files until they are received | files, voice messages, videos; at least 2 | `4d2d/deploy/xftp` |
| TURN | relays calls when no direct connection is possible | calls | `4d2d/deploy/turn` |
| NTF | sends notifications via Apple | instant notifications on iOS | `4d2d/deploy/ntf` |

Each needs its own host if it is to use port 443. To start, one host is enough, see below.

## All servers on one host

`4d2d/deploy/setup-single-server.sh` sets up the message, file and call servers on a new Ubuntu or Debian host with 2 GB of memory:

1. Add A records for `smp1.4d2d.me`, `xftp1.4d2d.me` and `turn.4d2d.me` with the IP address of the host. In Cloudflare, set them to "DNS only": its proxy does not pass on these protocols.
2. If the provider has a firewall, open TCP ports 80, 443, 5223, 5443, TCP and UDP ports 3478 and 5349, and UDP ports 49152-50175.
3. Copy the script to the host and run it: `sudo bash setup-single-server.sh`. It prints the addresses of the message and file servers.
4. Put them in `4d2d/servers.conf`, see [below](#compiling-the-addresses-into-the-app).

The keys and data are in `/opt/4d2d`. With one host, messages and calls stop when it is down, and its provider sees the IP addresses of both sides of a conversation. Before offering the app to the public, add servers at a second provider.

## Message server

On a host with Docker, DNS records for its domain, and open ports 80, 443 and 5223:

```sh
cp .env.example .env    # set ADDR and SMP_VERSION
docker compose up -d
docker compose logs smp-server | grep "smp://"
```

The last command prints the address, `smp://<fingerprint>@<host>`. The fingerprint is the hash of the server's CA certificate: apps refuse a server that has another one.

**Back up `smp_configs` offline.** If its CA key is lost, all connections of all users via this server are lost, too. For better security, keep `ca.key` only offline, see [Private keys](../SERVER.md#private-keys).

## File server

The same with `4d2d/deploy/xftp`, port 443, `ADDR`, `XFTP_VERSION` and `QUOTA`. The address begins with `xftp://`.

## Call relay

Install `coturn`, copy `4d2d/deploy/turn/turnserver.conf` to `/etc/turnserver.conf`, and replace the credential, the domain and the certificate. See [WEBRTC.md](../WEBRTC.md) for the ports.

The host, the ports and the credential are in the apps, and must be the same as on the server. To change them, edit:

- `packages/simplex-chat-webrtc/src/call.ts` and the file compiled from it, `apps/multiplatform/common/src/commonMain/resources/assets/www/call.js`
- `apps/ios/Shared/Views/Call/WebRTCClient.swift`

The credential can be extracted from the app. The configuration therefore limits bandwidth and refuses private addresses.

## Notification server (iOS)

It signs its requests with your Apple key, and Apple accepts them only for your app, so the servers of SimpleX Chat Ltd cannot notify 4D2D. The bundle ID and the team ID are constants in upstream's code; `4d2d-apns.patch` changes them:

```sh
git clone https://github.com/simplex-chat/simplexmq && cd simplexmq
git checkout 30d3edf0e272c2da0af64f83dce9b7d53a5f1eb2
git apply <4D2D>/4d2d/deploy/ntf/4d2d-apns.patch
cabal build -fserver_postgres exe:ntf-server
```

It needs PostgreSQL and these variables: `APNS_KEY_FILE` (the .p8 key), `APNS_KEY_ID`, `APNS_TEAM_ID`. Then `ntf-server init --fqdn <host>` prints its address, and `ntf-server start` runs it. As the server is modified, its source must be offered to its users (AGPL, section 13).

## Compiling the addresses into the app

1. Replace the addresses in `4d2d/servers.conf`. Then run `cabal test simplex-chat-test --test-option=-m --test-option="Random servers"`: an invalid line makes the app fail at start, and the test shows it.
2. If there are other message servers than `smp1` and `smp2`, add their hosts to the verified links, see [SIGNING.md](./SIGNING.md#verified-links).
3. `scripts/4d2d/check-release.sh` must pass.
4. Build the core library, then the apps.

In existing profiles, the apps add new preset servers at the next start. The connections made via a removed server keep using it, so do not switch it off until they have moved.

## Trying it without own domains

Local servers on one computer, for development:

```sh
SMP_SERVER_CFG_PATH=... smp-server init --yes --no-password --ip 127.0.0.1 --disable-web
smp-server start
```

`scripts/4d2d/smoke-test.mjs` starts a message server and a file server like this, and tests the terminal app with them. With the addresses of running servers in `--smp` and `--xftp`, it tests these servers.

## Web pages of the message server

The message server shows a page when a link is opened in a browser, and serves the files that confirm [verified links](./SIGNING.md#verified-links). Both are compiled into the server, and written to `/var/opt/simplex/www` at each start. The published image has the pages and the app IDs of SimpleX Chat. `setup-single-server.sh` replaces them after each start with those of 4D2D, from `/opt/4d2d/web`: the server itself is not changed. To update the pages, or to add the pages to a server that was set up before, run the script again.

With `compose.yml` of `4d2d/deploy/smp`, copy the service `web-pages` and the folder `web` from there. The page of a link does not load anything from other sites, and the part of the link after `#`, which has the keys, is not sent to the server.
