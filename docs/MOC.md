# 全库导航（Map of Content）

> 这是全库入口地图，不是规则正文；**规则以 [AGENTS.md](../AGENTS.md) 与 [rules/](../rules/00-core.md) 为权威**，本文件只做指路。导航与正文冲突时以正文为准并立即修正本文件。

## ① 入口（新会话按此顺序读）

1. [AGENTS.md](../AGENTS.md) — 总纲＋核心红线速查＋分册路由表（规则权威之二）
2. [rules/00-core.md](../rules/00-core.md) — 执行前必读：加载策略、铁律、不许凭记忆办事
3. [rules/01-user-profile.md](../rules/01-user-profile.md) — 用户背景：财税从业者、技术边界、沟通偏好
4. [rules/02-intake-and-dod.md](../rules/02-intake-and-dod.md) — 指令接收：复述、边界确认、交付格式
5. [handoff/CURRENT.md](handoff/CURRENT.md) — 当前交接：现状／已定决策／到期看板／移交中
6. [MOC.md](MOC.md) — 本文件：全库导航（你正在这里）
7. [AGENTS-GLOBAL.md](../AGENTS-GLOBAL.md) — 跨项目记忆索引：通用层与项目层划分、金丝雀验证

## ② 规则（17 册，一册一主题）

| 册 | 管什么 |
| --- | --- |
| [00-core.md](../rules/00-core.md) | 执行前必读：会话启动阅读顺序、最小必读集、红线总则 |
| [01-user-profile.md](../rules/01-user-profile.md) | 用户背景：职业边界、技术决策不推回用户、不附和 |
| [02-intake-and-dod.md](../rules/02-intake-and-dod.md) | 指令接收与边界确认：先复述再动手、交付格式 |
| [03-skill-sync.md](../rules/03-skill-sync.md) | 技能同步：skill/workflow 副本一致性与镜像留痕 |
| [04-roles-and-dispatch.md](../rules/04-roles-and-dispatch.md) | 角色分工：主/子 Agent 派发、执行路径判定、术语与命名单一来源（:55） |
| [05-requirement-review.md](../rules/05-requirement-review.md) | 需求定义审查：需求是否成立、财税合规依据必须给条款 |
| [06-quality.md](../rules/06-quality.md) | 问题与决策质量：分级、对抗审查、ADR、复盘与影响面表 |
| [07-pending-and-handoff.md](../rules/07-pending-and-handoff.md) | 待确认事项与交接：五要素、CURRENT 快照规则 |
| [08-alignment-and-versioning.md](../rules/08-alignment-and-versioning.md) | 对齐与版本：文档↔实现一致、提交推送五步、tag 与版本 |
| [09-precipitation.md](../rules/09-precipitation.md) | 经验沉淀：skill/workflow 固化、实验台账 E-xxx、问答台账 |
| [10-lessons.md](../rules/10-lessons.md) | 坑账本与避坑机制：出坑即记账、复发即升级 |
| [11-rollback.md](../rules/11-rollback.md) | 回滚机制：改前备回滚、审计资产永不删 |
| [12-context-budget.md](../rules/12-context-budget.md) | 上下文预算：体积红线、按需加载、未读完须声明 |
| [13-concurrency-and-lifecycle.md](../rules/13-concurrency-and-lifecycle.md) | 并发认领、结论冲突裁决优先级、功能下线与退役 |
| [14-project-bootstrap.md](../rules/14-project-bootstrap.md) | 项目创建、既有项目接入、需求收集、内网与数据红线 |
| [15-delivery-dod.md](../rules/15-delivery-dod.md) | 交付反馈清单 D-1~D-7 与分级 |
| [16-feature-test-coverage.md](../rules/16-feature-test-coverage.md) | 逐功能点测试覆盖：3~5 项、双视角、五字段 |

## ③ 决策（ADR）

- 索引与全表：[adr/INDEX.md](adr/INDEX.md) — 共 **47 篇** ADR（ADR-001~047），另有同名目录下的 [adr/TEMPLATE.md](adr/TEMPLATE.md) 模板
- 最近 5 篇：
  - [ADR-043](adr/ADR-043-daily-retro-publish-path.md) — 每日复盘发布路径：验证型 Agent 仅可写 `daily-retro/`（唯一只读例外）
  - [ADR-044](adr/ADR-044-write-target-registry.md) — 写入落点白名单与路径真源：`docs/PATHS.md` ＋ fail-closed 校验
  - [ADR-045](adr/ADR-045-ubiquitous-language.md) — 术语口径表：援引 `rules/04:55`，模板＋校验器＋R-007（warn）
  - [ADR-046](adr/ADR-046-approval-vs-review.md) — 批准与评审分离：批准只能由用户本人给出，Agent 只出评审意见
  - [ADR-047](adr/ADR-047-write-entry-cutover-to-itlt095.md) — 写入口移交：唯一写入口与推送者改为 `trae@ITLT095`，原主会话降为只读复审
- 何时必须写 ADR、被否决方案怎么记：见 [adr/INDEX.md](adr/INDEX.md) 末节

## ④ 坑与实验（账簿类，只增不减）

- [PITFALLS.md](../PITFALLS.md) — 坑账本：现至 **P-101**（共 101 条），每条必须落到防复发机制
- [EXPERIMENTS.md](EXPERIMENTS.md) — 实验台账：**E-001~E-020**，先写改前预测再动手，预测不可改
- [METRICS.md](METRICS.md) — 度量账本：提交事件／拦截事件／坑复发三类事件流
- [QA-LEDGER.md](QA-LEDGER.md) — 问答台账：同一问题不向用户问第二次（ADR-041）
- [CLAIMS.md](CLAIMS.md) — 并行认领台账：多 Agent 同时改同一文件时的认领与状态
- [LINT-REGISTRY.md](LINT-REGISTRY.md) — lint 规则人读版（机器真源为 `scripts/lint/registry.conf`）

## ⑤ 流程与自动化

- [schedules/daily-retro.md](../schedules/daily-retro.md) — 定时任务定义真源：cron、message 原文、各机参与者/发布者矩阵、重建方案
- [SYNC-AUTOMATION.md](SYNC-AUTOMATION.md) — 同步自动化：L1 只读预取＋L2 开工口令、路由降级（ADR-042）
- [scripts/](../scripts/)（`.sh` 数量以 `git ls-files 'scripts/*.sh' | wc -l` 为准，不写死）— 门禁与工具主体，常用：[prefetch.sh](../scripts/prefetch.sh)（预取）、[retro_publish.sh](../scripts/retro_publish.sh)（复盘发布守卫）、[session_start_check.sh](../scripts/session_start_check.sh)（开工自检）、[paths_check.sh](../scripts/paths_check.sh)、[terms_check.sh](../scripts/terms_check.sh)、[lint_runner.sh](../scripts/lint_runner.sh)
- [.githooks/](../.githooks/) — 本机钩子：`pre-commit`（门禁＋上传目录拦截）、`pre-push`（密钥自检，按远端协议分流）
- [daily-retro/README.md](../daily-retro/README.md) — 复盘报告落点、身份对照、日期口径、发布者两条硬判据（ADR-043）
- [reports/](../reports/) — 夜间全库审查与审计报告（`nightly-*.md`、`retro-*.md`）
- 依据：[ADR-042](adr/ADR-042-sync-automation.md)、[ADR-043](adr/ADR-043-daily-retro-publish-path.md)

## ⑥ 机制模板（规则库只给格式，路径与术语归项目）

- [templates/PATHS.template.md](../templates/PATHS.template.md) — 写入落点登记表：白名单＋fail-closed，复制为 `<项目>/docs/PATHS.md`，配 `scripts/target_path_check.sh --registry`（依据 [ADR-044](adr/ADR-044-write-target-registry.md)）
- [templates/TERMS.template.md](../templates/TERMS.template.md) — 术语口径表：六列＋三节＋变更记录，复制为 `<项目>/docs/TERMS.md`，配 `terms_check.sh` 与 R-007（依据 [ADR-045](adr/ADR-045-ubiquitous-language.md)）
- 其余模板：[templates/HANDOFF.md](../templates/HANDOFF.md)（交接五要素）、[templates/SESSION-START.md](../templates/SESSION-START.md)（开工令）、[templates/RQ-CARD.md](../templates/RQ-CARD.md)（需求卡）、[templates/ADR-000-project-init.md](../templates/ADR-000-project-init.md)（新项目决策）、[templates/ROLE-INSTANCE-TABLE.md](../templates/ROLE-INSTANCE-TABLE.md)、[templates/TOOL-PATH-CARD.md](../templates/TOOL-PATH-CARD.md)
- 跨 Agent 接入：[docs/AGENT-ADAPTER.md](AGENT-ADAPTER.md)；跨册冲突核对：[docs/CONFLICT-MATRIX.md](CONFLICT-MATRIX.md)；反向索引：[docs/BACKLINKS.md](BACKLINKS.md)

## ⑦ 历史过程台账

- 历史过程台账（2026-11、2026-12 两份逐日台账）：[PROCESS-2026-11](history/PROCESS-2026-11.md)、[PROCESS-2026-12](history/PROCESS-2026-12.md)。
- **口径**：两份台账由 git 提交历史与库内沉淀文档**重建**，不是原始聊天记录；无法追溯处标「未能取证」。
- 现阶段的过程记录另有：[handoff/RETRO-LOG.md](handoff/RETRO-LOG.md)（每日 RETRO 行与覆盖锚）、[reports/](../reports/)（夜间审查与审计报告）、[daily-retro/README.md](../daily-retro/README.md)（各机复盘落点规范）。
- 备份规范：**待落库**（备份对象分级、bundle 校验、恢复流程、待确认项；落库后由新写入口在此补回链接）。

## ⑧ 机器与设备

- **ITLT088**（热设备机）：Agent 身份 `codex`／`doubao`／`qianwen`／`workbuddy`／`trae`；复盘参与者 00:05（workbuddy、qianwen），发布者 doubao 00:10；codex 无跨会话定时能力，须显式声明缺失。职责见 [schedules/daily-retro.md](../schedules/daily-retro.md) 任务矩阵。
- **ITLT095**（冷设备机）：Agent 身份 `codex`／`qoder`／`dsh`／`trae`；复盘参与者 00:05（workbuddy、dsh、trae），发布者 qoder 00:40；主用克隆 `C:\Users\ITLT095\TRAE-project`，`D:\TRAE-project` 为次级克隆、非同步对象。自 2026-12-15 起承接开发经验收集主导权，见 [handoff/CURRENT.md](handoff/CURRENT.md)「移交中」。
- 跨机约束：一台机器只装一个预取任务、指向该机主用克隆（[QA-LEDGER Q-006](QA-LEDGER.md)）；每机同一时刻只设一名复盘发布者（ADR-043）。
- 全局的跨机角色与 Agent 适配细节：[docs/AGENT-ADAPTER.md](AGENT-ADAPTER.md)；同一台机多 Agent 角色切换前的核对：[docs/ROLE-SWITCH-CHECK.md](ROLE-SWITCH-CHECK.md)。
