# One-time setup of the M3 website sync on the office PC.
#
# Run in PowerShell (no admin needed):
#   $env:M3_SYNC_REF='<commit>'; irm https://raw.githubusercontent.com/xuwenwu/m3website/<commit>/tools/office-sync/install.ps1 | iex
#
# What it does:
#   - copies m3-site-sync.ps1 to %LOCALAPPDATA%\M3SiteSync
#   - picks the upload method: the SSH key already on this PC if the server accepts it,
#     otherwise asks once for a cPanel API token and stores it with Windows DPAPI
#     (only this Windows account on this PC can read it; it never leaves the PC)
#   - schedules "M3 website sync" every 10 minutes and at sign-in
#   - runs a read-only check and shows where the five copies stand

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ref = if ($env:M3_SYNC_REF) { $env:M3_SYNC_REF } else { 'main' }
$repo = 'xuwenwu/m3website'
$stateDir = Join-Path $env:LOCALAPPDATA 'M3SiteSync'
New-Item -ItemType Directory -Path $stateDir -Force | Out-Null

function Say([string]$text, [string]$color = 'Gray') { Write-Host $text -ForegroundColor $color }

Say "M3 website sync setup (source $($ref.Substring(0, [Math]::Min(7, $ref.Length))))" 'Cyan'

# 1. Tools this PC needs.
foreach ($tool in @('git', 'curl.exe')) {
  if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "$tool was not found on this PC." }
}

# 2. The sync script, from the same commit as this installer.
$syncUrl = "https://raw.githubusercontent.com/$repo/$ref/tools/office-sync/m3-site-sync.ps1"
$syncPath = Join-Path $stateDir 'm3-site-sync.ps1'
Invoke-WebRequest -Uri $syncUrl -OutFile $syncPath -UseBasicParsing
Say "Installed $syncPath"

# 3. Folders of the five-copy setup.
$cfg = [ordered]@{
  staging    = 'D:\GoogleDrive\CodexProjects\group-website\new-site-staging'
  driveCopy  = 'X:\My Drive\CodexProjects\group-website'
  drafts     = 'D:\GoogleDrive\CodexProjects\group-website\drafts'
  statusDir  = 'X:\My Drive\CodexProjects\group-website-sync'
  mode       = ''
  sshKey     = Join-Path $HOME '.ssh\m3website_cpanel_ed25519'
  sshUser    = 'mmm'
  sshHost    = ''
  cpanelHost = ''
  cpanelUser = 'mmm'
}
foreach ($k in @('staging', 'driveCopy', 'drafts')) {
  if (Test-Path -LiteralPath $cfg[$k]) { Say "Found $($cfg[$k])" } else { Say "Not found (the sync will skip it): $($cfg[$k])" 'Yellow' }
}

$liveNew = (Invoke-WebRequest -Uri "https://mmm.sdsu.edu/new/site-release.json?setup=$([DateTime]::UtcNow.Ticks)" -UseBasicParsing).Content
if ($liveNew -is [byte[]]) { $liveNew = [Text.Encoding]::UTF8.GetString($liveNew) }
$liveNewSha = ($liveNew | ConvertFrom-Json).source_commit

# 4a. Upload method: the existing SSH key, if the server accepts it from here.
if (Test-Path -LiteralPath $cfg.sshKey) {
  foreach ($h in @('mmm.sdsu.edu', 'rohan.sdsu.edu')) {
    Say "Trying the SSH key with $h ..."
    $ErrorActionPreference = 'Continue'
    $out = & ssh -i $cfg.sshKey -o BatchMode=yes -o ConnectTimeout=12 -o StrictHostKeyChecking=accept-new "mmm@$h" `
      'command -v unzip >/dev/null && cat /home/mmm/public_html/new/site-release.json' 2>$null
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $remoteSha = $null
    if ($code -eq 0 -and $out) { try { $remoteSha = (($out -join "`n") | ConvertFrom-Json).source_commit } catch { } }
    if ($remoteSha -and $remoteSha -eq $liveNewSha) {
      $cfg.mode = 'ssh'; $cfg.sshHost = $h
      Say "SSH works with $h. No cPanel token is needed." 'Green'
      break
    }
  }
}

# 4b. Otherwise a cPanel API token, asked for once.
if (-not $cfg.mode) {
  Say ''
  Say 'The SSH key did not work from this PC, so the sync will use a cPanel API token.' 'Yellow'
  Say 'Create one in cPanel: Security > Manage API Tokens > Create (name it m3-sync), then paste it here.'
  $secure = Read-Host 'cPanel API token (hidden)' -AsSecureString
  $tokenPath = Join-Path $stateDir 'cpanel-token.dat'
  $secure | ConvertFrom-SecureString | Set-Content -LiteralPath $tokenPath
  $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
  $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
  [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
  foreach ($h in @('rohan.sdsu.edu', 'mmm.sdsu.edu')) {
    try {
      $r = Invoke-RestMethod -Uri "https://${h}:2083/execute/Fileman/get_file_content?dir=%2Fhome%2Fmmm%2Fpublic_html%2Fnew&file=site-release.json" `
        -Headers @{ Authorization = "cpanel mmm:$plain" } -TimeoutSec 30
      if ($r.PSObject.Properties.Name -contains 'result') { $r = $r.result }
      if ($r.status -eq 1 -and ($r.data.content | ConvertFrom-Json).source_commit -eq $liveNewSha) {
        $cfg.mode = 'token'; $cfg.cpanelHost = $h
        Say "The token works with https://${h}:2083" 'Green'
        break
      }
    } catch { Say "  $h did not accept it: $($_.Exception.Message)" 'Yellow' }
  }
  $plain = $null
  if (-not $cfg.mode) {
    Remove-Item -LiteralPath $tokenPath -Force
    throw 'The token did not work. Check that it was copied in full and try again.'
  }
}

$cfg | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $stateDir 'config.json') -Encoding UTF8

# 5. Schedule it: every 10 minutes and at sign-in, with no window.
$psArgs = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$syncPath`""
if ([Environment]::OSVersion.Version.Build -ge 19041) {
  $action = New-ScheduledTaskAction -Execute 'conhost.exe' -Argument "--headless powershell.exe $psArgs"
} else {
  $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-WindowStyle Hidden $psArgs"
}
$every10 = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(2) -RepetitionInterval (New-TimeSpan -Minutes 10)
$atLogon = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
  -ExecutionTimeLimit (New-TimeSpan -Hours 2) -MultipleInstances IgnoreNew
$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
Register-ScheduledTask -TaskName 'M3 website sync' -Description 'Keeps the five copies of mmm.sdsu.edu in step. See tools/office-sync/README.md in xuwenwu/m3website.' `
  -Action $action -Trigger @($every10, $atLogon) -Settings $settings -Principal $principal -Force | Out-Null
Say 'Scheduled "M3 website sync": every 10 minutes and at sign-in.' 'Green'

# 6. Read-only check of the five copies.
Say ''
Say 'Current state (read-only check):' 'Cyan'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $syncPath -CheckOnly
Say ''
Say 'Done. You will not need to sign in or run anything for future website updates.' 'Green'
