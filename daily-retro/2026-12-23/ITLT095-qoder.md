# 每日复盘 2026-12-23 ITLT095-qoder

- 日期：2026-12-23（复盘对象日＝执行时刻的上海时区昨天；执行时刻 2026-12-24 00:43:01 +08:00，**不在** README 所述 00:05～00:40 凌晨自动窗口内，超出窗口 3 分钟；按用户指令不传 `--date`，用脚本默认「昨天」）
- 机器：ITLT095
- Agent：qoder
- 基线 commit：11d658f（步骤 1 `git pull --ff-only origin main` 成功，Fast-forward 8585bef..11d658f；`git rev-parse --short HEAD` 回显 11d658f；自检回执「本地 HEAD：11d658f」「远端 main：11d658f｜落后 0｜领先 0」）
- 近 24h 提交数：3（`git log --since='24 hours ago' --oneline | wc -l` 回显 3，清单为 11d658f / 58c8e02 / 8585bef）；复盘对象日 2026-12-23 全天亦为 3（8585bef / ac096b5 / b8614fc）。两值相等但集合不同：24h 窗口（2026-12-23 00:43 之后）含 2026-12-24 凌晨 2 条、不含 2026-12-23 凌晨 2 条；对象日口径相反。
- 根因聚类：
  1. 复盘对象日全天 3 条提交全部为复盘发布提交（8585bef / ac096b5 / b8614fc），改动文件全部落在 `daily-retro/` 下，无 `rules/`、`scripts/`、`docs/`、`AGENTS.md`、`PITFALLS.md` 的实质演进。
  2. 台账与交接滞后（存量）：自检回执「落库缺口（台账无记录）：2026-12-22、2026-12-21、2026-12-20、2026-12-19、2026-12-18」，共 5 天（上一轮 4 天）；「交接快照距今 20 个提交」「CURRENT 落后 HEAD 20 个提交」，上一轮两值均为 17，本轮各扩大 3。台账实际最后一行本轮已取证为 `RETRO 2026-12-17`，与上一轮相同。
  3. 覆盖锚失真（存量，连续第五轮未清算）：自检回执「2026-12-10 行覆盖锚 sha 无效（git cat-file -e 失败）：9362f84」。本轮实测 `git cat-file -e 9362f84` 回显 `fatal: Not a valid object name 9362f84`、退出码 128；本轮仅取证，未改 `docs/`。
  4. 期限告警天数仍受 TZ 早一日影响（连续第四轮同型）：本轮自检回执为 ADR-023 / ADR-024 的 2026-12-21 项「已过期 2 天」、ADR-026 的 2026-12-06 项「已过期 17 天」与 2026-12-21 项「已过期 2 天」、ADR-030 / ADR-033 的 2026-12-31 项「剩 8 天」。本轮复验根因：`scripts/session_start_check.sh` 第 133 行 `today=$(TZ=Asia/Shanghai date +%Y-%m-%d 2>/dev/null || date +%Y-%m-%d)`；本机实测 `TZ=Asia/Shanghai date +%Y-%m-%d` 回显 2026-12-23（＝UTC 日期），而无 TZ 前缀的 `date +%Y-%m-%d` 回显 2026-12-24（＝上海日期）⇒ TZ 前缀被静默忽略并回落 UTC（P-082 同一机理），脚本「今天」早一天。按上海口径，告警天数各应加 1（3 天 / 18 天 / 3 天 / 剩 7 天）。属 `scripts/` 域，本轮只登记不改。
  5. 缺口清单同受 TZ 早一日影响：`scripts/retro_pending_check.sh` 第 44 / 56 / 57 / 68 行本轮取证仍使用 `TZ=Asia/Shanghai date`（行号与上一轮一致），窗口起点为「今天减 1 天」＝2026-12-22；上海口径今天为 2026-12-24，起点应为 2026-12-23。台账最后一行实为 2026-12-17（已取证），故上海口径下 2026-12-18～2026-12-23 连续 6 天无记录，自检只报出 5 天（12-18～12-22），**2026-12-23 的缺口未被检出**。
  6. 本地门禁未启用：`core.hooksPath` 未设为 `.githooks`，pre-commit 的 R-002/R-003 不触发（自检判 `[WARN]`，验证型 Agent 不装 hook 属合法状态，本轮只申报不配置）。
  7. 自检回执「工作区有未提交改动：pull --ff-only 可能失败，先确认这些改动的归属」；工作区确有 2 项他人未跟踪报告（2026-12-23 的 ITLT095-dsh / ITLT095-trae），步骤 1 快进仍一次成功。
  8. 发布守卫作用域是「目录外拒绝」而非「目录内提示」：`scripts/retro_publish.sh` 对 `daily-retro` 整目录暂存，上述 2 项他人未跟踪报告将随本轮发布一并进入提交（与上一轮同型，属守卫设计边界，非缺陷）。
  9. 网络路径：步骤 1 / 步骤 2 均一次通过，未触发代理降级。预取回执为「预取：上次成功｜2026-12-23 06:03:36 OK HEAD=1d7a064 ahead=0 behind=0 origin/main=ac096b5」——该行与上一轮逐字相同（本轮 pull 前本地为 8585bef、pull 后为 11d658f，说明预取回执未随本轮刷新），且行内 `ahead=0 behind=0` 与 `HEAD=1d7a064` / `origin/main=ac096b5` 自相矛盾。预取脚本的比较基准连续第二轮未取证，登记为待确认。
  10. README 记载的日期计算命令在本机当前 shell 不可用（连续第四轮）：`sh -c '...'` 形式回显 `command not found`、退出码 127；不经 `-c` 直接执行同一算式回显 2026-12-23、退出码 0。结果与脚本默认「昨天」口径一致（`scripts/retro_publish.sh` 第 166 行 `date -u -d "@$((now_epoch + 28800 - 86400))" +%F`，本轮已取证），但命令形式与 README 记载不符。
  11. 本轮目标目录 `daily-retro/2026-12-23/` 写前已存在 4 份报告（ITLT088-doubao / ITLT088-workbuddy 已入库；ITLT095-dsh / ITLT095-trae 未跟踪），无 `ITLT095-qoder.md`，本轮为新增、未覆盖任何既有报告。本轮仅登记目录清单事实，不引用他人报告内容充当事实（P-083）。
- 建议机制：
  1. `scripts/session_start_check.sh:133` 与 `scripts/retro_pending_check.sh:44/56/57/68` 的 TZ 早一日问题，建议由写入口按 P-082 既有 epoch 偏移写法统一修订；修订前，期限天数与缺口清单均需按「早一日」人工校正。本轮不改 `scripts/`。
  2. 缺口清单修订后应显示 6 天（2026-12-18～2026-12-23）；建议写入口补写 RETRO-LOG 2026-12-18～2026-12-23 各行并带本仓可校验的覆盖锚。
  3. 覆盖锚 9362f84 指向沙箱侧提交、本仓无此对象：建议写入口把该行锚改为本仓可校验 sha，或按 ADR-034 标注豁免；验证型 Agent 不改 `docs/`。
  4. CURRENT / 交接快照落后 20 个提交（较上一轮 +3）：建议发布后机械打印「RETRO-LOG 最近一行日期 + CURRENT 距 HEAD 提交数」。上一轮已提同类建议，本轮仍未取得采纳证据。
  5. 预取回执 `ahead=0 behind=0` 与 `HEAD≠origin/main` 并存、且回执整行未随本轮刷新：建议写入口核对预取脚本的比较基准与刷新时机。
  6. README「日期口径」段的 `sh -c` 写法在本机回显 127（连续第四轮）：建议写入口核对并修订，验证型 Agent 不改 `README.md`。
- 未闭环项：
  1. RETRO-LOG 落库缺口：自检回执列 2026-12-22、2026-12-21、2026-12-20、2026-12-19、2026-12-18；按上海口径实际为 2026-12-18～2026-12-23 共 6 天（台账最后一行 `RETRO 2026-12-17`，已取证）。
  2. RETRO-LOG 2026-12-10 行覆盖锚 sha 无效：9362f84（本轮实测 `git cat-file -e` 退出码 128），连续第五轮未清算。
  3. 期限告警：ADR-023 / ADR-024 的 2026-12-21 项、ADR-026 的 2026-12-06 与 2026-12-21 项、ADR-030 / ADR-033 的 2026-12-31 项；回执天数因 TZ 早一日而失真，状态均未更新。
  4. `core.hooksPath` 未设为 `.githooks`，本地 pre-commit lint 不触发（自检判 `[WARN]`，不阻断）。
  5. CURRENT 落后 HEAD 20 个提交，交接快照 971c019 距今 20 个提交，本轮未处理，仅登记现状。
  6. `daily-retro/` 下 2 项他人未跟踪报告文件（2026-12-23 的 ITLT095-dsh / ITLT095-trae）本轮未处理，仅登记现状；按发布守卫设计，它们将随本轮发布一并进入提交。
  7. README「日期口径」段的 `sh -c` 计算命令在本机回显 127，本轮未改 `README.md`。
  8. 预取回执 ahead/behind 口径存疑且整行未刷新（见根因聚类第 9 条），本轮未取证其计算方式。
- 是否已发布：本文件在发布前落盘，故不预写「已发布」；发布成败以步骤 5 `sh scripts/retro_publish.sh --machine ITLT095 --agent qoder` 的退出码为准（0＝已发布，3＝未发布）。未取得该脚本回执前，不得视为已发布。

## 执行记录（命令与输出成对原样粘贴）

（说明：本轮各命令输出块末尾另有一行 `Shell cwd was reset to D:\morluto-rea`，为执行环境的目录复位提示，非 git 命令输出，原样保留记录。）

### 步骤 1-a

命令：

```bash
cd /d/TRAE-project && git pull --ff-only origin main 2>&1; echo "EXIT=$?"
```

输出：

```text
From https://github.com/douzichen/TRAE-project
 * branch            main       -> FETCH_HEAD
   8585bef..11d658f  main       -> origin/main
Updating 8585bef..11d658f
Fast-forward
 daily-retro/2026-12-23/ITLT088-doubao.md    |  70 ++++++++++
 daily-retro/2026-12-23/ITLT088-workbuddy.md | 195 ++++++++++++++++++++++++++++
 2 files changed, 265 insertions(+)
 create mode 100644 daily-retro/2026-12-23/ITLT088-doubao.md
 create mode 100644 daily-retro/2026-12-23/ITLT088-workbuddy.md
EXIT=0
```

无 diverging，故未执行备份分支与 rebase。

### 步骤 1-b

命令：

```bash
cd /d/TRAE-project && git rev-parse --short HEAD 2>&1; echo "EXIT=$?"
```

输出：

```text
11d658f
EXIT=0
```

### 步骤 2

命令：

```bash
cd /d/TRAE-project && GIT_TERMINAL_PROMPT=0 git push --dry-run origin main 2>&1; echo "EXIT=$?"
```

输出：

```text
Everything up-to-date
EXIT=0
```

### 步骤 3：session_start_check.sh 输出（整段原样）

命令：

```bash
cd /d/TRAE-project && sh scripts/session_start_check.sh 2>&1; echo "EXIT=$?"
```

输出：

```text
[SESSION] 仓库根：D:/TRAE-project
[SESSION] 解释器：/usr/bin/bash（bash 5.3.20(1)-release）
[SESSION] 存在：AGENTS.md
[SESSION] 存在：rules/00-core.md
[SESSION] 存在：rules/01-user-profile.md
[SESSION] 存在：rules/02-intake-and-dod.md
[SESSION] 当前分支：main
[SESSION] 工作区有未提交改动：pull --ff-only 可能失败，先确认这些改动的归属
[SESSION] hooksPath 未设为 .githooks：本地门禁不会自动运行（验证型 Agent 未装 hook 属合法状态；维护者主会话须先 git config core.hooksPath .githooks）
[SESSION] 预取：上次成功｜2026-12-23 06:03:36 OK HEAD=1d7a064 ahead=0 behind=0 origin/main=ac096b5
[SESSION] 本地 HEAD：11d658f
[SESSION] 远端 main：11d658f｜落后 0｜领先 0
[SESSION] 交接快照：971c019 docs(handoff): CURRENT 收口更新至写入口 HEAD=e30c992（任务1~4 收口＋BACKUP-SPEC 按未能取证处置）
[SESSION] 交接快照距今 20 个提交（仅供参考：快照按交付更新，不构成失败）
[SESSION] CURRENT.md 已 >2 天未更新，以 git log 为准（ADR-013）
[SESSION] CURRENT 落后 HEAD 20 个提交
[SESSION] 金丝雀可见：CANARY-TRAE-7F3A9C（首条回复须复述；仅证明副本内容，不证明宿主加载）
[RETRO] 回看 7 天（Asia/Shanghai），判定依据：docs/handoff/RETRO-LOG.md（暂存区（index）内容）
[RETRO] 覆盖锚门槛（ADR-034）：2026-11-26 起的 RETRO 行须以（覆盖至 <sha7>）结尾，sha 经 git cat-file -e 校验；此前旧行豁免不追溯
[RETRO] 落库缺口（台账无记录）：
  - 2026-12-22
  - 2026-12-21
  - 2026-12-20
  - 2026-12-19
  - 2026-12-18
[RETRO] 覆盖锚缺失/无效（≥ 2026-11-26 行，ADR-034）：

  - 2026-12-10 行覆盖锚 sha 无效（git cat-file -e 失败）：9362f84
[RETRO] 处置：按 schedules「执行后验证」当日补跑，补写 PITFALLS/CURRENT 后在 docs/handoff/RETRO-LOG.md 追加带覆盖锚的 RETRO 行，再提交推送
[RETRO] 说明：本检测只见台账，不见会话；无记录≠一定漏跑，但必须补齐记录才能消除缺口
[RETRO] 告警模式（未设 ENFORCE）：恒退 0，仅提示不阻断
[SESSION] 期限告警：ADR-023-rulebase-evolution-mechanisms.md 2026-12-21 已过期 2 天，须处理并更新 ADR 状态（状态更新后告警才消失）
[SESSION] 期限告警：ADR-024-external-agent-instruction-observation.md 2026-12-21 已过期 2 天，须处理并更新 ADR 状态（状态更新后告警才消失）
[SESSION] 期限告警：ADR-026-nine-item-rulings-deadline-desensitization.md 2026-12-06 已过期 17 天，须处理并更新 ADR 状态（状态更新后告警才消失）
[SESSION] 期限告警：ADR-026-nine-item-rulings-deadline-desensitization.md 2026-12-21 已过期 2 天，须处理并更新 ADR 状态（状态更新后告警才消失）
[SESSION] 期限告警：ADR-030-version-identity-and-external-drafts.md 2026-12-31 剩 8 天，须按期执行（复审/首扫/到期项）
[SESSION] 期限告警：ADR-033-precipitation-dispatch-and-mirror.md 2026-12-31 剩 8 天，须按期执行（复审/首扫/到期项）
[SESSION][WARN] core.hooksPath=未设置，.githooks 未启用——pre-commit 的 lint（R-002/R-003）不会触发
          修正：git config core.hooksPath .githooks （只读 Agent 不配置，只需在报告中申报该值）
[SESSION] 自检通过：可以开工（本次未改工作区）
[SESSION]--- R-004 [warn] 实验台账必填与预测不可改 ---
[SESSION][LINT] error 命中 0 条｜warn 命中 0 条
EXIT=0
```

### 日期口径取证（两次尝试，全部原样）

命令（第 1 次，README 记载的 `sh -c` 形式）：

```bash
sh -c 'now=$(date +%s); date -u -d "@$((now+28800-86400))" +%F' 2>&1; echo "EXIT=$?"
```

输出：

```text
/usr/bin/bash: line 1: now=$(date +%s); date -u -d "@$((now+28800-86400))" +%F: command not found
EXIT=127
```

命令（第 2 次，不经 `-c`，直接执行同一算式）：

```bash
now=$(date +%s); date -u -d "@$((now+28800-86400))" +%F 2>&1; echo "EXIT=$?"
```

输出：

```text
2026-12-23
EXIT=0
```

复盘对象日＝2026-12-23，与发布脚本默认「昨天」口径一致。

### 提交统计与复盘日改动文件取证

命令：

```bash
cd /d/TRAE-project && echo "=== 当前上海时间 ===" && now=$(date +%s) && date -u -d "@$((now+28800))" "+%F %T +08:00" && echo "=== git log 2026-12-23（上海） ===" && git log --since="2026-12-23 00:00:00 +0800" --until="2026-12-23 23:59:59 +0800" --pretty=format:"%h|%ad|%an|%s" --date=format:"%Y-%m-%d %H:%M:%S %z" && echo "" && echo "=== count 2026-12-23 ===" && git log --since="2026-12-23 00:00:00 +0800" --until="2026-12-23 23:59:59 +0800" --oneline | wc -l && echo "=== count 近24h ===" && git log --since='24 hours ago' --oneline | wc -l && echo "=== 近24h 清单 ===" && git log --since='24 hours ago' --pretty=format:'%h %ad %s' --date=iso && echo "" && echo "=== HEAD ===" && git rev-parse --short HEAD && echo "=== 2026-12-23 提交改动文件 ===" && git log --since="2026-12-23 00:00:00 +0800" --until="2026-12-23 23:59:59 +0800" --name-only --pretty=format:"--- %h %s"; echo "---EXIT:$?---"
```

输出：

```text
=== 当前上海时间 ===
2026-12-24 00:43:01 +08:00
=== git log 2026-12-23（上海） ===
8585bef|2026-12-23 06:09:38 +0800|douzichen|docs(retro): ITLT095-qoder 2026-12-22 每日复盘
ac096b5|2026-12-23 00:13:05 +0800|douzichen|docs(retro): ITLT088-doubao 2026-12-22 每日复盘
b8614fc|2026-12-23 00:12:47 +0800|douzichen|docs(retro): ITLT088-doubao 2026-12-22 每日复盘
=== count 2026-12-23 ===
3
=== count 近24h ===
3
=== 近24h 清单 ===
11d658f 2026-12-24 00:13:09 +0800 docs(retro): ITLT088-doubao 2026-12-23 每日复盘
58c8e02 2026-12-24 00:12:51 +0800 docs(retro): ITLT088-doubao 2026-12-23 每日复盘
8585bef 2026-12-23 06:09:38 +0800 docs(retro): ITLT095-qoder 2026-12-22 每日复盘
=== HEAD ===
11d658f
=== 2026-12-23 提交改动文件 ===
--- 8585bef docs(retro): ITLT095-qoder 2026-12-22 每日复盘
daily-retro/2026-12-22/ITLT095-dsh.md
daily-retro/2026-12-22/ITLT095-qoder.md
daily-retro/2026-12-22/ITLT095-trae.md
daily-retro/2026-12-22/ITLT095-workbuddy.md

--- ac096b5 docs(retro): ITLT088-doubao 2026-12-22 每日复盘
daily-retro/2026-12-22/ITLT088-doubao.md

--- b8614fc docs(retro): ITLT088-doubao 2026-12-22 每日复盘
daily-retro/2026-12-22/ITLT088-doubao.md
daily-retro/2026-12-22/ITLT088-workbuddy.md
---EXIT:0---
```

### TZ 早一日取证（根因聚类第 4、5 条依据）

命令：

```bash
echo "=== TZ=Asia/Shanghai date +%Y-%m-%d ==="; TZ=Asia/Shanghai date +%Y-%m-%d 2>&1; echo "=== date +%Y-%m-%d（本机默认） ==="; date +%Y-%m-%d 2>&1; echo "=== date -u +%F（UTC） ==="; date -u +%F 2>&1; echo "=== 上海当前时刻（+8 偏移） ==="; now=$(date +%s); date -u -d "@$((now+28800))" "+%F %T" 2>&1; echo "---EXIT:$?---"
```

输出：

```text
=== TZ=Asia/Shanghai date +%Y-%m-%d ===
2026-12-23
=== date +%Y-%m-%d（本机默认） ===
2026-12-24
=== date -u +%F（UTC） ===
2026-12-23
=== 上海当前时刻（+8 偏移） ===
2026-12-24 00:43:08
---EXIT:0---
```

脚本位置取证（只读查看，未改动 `scripts/`）：

命令：

```bash
cd /d/TRAE-project && echo "=== session_start_check.sh 中 TZ 用法 ===" && grep -n "TZ=Asia/Shanghai" scripts/session_start_check.sh 2>&1; echo "=== retro_pending_check.sh 中 TZ 用法 ===" && grep -n "TZ=Asia/Shanghai" scripts/retro_pending_check.sh 2>&1; echo "---EXIT:$?---"
```

输出：

```text
=== session_start_check.sh 中 TZ 用法 ===
133:today=$(TZ=Asia/Shanghai date +%Y-%m-%d 2>/dev/null || date +%Y-%m-%d)
=== retro_pending_check.sh 中 TZ 用法 ===
44:if ! TZ=Asia/Shanghai date -d '-1 day' +%Y-%m-%d >/dev/null 2>&1; then
56:if [ -n "$last" ] && TZ=Asia/Shanghai date -d "$last" +%s >/dev/null 2>&1; then
57:  gd=$(( ( $(TZ=Asia/Shanghai date +%s) - $(TZ=Asia/Shanghai date -d "$last" +%s) ) / 86400 ))
68:  d=$(TZ=Asia/Shanghai date -d "-$i day" +%Y-%m-%d 2>/dev/null)
---EXIT:0---
```

### 台账最近 RETRO 行取证

命令：

```bash
cd /d/TRAE-project && echo "=== 暂存区 RETRO-LOG 最近 RETRO 行 ===" && git show :docs/handoff/RETRO-LOG.md 2>&1 | grep '^RETRO ' | tail -4; echo "---EXIT:$?---"; echo "=== 覆盖锚 9362f84 复验 ==="; git cat-file -e 9362f84 2>&1; echo "CATFILE_EXIT=$?"
```

输出：

```text
=== 暂存区 RETRO-LOG 最近 RETRO 行 ===
RETRO 2026-12-14 三笔｜ITLT088-doubao 12-13 复盘两笔＋ITLT095-qoder 12-13 复盘一笔；报告入 daily-retro/2026-12-14/（2 份）；台账缺口增至三行（覆盖至 7f4b325）
RETRO 2026-12-15 两笔｜ITLT088-doubao 12-14 复盘两笔；报告入 daily-retro/2026-12-15/（2 份）；台账缺口增至四行；报告提及 git 不在本机 PATH、改用 PortableGit 1.3.0 全路径（覆盖至 a24ff6d）
RETRO 2026-12-16 八笔｜主线：ADR-044～047 落地（写目标登记、术语口径、批准与评审分离、写入口移交 trae@ITLT095）＋rules/04「写入口移交」段＋target_path_check/terms_check/R-007＋P-087～P-101 入库；另 ITLT088-doubao 12-15 复盘两笔；报告入 daily-retro/2026-12-16/（2 份）（覆盖至 21fb48a）
RETRO 2026-12-17 两笔｜ITLT088-doubao 12-16 复盘入库（同题两笔）；设备侧当日亦仅此两笔，daily-retro/2026-12-17/ 目录不存在（当日无报告落库，未能取证）（覆盖至 fc25e14）
---EXIT:0---
=== 覆盖锚 9362f84 复验 ===
fatal: Not a valid object name 9362f84
CATFILE_EXIT=128
```

台账最后一行日期为 2026-12-17，与自检回执列出的缺口起点 2026-12-18 一致。

### 工作区清单与发布脚本默认日期口径（写本文件之前）

命令：

```bash
cd /d/TRAE-project && git status --porcelain 2>&1; echo "STATUS_EXIT=$?"; echo "=== 目标目录既有文件 ==="; ls -1 daily-retro/2026-12-23 2>&1; echo "LS_EXIT=$?"; echo "=== retro_publish.sh 默认日期算法 ==="; grep -n "28800\|86400\|YESTERDAY\|--date" scripts/retro_publish.sh 2>&1 | head -30; echo "GREP_EXIT=$?"
```

输出：

```text
?? daily-retro/2026-12-23/ITLT095-dsh.md
?? daily-retro/2026-12-23/ITLT095-trae.md
STATUS_EXIT=0
=== 目标目录既有文件 ===
ITLT088-doubao.md
ITLT088-workbuddy.md
ITLT095-dsh.md
ITLT095-trae.md
LS_EXIT=0
=== retro_publish.sh 默认日期算法 ===
10:#                               [--date YYYY-MM-DD] [--dry-run] [--self-test]
27:USAGE="usage: sh scripts/retro_publish.sh --machine <ITLT088|ITLT095> --agent <codex|doubao|qianwen|workbuddy|qoder|dsh|trae> [--date YYYY-MM-DD] [--dry-run] [--self-test]"
46:    --date)
47:      [ $# -ge 2 ] || { echo "[RETRO-PUB] --date requires a value"; echo "$USAGE"; exit 1; }
108:  selftest_run 4 "report file missing" --machine ITLT088 --agent doubao --date 2026-01-01 --dry-run
116:  selftest_run 2 "change outside daily-retro" --machine ITLT088 --agent doubao --date 2026-01-01 --dry-run
120:  selftest_run 0 "valid report with --dry-run" --machine ITLT088 --agent doubao --date 2026-01-01 --dry-run
163:      echo "[RETRO-PUB] cannot read epoch time; pass --date YYYY-MM-DD explicitly"
166:  if ! DATE=$(date -u -d "@$((now_epoch + 28800 - 86400))" +%F 2>/dev/null); then
167:    echo "[RETRO-PUB] this date(1) does not support -d; pass --date YYYY-MM-DD explicitly"
174:  *) echo "[RETRO-PUB] invalid --date: $DATE (expected YYYY-MM-DD)"; exit 1 ;;
GREP_EXIT=0
```

本轮只新增 `daily-retro/2026-12-23/ITLT095-qoder.md`（写前该目录无同名文件，未覆盖任何既有报告）；`rules/`、`scripts/`、`docs/`、`AGENTS.md`、`PITFALLS.md` 一律未改动。
