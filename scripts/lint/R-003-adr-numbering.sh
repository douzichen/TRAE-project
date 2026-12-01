#!/bin/sh
# R-003（error）：ADR 编号必须连续无断档，且每个 ADR 文件都登记在 docs/adr/INDEX.md
# 依据：rules/06 决策记录、夜间七查「编号断档」项（此前仅人工）
# 用法：sh R-003-adr-numbering.sh [--dir <adr目录>] ｜ --self-test
set -u
DIR="docs/adr"

run() {
  d="$1"; hit=0; max=0; nums=""
  for f in "$d"/ADR-*.md; do
    [ -e "$f" ] || { echo "[R-003] 目录无 ADR 文件：$d"; return 2; }
    n=$(basename "$f" | sed -E 's/^ADR-0*([0-9]+).*/\1/')
    nums="$nums $n"
    [ "$n" -gt "$max" ] && max=$n
  done
  i=1
  while [ "$i" -le "$max" ]; do
    case " $nums " in *" $i "*) ;; *) echo "[R-003] ADR 编号断档：缺 ADR-$(printf '%03d' "$i")"; hit=1 ;; esac
    i=$((i+1))
  done
  idx="$d/INDEX.md"
  if [ -f "$idx" ]; then
    for f in "$d"/ADR-*.md; do
      b=$(basename "$f")
      grep -q "$b" "$idx" || { echo "[R-003] 未登记 INDEX：$b"; hit=1; }
    done
  else
    echo "[R-003] 缺 $idx"; hit=1
  fi
  return $hit
}

case "${1:-}" in
  --self-test)
    td=$(mktemp -d); trap 'rm -rf "$td"' EXIT; rc=0
    : > "$td/ADR-001-a.md"; : > "$td/ADR-003-c.md"
    printf 'ADR-001-a.md\nADR-003-c.md\n' > "$td/INDEX.md"
    if run "$td" | grep -q '断档'; then echo "[R-003][反例] 正确报出断档"; else echo "[R-003][反例] 未报出"; rc=1; fi
    : > "$td/ADR-002-b.md"; printf 'ADR-001-a.md\nADR-002-b.md\nADR-003-c.md\n' > "$td/INDEX.md"
    if run "$td" >/dev/null; then echo "[R-003][正例] 通过"; else echo "[R-003][正例] 失败"; rc=1; fi
    exit $rc ;;
  --dir) DIR="${2:-$DIR}" ;;
esac

run "$DIR"
