// Before and after pictures of one small app screen ("Trips"), shot in headless Chrome.
//
//   node scripts/pictures/screen/render.mjs                 draw what changed, write list.txt
//   node scripts/pictures/screen/render.mjs toast tooltip   draw only these slugs
//   node scripts/pictures/screen/render.mjs --all           draw everything again
//
// OUT=/some/folder changes where the pictures go (default /tmp/vocab/pics/screen).
// Needs node 22 or newer and Google Chrome. Each file in terms/ calls
// shot(slug, html) for a picture and term(name, after, before) for a list line.
import { spawn } from 'node:child_process'
import { createHash } from 'node:crypto'
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { page, shots, terms } from './app.mjs'

for (const file of ['overlays', 'controls', 'navigation', 'content', 'looks', 'motion', 'charts']) {
  await import(`./terms/${file}.mjs`)
}

const OUT = process.env.OUT ?? '/tmp/vocab/pics/screen'
const CHROME = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
mkdirSync(OUT, { recursive: true })

// Every slug a term names must exist, and every picture must be used.
const used = new Set(terms.flatMap(t => [t.after, t.before].filter(Boolean)))
for (const slug of used) if (!shots.has(slug)) throw new Error(`no picture called ${slug}`)
for (const slug of shots.keys()) if (!used.has(slug)) console.warn(`unused picture: ${slug}`)
const names = terms.map(t => t.name)
const twice = names.filter((n, i) => names.indexOf(n) !== i)
if (twice.length) throw new Error(`listed twice: ${twice}`)

const args = process.argv.slice(2)
const all = args.includes('--all')
const only = args.filter(a => !a.startsWith('--'))
const cacheFile = join(OUT, '.cache.json')
const cache = existsSync(cacheFile) ? JSON.parse(readFileSync(cacheFile, 'utf8')) : {}
const hash = html => createHash('sha1').update(html).digest('hex')
const todo = [...shots].map(([slug, body]) => [slug, page(body)]).filter(([slug, html]) =>
  only.length ? only.includes(slug) : all || cache[slug] !== hash(html) || !existsSync(join(OUT, `${slug}.png`)))

if (todo.length) await draw(todo)
writeFileSync(join(OUT, 'list.txt'), terms.map(t => `${t.name} | ${t.after} | ${t.before ?? ''}`).join('\n') + '\n')
console.log(`${todo.length} drawn, ${shots.size} pictures, ${terms.length} terms`)

async function draw(list) {
  const profile = mkdtempSync(join(tmpdir(), 'trips-chrome-'))
  const chrome = spawn(CHROME, ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${profile}`,
    '--no-first-run', '--hide-scrollbars', '--force-color-profile=srgb', 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] })
  try {
    const browserUrl = await new Promise((resolve, reject) => {
      let log = ''
      chrome.stderr.on('data', d => { log += d; const m = log.match(/ws:\/\/\S+/); if (m) resolve(m[0]) })
      chrome.on('exit', () => reject(new Error(log)))
    })
    const port = new URL(browserUrl).port
    const tab = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find(t => t.type === 'page')
    const ws = new WebSocket(tab.webSocketDebuggerUrl)
    await new Promise(r => ws.addEventListener('open', r, { once: true }))
    let id = 0
    const waiting = new Map()
    ws.addEventListener('message', e => {
      const m = JSON.parse(e.data)
      const w = waiting.get(m.id)
      if (!w) return
      waiting.delete(m.id)
      m.error ? w.reject(new Error(m.error.message)) : w.resolve(m.result)
    })
    const send = (method, params = {}) => new Promise((resolve, reject) => {
      waiting.set(++id, { resolve, reject })
      ws.send(JSON.stringify({ id, method, params }))
    })
    await send('Emulation.setDeviceMetricsOverride', { width: 480, height: 320, deviceScaleFactor: 3, mobile: false })
    const { frameTree } = await send('Page.getFrameTree')
    for (const [slug, html] of list) {
      await send('Page.setDocumentContent', { frameId: frameTree.frame.id, html })
      await send('Runtime.evaluate', { awaitPromise: true, expression: 'document.fonts.ready.then(() => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))))' })
      const { data } = await send('Page.captureScreenshot', { format: 'png' })
      writeFileSync(join(OUT, `${slug}.png`), Buffer.from(data, 'base64'))
      cache[slug] = hash(html)
    }
    writeFileSync(cacheFile, JSON.stringify(cache))
    ws.close()
  } finally {
    const gone = new Promise(r => chrome.once('exit', r))
    chrome.kill()
    await gone
    rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 })
  }
}
