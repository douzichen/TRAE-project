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
# 规则脚本含 bash 特性（NUL 解析用进程替换）；dash 无法静态解析，故优先用 bash 调用
if command -v bash >/dev/null 2>&1; then LINT_SH=bash; else LINT_SH=sh; fi
MODE="${1:---run}"
ONLY="${2:-}"
fail=0; nerr=0; nwarn=0

[ -f "$REG" ] || { echo "[LINT] 缺注册表 $REG"; exit 2; }

trim() { printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }

# 解析一行到 P_ID/P_SEV/P_SCRIPT/P_NAME/P_FIX/P_TEST
# 返回：0=有效；3=空行/注释；2=格式错误（调用方须 exit 2）
parse_line() {
  line=$(trim "$1")
  case "$line" in ''|'#'*) return 3 ;; esac
  nf=$(printf '%s\n' "$line" | awk -F'|' '{print NF}')
  if [ "$nf" -ne 6 ]; then
    echo "[LINT] 注册表格式错误：$line" >&2
    return 2
  fi
  IFS='|' read -r a b c d e f <<EOF
$line
EOF
  P_ID=$(trim "$a"); P_SEV=$(trim "$b"); P_SCRIPT=$(trim "$c")
  P_NAME=$(trim "$d"); P_FIX=$(trim "$e"); P_TEST=$(trim "$f")
  [ -n "$P_ID" ] && return 0
  echo "[LINT] 注册表格式错误：$line" >&2
  return 2
}

# 未知规则 ID 不得假绿：--rule/--self-test 指定的 ID 必须在注册表中存在
if [ -n "$ONLY" ]; then
  found=0
  while IFS= read -r line || [ -n "$line" ]; do
    parse_line "$line"; rc=$?
    [ "$rc" -eq 3 ] && continue
    [ "$rc" -eq 2 ] && exit 2
    [ "$P_ID" = "$ONLY" ] && found=1
  done < "$REG"
  if [ "$found" -eq 0 ]; then echo "[LINT] 未注册的规则 ID：$ONLY" >&2; exit 2; fi
fi

if [ "$MODE" = "--list" ]; then
  printf '%-6s %-6s %-34s %s\n' ID 严重级 规则名 可自动修
  while IFS= read -r line || [ -n "$line" ]; do
    parse_line "$line"; rc=$?
    [ "$rc" -eq 3 ] && continue
    [ "$rc" -eq 2 ] && exit 2
    [ -z "$P_ID" ] && continue
    printf '%-6s %-6s %-34s %s\n' "$P_ID" "$P_SEV" "$P_NAME" "$P_FIX"
  done < "$REG"
  exit 0
fi

if [ "$MODE" = "--self-test" ]; then
  # 可移植性探针：各规则 fixture 使用中文目录名，Windows GBK 代码页下 git 无法进入该目录，
  # 会让"期望失败"的用例拿到 0、"期望通过"的用例空跑，红绿两向都不可信（P-071）
  probe="$(git rev-parse --git-dir)/lint-probe.$$"
  mkdir -p "$probe/中文名" 2>/dev/null
  if ! git -C "$probe/中文名" init -q >/dev/null 2>&1; then
    printf '[LINT] 自测不可信：本机 git 无法进入中文目录（%s）\n' "$probe/中文名"
    printf '[LINT] 结论：本机 self-test 红绿不作为规则证据；默认门禁与 --list 不受影响。见 P-071。\n'
    rm -rf "$probe" >/dev/null 2>&1 || true
    exit 2
  fi
  rm -rf "$probe" >/dev/null 2>&1 || true
  while IFS= read -r line || [ -n "$line" ]; do
    parse_line "$line"; rc=$?
    [ "$rc" -eq 3 ] && continue
    [ "$rc" -eq 2 ] && exit 2
    [ -n "$ONLY" ] && [ "$ONLY" != "$P_ID" ] && continue
    echo "--- $P_ID 自测 ---"
    "$LINT_SH" "scripts/lint/$P_SCRIPT" --self-test || fail=1
  done < "$REG"
  [ $fail -eq 0 ] && echo "[LINT] 全部规则正反例通过" || echo "[LINT] 存在自测失败"
  exit $fail
fi

while IFS= read -r line || [ -n "$line" ]; do
  parse_line "$line"; rc=$?
  [ "$rc" -eq 3 ] && continue
  [ "$rc" -eq 2 ] && exit 2
  [ "$P_SEV" = "off" ] && continue
  [ "$MODE" = "--error-only" ] && [ "$P_SEV" != "error" ] && continue
  [ -n "$ONLY" ] && [ "$ONLY" != "$P_ID" ] && continue
  echo "--- $P_ID [$P_SEV] $P_NAME ---"
  if "$LINT_SH" "scripts/lint/$P_SCRIPT"; then
    :
  else
    if [ "$P_SEV" = "error" ]; then nerr=$((nerr+1)); else nwarn=$((nwarn+1)); fi
  fi
done < "$REG"

if [ "$MODE" = "--error-only" ]; then
  echo "[LINT] error 命中 $nerr 条｜warn 未扫描（--error-only）"
else
  echo "[LINT] error 命中 $nerr 条｜warn 命中 $nwarn 条"
fi
[ "$nerr" -gt 0 ] && exit 1
[ "$MODE" = "--strict" ] && [ "$nwarn" -gt 0 ] && exit 1
exit 0
