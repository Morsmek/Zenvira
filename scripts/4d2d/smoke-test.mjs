#!/usr/bin/env node
// End-to-end smoke test of the chat core with local SMP and XFTP servers, without internet access.
//
//   scripts/4d2d/smoke-test.mjs --cli <simplex-chat> --smp <smp-server> --xftp <xftp-server>
//     --smp and --xftp also take addresses of running servers, smp://... and xftp://...
//     [--peer-cli <simplex-chat>]  the second client, e.g. built from upstream, to test compatibility
//     [--no-call]                  skip the audio/video call that needs Playwright with Chromium
//     [--keep]                     keep the databases and logs
//
// Requires Node.js 22 or newer.
import {spawn, spawnSync} from "node:child_process"
import {createHash, randomBytes} from "node:crypto"
import {createServer} from "node:http"
import {existsSync, mkdirSync, mkdtempSync, openSync, readFileSync, rmSync, writeFileSync} from "node:fs"
import {createRequire} from "node:module"
import {createServer as tcpServer} from "node:net"
import {tmpdir} from "node:os"
import {dirname, extname, join, resolve} from "node:path"
import {fileURLToPath} from "node:url"
import {parseArgs} from "node:util"

const {values: args} = parseArgs({
  options: {
    cli: {type: "string"},
    "peer-cli": {type: "string"},
    smp: {type: "string"},
    xftp: {type: "string"},
    "no-call": {type: "boolean", default: false},
    keep: {type: "boolean", default: false},
  },
})
const isAddress = (s) => /^(smp|xftp):\/\//.test(s)
for (const a of ["cli", "smp", "xftp"]) {
  if (!args[a] || !(isAddress(args[a]) || existsSync(args[a]))) {
    console.error(`--${a}: path to the executable is required`)
    process.exit(2)
  }
}

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "../..")
const WWW = join(ROOT, "apps/multiplatform/common/src/commonMain/resources/assets/www")
const FIXTURES = join(ROOT, "tests/fixtures")
const TIMEOUT = 45_000
const tmp = mkdtempSync(join(tmpdir(), "4d2d-smoke-"))
const processes = new Set()
const results = []

const sleep = (ms) => new Promise((r) => setTimeout(r, ms))
const sha = (path) => createHash("sha256").update(readFileSync(path)).digest("hex")

function assert(cond, msg) {
  if (!cond) throw new Error(msg)
}

const freePort = () =>
  new Promise((res, rej) => {
    const s = tcpServer()
    s.on("error", rej)
    s.listen(0, "127.0.0.1", () => {
      const {port} = s.address()
      s.close(() => res(port))
    })
  })

function start(name, cmd, cmdArgs, env = {}) {
  const log = openSync(join(tmp, `${name}.log`), "a")
  const p = spawn(cmd, cmdArgs, {env: {...process.env, ...env}, stdio: ["ignore", log, log]})
  processes.add(p)
  p.exited = new Promise((r) => p.on("exit", r))
  p.exited.then(() => processes.delete(p))
  return p
}

async function stop(p, signal = "SIGINT") {
  if (p.exitCode === null) p.kill(signal)
  if ((await Promise.race([p.exited.then(() => "exited"), sleep(10_000)])) !== "exited") {
    p.kill("SIGKILL")
    await p.exited
  }
}

async function startServer(name, exe, prefix, scheme, initArgs) {
  const cfg = join(tmp, name)
  const env = {[`${prefix}_CFG_PATH`]: join(cfg, "etc"), [`${prefix}_LOG_PATH`]: join(cfg, "var")}
  mkdirSync(join(cfg, "files"), {recursive: true})
  const init = spawnSync(exe, ["init", "--ip", "127.0.0.1", ...initArgs(cfg)], {env: {...process.env, ...env}, encoding: "utf8"})
  assert(init.status === 0, `${name} init failed: ${init.stdout}${init.stderr}`)
  const port = await freePort()
  const [ini] = readdirIni(join(cfg, "etc"))
  writeFileSync(ini, readFileSync(ini, "utf8").replace(/^port( =|:) .*$/m, `port$1 ${port}`).replace(/^(https|http|static_path|cert|key)( =|:) /gm, "# $&"))
  const fingerprint = readFileSync(join(cfg, "etc/fingerprint"), "utf8").trim()
  start(name, exe, ["start"], env)
  return `${scheme}://${fingerprint}@127.0.0.1:${port}`
}

const readdirIni = (dir) => ["smp-server.ini", "file-server.ini"].map((f) => join(dir, f)).filter(existsSync)

class Client {
  constructor(name, cli, servers) {
    Object.assign(this, {name, cli, servers, dir: join(tmp, name), corrId: 0})
    mkdirSync(join(this.dir, "files"), {recursive: true})
    mkdirSync(join(this.dir, "tmp"), {recursive: true})
  }

  async start() {
    const port = await freePort()
    this.process = start(this.name, this.cli, [
      "-d", join(this.dir, "db"), "-p", String(port), "-s", this.servers.smp, "--xftp-server", this.servers.xftp,
      "--files-folder", join(this.dir, "files"), "--temp-folder", join(this.dir, "tmp"),
      "--user-display-name", this.name, "--yes-migrate",
    ])
    this.events = []
    this.waiting = new Set()
    this.responses = new Map()
    const deadline = Date.now() + TIMEOUT
    while (!(await this.connect(port))) {
      assert(this.process.exitCode === null, `${this.name} exited, see ${this.name}.log`)
      assert(Date.now() < deadline, `${this.name} did not start`)
      await sleep(200)
    }
    this.user = (await this.cmd("/user", "activeUser")).user
  }

  connect(port) {
    return new Promise((res) => {
      const ws = new WebSocket(`ws://127.0.0.1:${port}`)
      ws.onopen = () => {
        this.ws = ws
        res(true)
      }
      ws.onerror = () => res(false)
      ws.onmessage = ({data}) => {
        const {corrId, resp} = JSON.parse(data)
        if (corrId) this.responses.get(corrId)?.(resp)
        else {
          this.events.push(resp)
          this.waiting.forEach((check) => check())
        }
      }
    })
  }

  async stop() {
    this.ws.close()
    await stop(this.process)
  }

  async cmd(cmd, expected) {
    const corrId = String(++this.corrId)
    const resp = await new Promise((res, rej) => {
      const t = setTimeout(() => rej(new Error(`${this.name}: no response to ${cmd.slice(0, 60)}`)), TIMEOUT)
      this.responses.set(corrId, (r) => {
        clearTimeout(t)
        res(r)
      })
      this.ws.send(JSON.stringify({corrId, cmd}))
    })
    assert(!expected || resp.type === expected, `${this.name}: ${cmd.slice(0, 60)}: ${JSON.stringify(resp).slice(0, 600)}`)
    return resp
  }

  // resolves with the first event that matches, including the events received before the call
  event(type, matches = () => true) {
    return new Promise((res, rej) => {
      const check = () => {
        const i = this.events.findIndex((e) => e.type === type && matches(e))
        if (i < 0) return
        clearTimeout(t)
        this.waiting.delete(check)
        res(this.events.splice(i, 1)[0])
      }
      const t = setTimeout(() => {
        this.waiting.delete(check)
        rej(new Error(`${this.name}: no event ${type}, received: ${this.events.map((e) => e.type).join(", ")}`))
      }, TIMEOUT)
      this.waiting.add(check)
      check()
    })
  }

  async contactId(name) {
    const {contacts} = await this.cmd("/contacts", "contactsList")
    const c = contacts.find((ct) => ct.localDisplayName === name)
    assert(c, `${this.name}: no contact ${name}`)
    return c.contactId
  }

  async send(name, msgContent, fileSource) {
    const id = await this.contactId(name)
    const msg = {msgContent, mentions: {}, ...(fileSource ? {fileSource: {filePath: fileSource}} : {})}
    return (await this.cmd(`/_send @${id} json ${JSON.stringify([msg])}`, "newChatItems")).chatItems[0].chatItem
  }

  async received(type, text) {
    const item = (e) => e.chatItems.find(({chatItem: {content: c}}) => c.type === "rcvMsgContent" && c.msgContent.type === type && (text === undefined || c.msgContent.text === text))
    return item(await this.event("newChatItems", item)).chatItem
  }
}

async function test(name, run) {
  const t = Date.now()
  try {
    const details = await run()
    results.push(true)
    console.log(`PASS  ${name} (${((Date.now() - t) / 1000).toFixed(1)}s)${details ? `: ${details}` : ""}`)
  } catch (e) {
    results.push(false)
    console.log(`FAIL  ${name}: ${e.message}`)
    throw e
  }
}

async function exchangeText(from, to, text) {
  await from.send(to.name, {type: "text", text})
  await to.received("text", text)
}

async function sendFile(from, to, msgContent, path, encrypted) {
  const digest = sha(path)
  await from.send(to.name, msgContent, path)
  const item = await to.received(msgContent.type, msgContent.text)
  assert(item.file, "message without file")
  await to.cmd(`/freceive ${item.file.fileId} approved_relays=on encrypt=${encrypted ? "on" : "off"}`, "rcvFileAccepted")
  const done = await to.event("rcvFileComplete", (e) => e.chatItem.chatItem.file.fileId === item.file.fileId)
  const {filePath, cryptoArgs} = done.chatItem.chatItem.file.fileSource
  const received = join(to.dir, "files", filePath)
  if (encrypted) {
    assert(cryptoArgs?.fileKey, "local file is not encrypted")
    assert(sha(received) !== digest, "local file is stored in plain text")
  } else {
    assert(sha(received) === digest, "received file differs from the sent file")
  }
  return `${readFileSync(path).length} bytes`
}

// The call page of the apps in two browsers, with the chat core as the signalling channel, connected as in CallView.*.kt
async function call(caller, callee, media) {
  const {chromium} = createRequire(import.meta.url)("playwright")
  const types = {".html": "text/html", ".js": "text/javascript", ".css": "text/css"}
  const web = createServer((req, res) => {
    const path = join(WWW, new URL(req.url, "http://localhost").pathname)
    if (!path.startsWith(WWW) || !existsSync(path) || !types[extname(path)]) return res.writeHead(404).end()
    res.writeHead(200, {"Content-Type": types[extname(path)]}).end(readFileSync(path))
  })
  await new Promise((r) => web.listen(0, "127.0.0.1", r))
  const browser = await chromium.launch({
    args: ["--use-fake-device-for-media-stream", "--use-fake-ui-for-media-stream", "--autoplay-policy=no-user-gesture-required"],
  })
  let polling = true
  try {
    const openPage = async (client, contactId) => {
      const page = await (await browser.newContext({permissions: ["camera", "microphone"]})).newPage()
      const p = {page, connected: null, errors: []}
      p.connected = new Promise((r) => (p.onConnected = r))
      await page.exposeFunction("nativeMessage", async ({resp}) => {
        const session = (s, c) => JSON.stringify({rtcSession: s, rtcIceCandidates: c})
        switch (resp.type) {
          case "offer":
            await client.cmd(`/_call offer @${contactId} ${JSON.stringify({callType: {media, capabilities: resp.capabilities}, rtcSession: {rtcSession: resp.offer, rtcIceCandidates: resp.iceCandidates}})}`, "cmdOk")
            break
          case "answer":
            await client.cmd(`/_call answer @${contactId} ${session(resp.answer, resp.iceCandidates)}`, "cmdOk")
            break
          case "ice":
            await client.cmd(`/_call extra @${contactId} ${JSON.stringify({rtcIceCandidates: resp.iceCandidates})}`, "cmdOk")
            break
          case "connected":
            p.onConnected()
            break
          case "error":
            p.errors.push(resp.message)
        }
      })
      await page.goto(`http://127.0.0.1:${web.address().port}/android/call.html`)
      await page.evaluate(() => (window.sendMessageToNative = (msg) => window.nativeMessage(msg)))
      p.run = (command) => page.evaluate((c) => processCommand({command: c}), command)
      return p
    }
    const calleeId = await caller.contactId(callee.name)
    const callerId = await callee.contactId(caller.name)
    const a = await openPage(caller, calleeId)
    const b = await openPage(callee, callerId)

    const encryption = await a.page.evaluate(async (m) => {
      const msg = await processCommand({command: {type: "capabilities", media: m}})
      return msg.resp.capabilities.encryption
    }, media)
    assert(encryption, "browser does not support end-to-end encryption of media")
    await caller.cmd(`/_call invite @${calleeId} ${JSON.stringify({media, capabilities: {encryption}})}`, "cmdOk")
    const {callInvitation} = await callee.event("callInvitation")
    assert(callInvitation.sharedKey, "call invitation without shared key")
    const opts = {media, iceServers: [], relay: false}
    await b.run({type: "start", ...opts, aesKey: callInvitation.sharedKey})
    const {offer, sharedKey} = await caller.event("callOffer")
    assert(sharedKey === callInvitation.sharedKey, "media keys of the clients differ")
    await a.run({type: "offer", ...opts, aesKey: sharedKey, offer: offer.rtcSession, iceCandidates: offer.rtcIceCandidates})
    const {answer} = await callee.event("callAnswer")
    await b.run({type: "answer", answer: answer.rtcSession, iceCandidates: answer.rtcIceCandidates})
    const relayCandidates = async (client, p) => {
      while (polling) {
        const e = client.events.findIndex((x) => x.type === "callExtraInfo")
        if (e < 0) await sleep(50)
        else {
          const {extraInfo} = client.events.splice(e, 1)[0]
          await p.run({type: "ice", iceCandidates: extraInfo.rtcIceCandidates}).catch(() => {})
        }
      }
    }
    relayCandidates(caller, a)
    relayCandidates(callee, b)
    await Promise.race([
      Promise.all([a.connected, b.connected]),
      sleep(TIMEOUT).then(() => Promise.reject(new Error(`call not connected ${JSON.stringify([a.errors, b.errors])}`))),
    ])
    // decrypted media: frames that failed to decrypt are not decoded, and are silent
    const mediaStats = (p) =>
      p.page.evaluate(async () => {
        const stats = await activeCall.connection.getStats()
        const r = {audio: 0, frames: 0}
        stats.forEach((s) => {
          if (s.type === "inbound-rtp" && s.kind === "audio") r.audio += s.totalAudioEnergy ?? 0
          if (s.type === "inbound-rtp" && s.kind === "video") r.frames += s.framesDecoded ?? 0
        })
        return r
      })
    const ok = (s) => s.audio > 0 && (media === "audio" || s.frames > 10)
    let stats
    const deadline = Date.now() + 20_000
    do {
      await sleep(500)
      stats = [await mediaStats(a), await mediaStats(b)]
    } while (!stats.every(ok) && Date.now() < deadline)
    assert(stats.every(ok), `no decoded media: ${JSON.stringify(stats)} ${JSON.stringify([a.errors, b.errors])}`)
    await caller.cmd(`/_call end @${calleeId}`, "cmdOk")
    await callee.event("callEnded")
    return `end-to-end encrypted, ${media === "video" ? `${stats[0].frames}/${stats[1].frames} video frames decoded, ` : ""}audio received by both`
  } finally {
    polling = false
    await browser.close()
    web.close()
  }
}

async function main() {
  const servers = {
    smp: isAddress(args.smp) ? args.smp : await startServer("smp", resolve(args.smp), "SMP_SERVER", "smp", () => ["--yes", "--no-password"]),
    xftp: isAddress(args.xftp) ? args.xftp : await startServer("xftp", resolve(args.xftp), "XFTP_SERVER", "xftp", (cfg) => ["--path", join(cfg, "files"), "--quota", "1gb"]),
  }
  const alice = new Client("alice", resolve(args.cli), servers)
  const bob = new Client("bob", resolve(args["peer-cli"] ?? args.cli), servers)

  await test("create profiles, without phone number or email", async () => {
    await Promise.all([alice.start(), bob.start()])
    const versions = await Promise.all([alice, bob].map((c) => c.cmd("/version", "versionInfo")))
    return versions.map((v) => v.versionInfo.version).join(" and ")
  })
  await test("connect via one-time invitation link", async () => {
    const {connLinkInvitation: link} = await alice.cmd(`/_connect ${alice.user.userId}`, "invitation")
    await bob.cmd(`/connect ${link.connShortLink ?? link.connFullLink}`, "sentConfirmation")
    await Promise.all([alice.event("contactConnected"), bob.event("contactConnected")])
  })
  await test("same security code on both clients", async () => {
    const code = async (c, name) => (await c.cmd(`/_get code @${await c.contactId(name)}`, "contactCode")).connectionCode
    const codes = [await code(alice, "bob"), await code(bob, "alice")]
    assert(codes[0] && codes[0] === codes[1], "security codes differ")
  })
  await test("messages in both directions", async () => {
    await exchangeText(alice, bob, "hello from alice")
    await exchangeText(bob, alice, "hello from bob")
  })
  await test("offline delivery", async () => {
    await bob.stop()
    const texts = [1, 2, 3].map((n) => `offline message ${n}`)
    for (const text of texts) await alice.send("bob", {type: "text", text})
    await sleep(1000)
    await alice.stop() // the sender is offline too, the messages are on the server
    await bob.start()
    for (const text of texts) await bob.received("text", text)
    await alice.start()
    await exchangeText(bob, alice, "back online")
  })
  const preview = `data:image/jpg;base64,${readFileSync(join(FIXTURES, "test.jpg")).subarray(0, 64).toString("base64")}`
  await test("image", () => sendFile(alice, bob, {type: "image", text: "image", image: preview}, join(FIXTURES, "test.jpg"), false))
  await test("voice message", () => sendFile(bob, alice, {type: "voice", text: "", duration: 2}, voice(), false))
  await test("file of 10 MB", () => {
    const path = join(tmp, "large.bin")
    writeFileSync(path, randomBytes(10 * 1024 * 1024))
    return sendFile(alice, bob, {type: "file", text: "large file"}, path, false)
  })
  await test("file encrypted in local storage", () => sendFile(bob, alice, {type: "file", text: "pdf"}, join(FIXTURES, "test.pdf"), true))
  if (!args["no-call"]) {
    await test("audio call", () => call(alice, bob, "audio"))
    await test("video call", () => call(bob, alice, "video"))
  }
  await Promise.all([alice.stop(), bob.stop()])
}

const voice = () => ["voice.m4a", "audio.m4a"].map((f) => join(FIXTURES, "vlc", f)).find(existsSync)

let failed = false
try {
  await main()
} catch (e) {
  failed = true
  if (!results.includes(false)) console.log(`FAIL  ${e.message}`)
}
await Promise.all([...processes].map((p) => stop(p)))
if (args.keep || failed) console.log(`Logs and databases: ${tmp}`)
else rmSync(tmp, {recursive: true, force: true})
console.log(failed ? "Smoke test failed" : `${results.length} checks passed`)
process.exit(failed ? 1 : 0)
