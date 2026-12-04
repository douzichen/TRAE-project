# 实验台账（可验证改进）

> 一实验一行，先写改前预测再动手；预测一经提交不可改，只补实测、改状态。
> 编号 E-001 起三位连续；指标类型∈比率/计数/布尔；状态∈进行中/已测/已放弃。
> 机器校验：`scripts/lint/R-004-experiment-ledger.sh`（ADR-039，首期 warn）；改 `scripts/`、`skills/`、`workflows/`、`rules/` 未登记即告警；误报时 `LINT_R004=off` 解除并同日登记 E 行。

| 编号 | 根因假设 | 改动(file:line) | 指标+基线 | 指标类型 | 改前预测 | 实测 | 环境 | 状态 | 关联 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| E-001 | 规则库只记结论不记改前预测，导致无法区分"经验证有效"与"事后合理化" | scripts/lint/R-004-experiment-ledger.sh;scripts/lint/registry.conf;rules/09-precipitation.md;docs/EXPERIMENTS.md;docs/LINT-REGISTRY.md;docs/adr/ADR-039-experiment-ledger.md;docs/adr/INDEX.md;docs/BACKLINKS.md;PITFALLS.md | R-004 warn 命中次数 / 基线 0 | 计数 | 上线 30 天内 R-004 至少命中 1 次；人工复核确认为错报的次数 ≤1 | 预测缺测量前提（无触发点/无复核人/无起点），DSH 复核判"伪定量"，首期无效，见 E-002 | Linux 沙箱 dash/bash；Git Bash 未测（晋升前必测） | 已放弃 | ADR-039、E-002 |
| E-002 | R-004 无自动触发点且预测缺测量前提（谁跑/何时/基线），台账无法产生证据 | scripts/session_start_check.sh;docs/EXPERIMENTS.md;rules/09-precipitation.md;docs/LINT-REGISTRY.md;docs/adr/ADR-039-experiment-ledger.md | R-004 warn 命中次数 / 基线 0 | 计数 | 接入 session_start_check 后 30 天内，每次会话产出 1 条 R-004 结论；期间 warn 命中 ≥1 次（缺行或缺字段任一）；误报 ≤1 次 | | Linux 沙箱 dash/bash（触发点：session_start_check；复核人：主审；起点 2026-12-02） | 进行中 | ADR-039、E-001 |
| E-003 | P-055 只把 `git ls-files` 合并为一次，未消除"每链接一次进程"；Windows 下 377 条链接仍达数百秒（DSH 两次挂起） | scripts/link_check.sh | link_check 单次耗时（秒）/ 基线：Git Bash 两次 240s 未完成 | 计数 | 改后 Git Bash ≤10s、Linux ≤2s；脚本内进程数 ≤10；死链/未暂存/本地专属三类负数仍 exit 1；BACKLINKS 与 HEAD 版本零差异（跑：主审，起点 2026-12-03，基线见 P-059） | Linux 0.024s 达标（改前 1.06s）；DSH Git Bash 实测 204.9s/负例 245.0s 未达 10s——分段定位：该机单进程开销约 14~20s（git ls-files 单次 24.0s/18.3s），182s≈13 个进程×单机开销，"≤10s"在该机属环境下限不可达，判据错在没把机器档位纳入（已测：Linux 达标、Git Bash 判据按原字面未达） | Windows Git Bash（DSH 设备）＋Linux 沙箱 | 已测 | P-055、P-059、E-006 |
| E-004 | 只读派发口径（不建行、只贴既有 E 行）只存在于派发提示词，未写入 S-004，模板角色混写会复发 | skills/S-004-rulebase-onboarding.md | 下轮只读派发反馈中 Q2「建行歧义」命中次数 / 基线 3（DSH 三轮反馈各报 1 次） | 计数 | 下轮只读派发反馈 Q2 建行歧义命中 0 次（跑：主审，起点 2026-12-03） | | Linux 沙箱（主会话；本行为"转录落库"自指批，行与改动同批提交，预测对下轮派发验证，如实注明） | 进行中 | ADR-039、P-060、E-002 |
| E-005 | R-001 只查最新提交、R-004 不验测量前提、叙述层数字声称无对账（P-060），用户裁决 4+1 项后批量落地 | scripts/lint/R-001-metrics-ledger.sh;scripts/lint/R-004-experiment-ledger.sh;scripts/lint/R-005-claim-diff-check.sh;scripts/lint/registry.conf;scripts/lint_runner.sh;scripts/metrics_collect.sh;scripts/session_start_check.sh;scripts/link_check.sh;.githooks/pre-push;docs/LINT-REGISTRY.md | 三规则自测用例数（11/18/10）与反方确认误报修复数 / 基线：反方 fixture 实证 9 个误报 | 计数 | 修复后 7 天内三规则在本仓日常运行累计误报 ≤1；DSH 机 LINK_TIMING=1 定位出 link_check >100s 的具体阶段（跑：主审＋DSH 复测，起点 2026-12-03） | 反方 9 项误报全部修复；本仓默认跑 warn 0；自测 39 例全绿；DSH 机分段计时待回填 | Linux 沙箱（起草与反方子 Agent 独立执行，主审裁定 9 项修复方案；本行与改动同批提交，如实注明） | 进行中 | P-060、P-061、ADR-038、ADR-039、E-002、E-003 |
| E-006 | link_check 剩余耗时来自进程数：DSH 机单进程 14~20s，13 个进程≈182s；继续压进程数至 7 个 | scripts/link_check.sh | 整脚本外部进程数与 DSH 机总耗时 / 基线：进程 13（含 3 次 git ls-files、sort、mv）；DSH 机 182.3s | 计数 | 改后外部进程 ≤7（LINK_TIMING 计时器除外）；Linux 全跑 ≤0.5s 且 BACKLINKS 与 HEAD 零差异；三类负例仍 exit 1；DSH 机全跑 ≤120s（跑：主审改后本机即测，DSH 复测回填，起点 2026-12-03） | 全部兑现：Linux 进程 7、84ms、零差异、三类负例 exit 1；DSH 机 3 次连跑 42.6s、112.4s、76.6s，中位数 76.63s ≤120s，负例 exit 1 且提示互异，末态干净（基线 0001c71）。注：本版计时标记为 4 阶段＋总计（派发口径误写"六阶段"，DSH 按实际输出照报）；DSH 机波动带宽（42~112s），后续该机计时以中位数为准 | Linux 沙箱＋Windows Git Bash（DSH 设备） | 已测 | P-059、E-003 |
| E-007 | 外部 CLI 存在"宿主注入版"与"全局安装版"共存时，rules/04 只规定通道优先级，未规定版本择一判据；注入版更省事但与身份核验冲突，Agent 易择优不择严 | rules/04-roles-and-dispatch.md | 同类冲突需主审介入裁定的次数 / 基线：1（千问 2026-12-04 首报 lark-cli 双版本） | 计数 | 改后 30 天内同类冲突由执行 Agent 按本条自行判定且结论正确（选可核验身份版）≥1 次，需主审介入 0 次；选用不可核验版本 0 次（跑：主审，起点 2026-12-04） | | Linux 沙箱 | 进行中 | P-062、ADR-031 |
| E-008 | S-004:74 要求交付附 `ls-remote` 前后快照，rules/04 要求同一失败两次即停；网络中断时两条互斥，Agent 只能第三次重试或被判"缺快照" | skills/S-004-rulebase-onboarding.md | sync 类派发中该冲突被 Agent 上报的次数 / 基线：1（WorkBuddy 2026-12-04 实测三次 `ls-remote` 全失败） | 计数 | 改后 30 天内同类冲突上报 0 次；网络中断场景交付仍可读（前快照＝失败原文，后快照＝"通道中断未取得"）（跑：主审，起点 2026-12-04） | | Linux 沙箱 | 进行中 | P-063、ADR-019 |
| E-009 | R-004 只校验暂存版 EXPERIMENTS.md：作者先跑门禁后 `git add` 时检查的是旧版本，工作区新增的缺列行可整行绕过（E-007 缺 4 列即由此混入） | scripts/lint/R-004-experiment-ledger.sh | 缺列行逃逸次数 / 基线：1（E-007，2026-12-04） | 计数 | 改后工作区与暂存版不同时同时校验两者，工作区问题加「工作区」前缀；自测新增 1 用例全绿；本仓默认跑仍 0 误报（跑：主审，起点 2026-12-04） | | Linux 沙箱 | 进行中 | P-063 |

- ① 预测一经提交不可改（只可补实测、改状态）。
- ② 放弃原因只写本表。
- ③ 2026-12-01 前不回填。
- ④ 预测须含测量前提：谁在何时跑、基线从哪来。缺测量前提视为不合格，该行记"已放弃"并另起新行，不得改原预测。
