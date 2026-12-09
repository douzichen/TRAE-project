# setup_prefetch_task.ps1 -- one-shot daily read-only prefetch registration (Windows)
#
# Usage (repo root, elevated PowerShell):
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\setup_prefetch_task.ps1
#   optional: -Repo D:\TRAE-project  -At 01:00  -TaskName TRAE-prefetch
#
# Does four things: locate sh.exe -> write wrapper -> register task -> run once and check log.
# Verdict is the log only: last line must contain OK. "task created" does not count.
#
# NOTE: all messages are ASCII on purpose. Windows PowerShell 5.1 decodes BOM-less files as
# ANSI/GBK, so non-ASCII text here turns into mojibake and breaks parsing (P-074).

param(
  [string]$Repo = '',
  [string]$TaskName = 'TRAE-prefetch',
  [string]$At = '01:00'
)

$ErrorActionPreference = 'Stop'

function Fail($msg) {
  Write-Host "[SETUP] FAIL: $msg" -ForegroundColor Red
  exit 1
}

# 1) locate repo
if (-not $Repo) { $Repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path }
if (-not (Test-Path (Join-Path $Repo 'scripts\prefetch.sh'))) {
  Fail "scripts\prefetch.sh not found in $Repo -- run git pull --ff-only first"
}
Write-Host "[SETUP] repo = $Repo"

# 2) locate sh.exe (follow git install location first, then common paths)
$cands = @()
$gitCmd = Get-Command git.exe -ErrorAction SilentlyContinue
if ($gitCmd) {
  $gitRoot = Split-Path (Split-Path $gitCmd.Source -Parent) -Parent
  $cands += (Join-Path $gitRoot 'bin\sh.exe')
  $cands += (Join-Path $gitRoot 'usr\bin\sh.exe')
}
$cands += 'C:\Program Files\Git\bin\sh.exe'
$cands += 'C:\Program Files (x86)\Git\bin\sh.exe'
$cands += 'E:\Git\bin\sh.exe'
$cands += 'D:\Git\bin\sh.exe'
$sh = $cands | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $sh) { Fail "sh.exe not found in any candidate path; specify it manually and retry" }
Write-Host "[SETUP] sh   = $sh"

# 3) write wrapper (no nested quotes, so schtasks arg passing cannot mangle it)
#    last line propagates prefetch.sh's exit code -- without it schtasks Last Result is always 0 (P-078)
$dir = 'C:\trae-archive'
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
$wrapper = Join-Path $dir 'prefetch-task.ps1'
$lines = @(
  "Set-Location '$Repo'",
  "& '$sh' 'scripts\prefetch.sh'",
  "exit `$LASTEXITCODE"
)
Set-Content -Path $wrapper -Value $lines -Encoding UTF8
Write-Host "[SETUP] wrapper = $wrapper"

# 4) register scheduled task (path has no spaces, so /TR needs no extra quoting)
$tr = "powershell -NoProfile -ExecutionPolicy Bypass -File $wrapper"
& schtasks /Create /TN $TaskName /SC DAILY /ST $At /F /TR $tr | Out-Null
if ($LASTEXITCODE -ne 0) { Fail "schtasks create failed (exit $LASTEXITCODE); run as administrator" }
Write-Host "[SETUP] task = $TaskName @ $At registered"

# 5) run once
& schtasks /Run /TN $TaskName | Out-Null
Start-Sleep -Seconds 8

# 6) verify: log artifact only
$log = Join-Path $Repo '.git\prefetch.log'
if (-not (Test-Path $log)) {
  Fail "log not created ($log): task did not reach the script; check LastTaskResult and sh.exe path"
}
$tail = Get-Content -Path $log -Tail 1
Write-Host "[SETUP] log  = $tail"
if ($tail -match '\bOK\b') {
  Write-Host "[SETUP] PASS: prefetch chain works, runs daily at $At" -ForegroundColor Green
  exit 0
}
Fail "last log line is not OK (see above); if it contains err=, treat per hint (network unreachable or Proxy CONNECT aborted)"
