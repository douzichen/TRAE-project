#!/bin/sh
# R-001（warn）：HEAD 提交当天必须有 METRICS 入账行（P-050 机械抓手）
# 用法：sh R-001-metrics-ledger.sh [--file <METRICS.md>] ｜ --self-test
set -u
FILE="docs/METRICS.md"

check() {
  f="$1"; head_date="$2"
  [ -f "$f" ] || { echo "[R-001] 文件不存在：$f"; return 1; }
  last=$(grep -E '^\| *20[0-9]{2}-[0-9]{2}-[0-9]{2}' "$f" | tail -1 | sed -E 's/^\| *([0-9-]{10}).*/\1/')
  if [ -z "$last" ]; then echo "[R-001] $f 无入账行"; return 1; fi
  if [ "$last" \< "$head_date" ]; then
    echo "[R-001] $f: 最新入账 $last 落后 HEAD 日期 $head_date（补跑 metrics_collect.sh --flush）"
    return 1
  fi
  return 0
}

case "${1:-}" in
  --self-test)
    td=$(mktemp -d); trap 'rm -rf "$td" >/dev/null 2>&1 || true' EXIT; rc=0
    printf '| 日期 | 变更摘要 | 门禁 | 指标 |\n| --- | --- | --- | --- |\n| 2026-12-01 | x | 11 | - |\n' > "$td/ok.md"
    check "$td/ok.md" 2026-12-01 >/dev/null && echo "[R-001][正例] 通过" || { echo "[R-001][正例] 失败"; rc=1; }
    if check "$td/ok.md" 2026-12-02 >/dev/null; then echo "[R-001][反例] 未报错（应为报错）"; rc=1; else echo "[R-001][反例] 正确报错"; fi
    exit $rc ;;
  --file) FILE="${2:-$FILE}" ;;
esac

HEAD_DATE=$(TZ=Asia/Shanghai git log -1 --date=format-local:%Y-%m-%d --format=%ad 2>/dev/null || TZ=Asia/Shanghai date +%Y-%m-%d)
check "$FILE" "$HEAD_DATE"
