#!/bin/sh
# R-002（error）：工作区不得出现未跟踪的敏感/临时文件（.env、*.bak、*.key、*.pem 等）
# 与 P-046「客户数据/凭据不入库」同族；.env.example 与 .local-rules/ 豁免（后者永不被跟踪且不在工作区可见）
# 用法：sh R-002-untracked-sensitive.sh [--root <dir>] ｜ --self-test
set -u
ROOT="."

run() {
  d="$1"; hit=0
  git -C "$d" rev-parse --git-dir >/dev/null 2>&1 || { echo "[R-002] 非 git 仓库：$d"; return 2; }
  out=$(git -C "$d" status --porcelain --untracked-files=all 2>/dev/null | sed -n 's/^?? //p')
  for p in $out; do
    case "$p" in
      .local-rules/*|*/.local-rules/*|.env.example|*/.env.example) continue ;;
    esac
    case "$p" in
      *.env|.env|*.env.*|*.bak|*.bak-*|*.orig|*.rej|*.tmp|*.key|*.pem|*.p12|*.pfx|*.kdbx|id_rsa*|id_ed25519*)
        echo "[R-002] 未跟踪的敏感/临时文件：$p（移出仓库或加入 .gitignore，不得提交）"
        hit=1 ;;
    esac
  done
  return $hit
}

case "${1:-}" in
  --self-test)
    td=$(mktemp -d); trap 'rm -rf "$td"' EXIT; rc=0
    git -C "$td" init -q 2>/dev/null
    : > "$td/.env"                      # 反例：应有 1 条命中
    if run "$td" | grep -q '\.env'; then echo "[R-002][反例] 正确报错"; else echo "[R-002][反例] 未报错"; rc=1; fi
    rm -f "$td/.env"; : > "$td/.env.example"
    if run "$td" >/dev/null; then echo "[R-002][正例] 通过（.env.example 豁免）"; else echo "[R-002][正例] 失败"; rc=1; fi
    exit $rc ;;
  --root) ROOT="${2:-.}" ;;
esac

run "$ROOT"
