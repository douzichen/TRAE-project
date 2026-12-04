#!/bin/sh
# R-004（首期 warn）：实验台账必填/预测不可改/改动必登记/进行中行须有测量前提
# （锚点判据按行来源分级：git diff HEAD 中 +|E- 开头的"本次新增"行，锚点须在"改前预测"列内；
#   HEAD 既有行，锚点含 基线|起点|跑：|复核人 任一、在整行任意列即放行——历史行不回溯改列）；
# 状态列 trim 含全角空格 U+3000；LINT_R004=off 整条解除（须登记 E 行）
# 依据：ADR-039、rules/09；P-052（先 git add）、P-053、P-058；用法：sh R-004-experiment-ledger.sh ｜ --self-test
set -u
DOC=docs/EXPERIMENTS.md
SELF=$(cd "$(dirname "$0")" && pwd)/$(basename "$0")
case "${1:-}" in
--self-test)
  base=$(mktemp -d) || exit 2; rc=0
  trap 'rm -rf "$base" >/dev/null 2>&1 || true' EXIT
  H='| 编号 | 根因假设 | 改动(file:line) | 指标+基线 | 指标类型 | 改前预测 | 实测 | 环境 | 状态 | 关联 |'
  H2='| 编号 | 负责人 | 改动(file:line) | 根因假设 | 指标类型 | 改前预测 | 指标+基线 | 实测 | 环境 | 状态 | 关联 |'
  S='| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |'
  S2='| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |'
  R1='| E-001 | h | scripts/a.sh | m / 0 | 计数 | p1（跑：主审） | | linux | 进行中 | ADR-039 |'
  R2='| E-001 | h | scripts/a.sh | m / 0 | 计数 | p2（基线 0） | | linux | 进行中 | ADR-039 |'
  R3='| E-001 | 张三 | scripts/a.sh | h | 计数 | p1（跑：主审） | m / 0 | | linux | 进行中 | ADR-039 |'
  R4='| E-001 | git diff \| wc -l ｜ f | scripts/a.sh | m / 0 | 计数 | p1（跑：主审） | | linux | 进行中 | ADR-039 |'
  R5='| E-001 | git diff | wc -l | scripts/a.sh | m / 0 | 计数 | p1（跑：主审） | | linux | 进行中 | ADR-039 |'
  RX='| E-001 | h | scripts/evil.sh 仅表述 | m / 0 | 计数 | p1 | 0 | linux | 已放弃 | ADR-039 |'
  mk(){ d=$base/$1; mkdir -p "$d/docs" "$d/scripts"; git -C "$d" init -q; git -C "$d" config user.email t@t; git -C "$d" config user.name t; shift; printf '%s\n' "$@" > "$d/docs/EXPERIMENTS.md"; git -C "$d" add docs/EXPERIMENTS.md; git -C "$d" commit -qm init; }
  ck(){ out=$(cd "$base/$1" && sh "$SELF" 2>&1); got=$?; if [ "$got" -eq "$2" ]; then echo "[R-004][$1] 通过"; else echo "[R-004][$1] 期望退出 $2 实际 $got"; printf '%s\n' "$out"; rc=1; fi; }
  stage(){ printf '# tail\n' >> "$base/$1/docs/EXPERIMENTS.md"; git -C "$base/$1" add docs/EXPERIMENTS.md; echo x > "$base/$1/scripts/$2"; git -C "$base/$1" add "scripts/$2"; }
  mk 正例 "$H" "$S" "$R1"; ck 正例 0
  mk 缺列 "$H" "$S" '| E-001 | h | scripts/a.sh | m / 0 | 计数 | p1 | | linux | 进行中 |'; ck 缺列 1
  mk 缺行 "$H" "$S" "$R1"; stage 缺行 zzz.sh; ck 缺行 1
  mk 改预测 "$H" "$S" "$R1"; printf '%s\n' "$H" "$S" "$R2" > "$base/改预测/docs/EXPERIMENTS.md"; git -C "$base/改预测" add docs/EXPERIMENTS.md; ck 改预测 1
  mk 断档 "$H" "$S" '| E-002 | h | scripts/a.sh | m / 0 | 计数 | p1（复核人：主审） | | linux | 进行中 | ADR-039 |'; ck 断档 1
  mk 列序 "$H2" "$S2" "$R3"; ck 列序 0
  mk 转义管道 "$H" "$S" "$R4"; ck 转义管道 0
  mk 未转义管道 "$H" "$S" "$R5"; ck 未转义管道 1
  ckg(){ n=$1; out=$(cd "$base/$n" && sh "$SELF" 2>&1); g=$?; shift; ok=1; for x in "$@"; do printf '%s' "$out" | grep -q "$x" || ok=0; done; if [ "$g" -eq 1 ] && [ "$ok" -eq 1 ]; then echo "[R-004][$n] 通过"; else echo "[R-004][$n] 失败（退出 $g）"; printf '%s\n' "$out"; rc=1; fi; }
  mk 豁免失效 "$H" "$S" "$RX"; stage 豁免失效 evil.sh; ckg 豁免失效 '未登记实验行'
  # E-009：只改工作区不 git add（作者先跑门禁后暂存的常见顺序），暂存版干净也须报
  mk 工作区逃逸 "$H" "$S" "$R1"; printf '%s\n' '| E-002 | h | scripts/a.sh | m / 0 | 计数 | p1（跑：主审） | | linux | 进行中 |' >> "$base/工作区逃逸/docs/EXPERIMENTS.md"; ckg 工作区逃逸 '工作区' '列数不足'
  mk 重复改第二行 "$H" "$S" "$R1" "$R1"; printf '%s\n' "$H" "$S" "$R1" "$R2" > "$base/重复改第二行/docs/EXPERIMENTS.md"; git -C "$base/重复改第二行" add docs/EXPERIMENTS.md
  ckg 重复改第二行 '编号重复' '改前预测被修改'
  # 测量前提判据（2026-12-03 新增）：进行中行的"改前预测"须含 基线|起点|跑：|复核人 任一锚点；已测/已放弃豁免
  mk 测量前提有 "$H" "$S" '| E-001 | h | scripts/a.sh | m / 0 | 计数 | 基线见 P-059，起点 2026-12-01 | | linux | 进行中 | ADR-039 |'; ck 测量前提有 0
  mk 已测缺锚 "$H" "$S" '| E-001 | h | scripts/a.sh | m / 0 | 计数 | p1 | m | linux | 已测 | ADR-039 |'; ck 已测缺锚 0
  mk 已放弃缺锚 "$H" "$S" '| E-001 | h | scripts/a.sh | m / 0 | 计数 | p1 | 0 | linux | 已放弃 | ADR-039 |'; ck 已放弃缺锚 0
  mk 缺测量前提 "$H" "$S" '| E-001 | h | scripts/a.sh | m / 0 | 计数 | p1 | | linux | 进行中 | ADR-039 |'; ckg 缺测量前提 '缺测量前提：E-001'
  mk 预测为空 "$H" "$S" '| E-001 | h | scripts/a.sh | m / 0 | 计数 | | | linux | 进行中 | ADR-039 |'; ckg 预测为空 '缺测量前提：E-001'
  # 锚点判据按行来源分级（2026-12-03 反方审查整改）：HEAD 既有行锚点在整行任意列即放行；
  # 本次新增行（git diff HEAD 中 +|E- 开头）锚点须在"改前预测"列内
  mk 既有行锚任意 "$H" "$S" '| E-001 | h | scripts/a.sh | m / 0 | 计数 | p1 | | linux（复核人：主审） | 进行中 | ADR-039 |'; ck 既有行锚任意 0
  mk 新增行锚环境列 "$H" "$S" "$R1"; printf '%s\n' "$H" "$S" '| E-001 | h | scripts/a.sh | m / 0 | 计数 | p2 | | linux（复核人：主审） | 进行中 | ADR-039 |' > "$base/新增行锚环境列/docs/EXPERIMENTS.md"; git -C "$base/新增行锚环境列" add docs/EXPERIMENTS.md; ckg 新增行锚环境列 '缺测量前提：E-001'
  # 状态列 trim 含全角空格 U+3000："进行中　"不再报状态非法
  mk 全角状态 "$H" "$S" '| E-001 | h | scripts/a.sh | m / 0 | 计数 | p1（跑：主审） | | linux | 进行中　 | ADR-039 |'; ck 全角状态 0 '!'状态非法
  [ "$rc" -eq 0 ] && echo "[R-004] 19 用例全部通过"
  exit $rc ;;
esac
if [ "${LINT_R004:-}" = off ]; then echo "[R-004] LINT_R004=off，跳过检查（须同日登记 E 行说明原因；不得用 --no-verify）"; exit 0; fi
cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" || exit 2
TMPI=.git/r004-staged.tmp; TMPH=.git/r004-head.tmp
trap 'rm -f "$TMPI" "$TMPH" >/dev/null 2>&1 || true' EXIT
hit=0; SRC=$DOC
if git rev-parse --git-dir >/dev/null 2>&1 && git cat-file -e ":$DOC" 2>/dev/null; then git show ":$DOC" > "$TMPI" 2>/dev/null && SRC=$TMPI; fi
[ -f "$SRC" ] || { echo "[R-004] 缺 $DOC"; exit 1; }
# 暂存版与工作区不同时同时校验工作区（防作者先跑门禁后 git add，检查的是旧版本 —— E-009）
WORK=""
if [ -f "$DOC" ] && ! cmp -s "$DOC" "$SRC"; then WORK=$DOC; fi
# a) 必填＋d) 状态/编号：按表头定位列，不按列位
# 锚点按行来源分级：先取 git diff HEAD 中以 +|E- 开头的新增行编号集合传入 awk；
# "本次新增"行锚点必须在"改前预测"列内，HEAD 既有行锚点在整行任意列即放行
newids=$(git diff HEAD -- "$DOC" 2>/dev/null | grep -E '^\+[[:space:]]*\|[[:space:]]*E-[0-9][0-9][0-9]' | grep -oE 'E-[0-9][0-9][0-9]' | sort -u | tr '\n' ' ')
out=$(awk -v newids="$newids" '
function tr(s){gsub(/　/," ",s);gsub(S,"|",s);gsub(/^[ \t\r]+/,"",s);gsub(/[ \t\r]+$/,"",s);return s}
function ky(c){if(c~/编号/)return"id";if(c~/根因/)return"hyp";if(c~/改动/)return"chg";if(c~/指标类型/)return"type";if(c~/指标/)return"metric";if(c~/改前预测/)return"pred";if(c~/实测/)return"act";if(c~/环境/)return"env";if(c~/状态/)return"st";if(c~/关联/)return"rel";return""}
function val(k){return (P[k]>0&&P[k]<=n)?tr(a[P[k]]):""}
BEGIN{S=sprintf("%c",1);NEW=" " newids " ";nK=split("id hyp chg metric type pred act env st rel",K," ");split("编号 根因假设 改动(file:line) 指标+基线 指标类型 改前预测 实测 环境 状态 关联",D," ")}
{ line=$0;gsub("\\\\[|]",S,line);n=split(line,a,"|")
  if(!hd&&n>=4&&index($0,"编号")){hd=1;hc=n-2;for(k=2;k<n;k++){x=ky(tr(a[k]));if(x!="")P[x]=k};for(i=1;i<=nK;i++)if(P[K[i]]==0){printf("[R-004] 表头缺列：%s\n",D[i]);hb=1};next}
  if(hb||!hd)next
  id=tr(a[2]);if(id!~/^E-[0-9][0-9][0-9]$/)next
  if(n-2>hc){printf("[R-004] %s 含未转义竖线，请用 \\|\n",id);next}
  if(++du[id]>1)printf("[R-004] %s 编号重复（同一编号出现多行）\n",id)
  st=val("st")
  if(st=="进行中"){
    if(index(NEW," " id " ")>0){p=val("pred");if(p!~/基线|起点|跑：|复核人/)printf("[R-004] 缺测量前提：%s\n",id)}
    else{if($0!~/基线|起点|跑：|复核人/)printf("[R-004] 缺测量前提：%s\n",id)}
  }
  for(i=1;i<=nK;i++){k=K[i];if(k=="act"&&st=="进行中")continue;if(val(k)=="")printf("[R-004] %s 缺字段：%s\n",id,D[i])}
  if(st!=""&&st!="进行中"&&st!="已测"&&st!="已放弃")printf("[R-004] %s 状态非法：%s\n",id,st)
  m=substr(id,3)+0;if(m>mx)mx=m;seen[m]=1}
END{for(i=1;i<=mx;i++)if(!seen[i])printf("[R-004] E 编号断档：缺 E-%03d\n",i)}
' "$SRC")
[ -n "$out" ] && { printf '%s\n' "$out"; hit=1; }
# 工作区版本再校验一次（与暂存版不同才跑）；同一条问题只按"工作区"标一次，避免重复刷屏
if [ -n "$WORK" ]; then
  outw=$(awk -v newids="$newids" '
function tr(s){gsub(/　/," ",s);gsub(S,"|",s);gsub(/^[ \t\r]+/,"",s);gsub(/[ \t\r]+$/,"",s);return s}
function ky(c){if(c~/编号/)return"id";if(c~/根因/)return"hyp";if(c~/改动/)return"chg";if(c~/指标类型/)return"type";if(c~/指标/)return"metric";if(c~/改前预测/)return"pred";if(c~/实测/)return"act";if(c~/环境/)return"env";if(c~/状态/)return"st";if(c~/关联/)return"rel";return""}
function val(k){return (P[k]>0&&P[k]<=n)?tr(a[P[k]]):""}
BEGIN{S=sprintf("%c",1);nK=split("id hyp chg metric type pred act env st rel",K," ");split("编号 根因假设 改动(file:line) 指标+基线 指标类型 改前预测 实测 环境 状态 关联",D," ")}
{ line=$0;gsub("\\\\[|]",S,line);n=split(line,a,"|")
  if(!hd&&n>=4&&index($0,"编号")){hd=1;hc=n-2;for(k=2;k<n;k++){x=ky(tr(a[k]));if(x!="")P[x]=k};next}
  if(!hd)next
  id=tr(a[2]);if(id!~/^E-[0-9][0-9][0-9]$/)next
  if(n-2<hc){printf("[R-004] %s 列数不足：%d/%d\n",id,n-2,hc);next}
  st=val("st")
  for(i=1;i<=nK;i++){k=K[i];if(k=="act"&&st=="进行中")continue;if(val(k)=="")printf("[R-004] %s 缺字段：%s\n",id,D[i])}}
' "$WORK" 2>/dev/null | sed 's/^\[R-004\]/[R-004][工作区]/')
  [ -n "$outw" ] && { printf '%s\n' "$outw"; hit=1; }
fi
# b) 缺行阻断：scripts/.githooks/workflows 批次禁用"仅表述"；豁免须同行列明路径
rowmatch(){
  awk -v p="$2" -v ex="$3" '
  function tr(s){gsub(/　/," ",s);gsub(S,"|",s);gsub(/^[ \t\r]+/,"",s);gsub(/[ \t\r]+$/,"",s);return s}
  BEGIN{S=sprintf("%c",1)}
  { line=$0;gsub("\\\\[|]",S,line);n=split(line,a,"|")
    if(!hd&&n>=4&&index($0,"编号")){hd=1;for(k=2;k<n;k++){c=tr(a[k]);if(c~/改动/)C=k;if(c~/关联/)R=k;if(c~/状态/)T=k};next}
    if(!hd||C==0)next
    id=tr(a[2]);if(id!~/^E-[0-9][0-9][0-9]$/)next
    ch=(C<=n)?tr(a[C]):"";re=(R>0&&R<=n)?tr(a[R]):"";st=(T>0&&T<=n)?tr(a[T]):""
    if(st=="已放弃"&&index(ch,"仅表述")>0){if(ex==1&&index(ch,p)>0)ok=1;next}
    if(index(ch,p)>0||index(re,p)>0)ok=1}
  END{exit(ok?0:1)}' "$1"
}
staged_all=$(git diff --cached --name-only 2>/dev/null || true)
changed=$(printf '%s\n' "$staged_all" | grep -E '^(scripts/|\.githooks/|skills/|workflows/|rules/)' || true)
if [ -n "$changed" ]; then
  ds=0; printf '%s\n' "$staged_all" | grep -Fxq "$DOC" && ds=1
  ex=0; printf '%s\n' "$staged_all" | grep -Eq '^(scripts/|\.githooks/|workflows/)' || ex=1
  miss=$(printf '%s\n' "$changed" | while IFS= read -r p; do
    [ -z "$p" ] && continue
    m=0; rowmatch "$SRC" "$p" "$ex" && m=1
    [ "$ds" -eq 1 ] && [ "$m" -eq 1 ] && continue
    printf '[R-004] 改动 %s 未登记实验行（E-xxx）或未标"仅表述"\n' "$p"
  done)
  [ -n "$miss" ] && { printf '%s\n' "$miss"; hit=1; }
fi
# c) 预测不可改：HEAD 已有的 E-xxx，暂存版预测序列不同即报（含改第二行/删行）
preds(){
  awk -v id="$2" '
  function tr(s){gsub(/　/," ",s);gsub(S,"|",s);gsub(/^[ \t\r]+/,"",s);gsub(/[ \t\r]+$/,"",s);return s}
  BEGIN{S=sprintf("%c",1)}
  { line=$0;gsub("\\\\[|]",S,line);n=split(line,a,"|")
    if(!hd&&n>=4&&index($0,"编号")){hd=1;for(k=2;k<n;k++)if(tr(a[k])~/改前预测/)P=k;next}
    if(!hd||P==0)next
    if(tr(a[2])==id&&P<=n)print tr(a[P])}' "$1"
}
if git cat-file -e "HEAD:$DOC" 2>/dev/null; then
  git show "HEAD:$DOC" > "$TMPH" 2>/dev/null || :
  bad=""
  for id in $(grep -oE '^\|[[:space:]]*E-[0-9]{3}' "$TMPH" | grep -oE 'E-[0-9]{3}' | awk '!s[$0]++'); do
    hp=$(preds "$TMPH" "$id"); [ -n "$hp" ] && [ "$hp" != "$(preds "$SRC" "$id")" ] && bad="$bad $id"
  done
  [ -n "$bad" ] && { for id in $bad; do echo "[R-004] $id 的改前预测被修改（禁止事后改预测）"; done; hit=1; }
fi
[ "$hit" -eq 1 ] && exit 1; exit 0
