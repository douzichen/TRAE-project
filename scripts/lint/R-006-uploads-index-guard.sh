#!/bin/sh
# R-006（error）：暂存区不得出现 .uploads/ 或 uploads/ 路径
# 背景：客户材料经会话上传落到工作区 .uploads/，.gitignore 只挡自动加入，`git add -f` 一律绕过；
#       唯一拦得住的是读暂存区——索引里有什么，钩子就看得见什么（P-046、P-066 同族）
# 判定：git diff --cached 中任何路径命中 .uploads/ 或 uploads/ 前缀（含任意层级）即报
# 用法：sh R-006-uploads-index-guard.sh [--root <dir>] ｜ --self-test
if [ -z "${BASH_VERSION:-}" ]; then
  if command -v bash >/dev/null 2>&1; then exec bash "$0" "$@"; fi
  echo "[R-006] 需要 bash 才能按 NUL 解析 git 索引（未找到 bash）"; exit 2
fi
set -u
ROOT="."

run() {
  d="$1"; hit=0
  git -C "$d" rev-parse --git-dir >/dev/null 2>&1 || { echo "[R-006] 非 git 仓库：$d"; return 2; }
  # 只查暂存区（--cached）；进程替换避免 Windows 下临时文件被安全删除包装器拦截（P-053）
  while IFS= read -r -d '' p; do
    case "$p" in
      .uploads/*|*/.uploads/*|uploads/*|*/uploads/*)
        echo "[R-006] 暂存区含上传目录路径：$p（客户材料不得入库，移出仓库并 git rm --cached）"
        hit=1 ;;
    esac
  done < <(git -C "$d" -c core.quotePath=false diff --cached --name-only -z --diff-filter=ACMR 2>/dev/null)
  return $hit
}

case "${1:-}" in
  --self-test)
    td=$(mktemp -d); trap 'rm -rf "$td" >/dev/null 2>&1 || true' EXIT; rc=0
    for i in 1 2 3 4 5 6; do mkdir -p "$td/c$i" && git -C "$td/c$i" init -q 2>/dev/null; done
    mkdir -p "$td/c1/.uploads" && : > "$td/c1/.uploads/a.pdf"; git -C "$td/c1" add -A 2>/dev/null
    if run "$td/c1" | grep -q '.uploads/a.pdf'; then echo "[R-006][用例1] 根级 .uploads/ 命中"; else echo "[R-006][用例1] 未命中"; rc=1; fi
    mkdir -p "$td/c2/uploads" && : > "$td/c2/uploads/a.xlsx"; git -C "$td/c2" add -A 2>/dev/null
    if run "$td/c2" | grep -q 'uploads/a.xlsx'; then echo "[R-006][用例2] 根级 uploads/ 命中"; else echo "[R-006][用例2] 未命中"; rc=1; fi
    mkdir -p "$td/c3/x/.uploads" && : > "$td/c3/x/.uploads/b.docx"; git -C "$td/c3" add -A 2>/dev/null
    if run "$td/c3" | grep -q 'x/.uploads/b.docx'; then echo "[R-006][用例3] 嵌套 .uploads/ 命中"; else echo "[R-006][用例3] 未命中"; rc=1; fi
    mkdir -p "$td/c4/docs" && : > "$td/c4/docs/uploads-guide.md"; git -C "$td/c4" add -A 2>/dev/null
    if run "$td/c4" >/dev/null; then echo "[R-006][用例4] 反例：docs/uploads-guide.md 未误报"; else echo "[R-006][用例4] 误报"; rc=1; fi
    mkdir -p "$td/c5/skills" && : > "$td/c5/skills/S-008-x.md"; git -C "$td/c5" add -A 2>/dev/null
    if run "$td/c5" >/dev/null; then echo "[R-006][用例5] 反例：skills/ 正常路径未误报"; else echo "[R-006][用例5] 误报"; rc=1; fi
    mkdir -p "$td/c6/.uploads" && : > "$td/c6/.uploads/c.pdf"
    if run "$td/c6" >/dev/null; then echo "[R-006][用例6] 反例：仅未跟踪不拦（只管索引）"; else echo "[R-006][用例6] 越界拦截"; rc=1; fi
    exit $rc ;;
  --root) ROOT="${2:-.}" ;;
esac

run "$ROOT"
