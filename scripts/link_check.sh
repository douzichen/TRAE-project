#!/bin/sh
# 规则库链接与结构校验（pre-commit 卡点）：死链、双向链接结构、索引登记、反向链接生成
# 性能（P-055、P-059、E-006）：进程数是 Windows 低端机的唯一可控变量（DSH 机单进程 14~20s）。
# 本版外部进程 8 个：rev-parse / find / git ls-files×2 / awk×3 / git add；判定全在 awk 内。
# 原实现每链接起 1~2 次 grep（377 条链接数百秒，P-055），后 9 个进程（P-059），现 7 个。
set -e
export LC_ALL=C
cd "$(git rev-parse --show-toplevel)"
fail=0

# LINK_TIMING=1 时打印各阶段耗时（毫秒，date +%s%N 差值）；未设置时输出与行为完全不变。
# 个别精简 date 不支持 %N 时会输出非数字，下方 case 校验自动跳过计时，不影响主流程。
t_start=""; t_prev=""
if [ "${LINK_TIMING:-}" = 1 ]; then
  t_start=$(date +%s%N 2>/dev/null) || t_start=""
  t_prev=$t_start
fi
t_mark(){  # $1=阶段名
  [ "${LINK_TIMING:-}" = 1 ] || return 0
  n=$(date +%s%N 2>/dev/null) || return 0
  case "$n" in ''|*[!0-9]*) return 0 ;; esac
  if [ -n "$1" ] && [ -n "$t_prev" ]; then
    echo "[LINK][t] $1 $(( (n - t_prev) / 1000000 ))ms"
  fi
  t_prev=$n
}
t_total(){
  [ "${LINK_TIMING:-}" = 1 ] || return 0
  case "$t_start" in ''|*[!0-9]*) return 0 ;; esac
  n=$(date +%s%N 2>/dev/null) || return 0
  case "$n" in ''|*[!0-9]*) return 0 ;; esac
  echo "[LINK][t] 总计 $(( (n - t_start) / 1000000 ))ms"
}

# 根文件清单用内建 test 替代 ls（E-006：省一个进程）
files=""
for rf in AGENTS.md AGENTS-GLOBAL.md README.md PITFALLS.md; do
  [ -f "$rf" ] && files="$files $rf"
done
files="$files $(find rules docs skills workflows schedules -name '*.md' 2>/dev/null)"
files=${files# }
[ -n "$files" ] || { echo "[LINK] 未找到待校验的 md 文件"; exit 1; }

# 临时文件一律用仓库内相对路径（P-017）：mktemp 会返回带盘符/绝对路径，
# 在 Windows + git-bash 及带 safe-delete 包装的环境里会被拒绝，导致门禁误失败。
edges=".git/backlinks-edges.tmp"
tracked=".git/linkcheck-tracked.tmp"
untracked=".git/linkcheck-untracked.tmp"
links_fail=".git/linkcheck-fail.tmp"
md_fail=".git/linkcheck-mdroot.tmp"
struct_fail=".git/linkcheck-struct.tmp"
bl_tmp=".git/backlinks-new.tmp"

write_or_fallback() {  # $1=首选路径 $2=降级路径
  : > "$1" 2>/dev/null && { printf '%s' "$1"; return 0; }
  : > "$2" 2>/dev/null && { printf '%s' "$2"; return 0; }
  return 1
}
edges=$(write_or_fallback "$edges" "docs/.backlinks-edges.tmp")
links_fail=$(write_or_fallback "$links_fail" "docs/.linkcheck-fail.tmp")
md_fail=$(write_or_fallback "$md_fail" "docs/.linkcheck-mdroot.tmp")
struct_fail=$(write_or_fallback "$struct_fail" "docs/.linkcheck-struct.tmp")

bl_tmp=$(write_or_fallback "$bl_tmp" "docs/.backlinks-new.tmp")
trap 'rm -f .git/backlinks-edges.tmp docs/.backlinks-edges.tmp .git/linkcheck-tracked.tmp docs/.linkcheck-tracked.tmp .git/linkcheck-untracked.tmp .git/linkcheck-untracked.tmp .git/linkcheck-fail.tmp docs/.linkcheck-fail.tmp .git/linkcheck-mdroot.tmp docs/.linkcheck-mdroot.tmp .git/linkcheck-struct.tmp docs/.linkcheck-struct.tmp .git/backlinks-new.tmp docs/.backlinks-new.tmp 2>/dev/null || true' EXIT

# E-006：两次 -t 调用替代原三次。注意 --ignored 会全局过滤（--cached --ignored=空集，
# 未忽略的未跟踪文件也会被吞）——未跟踪清单必须用裸 --others（天然含被忽略文件）。
# 2026-12-03 两次本机踩坑留痕：64/156 与负例误判死链。
git -c core.quotepath=false ls-files -t > "$tracked" 2>/dev/null || { echo "[LINK] 无法读取 git 索引"; exit 1; }
t_mark "ls-files 跟踪清单"
git -c core.quotepath=false ls-files -t --others > "$untracked" 2>/dev/null || : > "$untracked"
t_mark "ls-files 未跟踪清单"

# 根级散落文档检查（rules/15 禁止根目录放临时/草稿文档；P-099、P-101）
# 白名单外置在 scripts/md-root-allow.txt：新增 GitHub 官方根级文档（SECURITY.md 等）只改清单，不改本脚本。
# 复用上面的 $tracked，不额外调 git；结果写入独立文件 $md_fail，不与死链共桶（避免统计串号）。
# 失败可见：不吞 stderr、不用 || true；清单缺失按 fail-closed 判不通过。
MD_ALLOW="scripts/md-root-allow.txt"
if [ ! -f "$MD_ALLOW" ]; then
  printf '[MD] 白名单缺失：%s（fail-closed，根级散落检查视为未通过）\n' "$MD_ALLOW" >> "$md_fail"
else
  awk -v af="$MD_ALLOW" -v of="$md_fail" '
  BEGIN { while ((getline a < af) > 0) { sub(/\r$/, "", a); if (a != "" && a !~ /^#/) ok[a] = 1 } close(af) }
  { p = substr($0, 3); if (p ~ /\.md$/ && p !~ /\// && !(p in ok)) \
      print "[MD] 根级散落文档（rules/15 禁止，移入 docs/ 或删除）：" p >> of }
  ' "$tracked"
fi
t_mark "根级散落文档检查"

# 1) 死链 + 未暂存 + 链接边：一次 awk 遍历全部 md，零 per-link 进程
awk -v tf="$tracked" -v uf="$untracked" -v ef="$edges" -v xf="$links_fail" '
function norm(dir, t,    p, n, i, seg, out, esc) {
  p = dir "/" t
  n = split(p, a, "/")
  out = ""
  esc = 0
  for (i = 1; i <= n; i++) {
    seg = a[i]
    if (seg == "" || seg == ".") continue
    if (seg == "..") { if (out == "") { esc++ } else if (index(out, "/") > 0) sub(/\/[^\/]*$/, "", out); else out = ""; continue }
    out = (out == "" ? seg : out "/" seg)
  }
  if (esc > 0) return "\001OUTSIDE"
  return out
}
BEGIN {
  # git ls-files -t：H/M/S 等非 ? 标记一律按跟踪，?=磁盘存在未跟踪
  while ((getline l < tf) > 0) tr[substr(l, 3)] = 1
  close(tf)
  while ((getline l < uf) > 0) ut[substr(l, 3)] = 1
  close(uf)
}
FNR == 1 {
  dir = FILENAME
  if (index(dir, "/") > 0) sub(/\/[^\/]*$/, "", dir); else dir = "."
}
{
  s = $0
  while (match(s, /\]\([^)]+\)/)) {
    t = substr(s, RSTART + 2, RLENGTH - 3)
    s = substr(s, RSTART + RLENGTH)
    if (t ~ /^(https?:|mailto:|#)/) continue
    sub(/#.*/, "", t)
    if (t == "") continue
    if (t ~ /BACKLINKS\.md$/) continue
    rel = norm(dir, t)
    pref = rel "/"
    trk = (rel in tr)
    mt = 0
    if (!trk) for (k in tr) if (index(k, pref) == 1) { mt = 1; break }
    mu = 0
    if (!trk && !mt) for (k in ut) if (k == rel || index(k, pref) == 1) { mu = 1; break }
    if (!trk && !mt && !mu) {
      print "[LINK] 死链：" FILENAME " -> " t > xf
    } else if (!trk && !mt && mu) {
      # P-049：目标存在但未被 git 跟踪（.local-rules/ 等本地专属路径），干净克隆必然缺失
      if (t ~ /(^|\/)\.local-rules(\/|$)/)
        print "[LINK] 本地专属路径禁止 markdown 链接（干净克隆必死链），改用反引号：" t > xf
      else
        print "[LINK] 未暂存：如为本次新增文件，先 git add 再校验；若确属不入库路径，改用反引号：" t > xf
    }
    n = split(t, parts, "/")
    print FILENAME "\t" parts[n] > ef
  }
}' $files
t_mark "awk 扫描"

# 2)+3)+3b)+4) 结构检查、孤立分册、反向链接索引：一次 awk 完成（E-006：去 sort、去第三个 awk）
awk -F'\t' -v ef="$edges" -v of="$bl_tmp" -v xf="$struct_fail" '
function chk(f, g, r) {
  if (!g) print "[LINK] 缺少归属总纲：" f > xf
  if (!r) print "[LINK] 缺少相关分册：" f > xf
  if (index(ag, f) == 0) print "[LINK] 未在总纲索引登记：" f > xf
}
BEGIN {
  while ((getline line < "AGENTS.md") > 0) ag = ag "\n" line
  close("AGENTS.md")
  # 边去重＋字节序排序（替代原 sort -u 进程；插入排序对 ~800 条开销可忽略，
  # awk 字符串比较在 LC_ALL=C 下与 sort 字节序一致，保证 BACKLINKS 与既有版本逐字节一致）
  while ((getline line < ef) > 0) {
    if (line in seen) continue
    seen[line] = 1
    ks[++n] = line
  }
  close(ef)
  for (i = 2; i <= n; i++) {
    key = ks[i]
    for (j = i - 1; j >= 1 && ks[j] > key; j--) ks[j + 1] = ks[j]
    ks[j + 1] = key
  }
  for (i = 1; i <= n; i++) {
    split(ks[i], p, "\t")
    esrc[i] = p[1]; etgt[i] = p[2]
  }
  m = n
  print "# 反向链接索引（自动生成，请勿手改）" > of
  print "" > of
  print "> 由 `scripts/link_check.sh` 生成。修改或新增分册后运行该脚本即可刷新。" > of
  print "" > of
}
FNR == 1 {
  if (prev != "") {
    chk(prev, g, r)
    base = prev; sub(/^.*\//, "", base)
    print "## " base > of
    print "" > of
    cnt = 0
    for (j = 1; j <= m; j++) {
      if (etgt[j] != base || esrc[j] == prev) continue
      print "- " esrc[j] > of
      if (esrc[j] ~ /^rules\//) cnt++
    }
    print "" > of
    if (cnt == 0) print "[LINK] 孤立分册（无其他分册引用）：" prev > xf
  }
  prev = FILENAME; g = 0; r = 0
}
{
  if (index($0, "归属总纲")) g = 1
  if (index($0, "相关分册")) r = 1
}
END {
  if (prev != "") {
    chk(prev, g, r)
    base = prev; sub(/^.*\//, "", base)
    print "## " base > of
    print "" > of
    cnt = 0
    for (j = 1; j <= m; j++) {
      if (etgt[j] != base || esrc[j] == prev) continue
      print "- " esrc[j] > of
      if (esrc[j] ~ /^rules\//) cnt++
    }
    print "" > of
    if (cnt == 0) print "[LINK] 孤立分册（无其他分册引用）：" prev > xf
  }
}
' rules/*.md
t_mark "结构检查与索引"

t_total
if [ -s "$links_fail" ]; then cat "$links_fail"; fail=1; fi
if [ -s "$md_fail" ]; then
  cat "$md_fail"
  echo "[MD] 根级散落检查未通过（独立计数，不计入死链），详见上列 $(wc -l < "$md_fail" | tr -d ' ') 行"
  fail=1
fi
if [ -s "$struct_fail" ]; then cat "$struct_fail"; fail=1; fi

if [ "$fail" -eq 0 ]; then
  # 内建逐行覆盖（E-006：省一次 mv 进程；BACKLINKS 约 150 行，内建循环开销可忽略）
  : > docs/BACKLINKS.md
  while IFS= read -r bl_line; do printf '%s\n' "$bl_line" >> docs/BACKLINKS.md; done < "$bl_tmp"
  git add docs/BACKLINKS.md 2>/dev/null || true
  echo "[LINK] 链接与结构校验通过，已刷新 docs/BACKLINKS.md"
else
  echo "[LINK] 链接或结构校验失败，未生成反向链接索引"
  exit 1
fi
