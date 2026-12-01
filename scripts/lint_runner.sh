#!/bin/sh
# lint 执行器：读取 scripts/lint/registry.conf，按 severity 逐条执行
# 用法：
#   sh scripts/lint_runner.sh              跑所有 severity!=off 的规则；有 error 命中则 exit 1
#   sh scripts/lint_runner.sh --list       列出注册表
#   sh scripts/lint_runner.sh --rule R-002 只跑一条
#   sh scripts/lint_runner.sh --strict     warn 也视为失败
#   sh scripts/lint_runner.sh --self-test  跑全部规则的正反例自测
#   sh scripts/lint_runner.sh --error-only 只跑 error 级（pre-commit 用；新增 error 规则自动纳入）
set -u
REG="scripts/lint/registry.conf"
MODE="${1:---run}"
ONLY="${2:-}"
fail=0; nerr=0; nwarn=0

[ -f "$REG" ] || { echo "[LINT] 缺注册表 $REG"; exit 2; }

if [ "$MODE" = "--list" ]; then
  printf '%-6s %-6s %-34s %s\n' ID 严重级 规则名 可自动修
  while IFS='|' read -r id sev script name fix test; do
    case "$id" in ''|\#*) continue ;; esac
    printf '%-6s %-6s %-34s %s\n' "$id" "$sev" "$name" "$fix"
  done < "$REG"
  exit 0
fi

if [ "$MODE" = "--self-test" ]; then
  while IFS='|' read -r id sev script name fix test; do
    case "$id" in ''|\#*) continue ;; esac
    [ -n "$ONLY" ] && [ "$ONLY" != "$id" ] && continue
    echo "--- $id 自测 ---"
    sh "scripts/lint/$script" --self-test || fail=1
  done < "$REG"
  [ $fail -eq 0 ] && echo "[LINT] 全部规则正反例通过" || echo "[LINT] 存在自测失败"
  exit $fail
fi

while IFS='|' read -r id sev script name fix test; do
  case "$id" in ''|\#*) continue ;; esac
  [ "$sev" = "off" ] && continue
  [ "$MODE" = "--error-only" ] && [ "$sev" != "error" ] && continue
  [ -n "$ONLY" ] && [ "$ONLY" != "$id" ] && continue
  echo "--- $id [$sev] $name ---"
  if sh "scripts/lint/$script"; then
    :
  else
    if [ "$sev" = "error" ]; then nerr=$((nerr+1)); else nwarn=$((nwarn+1)); fi
  fi
done < "$REG"

echo "[LINT] error 命中 $nerr 条｜warn 命中 $nwarn 条"
[ "$nerr" -gt 0 ] && exit 1
[ "$MODE" = "--strict" ] && [ "$nwarn" -gt 0 ] && exit 1
exit 0
