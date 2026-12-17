# Office PC sync

Publishes mmm.sdsu.edu and keeps all five copies of the site identical, with no
cPanel sign-in and no manual commands.

## How an update flows

1. Edit on a branch, build, and send Wenwu the preview screenshots.
2. After he approves, push to `main`. A push to `main` goes live, so push only
   approved work. Put `[preview-only]` in the commit message to publish /new only.
3. GitHub Actions (`.github/workflows/site-release.yml`) builds both versions,
   compares every file with the live site, and publishes the files that differ,
   plus `manifest.json`, as assets of the `site-build` release.
4. Within 2 minutes of the build, the office PC (`M3 website sync` in Task Scheduler) does this:
   - updates the D: working copy (`git pull --ff-only`, skipped when it has
     uncommitted edits)
   - updates the Google Drive copy (any uncommitted edits are saved to `drafts\`
     first, then it resets to `origin/main`)
   - backs up the live versions of the files it will replace, into
     `D:\GoogleDrive\CodexProjects\group-website\drafts\deploys\<time>-<commit>\`
   - uploads and extracts the /new zip, and checks every file against the manifest
     (by hash, or by size for videos)
   - does the same for the main site, but only after /new checks out
5. The PC writes `X:\My Drive\CodexProjects\group-website-sync\status.json`, which
   Claude reads through Google Drive. About 5 minutes after the push, `last_result` should read
   `all five copies at <commit>`. The full log is
   `%LOCALAPPDATA%\M3SiteSync\sync.log` on the PC.

GitHub runners cannot reach SDSU hosting (SSH timed out from GitHub on 2026-11-29),
so the upload runs from the office PC on campus.

## Credentials

The sync uses the SSH key that is already on the PC
(`%USERPROFILE%\.ssh\m3website_cpanel_ed25519`) when the server accepts it.
Otherwise it uses a cPanel API token (cPanel > Security > Manage API Tokens). The
token is stored with Windows DPAPI in `%LOCALAPPDATA%\M3SiteSync\cpanel-token.dat`.
Only Wenwu's Windows account on this PC can read it. It is never in this repository,
in Google Drive, or in Claude's notes. To revoke it, delete the token in cPanel.

## Install, check, remove

Install, or reinstall after the scripts change (run in PowerShell, no admin needed):

```powershell
$env:M3_SYNC_REF='<commit>'; irm https://raw.githubusercontent.com/xuwenwu/m3website/<commit>/tools/office-sync/install.ps1 | iex
```

Read-only check: `powershell -File "$env:LOCALAPPDATA\M3SiteSync\m3-site-sync.ps1" -CheckOnly`

Run now: `Start-ScheduledTask -TaskName 'M3 website sync'`

Remove: `Unregister-ScheduledTask -TaskName 'M3 website sync' -Confirm:$false`, then
delete `%LOCALAPPDATA%\M3SiteSync`.

## Limits

- The office PC has to be on and signed in. Updates wait until it is.
- Files removed from the site are not deleted from the server, the same as the
  earlier zip uploads.
- `.php`, `.htaccess` and `README.md` files are not served as they are, so they are
  uploaded when they change in Git and are not checked over HTTPS.

## Change how often it checks

Since 2026-12-17 it checks every 2 minutes. To change that on the PC without reinstalling:

```powershell
Set-ScheduledTask -TaskName 'M3 website sync' -Trigger (New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 2)),(New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME")
```

Runs never overlap: the script holds a named mutex, and the task is set to
`MultipleInstances IgnoreNew`.
