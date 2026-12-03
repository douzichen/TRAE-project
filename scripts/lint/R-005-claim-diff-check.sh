#!/bin/sh
# R-005（warn）：提交信息数字声称对账——HEAD 提交信息中的 NNN/NNN 样式声称，
# 必须见于 HEAD 树内容（git grep）或该提交补丁（git show）至少一处；任一未见即报
# "[R-005] 声称无实证：<声称>"。窄口径宁漏报不误报：只查 HEAD 一笔，不做全历史。
# 边界：声称两侧不得被 [0-9/-] 夹住——优先带环视的 PCRE（grep -oP，
# (?<![0-9/-])[0-9]{2,}/[0-9]{2,}(?![0-9/-])）；探测 grep -P 不可用时降级
# grep -oE '(^|[^0-9/-])[0-9]{2,}/[0-9]{2,}($|[^0-9/-])'，降级口径会把前后各一个
# 边界字符带进匹配串，须按字节剥掉（剥到首个/末个数字为止，见 claims_of）。
# 12-02/12-03、P-060/P-061、ADR-038/039、archive/2025/12/ 均不算声称。
# 旧值放行：消息含修正类关键词（改为|修正为|纠正为|更正为|调整为|改成|→）时，
# 首个该类关键词之前的声称视为旧值放行；之后出现的声称照查。
# 不进 pre-commit（提交时 message 尚未定型），由主会话决定挂 pre-push。
# 用法：sh R-005-claim-diff-check.sh ｜ --self-test
set -u
SELF=$(cd "$(dirname "$0")" && pwd)/$(basename "$0")

case "${1:-}" in
--self-test)
  base=$(mktemp -d) || exit 2; rc=0
  trap 'rm -rf "$base" >/dev/null 2>&1 || true' EXIT
  init(){ n=$1; mkdir -p "$base/$n/docs"; git -C "$base/$n" init -q; git -C "$base/$n" config user.email t@t; git -C "$base/$n" config user.name t; }
  com(){ n=$1; msg=$2; f=$3; c=$4; if [ -n "$f" ]; then printf '%s\n' "$c" > "$base/$n/docs/$f"; fi; git -C "$base/$n" add -A >/dev/null 2>&1; git -C "$base/$n" commit -q --allow-empty --allow-empty-message -m "$msg" >/dev/null 2>&1; }
  ck(){ n=$1; want=$2; shift 2; out=$(cd "$base/$n" && sh "$SELF" 2>&1); g=$?; ok=1
    [ "$g" -eq "$want" ] || ok=0
    for x in "$@"; do case "$x" in
      '!'*) printf '%s' "$out" | grep -q -- "${x#!}" && ok=0 ;;
      *) printf '%s' "$out" | grep -q -- "$x" || ok=0 ;; esac; done
    if [ "$ok" -eq 1 ]; then echo "[R-005][$n] 通过"; else echo "[R-005][$n] 失败（退出 $g，期望 $want）"; printf '%s\n' "$out"; rc=1; fi }
  # 1 HEAD 消息含 151/160 且树内文件确有 → 过
  init 树内实证; com 树内实证 "docs: 完成对账 151/160" a.md "本次覆盖 151/160"; ck 树内实证 0
  # 2 消息含 999/999 树内无 → 报出
  init 无实证; com 无实证 "docs: 声称 999/999" a.md "只有 151/160"; ck 无实证 1 '声称无实证：999/999'
  # 3 消息无任何 NNN/NNN → 过
  init 无声称; com 无声称 "docs: 仅改文字表述" a.md "纯文字无数字声称"; ck 无声称 0
  # 4 消息含 999/999 但该提交 diff 新增了含 999/999 的行 → 过
  init 补丁新增; com 补丁新增 "docs: 本笔新增 999/999" a.md "补丁里就有 999/999"; ck 补丁新增 0
  # 5 两个声称一真一假 → 报出且指认假的那个
  init 一真一假; com 一真一假 "docs: 151/160 达成，另称 777/777" a.md "实证 151/160"; ck 一真一假 1 '声称无实证：777/777' '!'无实证：151/160
  # 6 空提交信息 → 过
  init 空消息; com 空消息 "" a.md "任意内容"; ck 空消息 0
  # 7 树内已无、但 HEAD 补丁含该串（本笔删改留下 - 行）→ 过（宁漏报）
  init 补丁残留; com 补丁残留 "初版 999/999" a.md "999/999"; com 补丁残留 "改口径 999/999" a.md "888/888"; ck 补丁残留 0
  # 8 旧值放行：首个修正类关键词（修正为）之前的声称视为旧值，不报；之后声称照查
  init 旧值放行; com 旧值放行 "docs: 把 149/160 修正为 151/160" a.md "最终口径 151/160"; ck 旧值放行 0 '!'声称无实证
  # 9 无修正类关键词：999/999 照报，151/160（树内有实证）不报
  init 无关键词照报; com 无关键词照报 "docs: 999/999 未达成，最终 151/160" a.md "只有 151/160"; ck 无关键词照报 1 '声称无实证：999/999' '!'声称无实证：151/160
  # 10 边界生效：archive/2025/12/ 不被当数字声称
  init 路径不算声称; com 路径不算声称 "docs: archive/2025/12/ 归档目录" a.md "纯路径无声称"; ck 路径不算声称 0 '!'声称无实证
  [ "$rc" -eq 0 ] && echo "[R-005] 10 用例全部通过"
  exit $rc ;;
esac

cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" || exit 2
git rev-parse --verify -q HEAD >/dev/null 2>&1 || { echo "[R-005] 无 HEAD（空仓库），跳过"; exit 0; }
# 边界判据：先探测 grep -P（PCRE 环视）可用性，不可用降级 grep -oE 并剥离边界字符
if printf '1/12\n' | grep -oP '\d' >/dev/null 2>&1; then GREP_MODE=pcre; else GREP_MODE=ere; fi
claims_of() {
  if [ "$GREP_MODE" = pcre ]; then
    printf '%s\n' "$1" | grep -oP '(?<![0-9/-])[0-9]{2,}/[0-9]{2,}(?![0-9/-])' 2>/dev/null
  else
    # 降级口径：ERE 无环视，借边界字符包裹匹配，再按字节剥掉前后各一个边界字符
    # （剥到首个/末个数字为止；边界字符不含数字，故不会伤及声称本身）
    printf '%s\n' "$1" | grep -oE '(^|[^0-9/-])[0-9]{2,}/[0-9]{2,}($|[^0-9/-])' 2>/dev/null \
      | sed -E 's/^[^0-9]+//; s/[^0-9]+$//'
  fi
}
msg=$(git log -1 --format=%B HEAD 2>/dev/null || :)
# 旧值放行：按首个修正类关键词把消息切成两段，之前段=旧值、之后段=新声称
KWRE='改为|修正为|纠正为|更正为|调整为|改成|→'
old_part=$(printf '%s\n' "$msg" | awk -v kw="$KWRE" '{s=s $0 "\n"} END{if(match(s,kw))print substr(s,1,RSTART-1)}')
after_part=$(printf '%s\n' "$msg" | awk -v kw="$KWRE" '{s=s $0 "\n"} END{if(match(s,kw))print substr(s,RSTART)}')
claims=$(claims_of "$msg" | awk '!s[$0]++')
[ -n "$claims" ] || exit 0
claims_after=$(claims_of "$after_part" | awk '!s[$0]++')
claims_old=$(claims_of "$old_part" | awk '!s[$0]++')
hit=0
for c in $claims; do
  if printf '%s\n' "$claims_after" | grep -Fxq -- "$c"; then :  # 关键词之后出现→照查
  elif printf '%s\n' "$claims_old" | grep -Fxq -- "$c"; then continue  # 仅关键词之前→旧值放行
  fi
  if git grep -h -F "$c" HEAD -- >/dev/null 2>&1; then continue; fi
  # 只看补丁内容：--format= 去掉消息头，否则消息里自证永远命中
  if git show --format= HEAD 2>/dev/null | grep -qF -- "$c"; then continue; fi
  echo "[R-005] 声称无实证：$c"
  hit=1
done
[ "$hit" -eq 1 ] && exit 1
exit 0
