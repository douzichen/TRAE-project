#!/bin/sh
# retro_publish.sh —— 每日复盘发布守卫（ADR-043）
#
# 唯一职责：把 daily-retro/<DATE>/<MACHINE>-<AGENT>.md 纳入暂存并推送，别的路径一律拒绝。
# 依据：ADR-043「验证型 Agent 仅可写 daily-retro/」；rules/04「每日复盘发布例外」；
#       schedules/daily-retro.md「报告发布到仓库」。
#
# 用法：
#   sh scripts/retro_publish.sh --machine <ITLT088|ITLT095> --agent <codex|doubao|qianwen|workbuddy|qoder|dsh|trae>
#                               [--date YYYY-MM-DD] [--dry-run] [--self-test]
#
# 退出码：
#   0 成功（或暂存区无变化跳过）／dry-run 完成／self-test 全过
#   1 参数错误、不在 git 仓库、date -d 不可用、git add/diff 失败
#   2 工作区或暂存区存在 daily-retro/ 之外的改动（拒绝）
#   3 推送失败（未发布；报告须写 NOT PUBLISHED）
#   4 目标报告不存在（先写报告）
#   5 提交失败
#
# 可移植性（P-017/ADR-012）：临时目录只用 $(git rev-parse --git-dir) 下固定路径，
#   不使用仅 GNU 成立的写法（清单见 scripts/portable-deny.txt）。
# 日志与提示一律 ASCII（P-068/P-074：中文在 GBK 终端乱码，证据等于没有）；注释可用中文。

set -u

TARGET_PREFIX="daily-retro/"
USAGE="usage: sh scripts/retro_publish.sh --machine <ITLT088|ITLT095> --agent <codex|doubao|qianwen|workbuddy|qoder|dsh|trae> [--date YYYY-MM-DD] [--dry-run] [--self-test]"

MACHINE=""
AGENT=""
DATE=""
DRY_RUN=0
SELF_TEST=0
SELFTEST_TMP=""
SELFTEST_OUT=""
SELFTEST_FAIL=0

while [ $# -gt 0 ]; do
  case "$1" in
    --machine)
      [ $# -ge 2 ] || { echo "[RETRO-PUB] --machine requires a value"; echo "$USAGE"; exit 1; }
      MACHINE=$2; shift 2 ;;
    --agent)
      [ $# -ge 2 ] || { echo "[RETRO-PUB] --agent requires a value"; echo "$USAGE"; exit 1; }
      AGENT=$2; shift 2 ;;
    --date)
      [ $# -ge 2 ] || { echo "[RETRO-PUB] --date requires a value"; echo "$USAGE"; exit 1; }
      DATE=$2; shift 2 ;;
    --dry-run)
      DRY_RUN=1; shift ;;
    --self-test)
      SELF_TEST=1; shift ;;
    -h|--help)
      echo "$USAGE"; exit 0 ;;
    *)
      echo "[RETRO-PUB] unknown argument: $1"; echo "$USAGE"; exit 1 ;;
  esac
done

# 必须在 git 仓库内；后续 git 命令一律以仓库根为工作目录（避免子目录下 daily-retro 解析错位）
TOP=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "[RETRO-PUB] not inside a git repository"; exit 1; }
cd "$TOP" || { echo "[RETRO-PUB] cannot enter repository root: $TOP"; exit 1; }

# 脚本自身绝对路径（自测需要在临时仓库里再调用本脚本；不用 readlink -f）
SELF_DIR=$(cd "$(dirname "$0")" 2>/dev/null && pwd) || SELF_DIR=""
SELF="$SELF_DIR/$(basename "$0")"
[ -f "$SELF" ] || SELF="$TOP/scripts/retro_publish.sh"

# 自测单例执行：在临时仓库里跑一次本脚本，比对退出码
selftest_run() {
  case_exp=$1
  case_name=$2
  shift 2
  ( cd "$SELFTEST_TMP" && sh "$SELF" "$@" ) > "$SELFTEST_OUT" 2>&1
  case_rc=$?
  if [ "$case_rc" -eq "$case_exp" ]; then
    echo "[RETRO-PUB] SELF-TEST PASS: $case_name (rc=$case_rc)"
  else
    echo "[RETRO-PUB] SELF-TEST FAIL: $case_name (expected rc=$case_exp, got rc=$case_rc)"
    sed -n '1,5p' "$SELFTEST_OUT"
    SELFTEST_FAIL=$((SELFTEST_FAIL + 1))
  fi
}

run_self_test() {
  gitdir=$(git rev-parse --git-dir 2>/dev/null) || { echo "[RETRO-PUB] self-test: not inside a git repository"; return 1; }
  case "$gitdir" in
    /*) ;;
    *) gitdir="$TOP/$gitdir" ;;
  esac
  SELFTEST_TMP="$gitdir/retro-selftest-$$"
  SELFTEST_OUT="$SELFTEST_TMP/.git/selftest.out"
  rm -rf "$SELFTEST_TMP" >/dev/null 2>&1 || true
  mkdir -p "$SELFTEST_TMP" || { echo "[RETRO-PUB] self-test: cannot create $SELFTEST_TMP"; return 1; }
  trap 'rm -rf "$SELFTEST_TMP" >/dev/null 2>&1 || true' EXIT HUP INT TERM
  if ! ( cd "$SELFTEST_TMP" && git init -q . ) >/dev/null 2>&1; then
    echo "[RETRO-PUB] self-test: git init failed in $SELFTEST_TMP"
    rm -rf "$SELFTEST_TMP" >/dev/null 2>&1 || true
    trap - EXIT HUP INT TERM
    return 1
  fi

  # case 1: 缺 --machine
  selftest_run 1 "missing --machine" --agent doubao
  # case 2: 非法 --agent
  selftest_run 1 "invalid --agent" --machine ITLT088 --agent unknown-agent
  # case 3: 目标报告不存在
  selftest_run 4 "report file missing" --machine ITLT088 --agent doubao --date 2026-01-01 --dry-run

  # 造出合法报告，供 case 4/5 使用
  mkdir -p "$SELFTEST_TMP/daily-retro/2026-01-01"
  printf '# selftest report\n' > "$SELFTEST_TMP/daily-retro/2026-01-01/ITLT088-doubao.md"

  # case 4: 存在 daily-retro/ 之外的未提交改动
  : > "$SELFTEST_TMP/stray.txt"
  selftest_run 2 "change outside daily-retro" --machine ITLT088 --agent doubao --date 2026-01-01 --dry-run
  rm -f "$SELFTEST_TMP/stray.txt" >/dev/null 2>&1 || true

  # case 5: 合法文件 + 干净工作区 + --dry-run
  selftest_run 0 "valid report with --dry-run" --machine ITLT088 --agent doubao --date 2026-01-01 --dry-run

  rm -rf "$SELFTEST_TMP" >/dev/null 2>&1 || true
  trap - EXIT HUP INT TERM
  if [ "$SELFTEST_FAIL" -eq 0 ]; then
    echo "[RETRO-PUB] SELF-TEST: all 5 cases passed"
    return 0
  fi
  echo "[RETRO-PUB] SELF-TEST: $SELFTEST_FAIL case(s) failed"
  return 1
}

if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

# ---------------- 1) 参数校验 ----------------
if [ -z "$MACHINE" ] || [ -z "$AGENT" ]; then
  echo "[RETRO-PUB] missing required argument: --machine and --agent are required"
  echo "$USAGE"
  exit 1
fi

case "$MACHINE" in
  ITLT088|ITLT095) ;;
  *) echo "[RETRO-PUB] invalid --machine: $MACHINE (allowed: ITLT088, ITLT095)"; exit 1 ;;
esac

case "$AGENT" in
  codex|doubao|qianwen|workbuddy|qoder|dsh|trae) ;;
  *) echo "[RETRO-PUB] invalid --agent: $AGENT (allowed: codex, doubao, qianwen, workbuddy, qoder, dsh, trae)"; exit 1 ;;
esac

# 日期缺省＝上海时区"昨天"。
# 不用 `TZ=Asia/Shanghai date -d 'yesterday'`：Windows Git Bash / MSYS 常缺时区库，
# TZ 被静默忽略而按 UTC 计算，00:40 本地触发时"昨天"会早一天 → 目标目录错位、退出码 4
# （2026-12-10 ITLT095 实测：TZ 版返回 07:24 GMT，本地实为 15:24 +08）。P-082
# 改为纯 epoch 偏移（+8h − 24h）再格式化，全程只用 UTC，不依赖 tzdata。
if [ -z "$DATE" ]; then
  now_epoch=$(date +%s 2>/dev/null) || now_epoch=""
  case "$now_epoch" in
    ''|*[!0-9]*)
      echo "[RETRO-PUB] cannot read epoch time; pass --date YYYY-MM-DD explicitly"
      exit 1 ;;
  esac
  if ! DATE=$(date -u -d "@$((now_epoch + 28800 - 86400))" +%F 2>/dev/null); then
    echo "[RETRO-PUB] this date(1) does not support -d; pass --date YYYY-MM-DD explicitly"
    exit 1
  fi
fi

case "$DATE" in
  [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) ;;
  *) echo "[RETRO-PUB] invalid --date: $DATE (expected YYYY-MM-DD)"; exit 1 ;;
esac

# ---------------- 3) 目标报告必须已生成 ----------------
TARGET="$TARGET_PREFIX$DATE/$MACHINE-$AGENT.md"
if [ ! -f "$TARGET" ]; then
  echo "[RETRO-PUB] report not found: $TARGET"
  echo "[RETRO-PUB] write the report first, then rerun this script"
  exit 4
fi

# ---------------- 4) 工作区检查：任何非 daily-retro/ 的改动即拒绝 ----------------
status=$(git status --porcelain 2>/dev/null) || { echo "[RETRO-PUB] git status failed"; exit 1; }
violations=0
viol_lines=""
if [ -n "$status" ]; then
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    p=$(printf '%s' "$line" | cut -c4-)
    case "$p" in
      daily-retro/*) ;;
      *) violations=$((violations + 1)); viol_lines="$viol_lines
  $line" ;;
    esac
  done <<EOF
$status
EOF
fi

if [ "$violations" -gt 0 ]; then
  echo "[RETRO-PUB] refusing: changes outside daily-retro/ are not allowed:"
  printf '%s\n' "$viol_lines"
  echo "[RETRO-PUB] only daily-retro/ may be staged and committed; deal with the other changes and retry"
  exit 2
fi

# ---------------- 5) 只暂存 daily-retro/，再校验暂存区 ----------------
git add -- daily-retro 2>/dev/null || { echo "[RETRO-PUB] git add daily-retro failed"; exit 1; }
staged=$(git diff --cached --name-only 2>/dev/null) || { echo "[RETRO-PUB] git diff --cached failed"; exit 1; }

bad_staged=""
if [ -n "$staged" ]; then
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    case "$p" in
      daily-retro/*) ;;
      *) bad_staged="$bad_staged
  $p" ;;
    esac
  done <<EOF
$staged
EOF
fi

if [ -n "$bad_staged" ]; then
  git reset -q -- daily-retro 2>/dev/null || true
  echo "[RETRO-PUB] refusing: index contains paths outside daily-retro/:"
  printf '%s\n' "$bad_staged"
  echo "[RETRO-PUB] index for daily-retro/ has been un-staged; other changes are left untouched"
  exit 2
fi

# ---------------- 6) 无变化即跳过 ----------------
if [ -z "$staged" ]; then
  echo "[RETRO-PUB] no new retro report, skip commit"
  exit 0
fi

# ---------------- 7) dry-run：只报清单，不 commit、不 push ----------------
if [ "$DRY_RUN" -eq 1 ]; then
  echo "[RETRO-PUB] DRY-RUN: would commit and push the following files:"
  printf '%s\n' "$staged" | sed 's/^/  /'
  echo "[RETRO-PUB] DRY-RUN: nothing committed, nothing pushed"
  exit 0
fi

# ---------------- 7b) 发布前密钥自检（替代被 --no-verify 跳过的钩子扫描；P-080） ----------------
# 验证型机器的本地钩子链环境不一致（HTTPS 无部署密钥、GBK 终端等），故发布路径不依赖钩子；
# 但绝不能因此漏掉密钥扫描，故在此显式跑一次，失败即中止并回退暂存。
if [ -f scripts/secrets_scan.sh ]; then
  if ! sh scripts/secrets_scan.sh >/dev/null 2>&1; then
    git reset -q -- daily-retro 2>/dev/null || true
    echo "[RETRO-PUB] secrets_scan failed; nothing committed, nothing pushed"
    exit 1
  fi
  echo "[RETRO-PUB] secrets_scan passed"
fi

# ---------------- 8) 提交（--no-verify：发布路径不依赖本机钩子，见 ADR-043 补充） ----------------
if ! git commit --no-verify -m "docs(retro): $MACHINE-$AGENT $DATE 每日复盘" >/dev/null; then
  echo "[RETRO-PUB] commit failed; nothing pushed"
  exit 5
fi

# ---------------- 9) 推送：最多 1 次重试（ADR-042 边界），失败即"未发布" ----------------
# 路由降级同 prefetch.sh：第 1 次裸直连，第 2 次若配了 trae.proxy 则走代理（E-020：直连不可靠、33210 可用）
# 并行互斥（P-081）：两台机的发布者可能同时推，后推者必被 "fetch first" 拒绝；
#   故第 2 次前先 fetch + rebase 到 origin/main（只动本地未推的 daily-retro 提交），再推。
echo "[RETRO-PUB] pushing to origin main"
PROXY=$(git config --get trae.proxy 2>/dev/null || true)
# HTTP/2 经代理时会在"对象上传完成"后假死：服务端已收到、客户端等不到回包，命令永久挂住
# （2026-12-10 ITLT095 实测，两次同点卡死）。强制 HTTP/1.1 ＋ 低速 30s 主动失败，避免挂死。P-085
PUSH_OPTS="-c http.version=HTTP/1.1 -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30"
attempt=0
pushed=0
rebase_failed=0
while [ "$attempt" -lt 2 ]; do
  attempt=$((attempt + 1))
  if [ "$attempt" -eq 2 ]; then
    # fetch 必须与 push 同源降级：直连失败的机器上裸 fetch 也会失败，
    # 于是 rebase 不生效、push 必被 "fetch first" 拒绝——P-081 的重试在直连不通时形同失效（P-091）
    fetch_ok=0
    git fetch --quiet origin main 2>/dev/null && fetch_ok=1
    if [ "$fetch_ok" -ne 1 ] && [ -n "$PROXY" ]; then
      echo "[RETRO-PUB] direct fetch failed; retrying fetch via proxy"
      GIT_TERMINAL_PROMPT=0 git $PUSH_OPTS -c http.proxy="$PROXY" fetch --quiet origin main 2>/dev/null && fetch_ok=1
    fi
    if [ "$fetch_ok" -eq 1 ]; then
      if git rebase --quiet origin/main >/dev/null 2>&1; then
        echo "[RETRO-PUB] rebased onto origin/main before retry"
      else
        git rebase --abort >/dev/null 2>&1 || true
        echo "[RETRO-PUB] rebase conflict on retry; aborting (local commit kept)"
        rebase_failed=1
        break
      fi
    else
      echo "[RETRO-PUB] fetch before retry failed on both routes; pushing anyway"
    fi
    echo "[RETRO-PUB] retry attempt $attempt"
  fi
  if [ "$attempt" -eq 2 ] && [ -n "$PROXY" ]; then
    echo "[RETRO-PUB] using proxy $PROXY"
    GIT_TERMINAL_PROMPT=0 git $PUSH_OPTS -c http.proxy="$PROXY" push --no-verify origin main
    push_rc=$?
  else
    GIT_TERMINAL_PROMPT=0 git $PUSH_OPTS push --no-verify origin main
    push_rc=$?
  fi
  if [ "$push_rc" -eq 0 ]; then
    pushed=1
    break
  fi
  if [ "$attempt" -lt 2 ]; then
    echo "[RETRO-PUB] push attempt $attempt failed, retrying once"
    sleep 3
  fi
done

if [ "$pushed" -ne 1 ]; then
  if [ "$rebase_failed" -eq 1 ]; then
    echo "[RETRO-PUB] NOT PUBLISHED: rebase conflict with origin/main（本地提交已保留，需人工处理）"
  fi
  echo "[RETRO-PUB] NOT PUBLISHED: git push origin main failed (attempts=$attempt, max 1 retry)"
  echo "[RETRO-PUB] the report must record: NOT PUBLISHED"
  exit 3
fi

# ---------------- 10) 回读核对 ahead ----------------
# 以 origin/main 为基准：推送成功后 git 会更新该引用；原先用 FETCH_HEAD 会在无 fetch 时取到旧值，
# 导致"已推送却报未确认"（2026-12-10 ITLT088 实测，P-084）。
ahead=""
sb=$(git status -sb 2>/dev/null | head -1)
case "$sb" in
  '## '*) ahead=$(printf '%s' "$sb" | sed -n 's/.*ahead \([0-9][0-9]*\).*/\1/p') ;;
esac
if [ -z "$ahead" ]; then
  if git rev-parse --verify -q origin/main >/dev/null 2>&1; then
    ahead=$(git rev-list --count origin/main..HEAD 2>/dev/null) || ahead=""
  fi
fi

if [ "$ahead" = "0" ]; then
  echo "[RETRO-PUB] push verified: ahead of origin/main = 0"
else
  echo "[RETRO-PUB] pushed but could not confirm ahead=0; treat as unconfirmed"
fi

# ---------------- 11) 成功 ----------------
short=$(git rev-parse --short HEAD 2>/dev/null) || short="unknown"
echo "[RETRO-PUB] PASS $TARGET $short"
exit 0
