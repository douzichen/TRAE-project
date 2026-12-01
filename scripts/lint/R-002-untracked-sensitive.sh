#!/bin/sh
# R-002（error）：工作区不得出现未跟踪的敏感/临时文件（.env、*.bak、*.key、*.pem 等）
# 与 P-046「客户数据/凭据不入库」同族；.env.example 与 .local-rules/ 豁免（后者永不被跟踪且不在工作区可见）
# 解析：git status --porcelain -z（NUL 分隔、core.quotePath=false），空格/中文/换行路径不被拆分
# 用法：sh R-002-untracked-sensitive.sh [--root <dir>] ｜ --self-test
# 以 dash 调用时切到 bash（read -d / 进程替换是 NUL 解析的前提）
if [ -z "${BASH_VERSION:-}" ]; then
  if command -v bash >/dev/null 2>&1; then exec bash "$0" "$@"; fi
  echo "[R-002] 需要 bash 才能按 NUL 解析 git status（未找到 bash）"; exit 2
fi
set -u
ROOT="."

run() {
  d="$1"; hit=0; tmp=$(mktemp)
  git -C "$d" rev-parse --git-dir >/dev/null 2>&1 || { echo "[R-002] 非 git 仓库：$d"; rm -f "$tmp"; return 2; }
  git -C "$d" -c core.quotePath=false status --porcelain -z --untracked-files=all > "$tmp" 2>/dev/null
  while IFS= read -r -d '' entry; do
    case "$entry" in
      '?? '*) p=${entry#???} ;;
      *) continue ;;
    esac
    case "$p" in
      .local-rules/*|*/.local-rules/*|.env.example|*/.env.example) continue ;;
    esac
    case "$p" in
      *.env|.env|*.env.*|*.bak|*.bak-*|*.orig|*.rej|*.tmp|*.key|*.pem|*.p12|*.pfx|*.kdbx|id_rsa*|id_ed25519*)
        echo "[R-002] 未跟踪的敏感/临时文件：$p（移出仓库或加入 .gitignore，不得提交）"
        hit=1 ;;
    esac
  done < "$tmp"
  rm -f "$tmp"
  return $hit
}

case "${1:-}" in
  --self-test)
    td=$(mktemp -d); trap 'rm -rf "$td"' EXIT; rc=0
    git -C "$td" init -q 2>/dev/null
    : > "$td/客户数据.env"
    if run "$td" | grep -q '客户数据.env'; then echo "[R-002][用例1] 中文名命中"; else echo "[R-002][用例1] 未命中"; rc=1; fi
    rm -f "$td/客户数据.env"
    : > "$td/a b.env"
    if run "$td" | grep -q 'a b.env'; then echo "[R-002][用例2] 空格名命中"; else echo "[R-002][用例2] 未命中"; rc=1; fi
    rm -f "$td/a b.env"
    : > "$td/plain.env"
    if run "$td" | grep -q 'plain.env'; then echo "[R-002][用例3] 普通名命中"; else echo "[R-002][用例3] 未命中"; rc=1; fi
    rm -f "$td/plain.env"
    : > "$td/.env.example"; mkdir -p "$td/.local-rules"; : > "$td/.local-rules/x.env"
    if run "$td" >/dev/null; then echo "[R-002][用例4] 豁免生效（.env.example/.local-rules）"; else echo "[R-002][用例4] 豁免失效"; rc=1; fi
    exit $rc ;;
  --root) ROOT="${2:-.}" ;;
esac

run "$ROOT"
