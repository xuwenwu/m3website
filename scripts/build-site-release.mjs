// Builds the release package that the office PC sync (tools/office-sync) publishes.
//
// For each base (preview "new" and production "root") it compares every file of
// the new build with the file that is live now, zips only the files that differ,
// and writes manifest.json with the SHA-256 hash of every file, so the office PC
// can check the live site after extracting.
//
// How each file is compared with the live site:
//   hash  files under 5 MB that the server returns as they are: download and compare
//   size  larger files (videos): compare Content-Length
//   none  files the server will not return as they are (.php runs on the server;
//         .htaccess and README.md are blocked): compare the Git blob of public/<path>
//         between the live commit and this commit, and include it when it changed
//
// Usage:
//   node scripts/build-site-release.mjs --out <dir> --source <sha> [--preview-only]
//     --new-dist <dir> --new-from <live sha> --root-dist <dir> --root-from <live sha>

import { createHash } from 'node:crypto'
import { execFileSync } from 'node:child_process'
import { existsSync, mkdirSync, readdirSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { join, relative, sep } from 'node:path'

const args = {}
for (let i = 2; i < process.argv.length; i += 1) {
  const key = process.argv[i]
  if (!key.startsWith('--')) throw new Error(`Unexpected argument: ${key}`)
  const next = process.argv[i + 1]
  if (next === undefined || next.startsWith('--')) {
    args[key.slice(2)] = true
  } else {
    args[key.slice(2)] = next
    i += 1
  }
}
for (const name of ['out', 'source', 'new-dist', 'new-from', 'root-dist', 'root-from']) {
  if (!args[name] || args[name] === true) throw new Error(`Missing --${name}`)
}

const BIG = 5 * 1024 * 1024
const outDir = args.out
mkdirSync(outDir, { recursive: true })

const listFiles = (dir) => {
  const files = []
  const walk = (current) => {
    for (const entry of readdirSync(current, { withFileTypes: true })) {
      const full = join(current, entry.name)
      if (entry.isDirectory()) walk(full)
      else if (entry.isFile()) files.push(relative(dir, full).split(sep).join('/'))
    }
  }
  walk(dir)
  return files.sort()
}

const sha256 = (buffer) => createHash('sha256').update(buffer).digest('hex')
const urlFor = (baseUrl, path) => `${baseUrl}${path.split('/').map(encodeURIComponent).join('/')}?release=${Date.now()}`
const notServedAsIs = (path) => path.endsWith('.php') || path.split('/').some((part) => part.startsWith('.ht')) || /(^|\/)README\.md$/.test(path)

const gitBlob = (commit, path) => {
  try {
    return execFileSync('git', ['rev-parse', `${commit}:public/${path}`], { stdio: ['ignore', 'pipe', 'ignore'] }).toString().trim()
  } catch {
    return null
  }
}

async function liveState(url, method) {
  for (let attempt = 1; attempt <= 3; attempt += 1) {
    try {
      const response = await fetch(url, { method, headers: { 'Cache-Control': 'no-cache' }, redirect: 'follow' })
      if (method === 'HEAD') return { status: response.status, length: Number(response.headers.get('content-length') ?? -1) }
      const body = response.ok ? Buffer.from(await response.arrayBuffer()) : null
      return { status: response.status, body }
    } catch (error) {
      if (attempt === 3) throw new Error(`${url}: ${error.message}`)
      await new Promise((resolve) => setTimeout(resolve, 2000 * attempt))
    }
  }
  return { status: 0 }
}

async function mapLimit(items, limit, worker) {
  const results = new Array(items.length)
  let next = 0
  await Promise.all(Array.from({ length: limit }, async () => {
    while (next < items.length) {
      const index = next
      next += 1
      results[index] = await worker(items[index])
    }
  }))
  return results
}

const bases = {
  new: { url: 'https://mmm.sdsu.edu/new/', serverDir: '/home/mmm/public_html/new' },
  root: { url: 'https://mmm.sdsu.edu/', serverDir: '/home/mmm/public_html' },
}

const manifest = {
  schema: 2,
  source_commit: args.source,
  built_at: new Date().toISOString(),
  workflow_run_id: process.env.GITHUB_RUN_ID || '',
  bases: {},
}

for (const [name, info] of Object.entries(bases)) {
  const dist = args[`${name}-dist`]
  const from = args[`${name}-from`]
  const alreadyLive = from === args.source
  const publish = !(name === 'root' && args['preview-only'] === true)
  const paths = listFiles(dist)

  const rows = await mapLimit(paths, 8, async (path) => {
    const full = join(dist, path)
    const buffer = readFileSync(full)
    const row = { path, sha256: sha256(buffer), bytes: statSync(full).size, check: 'hash', changed: false, reason: '' }
    if (notServedAsIs(path)) {
      row.check = 'none'
      if (!alreadyLive && publish) {
        const before = gitBlob(from, path)
        const after = gitBlob(args.source, path)
        row.changed = !before || !after || before !== after
        row.reason = row.changed ? 'changed in Git or not comparable' : ''
      }
      return row
    }
    if (row.bytes >= BIG) row.check = 'size'
    if (alreadyLive || !publish) return row
    if (row.check === 'size') {
      const live = await liveState(urlFor(info.url, path), 'HEAD')
      row.changed = live.status !== 200 || live.length !== row.bytes
      row.reason = row.changed ? `live ${live.status}, ${live.length} bytes` : ''
    } else {
      const live = await liveState(urlFor(info.url, path), 'GET')
      row.changed = live.status !== 200 || sha256(live.body) !== row.sha256
      row.reason = row.changed ? (live.status === 200 ? 'content differs' : `live ${live.status}`) : ''
    }
    return row
  })

  const changed = rows.filter((row) => row.changed).map((row) => row.path)
  const files = Object.fromEntries(rows.map((row) => [row.path, { sha256: row.sha256, bytes: row.bytes, check: row.check }]))
  const entry = {
    url: info.url,
    server_dir: info.serverDir,
    from_commit: from,
    publish,
    already_live: alreadyLive,
    zip: null,
    zip_sha256: null,
    zip_bytes: 0,
    changed,
    files,
  }

  if (changed.length > 0) {
    const zipName = `m3-${name}-changes.zip`
    const zipPath = join(outDir, zipName)
    if (existsSync(zipPath)) rmSync(zipPath)
    execFileSync('zip', ['-q', '-X', zipPath, '-@'], { cwd: dist, input: `${changed.join('\n')}\n`, stdio: ['pipe', 'inherit', 'inherit'] })
    entry.zip = zipName
    entry.zip_sha256 = sha256(readFileSync(zipPath))
    entry.zip_bytes = statSync(zipPath).size
  }

  manifest.bases[name] = entry
  const summary = alreadyLive ? 'already live' : publish ? `${changed.length} of ${paths.length} files differ from live` : 'preview only, not published'
  console.log(`${name}: live ${from.slice(0, 7)} -> ${args.source.slice(0, 7)}: ${summary}`)
  for (const row of rows.filter((r) => r.changed)) console.log(`  ${row.path}  (${row.reason})`)
}

writeFileSync(join(outDir, 'manifest.json'), `${JSON.stringify(manifest, null, 2)}\n`)
