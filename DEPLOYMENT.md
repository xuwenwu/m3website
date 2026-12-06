# Deployment

Shared source builds https://mmm.sdsu.edu/ and https://mmm.sdsu.edu/new/.
The source repository is https://github.com/xuwenwu/m3website.

## Build and validate

Use Node.js 22.12 or newer with the locked dependencies (`npm ci`).

```powershell
npm run lint
npm run build:new
npm run test:seo:new
```

Save the preview output before building root: each build replaces `dist/`.

```powershell
npm run build:root
npm run test:seo:root
```

Each build contains 56 English/Traditional Chinese pages and three standalone teaching resources. Individual routes are real HTML directories; do not redirect them to the homepage. Production permits indexing. Preview uses staging crawler directives and production canonical URLs.

## Publish

Publishing is automatic from the office PC. See `tools/office-sync/README.md`.

Push to `main` only after Wenwu approves the preview: a push to `main` publishes `/new/` and then root within about 10 minutes. Put `[preview-only]` in the commit message to publish `/new/` only. The office PC backs up the live versions of the files it replaces, publishes `/new/` first, checks every file against the build, and publishes root only after `/new/` checks out. It also updates the D: working copy and the Google Drive copy, and writes `X:\My Drive\CodexProjects\group-website-sync\status.json`.

Preserve server configuration, WordPress archives, server-managed analytics reports, and unrelated directories. Do not upload review fixtures, reports, private keys, `node_modules/`, or `.prerender/`.

Keep the latest verified root-and-preview build pair and the original WordPress migration archive on cPanel. Store older deployment archives off-server, preserving their original relative paths and recording byte sizes and SHA-256 hashes. Verify downloaded copies before removing exact server archive files; preserve nonarchive analytics history and manifests. Do not use broad age-based deletion or remove backup directories wholesale. The November 3, 2026 archive cleanup record is in `../drafts/storage-audit-20261103/`.

The older manual SSH scripts are `scripts/deploy-cpanel-new.ps1` and `scripts/deploy-cpanel-root.ps1`. Private keys and tokens remain outside this repository.

Each build publishes `site-release.json`, identifying its source Git commit, deployment base, and navigation version. Root and preview should have the same source commit and navigation version, with different bases.

## GitHub workflow

`.github/workflows/site-release.yml` runs on every push to main, hourly, and on demand. It validates both builds, compares every file with the live site, and publishes the files that differ, with a manifest of SHA-256 hashes, to the `site-build` release. GitHub-hosted runners cannot reach SDSU hosting over SSH, so the workflow uploads nothing to SDSU itself.

## Verify live

Run `node scripts/audit-live-parity.mjs`. Check that mobile Menu shows all links in one tap, including Teaching and Stats. Also check dismissal after selection, desktop dropdown dismissal, keyboard navigation, both languages, statistics links, teaching media, and news-to-grant links. Root must remain indexable; preview must retain staging protection.

The standalone Collaborators pages retain a map container, serialized location data, and a small map-only module. They share their renderer with the homepage. Do not strip the map when simplifying static controls. Static validation checks these elements and the map module asset. With Playwright available through `CODEX_TASK_PLAYWRIGHT_MODULE`, `scripts/test-collaborator-map.cjs` checks loaded tiles, every location marker, popups, zoom, and touch/mouse dragging on the homepage and Collaborators pages in both languages at phone and desktop widths. Arguments are origin/base URL, report label, and output directory.
