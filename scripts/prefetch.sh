#!/bin/sh
# prefetch.sh —— 每日只读预取（L1，ADR-042）
#
# 做唯一一件事：git fetch，让本地 origin/main 引用保持最新，并记一行日志。
# 不 pull、不 merge、不 reset、不碰工作区、不需要任何凭据（公开仓库 HTTPS）。
# 失败是安全的：最坏情况是引用没更新，仓库状态不受影响。
#
# 用法：
#   sh scripts/prefetch.sh              # 用脚本所在仓库
#   sh scripts/prefetch.sh /path/repo   # 指定仓库
#
# 退出码：0 成功；1 fetch 失败（供计划任务/ cron 显示"失败"，非阻断）

set -u

REPO="${1:-}"
if [ -z "$REPO" ]; then
  REPO=$(cd "$(dirname "$0")/.." && pwd) || exit 1
fi

cd "$REPO" 2>/dev/null || { echo "[PREFETCH] 仓库路径不可用：$REPO"; exit 1; }

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "[PREFETCH] 不是 git 仓库：$REPO"
  exit 1
fi

GIT_DIR=$(git rev-parse --git-dir)
LOG="$GIT_DIR/prefetch.log"
TS=$(date '+%Y-%m-%d %H:%M:%S')
HEAD_SHORT=$(git rev-parse --short HEAD 2>/dev/null || echo "unknown")

# 失败必须留证据：把 git 的 stderr 前两行写进日志（2026-12-08 教训，P-068）
# 日志一律 ASCII：UTF-8 中文在 Get-Content/GBK 终端里必然乱码，证据等于没有
# 网络抖动重试：最多 1 次（ADR-042 边界），不静默循环
# 路由降级：第一次裸直连；唯一那次重试若配了 trae.proxy 则改走代理（不写全局 http.proxy）
#   依据 2026-12-10 实测（E-020）：直连 rc=128/21s 超时；127.0.0.1:33210 rc=0 通；7890 报 Proxy CONNECT aborted
#   端口每机不同，故放本地配置：git config --local trae.proxy http://127.0.0.1:33210
PROXY=$(git config --get trae.proxy 2>/dev/null || true)

fetch_once() {
  # $1=代理地址（空则直连）；ERR 由调用方读取
  if [ -n "$1" ]; then
    ERR=$(git -c http.proxy="$1" fetch origin --quiet 2>&1)
  else
    ERR=$(git fetch origin --quiet 2>&1)
  fi
}

if ! fetch_once ""; then
  sleep 3
  route="direct"
  [ -n "$PROXY" ] && route="proxy"
  if ! fetch_once "$PROXY"; then
    ERR1=$(printf '%s' "$ERR" | head -2 | tr '\n' ' ')
    printf '%s FAIL HEAD=%s retry=1 route=%s err=%s\n' "$TS" "$HEAD_SHORT" "$route" "$ERR1" >> "$LOG"
    echo "[PREFETCH] fetch failed after 1 retry (route=$route): $ERR1"
    echo "[PREFETCH] log: $LOG"
    exit 1
  fi
  printf '%s RETRY-OK HEAD=%s route=%s (first attempt failed, second succeeded)\n' "$TS" "$HEAD_SHORT" "$route" >> "$LOG"
fi

COUNTS=$(git rev-list --left-right --count HEAD...origin/main 2>/dev/null) || COUNTS="? ?"
AHEAD=$(printf '%s' "$COUNTS" | awk '{print $1}')
BEHIND=$(printf '%s' "$COUNTS" | awk '{print $2}')
REMOTE_SHORT=$(git rev-parse --short origin/main 2>/dev/null || echo "unknown")

printf '%s OK HEAD=%s ahead=%s behind=%s origin/main=%s\n' \
  "$TS" "$HEAD_SHORT" "$AHEAD" "$BEHIND" "$REMOTE_SHORT" >> "$LOG"

echo "[PREFETCH] HEAD=$HEAD_SHORT ahead=$AHEAD behind=$BEHIND origin/main=$REMOTE_SHORT"
echo "[PREFETCH] 日志：$LOG"
exit 0
