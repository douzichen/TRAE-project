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
if ! ERR=$(git fetch origin --quiet 2>&1); then
  ERR1=$(printf '%s' "$ERR" | head -2 | tr '\n' ' ')
  printf '%s FAIL fetch 失败 HEAD=%s 原因=%s\n' "$TS" "$HEAD_SHORT" "$ERR1" >> "$LOG"
  echo "[PREFETCH] fetch 失败：$ERR1"
  echo "[PREFETCH] 已记日志：$LOG"
  exit 1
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
