#!/bin/sh
# 规则库链接与结构校验（pre-commit 卡点）：死链、双向链接结构、索引登记、反向链接生成
# 性能（P-055、P-059）：判定全部收进 awk 单进程，进程数与链接数解耦。
# 原实现每链接起 1~2 次 grep，Windows Git Bash 下 377 条链接达数百秒并挂起（DSH 两次未完成）。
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

files=$(ls AGENTS.md AGENTS-GLOBAL.md README.md PITFALLS.md 2>/dev/null; find rules docs skills workflows schedules -name '*.md' 2>/dev/null | sort)
[ -n "$files" ] || { echo "[LINK] 未找到待校验的 md 文件"; exit 1; }

# 临时文件一律仓库内相对路径（P-017）：mktemp 会返回带盘符/绝对路径，
# 在 Windows + git-bash 及带 safe-delete 包装的环境里会被拒绝，导致门禁误失败。
edges=".git/backlinks-edges.tmp"
tracked=".git/linkcheck-tracked.tmp"
untracked=".git/linkcheck-untracked.tmp"
links_fail=".git/linkcheck-fail.tmp"
struct_fail=".git/linkcheck-struct.tmp"
bl_tmp=".git/backlinks-new.tmp"

write_or_fallback() {  # $1=首选路径 $2=降级路径
  : > "$1" 2>/dev/null && { printf '%s' "$1"; return 0; }
  : > "$2" 2>/dev/null && { printf '%s' "$2"; return 0; }
  return 1
}
edges=$(write_or_fallback "$edges" "docs/.backlinks-edges.tmp")
links_fail=$(write_or_fallback "$links_fail" "docs/.linkcheck-fail.tmp")
struct_fail=$(write_or_fallback "$struct_fail" "docs/.linkcheck-struct.tmp")
bl_tmp=$(write_or_fallback "$bl_tmp" "docs/.backlinks-new.tmp")
trap 'rm -f .git/backlinks-edges.tmp docs/.backlinks-edges.tmp .git/linkcheck-tracked.tmp .git/linkcheck-untracked.tmp .git/linkcheck-fail.tmp docs/.linkcheck-fail.tmp .git/linkcheck-struct.tmp docs/.linkcheck-struct.tmp .git/backlinks-new.tmp docs/.backlinks-new.tmp 2>/dev/null || true' EXIT

git ls-files > "$tracked" 2>/dev/null || { echo "[LINK] 无法读取 git 索引"; exit 1; }
t_mark "ls-files 跟踪清单"
git ls-files --others > "$untracked" 2>/dev/null || : > "$untracked"
# 被 .gitignore / .git/info/exclude 排除的本地文件（如 .local-rules/）也要算"磁盘存在但未跟踪"
git ls-files --others --ignored --exclude-standard >> "$untracked" 2>/dev/null || true
t_mark "ls-files 未跟踪清单"

# 1) 死链 + 未暂存 + 链接边：一次 awk 遍历全部 md，零 per-link 进程
awk -v tf="$tracked" -v uf="$untracked" -v ef="$edges" -v xf="$links_fail" '
function norm(dir, t,    p, n, i, seg, out) {
  p = dir "/" t
  n = split(p, a, "/")
  out = ""
  for (i = 1; i <= n; i++) {
    seg = a[i]
    if (seg == "" || seg == ".") continue
    if (seg == "..") { if (index(out, "/") > 0) sub(/\/[^\/]*$/, "", out); else out = ""; continue }
    out = (out == "" ? seg : out "/" seg)
  }
  return out
}
BEGIN {
  while ((getline l < tf) > 0) tr[l] = 1
  close(tf)
  while ((getline l < uf) > 0) ut[l] = 1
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

# 2)+3) 双向链接结构与总纲索引登记：一次 awk 遍历全部分册
awk -v xf="$struct_fail" '
function chk(f, g, r) {
  if (!g) print "[LINK] 缺少归属总纲：" f > xf
  if (!r) print "[LINK] 缺少相关分册：" f > xf
  if (index(ag, f) == 0) print "[LINK] 未在总纲索引登记：" f > xf
}
BEGIN { while ((getline l < "AGENTS.md") > 0) ag = ag "\n" l; close("AGENTS.md") }
FNR == 1 {
  if (prev != "") chk(prev, g, r)
  prev = FILENAME; g = 0; r = 0
}
{
  if (index($0, "归属总纲")) g = 1
  if (index($0, "相关分册")) r = 1
}
END { if (prev != "") chk(prev, g, r) }
' rules/*.md
t_mark "结构检查"

# 3b) 孤立分册 + 4) 反向链接索引：一次 awk 完成（边先去重，避免重复条目）
sort -u "$edges" -o "$edges"
awk -F'\t' -v ef="$edges" -v of="$bl_tmp" -v xf="$struct_fail" '
BEGIN {
  while ((getline line < ef) > 0) { split(line, p, "\t"); esrc[++m] = p[1]; etgt[m] = p[2] }
  close(ef)
  print "# 反向链接索引（自动生成，请勿手改）" > of
  print "" > of
  print "> 由 `scripts/link_check.sh` 生成。修改或新增分册后运行该脚本即可刷新。" > of
  print "" > of
  for (i = 1; i < ARGC; i++) {
    f = ARGV[i]
    base = f; sub(/^.*\//, "", base)
    print "## " base > of
    print "" > of
    cnt = 0
    for (j = 1; j <= m; j++) {
      if (etgt[j] != base || esrc[j] == f) continue
      print "- " esrc[j] > of
      if (esrc[j] ~ /^rules\//) cnt++
    }
    print "" > of
    if (cnt == 0) print "[LINK] 孤立分册（无其他分册引用）：" f > xf
  }
  ARGC = 1
}' rules/*.md
t_mark "BACKLINKS 生成"

t_total
if [ -s "$links_fail" ]; then cat "$links_fail"; fail=1; fi
if [ -s "$struct_fail" ]; then cat "$struct_fail"; fail=1; fi

if [ "$fail" -eq 0 ]; then
  mv "$bl_tmp" docs/BACKLINKS.md
  git add docs/BACKLINKS.md 2>/dev/null || true
  echo "[LINK] 链接与结构校验通过，已刷新 docs/BACKLINKS.md"
else
  echo "[LINK] 链接或结构校验失败，未生成反向链接索引"
  exit 1
fi
