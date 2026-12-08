# setup_prefetch_task.ps1 —— 一键注册每日只读预取（Windows）
#
# 用法（仓库根，管理员 PowerShell）：
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\setup_prefetch_task.ps1
#   可选：-Repo D:\TRAE-project  -At 01:00  -TaskName TRAE-prefetch
#
# 做四件事：定位 sh.exe → 生成包装脚本 → 注册计划任务 → 试跑并验证日志出现 OK
# 判据只看日志：末行含 OK 才算成功；任务"创建成功"不算。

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

# 1) 定位仓库
if (-not $Repo) { $Repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path }
if (-not (Test-Path (Join-Path $Repo 'scripts\prefetch.sh'))) {
  Fail "仓库内无 scripts\prefetch.sh：$Repo —— 先 git pull --ff-only 到最新版"
}
Write-Host "[SETUP] repo = $Repo"

# 2) 定位 sh.exe（先跟随 git 安装位置，再试常见路径）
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
if (-not $sh) { Fail "找不到 sh.exe，候选路径均不存在；请手动指定后重试" }
Write-Host "[SETUP] sh   = $sh"

# 3) 生成包装脚本（不含内嵌引号，避免 schtasks 传参变形）
$dir = 'C:\trae-archive'
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
$wrapper = Join-Path $dir 'prefetch-task.ps1'
$lines = @(
  "Set-Location '$Repo'",
  "& '$sh' 'scripts\prefetch.sh'"
)
Set-Content -Path $wrapper -Value $lines -Encoding UTF8
Write-Host "[SETUP] wrapper = $wrapper"

# 4) 注册计划任务（路径无空格，故 /TR 内不需再套引号）
$tr = "powershell -NoProfile -ExecutionPolicy Bypass -File $wrapper"
& schtasks /Create /TN $TaskName /SC DAILY /ST $At /F /TR $tr | Out-Null
if ($LASTEXITCODE -ne 0) { Fail "schtasks 创建失败（退出码 $LASTEXITCODE）；请用管理员身份运行" }
Write-Host "[SETUP] task = $TaskName @ $At 已注册"

# 5) 试跑
& schtasks /Run /TN $TaskName | Out-Null
Start-Sleep -Seconds 8

# 6) 验证：只看日志产物
$log = Join-Path $Repo '.git\prefetch.log'
if (-not (Test-Path $log)) {
  Fail "日志未生成（$log）：任务可能未真正执行到脚本；检查任务'上次结果'与 sh.exe 路径"
}
$tail = Get-Content -Path $log -Tail 1
Write-Host "[SETUP] log  = $tail"
if ($tail -match '\bOK\b') {
  Write-Host "[SETUP] PASS：预取链路可用，每日 $At 自动执行" -ForegroundColor Green
  exit 0
}
Fail "日志末行不是 OK（见上）；若含 err= 按提示处理，常见为网络不可达或 Proxy CONNECT aborted"
