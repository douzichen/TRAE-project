#!/bin/sh
# 新窗口开工自检（只读工作区，不 pull、不改任何文件）
# 依据：ADR-014（自检脚本）、ADR-019（开工强制握手）；坑账本 P-016（无自动注入）、P-018（副本落后被当权威）
# 用法：新会话第一条命令 `sh scripts/session_start_check.sh`，把输出整段贴进交付 D-5
# 退出码：0=可开工；1=需处理（缺文件/金丝雀缺失）；2=无法核对远端（网络或凭据）；3=版本落后（开工强制握手：先 git pull --ff-only origin main 再开工）
# 说明：fetch 只更新 .git 内的远端引用，不改工作区；本脚本不自动 pull。

root=$(git rev-parse --show-toplevel 2>/dev/null)
if [ -z "$root" ]; then
  echo "[SESSION] 失败：当前目录不在 git 仓库内（$(pwd)）"
  echo "[SESSION] 处理：先 clone 同源仓库再重跑；不要在空目录或旧副本上宣布“规则不存在”（P-018）"
  exit 1
fi
cd "$root" || exit 1
echo "[SESSION] 仓库根：$root"
echo "[SESSION] 解释器：$(command -v bash 2>/dev/null || command -v sh)（bash ${BASH_VERSION:-版本未知}）"
state=0

# 1) 必读文件存在性（15 不属启动必读，见 rules/12）
for f in AGENTS.md rules/00-core.md rules/01-user-profile.md rules/02-intake-and-dod.md; do
  if [ -f "$f" ]; then
    echo "[SESSION] 存在：$f"
  else
    echo "[SESSION] 缺失：$f"
    state=1
  fi
done

# 2) 分支与工作区状态（影响 pull --ff-only 能否成功）
branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
echo "[SESSION] 当前分支：$branch"
if [ "$branch" != "main" ]; then
  echo "[SESSION] 提示：不在 main 上；规则以 main 为权威，先确认是否读错分支"
fi
if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
  echo "[SESSION] 工作区有未提交改动：pull --ff-only 可能失败，先确认这些改动的归属"
fi

# 2b) hooksPath 自检（ADR-021 决策②；原 3b，前移见 P-077）：只告警、不改退出码——验证型 Agent 未装 hook 属合法状态
hooks_path=$(git config core.hooksPath 2>/dev/null)
if [ "$hooks_path" != ".githooks" ]; then
  echo "[SESSION] hooksPath 未设为 .githooks：本地门禁不会自动运行（验证型 Agent 未装 hook 属合法状态；维护者主会话须先 git config core.hooksPath .githooks）"
fi

# 2c) 每日预取产物（ADR-042／P-076；原 3c，前移见 P-077）：只报上次日志末行，不改退出码
# 起因：预取任务每天自动跑，但"看日志"这一步没人做；挂到开工自检上，避免靠人记得（P-076）
# 为何前移：原位置在版本核对之后，副本落后时 exit 3 早退会跳过本块——最需要看预取状态的机器反而看不到（P-077）
prefetch_log="$(git rev-parse --git-dir 2>/dev/null)/prefetch.log"
if [ -f "$prefetch_log" ]; then
  pline=$(tail -1 "$prefetch_log" 2>/dev/null)
  case "$pline" in
    *" OK "*|*" RETRY-OK "*) echo "[SESSION] 预取：上次成功｜$pline" ;;
    *FAIL*)              echo "[SESSION] 预取：上次失败（不阻断，引用可能陈旧）｜$pline" ;;
    *)                   echo "[SESSION] 预取：末行无法识别｜$pline" ;;
  esac
else
  echo "[SESSION] 预取：本副本未启用每日预取（无 .git/prefetch.log，见 docs/SYNC-AUTOMATION.md）；落后数只由本次 fetch 决定"
fi

# 3) 版本核对：用 FETCH_HEAD 而不依赖本地 origin/main 引用（无 refspec 时不会更新）
head_short=$(git rev-parse --short HEAD 2>/dev/null)
echo "[SESSION] 本地 HEAD：$head_short"
# R-004 实验台账（warn 级）：会话启动产出一次证据，避免台账"有规则无触发"（E-002、P-061）
# 定义成函数并在 exit 3（版本落后）早退前也执行：落后副本同样要留观测记录（P-061 修复）
run_r004() {
  if [ -f scripts/lint_runner.sh ]; then
    sh scripts/lint_runner.sh --rule R-004 2>&1 | sed 's/^/[SESSION]/'
  fi
}
fetched_ok=0
if GIT_TERMINAL_PROMPT=0 git fetch --quiet origin main 2>/dev/null; then
  fetched_ok=1
  remote_short=$(git rev-parse --short FETCH_HEAD 2>/dev/null)
  behind=$(git rev-list --count HEAD..FETCH_HEAD 2>/dev/null)
  ahead=$(git rev-list --count FETCH_HEAD..HEAD 2>/dev/null)
  echo "[SESSION] 远端 main：$remote_short｜落后 $behind｜领先 $ahead"
  if [ "$behind" != "0" ]; then
    # 落后即早退给出唯一动作；拉取后重跑本脚本补全交接快照与金丝雀检查
    echo "[SESSION] 本地落后远端 $behind 个提交：先 git pull --ff-only origin main 再开工（开工强制握手，ADR-019）"
    echo "[SESSION] 用户要求锁定版本时，在交付声明「落后 $behind、按用户指令锁定」"
    run_r004
    exit 3
  fi
  if [ "$ahead" != "0" ]; then
    echo "[SESSION] 结论：本地领先远端，属分叉；ff-only 不适用，先确认这些提交是否应推送"
  fi
else
  echo "[SESSION] 无法核对远端（网络或凭据失败）：不得宣称“已是最新”"
  echo "[SESSION] 处理：检查网络/凭据后重跑；离线时在交付里声明“未核对远端版本”"
  state=2
fi

# 4) 交接快照
if [ -f docs/handoff/CURRENT.md ]; then
  last=$(git log -1 --format='%h %s' -- docs/handoff/CURRENT.md 2>/dev/null)
  if [ -z "$last" ]; then
    echo "[SESSION] 交接快照存在但未入库（untracked）：可能过期，先确认是否本机临时产物"
  else
    last_full=$(git log -1 --format='%H' -- docs/handoff/CURRENT.md 2>/dev/null)
    n_since=$(git rev-list --count "$last_full..HEAD" 2>/dev/null)
    echo "[SESSION] 交接快照：$last"
    echo "[SESSION] 交接快照距今 ${n_since} 个提交（仅供参考：快照按交付更新，不构成失败）"
    # [ADR-013] CURRENT 新鲜度告警（非阻断：不改 state、不改退出码）
    last_ct=$(git log -1 --format=%ct -- docs/handoff/CURRENT.md 2>/dev/null)
    now_ct=$(date +%s)
    case "$last_ct" in
      ''|*[!0-9]*) ;;
      *)
        if [ $((now_ct - last_ct)) -gt 172800 ]; then
          echo "[SESSION] CURRENT.md 已 >2 天未更新，以 git log 为准（ADR-013）"
        fi
        if [ "$fetched_ok" = 1 ] && [ "$n_since" -gt 5 ]; then
          echo "[SESSION] CURRENT 落后 HEAD ${n_since} 个提交"
        fi ;;
    esac
  fi
else
  echo "[SESSION] 无交接快照：交付中声明“无交接快照，仅依据仓库与 git log 作答”"
fi

# 5) 金丝雀（只证明副本内容，不证明宿主已加载规则，见 ADR-011）
if grep -q 'CANARY-TRAE-7F3A9C' AGENTS.md 2>/dev/null; then
  echo "[SESSION] 金丝雀可见：CANARY-TRAE-7F3A9C（首条回复须复述；仅证明副本内容，不证明宿主加载）"
else
  echo "[SESSION] 金丝雀缺失：副本可能被改或过旧，首行写「未确认加载：含规则库」"
  state=1
fi

# [ADR-025] 复盘落库缺口告警（非阻断：不改 state、不影响退出码）
sh scripts/retro_pending_check.sh 7 2>/dev/null || true

# [ADR-026] ADR 试用期/复审期限告警（非阻断：日期取自 ADR 正文，不在脚本里硬编码，防双源漂移）
today=$(TZ=Asia/Shanghai date +%Y-%m-%d 2>/dev/null || date +%Y-%m-%d)
if [ -d docs/adr ]; then
  grep -HoE '(试用期至|有效期至|复审|到期|截止)[^0-9]*20[0-9]{2}-[0-9]{2}-[0-9]{2}' docs/adr/ADR-*.md 2>/dev/null \
    | sed -E 's/^([^:]+):.*(20[0-9]{2}-[0-9]{2}-[0-9]{2}).*/\1 \2/' | sort -u \
    | while read -r f d; do
        days=$(awk -v a="$today" -v b="$d" '
          function jd(s, p,y,m,d) { split(s,p,"-"); y=p[1]+0; m=p[2]+0; d=p[3]+0
            if (m<=2) { y--; m+=12 }
            return 365*y+int(y/4)-int(y/100)+int(y/400)+int((153*(m-3)+2)/5)+d }
          BEGIN { print jd(b)-jd(a) }')
        src=$(basename "$f")
        if [ "$days" -lt 0 ]; then
          echo "[SESSION] 期限告警：$src $d 已过期 $((0 - days)) 天，须处理并更新 ADR 状态（状态更新后告警才消失）"
        elif [ "$days" -le 30 ]; then
          echo "[SESSION] 期限告警：$src $d 剩 $days 天，须按期执行（复审/首扫/到期项）"
        fi
      done
fi

# [ADR-035] 本地专属规则（.local-rules，正常流程不入库）完整性核对（非阻断：不改 state）
# 仅当本机存在本地规则入口时运行；告警模式恒退 0，不影响开工判定。
if ls .local-rules/ENTRY-IRON-*.md >/dev/null 2>&1; then
  sh scripts/local_rules_check.sh 2>/dev/null || true
fi

# [P-056] pre-commit 是否真的生效：core.hooksPath 未设时 lint 阻断静默失效（仅告警，不改 git config）
hp=$(git config --get core.hooksPath 2>/dev/null || true)
if [ "$hp" != ".githooks" ]; then
  echo "[SESSION][WARN] core.hooksPath=${hp:-未设置}，.githooks 未启用——pre-commit 的 lint（R-002/R-003）不会触发"
  echo "          修正：git config core.hooksPath .githooks （只读 Agent 不配置，只需在报告中申报该值）"
fi

case "$state" in
  0) echo "[SESSION] 自检通过：可以开工（本次未改工作区）" ;;
  1) echo "[SESSION] 自检未通过：按上面每条的“处理/结论”修正后重跑" ;;
  2) echo "[SESSION] 自检不完整：版本未核对，交付须声明" ;;
esac

run_r004
exit "$state"
