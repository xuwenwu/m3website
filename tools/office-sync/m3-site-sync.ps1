# M3 website sync for the office PC (runs every 10 minutes from Task Scheduler).
#
# Keeps the five copies of mmm.sdsu.edu identical without any sign-in:
#   1. D: working copy      git pull --ff-only (skipped if it has uncommitted edits)
#   2. Google Drive copy    uncommitted edits backed up to drafts, then reset to GitHub main
#   3. GitHub main          the source of truth
#   4. https://mmm.sdsu.edu/new/   and   5. https://mmm.sdsu.edu/
#      Publishes the changed files that the "Build site release" workflow packaged,
#      /new first, the main site only after every /new file checks out.
# Uploads use the SSH key already on this PC, or a cPanel API token stored with
# Windows DPAPI (readable only by this Windows account on this PC).
# Writes status.json to the Drive status folder so Claude can confirm the result.

param(
  [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$StateDir = Join-Path $env:LOCALAPPDATA 'M3SiteSync'
$ConfigPath = Join-Path $StateDir 'config.json'
$LogPath = Join-Path $StateDir 'sync.log'
$Repo = 'xuwenwu/m3website'
$ReleaseBase = "https://github.com/$Repo/releases/download/site-build"

$messages = New-Object System.Collections.ArrayList
function Write-Log([string]$text) {
  $line = '{0}  {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $text
  Add-Content -LiteralPath $LogPath -Value $line -Encoding UTF8
  [void]$messages.Add($line)
  if ($CheckOnly -or $Host.Name -eq 'ConsoleHost') { Write-Host $text }
}

if (-not (Test-Path -LiteralPath $ConfigPath)) { throw "Missing $ConfigPath. Run install.ps1 first." }
$cfg = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json

# One run at a time.
$mutex = New-Object System.Threading.Mutex($false, 'Local\M3WebsiteSync')
if (-not $mutex.WaitOne(0)) { exit 0 }

# Trim the log to the last 2000 lines.
if ((Test-Path -LiteralPath $LogPath) -and ((Get-Item -LiteralPath $LogPath).Length -gt 1MB)) {
  $tail = Get-Content -LiteralPath $LogPath -Tail 2000
  Set-Content -LiteralPath $LogPath -Value $tail -Encoding UTF8
}

# Native tools write progress to stderr; with ErrorActionPreference=Stop, Windows
# PowerShell 5.1 would treat that as an error, so run them with Continue and check
# the exit code instead.
function Invoke-Native([string]$exe, [string[]]$exeArgs, $stdin = $null) {
  $prev = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    if ($null -ne $stdin) { $out = $stdin | & $exe @exeArgs 2>&1 } else { $out = & $exe @exeArgs 2>&1 }
    $code = $LASTEXITCODE
  } finally { $ErrorActionPreference = $prev }
  return [pscustomobject]@{ Code = $code; Text = (($out | ForEach-Object { "$_" }) -join "`n").TrimEnd() }
}

function Invoke-Git([string]$dir, [string[]]$gitArgs) {
  $r = Invoke-Native 'git' (@('-c', 'safe.directory=*', '-C', $dir) + $gitArgs)
  if ($r.Code -ne 0) { throw ("git {0} failed in {1}: {2}" -f ($gitArgs -join ' '), $dir, $r.Text) }
  return $r.Text
}

function Get-JsonFile([string]$url, [int]$timeout = 120) {
  $tmp = Join-Path $StateDir 'download.json'
  Invoke-WebRequest -Uri $url -OutFile $tmp -UseBasicParsing -TimeoutSec $timeout -Headers @{ 'Cache-Control' = 'no-cache' }
  try { return ([IO.File]::ReadAllText($tmp, [Text.Encoding]::UTF8) | ConvertFrom-Json) }
  finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
}

function Get-LiveCommit([string]$baseUrl) {
  $r = Get-JsonFile ('{0}site-release.json?sync={1}' -f $baseUrl, [DateTime]::UtcNow.Ticks) 60
  return [string]$r.source_commit
}

function Get-Sha256([string]$path) {
  return (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function ConvertTo-UrlPath([string]$path) {
  return (($path -split '/') | ForEach-Object { [Uri]::EscapeDataString($_) }) -join '/'
}

function Get-CpanelToken {
  $tokenPath = Join-Path $StateDir 'cpanel-token.dat'
  $secure = Get-Content -LiteralPath $tokenPath | ConvertTo-SecureString
  $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
  try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) }
  finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}

function Invoke-Cpanel([string]$pathAndQuery) {
  $token = Get-CpanelToken
  $uri = 'https://{0}:2083{1}' -f $cfg.cpanelHost, $pathAndQuery
  return Invoke-RestMethod -Uri $uri -Headers @{ Authorization = ('cpanel {0}:{1}' -f $cfg.cpanelUser, $token) } -TimeoutSec 600
}

function Publish-Zip([string]$zipPath, [string]$serverDir, [string]$zipName) {
  if ($cfg.mode -eq 'ssh') {
    $sshArgs = @('-i', $cfg.sshKey, '-o', 'BatchMode=yes', '-o', 'StrictHostKeyChecking=accept-new', '-o', 'ConnectTimeout=20')
    $target = '{0}@{1}' -f $cfg.sshUser, $cfg.sshHost
    $r = Invoke-Native 'scp' ($sshArgs + @($zipPath, ('{0}:{1}/{2}' -f $target, $serverDir, $zipName)))
    if ($r.Code -ne 0) { throw "scp upload failed: $($r.Text)" }
    $r = Invoke-Native 'ssh' ($sshArgs + @($target, ("cd '{0}' && unzip -oq '{1}' && rm -f '{1}'" -f $serverDir, $zipName)))
    if ($r.Code -ne 0) { throw "Remote unzip failed: $($r.Text)" }
    return
  }

  # cPanel API token: upload, check the stored size, extract, move the zip to cPanel trash.
  $token = Get-CpanelToken
  $config = 'header = "Authorization: cpanel {0}:{1}"' -f $cfg.cpanelUser, $token
  $uploadUri = 'https://{0}:2083/execute/Fileman/upload_files' -f $cfg.cpanelHost
  $r = Invoke-Native 'curl.exe' @('-sS', '--max-time', '1800', '-K', '-',
    '-F', ('dir={0}' -f $serverDir), '-F', 'overwrite=1', '-F', ('file-1=@{0};filename={1}' -f $zipPath, $zipName), $uploadUri) $config
  if ($r.Code -ne 0) { throw "cPanel upload failed: $($r.Text)" }
  $raw = $r.Text
  $up = $raw | ConvertFrom-Json
  if ($up.PSObject.Properties.Name -contains 'result') { $up = $up.result }  # the CLI wraps UAPI results; HTTP does not
  $expected = (Get-Item -LiteralPath $zipPath).Length
  if ($up.status -ne 1 -or $up.data.succeeded -ne 1 -or [int64]$up.data.uploads[0].size -ne $expected) {
    throw ('cPanel upload did not store the full zip: {0}' -f $raw)
  }
  $src = [Uri]::EscapeDataString(('{0}/{1}' -f $serverDir, $zipName))
  $dst = [Uri]::EscapeDataString($serverDir)
  $api2 = '/json-api/cpanel?cpanel_jsonapi_user={0}&cpanel_jsonapi_apiversion=2&cpanel_jsonapi_module=Fileman&cpanel_jsonapi_func=fileop' -f $cfg.cpanelUser
  $ex = Invoke-Cpanel ('{0}&op=extract&sourcefiles={1}&destfiles={2}' -f $api2, $src, $dst)
  if ($ex.cpanelresult.data[0].result -ne 1) { throw ('cPanel extract failed: {0}' -f ($ex | ConvertTo-Json -Depth 6 -Compress)) }
  $tr = Invoke-Cpanel ('{0}&op=trash&sourcefiles={1}' -f $api2, $src)
  if ($tr.cpanelresult.data[0].result -ne 1) { Write-Log "Note: could not move $zipName to cPanel trash." }
}

function Test-LiveFiles($base, [string[]]$paths) {
  $bad = New-Object System.Collections.ArrayList
  $tmp = Join-Path $StateDir 'verify.tmp'
  foreach ($p in $paths) {
    $f = $base.files.$p
    $url = '{0}{1}?verify={2}' -f $base.url, (ConvertTo-UrlPath $p), [DateTime]::UtcNow.Ticks
    try {
      if ($f.check -eq 'size') {
        $h = Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing -TimeoutSec 120
        if ([int64]$h.Headers['Content-Length'] -ne [int64]$f.bytes) { [void]$bad.Add("$p (size)") }
      } else {
        Invoke-WebRequest -Uri $url -OutFile $tmp -UseBasicParsing -TimeoutSec 300 -Headers @{ 'Cache-Control' = 'no-cache' }
        if ((Get-Sha256 $tmp) -ne $f.sha256) { [void]$bad.Add($p) }
      }
    } catch { [void]$bad.Add("$p (download failed)") }
  }
  if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
  return ,$bad
}

function Publish-Base([string]$name, $manifest, [string]$deployDir) {
  $base = $manifest.bases.$name
  if (-not $base.publish) { Write-Log "$name`: not published for this commit (preview only)."; return 'skipped' }
  $live = Get-LiveCommit $base.url
  if ($live -eq $manifest.source_commit) { return 'current' }
  if ($live -ne $base.from_commit) {
    Write-Log "$name`: live shows $($live.Substring(0,7)) but the build compares against $($base.from_commit.Substring(0,7)); waiting for a fresh build."
    return 'waiting'
  }
  if (-not $base.zip) { throw "$name`: no changed files in the build, but the live site is behind." }

  # 1. Download and check the changes zip.
  $zipPath = Join-Path $deployDir $base.zip
  Invoke-WebRequest -Uri ('{0}/{1}' -f $ReleaseBase, $base.zip) -OutFile $zipPath -UseBasicParsing -TimeoutSec 1800
  if ((Get-Sha256 $zipPath) -ne $base.zip_sha256) { throw "$name`: downloaded zip does not match the manifest (build may be updating); will retry." }

  # 2. Back up the live versions of the files that will be replaced.
  $backupDir = Join-Path $deployDir ('backup-{0}' -f $name)
  New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
  $backedUp = 0
  foreach ($p in @($base.changed)) {
    if ($base.files.$p.check -eq 'none') { continue }
    $dest = Join-Path $backupDir ($p -replace '/', '\')
    New-Item -ItemType Directory -Path (Split-Path $dest -Parent) -Force | Out-Null
    try {
      Invoke-WebRequest -Uri ('{0}{1}?backup={2}' -f $base.url, (ConvertTo-UrlPath $p), [DateTime]::UtcNow.Ticks) -OutFile $dest -UseBasicParsing -TimeoutSec 600
      $backedUp++
    } catch { }  # a new file has no live version
  }
  if ($backedUp -gt 0) {
    Compress-Archive -Path (Join-Path $backupDir '*') -DestinationPath (Join-Path $deployDir ('live-backup-{0}.zip' -f $name)) -Force
  }
  Remove-Item -LiteralPath $backupDir -Recurse -Force

  # 3. Upload and extract.
  Write-Log ("{0}: publishing {1} changed files ({2:N1} MB) to {3}" -f $name, @($base.changed).Count, ($base.zip_bytes / 1MB), $base.url)
  Publish-Zip $zipPath $base.server_dir ('m3-sync-{0}.zip' -f $name)

  # 4. Check every file the server returns as it is: hash for small files, size for videos.
  $all = @($base.files.PSObject.Properties | ForEach-Object { $_.Name })
  $toCheck = @($all | Where-Object { $base.files.$_.check -ne 'none' })
  $bad = Test-LiveFiles $base $toCheck
  if ($bad.Count -gt 0) {
    throw ("{0}: {1} of {2} checked files differ from the build: {3}" -f $name, $bad.Count, $toCheck.Count, (($bad | Select-Object -First 10) -join ', '))
  }
  $after = Get-LiveCommit $base.url
  if ($after -ne $manifest.source_commit) { throw "$name`: site-release.json still shows $after" }
  Write-Log ("{0}: published and checked {1} files; live now at {2}" -f $name, $toCheck.Count, $manifest.source_commit.Substring(0,7))
  return 'published'
}

$status = [ordered]@{
  checked_at = (Get-Date).ToString('o')
  computer = $env:COMPUTERNAME
  mode = $cfg.mode
  github_main = ''
  d_copy = [ordered]@{ path = $cfg.staging; head = ''; state = '' }
  drive_copy = [ordered]@{ path = $cfg.driveCopy; head = ''; state = '' }
  live_new = ''
  live_root = ''
  last_result = ''
  messages = @()
}

try {
  $ls = Invoke-Native 'git' @('ls-remote', "https://github.com/$Repo.git", 'refs/heads/main')
  if ($ls.Code -ne 0 -or -not $ls.Text) { throw "Cannot reach GitHub: $($ls.Text)" }
  $main = $ls.Text.Split("`t")[0].Trim()
  $status.github_main = $main

  # Copies 1 and 2: the D: working copy and the Google Drive copy.
  foreach ($copy in @(
      @{ key = 'd_copy'; dir = $cfg.staging; kind = 'working' },
      @{ key = 'drive_copy'; dir = $cfg.driveCopy; kind = 'mirror' })) {
    try {
      if (-not (Test-Path -LiteralPath (Join-Path $copy.dir '.git'))) { $status[$copy.key].state = 'folder not found'; continue }
      $head = Invoke-Git $copy.dir @('rev-parse', 'HEAD')
      if ($head -ne $main -and -not $CheckOnly) {
        $dirty = Invoke-Git $copy.dir @('status', '--porcelain')
        if ($copy.kind -eq 'working') {
          if ($dirty) {
            $status[$copy.key].state = 'has uncommitted edits, not updated'
            Write-Log "D: copy has uncommitted edits; left as is."
          } else {
            Invoke-Git $copy.dir @('pull', '--ff-only', 'origin', 'main') | Out-Null
            Write-Log "D: copy updated to $($main.Substring(0,7))."
          }
        } else {
          if ($dirty) {
            $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
            $save = Join-Path $cfg.drafts ('drive-copy-uncommitted-{0}' -f $stamp)
            foreach ($line in ($dirty -split "`n")) {
              $rel = $line.Substring(3).Trim('"')
              if ($rel -match ' -> ') { $rel = ($rel -split ' -> ')[-1] }
              $srcPath = Join-Path $copy.dir $rel
              if (Test-Path -LiteralPath $srcPath -PathType Leaf) {
                $dest = Join-Path $save $rel
                New-Item -ItemType Directory -Path (Split-Path $dest -Parent) -Force | Out-Null
                Copy-Item -LiteralPath $srcPath -Destination $dest -Force
              }
            }
            Write-Log "Drive copy had uncommitted edits; saved to $save before updating."
          }
          Invoke-Git $copy.dir @('fetch', 'origin', 'main') | Out-Null
          Invoke-Git $copy.dir @('reset', '--hard', 'origin/main') | Out-Null
          Write-Log "Drive copy updated to $($main.Substring(0,7))."
        }
        $head = Invoke-Git $copy.dir @('rev-parse', 'HEAD')
      }
      $status[$copy.key].head = $head
      if (-not $status[$copy.key].state) { $status[$copy.key].state = $(if ($head -eq $main) { 'current' } else { 'behind' }) }
    } catch {
      $status[$copy.key].state = 'error'
      Write-Log ("{0}: {1}" -f $copy.key, $_.Exception.Message)
    }
  }

  # Copies 4 and 5: the live sites.
  $liveNew = Get-LiveCommit 'https://mmm.sdsu.edu/new/'
  $liveRoot = Get-LiveCommit 'https://mmm.sdsu.edu/'
  if (($liveNew -ne $main -or $liveRoot -ne $main) -and -not $CheckOnly) {
    $manifest = $null
    try { $manifest = Get-JsonFile ('{0}/manifest.json?sync={1}' -f $ReleaseBase, [DateTime]::UtcNow.Ticks) } catch { }
    if (-not $manifest -or $manifest.source_commit -ne $main) {
      $status.last_result = 'waiting for the GitHub build of ' + $main.Substring(0,7)
    } else {
      $deployDir = Join-Path $cfg.drafts ('deploys\{0}-{1}' -f (Get-Date -Format 'yyyyMMdd-HHmm'), $main.Substring(0,7))
      New-Item -ItemType Directory -Path $deployDir -Force | Out-Null
      $r1 = Publish-Base 'new' $manifest $deployDir
      $r2 = 'not attempted'
      if ($r1 -eq 'published' -or $r1 -eq 'current' -or $r1 -eq 'skipped') { $r2 = Publish-Base 'root' $manifest $deployDir }
      $status.last_result = "new: $r1; root: $r2"
      if ((Get-ChildItem -LiteralPath $deployDir -Force | Measure-Object).Count -eq 0) { Remove-Item -LiteralPath $deployDir -Force }
      else { $manifest | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $deployDir 'manifest.json') -Encoding UTF8 }
    }
    $liveNew = Get-LiveCommit 'https://mmm.sdsu.edu/new/'
    $liveRoot = Get-LiveCommit 'https://mmm.sdsu.edu/'
  }
  $status.live_new = $liveNew
  $status.live_root = $liveRoot
  if (-not $status.last_result) {
    $allCurrent = ($liveNew -eq $main) -and ($liveRoot -eq $main) -and ($status.d_copy.head -eq $main) -and ($status.drive_copy.head -eq $main)
    $status.last_result = $(if ($allCurrent) { 'all five copies at ' + $main.Substring(0,7) } else { 'checked' })
  }
} catch {
  $status.last_result = 'error: ' + $_.Exception.Message
  Write-Log ('Error: ' + $_.Exception.Message)
} finally {
  $status.messages = @($messages)
  $json = $status | ConvertTo-Json -Depth 5
  Set-Content -LiteralPath (Join-Path $StateDir 'status.json') -Value $json -Encoding UTF8
  # Write the Drive copy of the status only when something changed, or once an hour.
  try {
    if ($cfg.statusDir) {
      New-Item -ItemType Directory -Path $cfg.statusDir -Force | Out-Null
      $drivePath = Join-Path $cfg.statusDir 'status.json'
      $old = if (Test-Path -LiteralPath $drivePath) { Get-Content -LiteralPath $drivePath -Raw | ConvertFrom-Json } else { $null }
      $changed = (-not $old) -or $messages.Count -gt 0 -or $old.last_result -ne $status.last_result -or $old.github_main -ne $status.github_main -or
        ((Get-Date) - [DateTime]$old.checked_at).TotalMinutes -ge 60
      if ($changed) { Set-Content -LiteralPath $drivePath -Value $json -Encoding UTF8 }
    }
  } catch { }
  $mutex.ReleaseMutex()
}
if ($CheckOnly) { $json }
