#!/bin/sh
# R-003（error）：ADR 编号必须连续无断档，且每个 ADR 文件都登记在 docs/adr/INDEX.md
# 依据：rules/06 决策记录、夜间七查「编号断档」项（此前仅人工）
# 只认文件名 ^ADR-[0-9]{3}-；ADR-0010/ADR-1/ADR-.md/ADR-002.bak.md 一律跳过
# 用法：sh R-003-adr-numbering.sh [--dir <adr目录>] ｜ --self-test
# 以 dash 调用时切到 bash（10# 十进制与更严格的参数处理）
if [ -z "${BASH_VERSION:-}" ]; then
  if command -v bash >/dev/null 2>&1; then exec bash "$0" "$@"; fi
  echo "[R-003] 需要 bash 才能用 10# 解析编号（未找到 bash）"; exit 2
fi
set -u
DIR="docs/adr"

run() {
  d="$1"; hit=0; max=0; nums=""; found=0
  for f in "$d"/ADR-*.md; do
    [ -e "$f" ] || continue
    b=$(basename "$f")
    case "$b" in
      ADR-[0-9][0-9][0-9]-*) ;;
      *) continue ;;
    esac
    found=1
    digits=${b#ADR-}; digits=${digits%%-*}
    n=$((10#$digits))
    nums="$nums $n"
    [ "$n" -gt "$max" ] && max=$n
  done
  if [ "$found" -eq 0 ]; then echo "[R-003] 目录无合法 ADR 文件：$d"; return 2; fi
  i=1
  while [ "$i" -le "$max" ]; do
    case " $nums " in *" $i "*) ;; *) echo "[R-003] ADR 编号断档：缺 ADR-$(printf '%03d' "$i")"; hit=1 ;; esac
    i=$((i+1))
  done
  idx="$d/INDEX.md"
  if [ -f "$idx" ]; then
    for f in "$d"/ADR-*.md; do
      [ -e "$f" ] || continue
      b=$(basename "$f")
      case "$b" in ADR-[0-9][0-9][0-9]-*) ;; *) continue ;; esac
      grep -q "$b" "$idx" || { echo "[R-003] 未登记 INDEX：$b"; hit=1; }
    done
  else
    echo "[R-003] 缺 $idx"; hit=1
  fi
  return $hit
}

case "${1:-}" in
  --self-test)
    td=$(mktemp -d); trap 'rm -rf "$td" >/dev/null 2>&1 || true' EXIT; rc=0
    : > "$td/ADR-001-a.md"; : > "$td/ADR-003-c.md"
    : > "$td/ADR-0010-x.md"; : > "$td/ADR-001.md.bak"
    printf 'ADR-001-a.md\nADR-003-c.md\n' > "$td/INDEX.md"
    if run "$td" | grep -q '断档'; then echo "[R-003][反例] 正确报出断档（忽略 ADR-0010/ADR-001.md.bak）"; else echo "[R-003][反例] 未报出"; rc=1; fi
    : > "$td/ADR-002-b.md"; printf 'ADR-001-a.md\nADR-002-b.md\nADR-003-c.md\n' > "$td/INDEX.md"
    if out=$(run "$td" 2>&1); then
      if echo "$out" | grep -q '断档'; then echo "[R-003][正例] 出现假阳性"; rc=1; else echo "[R-003][正例] 通过"; fi
    else
      echo "[R-003][正例] 失败"; rc=1
    fi
    exit $rc ;;
  --dir) DIR="${2:-$DIR}" ;;
esac

run "$DIR"
