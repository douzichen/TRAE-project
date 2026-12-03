#!/bin/sh
# R-001（warn）：逐提交覆盖——窗口 = max(最近 30 天, METRICS 首次入库日) 内的提交
# （--no-merges 跳过 merge；跳过 chore(metrics) 主题），日期统一取 committer date
# （%cd，--date=format-local，TZ=Asia/Shanghai），与窗口判定/匹配键同源，消除
# amend/rebase 的 author/committer 错位；账本首次入库前的历史提交无从回填，不追溯。
# 每笔须在 METRICS 里有一行行首日期（|YYYY-MM-DD|）等于该提交日期的入账行；
# 缺则逐笔报 "[R-001] 缺入账行：<sha7> <主题>"（P-050 机械抓手）
# 用法：sh R-001-metrics-ledger.sh [--file <METRICS.md>] ｜ --self-test
set -u
FILE="docs/METRICS.md"
SELF=$(cd "$(dirname "$0")" && pwd)/$(basename "$0")

check() {
  f="$1"
  [ -f "$f" ] || { echo "[R-001] 文件不存在：$f"; return 1; }
  # 窗口下界 = max(30 天前, 本文件首次入库日)，两者统一取 committer date（%cd）同源；
  # 窗口内提交不用 --since（git log 会沿旧日期父提交剪枝，可能漏窗口内提交），
  # 改为完整 log 后按 %cd 自行比较（ISO 日期字符串比较）。
  d30=$(TZ=Asia/Shanghai date -d '30 days ago' +%Y-%m-%d 2>/dev/null) || d30=""
  [ -n "$d30" ] || d30="1970-01-01"
  first=$(TZ=Asia/Shanghai git log --diff-filter=A --format=%cd --date=format-local:'%Y-%m-%d' -- "$f" 2>/dev/null | head -n 1)
  lower=$(awk -v a="$d30" -v b="$first" 'BEGIN{print (b!="" && b>a) ? b : a}')
  log=$(export TZ=Asia/Shanghai; git log --no-merges --format='%H|%cd|%s' --date=format-local:'%Y-%m-%d' 2>/dev/null || true)
  [ -n "$log" ] || return 0
  log=$(printf '%s\n' "$log" | awk -v lower="$lower" -F'|' 'NF>=2 && $2!="" && $2>=lower')
  [ -n "$log" ] || return 0
  hit=0
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    sha=${line%%|*}; rest=${line#*|}
    d=${rest%%|*}; subj=${rest#*|}
    case "$subj" in 'chore(metrics)'*) continue ;; esac
    if ! grep -qE "^\|[[:space:]]*${d}[[:space:]]*(\||\$)" "$f"; then
      echo "[R-001] 缺入账行：$(printf '%.7s' "$sha") $subj"
      hit=1
    fi
  done <<EOF_M
$log
EOF_M
  [ "$hit" -eq 1 ] && return 1
  return 0
}

case "${1:-}" in
  --self-test)
    base=$(mktemp -d) || exit 2; rc=0
    trap 'rm -rf "$base" >/dev/null 2>&1 || true' EXIT
    TZ=Asia/Shanghai; export TZ
    d0=$(date +%Y-%m-%d)
    d1=$(date -d '1 day ago' +%Y-%m-%d)
    d5=$(date -d '5 days ago' +%Y-%m-%d)
    d40=$(date -d '40 days ago' +%Y-%m-%d)
    init(){ n=$1; mkdir -p "$base/$n/docs"; git -C "$base/$n" init -q; git -C "$base/$n" config user.email t@t; git -C "$base/$n" config user.name t; }
    row(){ printf '| %s | %s | 11 | - |\n' "$2" "$3" > "$base/$1/docs/METRICS.md"; }
    rownone(){ : > "$base/$1/docs/METRICS.md"; }
    com(){ n=$1; msg=$2; dt=$3; git -C "$base/$n" add -A >/dev/null 2>&1; GIT_AUTHOR_DATE="${dt}T12:00:00+08:00" GIT_COMMITTER_DATE="${dt}T12:00:00+08:00" git -C "$base/$n" commit -q --allow-empty -m "$msg" >/dev/null 2>&1; }
    ck(){ n=$1; want=$2; shift 2; out=$(cd "$base/$n" && sh "$SELF" 2>&1); g=$?; ok=1
      [ "$g" -eq "$want" ] || ok=0
      for x in "$@"; do case "$x" in
        '!'*) printf '%s' "$out" | grep -q -- "${x#!}" && ok=0 ;;
        *) printf '%s' "$out" | grep -q -- "$x" || ok=0 ;; esac; done
      if [ "$ok" -eq 1 ]; then echo "[R-001][$n] 通过"; else echo "[R-001][$n] 失败（退出 $g，期望 $want）"; printf '%s\n' "$out"; rc=1; fi }
    # 1 有行→通过
    init 有行; row 有行 "$d0" "提交日当行"; com 有行 "fix: 有行覆盖" "$d0"; ck 有行 0
    # 2 缺行→报出（窗口内他日行不顶替）
    init 缺行; row 缺行 "$d40" "旧日期行"; com 缺行 "fix: 缺入账行用例" "$d0"; ck 缺行 1 '缺入账行' '缺入账行用例'
    # 3 chore(metrics) 缺行→不报
    init chore豁免; row chore豁免 "$d1" "非本日行"; com chore豁免 "chore(metrics): 入账（flush 实际回显为准）" "$d0"; ck chore豁免 0 '!'缺入账行
    # 4 日期错位→报出（行日期≠提交日期）
    init 日期错位; row 日期错位 "$d0" "今天的行"; com 日期错位 "fix: 昨天的提交" "$d1"; ck 日期错位 1 '缺入账行' '昨天的提交'
    # 5 窗口外旧提交缺行→不报
    init 窗口外; rownone 窗口外; com 窗口外 "docs: 四十天前的旧提交" "$d40"; ck 窗口外 0 '!'缺入账行
    # 6 同日多笔提交一行覆盖→通过（按日期匹配不按 sha）
    init 同日多笔; row 同日多笔 "$d0" "当日一行"; com 同日多笔 "docs: 甲" "$d0"; com 同日多笔 "docs: 乙" "$d0"; ck 同日多笔 0 '!'缺入账行
    # 7 METRICS 为空文件→报出
    init 空文件; rownone 空文件; com 空文件 "fix: 空账本" "$d0"; ck 空文件 1 '缺入账行'
    # 8 同窗混批：只报未覆盖那笔
    init 混批; row 混批 "$d1" "昨日行"; com 混批 "fix: 已覆盖" "$d1"; com 混批 "fix: 未覆盖" "$d0"; ck 混批 1 '未覆盖' '!已覆盖'
    # 9 merge 提交不被报（--no-merges；merge 提交日期无入账行也不报）
    init 合并豁免; row 合并豁免 "$d0" "当日行"; com 合并豁免 "docs: 主干提交" "$d0"
    br=$(git -C "$base/合并豁免" symbolic-ref --short HEAD)
    git -C "$base/合并豁免" checkout -qb side
    com 合并豁免 "docs: 分支提交" "$d0"
    git -C "$base/合并豁免" checkout -q "$br"
    GIT_AUTHOR_DATE="${d1}T12:00:00+08:00" GIT_COMMITTER_DATE="${d1}T12:00:00+08:00" git -C "$base/合并豁免" merge -q --no-ff -m "docs: merge 提交（无独立入账行）" side >/dev/null 2>&1
    ck 合并豁免 0 '!'缺入账行
    # 10 author 旧 committer 新：匹配键取 committer date，不误报（账本无 d40 行，用 author date 必报）
    init 错位豁免; row 错位豁免 "$d0" "今天的行"; git -C "$base/错位豁免" add -A >/dev/null 2>&1
    GIT_AUTHOR_DATE="${d40}T12:00:00+08:00" GIT_COMMITTER_DATE="${d0}T12:00:00+08:00" git -C "$base/错位豁免" commit -q --allow-empty -m "fix: author 旧 committer 新" >/dev/null 2>&1
    ck 错位豁免 0 '!'缺入账行
    # 11 窗口下界 = max(30 天前, METRICS 首次入库日)：首入库日（今天）晚于 30 天前，入库前提交不追溯
    init 窗口下界; com 窗口下界 "fix: 入库前的提交" "$d5"
    row 窗口下界 "$d0" "入库日行"; com 窗口下界 "docs: METRICS 首次入库" "$d0"
    ck 窗口下界 0 '!'缺入账行 '!'入库前的提交
    [ "$rc" -eq 0 ] && echo "[R-001] 11 用例全部通过"
    exit $rc ;;
  --file) FILE="${2:-$FILE}" ;;
esac

cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" || exit 2
check "$FILE"
