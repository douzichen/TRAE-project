#!/bin/sh
# 术语口径表校验器（ADR-045）——机制放规则库，术语留项目
# 用法：
#   sh scripts/terms_check.sh --registry <项目>/docs/TERMS.md
#   sh scripts/terms_check.sh --self-test
# 判定：
#   0 通过｜1 内容不合规｜2 参数错｜3 文件缺失
# 检查项：
#   ① 必须含 ```terms 数据块，表头 6 列且顺序正确
#   ② 每条数据行 6 列齐全，第 2～5 列不得为空（第 6 列出处可写"待补"但会告警）
#   ③ 术语列不得重复
#   ④ 必须含"待确认清单""冲突清单""变更记录"三节
#   ⑤ 变更记录中每条非空行必须以 YYYY-MM-DD 开头
set -u

REG=""
case "${1:-}" in
  --self-test)
    st=0
    d=$(cd "$(dirname "$0")/.." && pwd)/.git/terms_selftest.$$
    mkdir -p "$d" 2>/dev/null || { echo "[TERMS] 无法创建自测目录"; exit 2; }
    # 正例：内容齐全
    cp "$(cd "$(dirname "$0")/.." && pwd)/templates/TERMS.template.md" "$d/good.md"
    sh "$0" --registry "$d/good.md" >/dev/null 2>&1 && echo "[TERMS] 正例通过" || { echo "[TERMS] 正例失败（模板自身不合规）"; st=1; }
    # 反例1：列数不对
    sed 's/|出处$/|出处|多余列/' "$d/good.md" > "$d/bad_nf.md"
    sh "$0" --registry "$d/bad_nf.md" >/dev/null 2>&1 && { echo "[TERMS] 反例1未拦：列数超6"; st=1; } || echo "[TERMS] 反例1已拦：列数超6"
    # 反例2：术语重复
    awk 'BEGIN{done=0} {print; if(!done && $0 ~ /^示例：留抵税额/){print "示例：留抵税额|留抵|重复行|口径|易混|出处"; done=1}}' "$d/good.md" > "$d/bad_dup.md"
    sh "$0" --registry "$d/bad_dup.md" >/dev/null 2>&1 && { echo "[TERMS] 反例2未拦：术语重复"; st=1; } || echo "[TERMS] 反例2已拦：术语重复"
    # 反例3：变更记录缺日期
    sed 's/^| [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9] |/| 建表 |/' "$d/good.md" > "$d/bad_date.md"
    sh "$0" --registry "$d/bad_date.md" >/dev/null 2>&1 && { echo "[TERMS] 反例3未拦：变更记录缺日期"; st=1; } || echo "[TERMS] 反例3已拦：变更记录缺日期"
    rm -rf "$d" 2>/dev/null || true
    exit "$st"
    ;;
  --registry)
    REG="${2:-}"
    [ -n "$REG" ] || { echo "[TERMS] --registry needs a file path"; exit 2; }
    ;;
  *) echo "[TERMS] usage: --registry <file> | --self-test"; exit 2 ;;
esac

[ -f "$REG" ] || { echo "[TERMS] file not found: $REG"; exit 3; }

bad=0

# ① ② ③：数据块
awk_result=$(awk '
BEGIN{inc=0;n=0;bad=0}
/^```terms/{inc=1;next}
/^[[:space:]]*```/{if(inc){inc=0;next}}
inc{
  line=$0; gsub(/\r$/,"",line)
  if(line ~ /^[[:space:]]*$/ || line ~ /^[[:space:]]*#/) next
  nf=split(line,a,"|")
  if(n==0){ n=1
    if(nf!=6){ printf "[TERMS] 表头列数=%d（应为 6）\n", nf; bad=1 }
    next
  }
  if(nf!=6){ printf "[TERMS] 第 %d 行列数=%d（应为 6）\n", NR, nf; bad=1; next }
  k=a[1]; gsub(/^[[:space:]]+|[[:space:]]+$/,"",k)
  if(k==""){ printf "[TERMS] 第 %d 行术语为空\n", NR; bad=1 }
  if(k in seen){ printf "[TERMS] 术语重复：%s\n", k; bad=1 }
  seen[k]=1
  for(i=2;i<=6;i++){
    v=a[i]; gsub(/^[[:space:]]+|[[:space:]]+$/,"",v)
    if(v==""){ printf "[TERMS] 第 %d 行第 %d 列为空\n", NR, i; bad=1 }
  }
}
END{ if(n==0){ print "[TERMS] 缺少 ```terms 数据块"; bad=1 } ; exit bad }
' "$REG" 2>&1)
[ -n "$awk_result" ] && { printf '%s\n' "$awk_result"; bad=1; }

# ④ 三节齐全
for sec in "待确认清单" "冲突清单" "变更记录"; do
  grep -q "$sec" "$REG" || { echo "[TERMS] 缺少小节：$sec"; bad=1; }
done

# ⑤ 变更记录每行以日期开头
awk '
/^##+ .*变更记录/ {insec=1; next}
insec && /^##+ / {insec=0}
insec {
  line=$0; gsub(/\r$/,"",line)
  if(line ~ /^[[:space:]]*$/) next
  if(line ~ /^\|/) {
    if(line ~ /^\|[[:space:]]*-+/) next
    if(line ~ /日期[[:space:]]*\|/) next
    if(line !~ /^\|[[:space:]]*[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/) { printf "[TERMS] 变更记录行未以 YYYY-MM-DD 开头：%s\n", line; bad=1 }
  }
}
END{ exit (bad?1:0) }
' "$REG" || bad=1

if [ "$bad" -eq 0 ]; then
  echo "[TERMS] OK: $REG"
  exit 0
fi
echo "[TERMS] FAIL: $REG（按上面每条修正后重跑）"
exit 1
