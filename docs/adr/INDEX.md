# ADR 索引（架构与规则决策记录）

> 作用：重要决策一条一文件，记录"为什么这么做、否决了什么、什么条件下应推翻"。
> 与 Git 历史的关系：ADR 优先——有 ADR 就不需要靠翻 Git 提交去猜当初的意图。
> 红线：ADR 属审计资产，永不算历史包袱，不得以清理为名删除。
> 编号约定（2026-11-26，ADR-035）：本地专属、不入库的决策使用 L-001 起的独立系列，不占用本索引的 ADR 全局编号。

| 编号 | 标题 | 日期 | 状态 |
| --- | --- | --- | --- |
| [ADR-001](ADR-001-adopt-ten-prompts.md) | 采纳"十条提问法"并做分级触发改造 | 2026-11-18 | 已接受 |
| [ADR-002](ADR-002-fix-conflicts-in-ten-prompts.md) | 修正十条提问法落地条款的三处自相矛盾 | 2026-11-18 | 已接受 |
| [ADR-003](ADR-003-rules-split-with-bidirectional-links.md) | 规则库改为总纲＋分册＋双向链接 | 2026-11-18 | 已接受 |
| [ADR-004](ADR-004-context-budget.md) | 为规则库设置上下文预算与按需加载 | 2026-11-18 | 部分被取代 |
| [ADR-005](ADR-005-first-self-audit-ruling.md) | 首次自检的三路审计裁定与修复分工 | 2026-11-18 | 部分被取代 |
| [ADR-006](ADR-006-rule-change-two-tier.md) | 规则条款变更改为"是否改变含义"两级制 | 2026-11-18 | 已接受 |
| [ADR-007](ADR-007-supersede-budget-threshold.md) | 以 160 行取代最小必读集预算阈值（取代 ADR-004/005 阈值条款） | 2026-11-18 | 已接受 |
| [ADR-008](ADR-008-project-bootstrap-and-requirements-intake.md) | 项目启动与需求受理采用"规则＋skill＋模板＋workflow"四件套 | 2026-11-18 | 已接受 |
| [ADR-009](ADR-009-move-dod-out-of-core.md) | 把 D-1~D-6 交付清单移出最小必读集，换回预算余量 | 2026-11-18 | 已接受 |
| [ADR-010](ADR-010-policy-evidence-gate.md) | 涉税/政策结论的依据核验门禁（业务类硬约束、技术类软约束） | 2026-11-18 | 已接受 |
| [ADR-011](ADR-011-no-auto-injection.md) | 本宿主无自动注入，改为显式传递与可检产物 | 2026-11-18 | 已接受 |
| [ADR-012](ADR-012-gate-script-portability.md) | 门禁脚本跨平台可移植性：机械拦截不可移植写法 | 2026-11-18 | 已接受 |
| [ADR-013](ADR-013-handoff-snapshot.md) | 续窗衔接机制：CURRENT.md 快照随交付更新、不设归档目录 | 2026-11-18 | 已接受 |
| [ADR-014](ADR-014-session-start-selfcheck.md) | 新窗口开工自检脚本与开工令第 0 步（P-018 二次复发升级） | 2026-11-18 | 已接受 |
| [ADR-015](ADR-015-validation-agents-readonly.md) | 验证型外部 Agent 只读：禁止推送与上传，收窄 rules/03 适用范围 | 2026-11-18 | 已接受 |
| [ADR-016](ADR-016-stale-terms-gate.md) | 口径漂移机械拦截：[M5] 活文档禁残留旧口径字样，审计资产豁免 | 2026-11-19 | 已接受 |
| [ADR-017](ADR-017-cross-project-operating-model.md) | 跨项目运行模型：规则唯一通道、写入口唯一、拉取式迭代 | 2026-11-19 | 已接受 |
| [ADR-018](ADR-018-clean-copy-repull.md) | 在途项目重拉采用干净副本基线与任务片边界换规 | 2026-11-19 | 已接受 |
| [ADR-019](ADR-019-startup-sync-gate.md) | 开工强制握手——本地落后远端即先拉再开工 | 2026-11-19 | 已接受 |
| [ADR-020](ADR-020-skill-metadata-spec.md) | 技能元数据化采用四栏规格＋机械校验，不做自动触发 | 2026-11-19 | 已接受 |
| [ADR-021](ADR-021-universal-hardening-eight-dispositions.md) | 通用化加固：八项缺口处置 | 2026-11-20 | 已接受（完整：第二远端双推已验证；条款一终局裁定不建） |
| [ADR-022](ADR-022-external-agent-field-test.md) | 外部 Agent 实测排班三棒收口：接入可行，红线全达成 | 2026-11-20 | 已接受 |
| [ADR-023](ADR-023-rulebase-evolution-mechanisms.md) | 规则库进化双机制：指令喜好双层结构（试用期至 2026-12-21）＋外部规则月度收集并入周日体检 | 2026-11-21 | 已接受 |
| [ADR-024](ADR-024-external-agent-instruction-observation.md) | 外部 Agent 指令偏好学习适配：平台分档原始层＋脱敏候选回传（扩展 ADR-023，限外部 Agent） | 2026-11-21 | 已接受 |
| [ADR-025](ADR-025-mechanical-root-cause-elimination.md) | 复盘与调查审查九项问题的机械化处置（三脚本＋台账制＋两处如实降级） | 2026-11-23 | 已接受 |
| [ADR-026](ADR-026-nine-item-rulings-deadline-desensitization.md) | 规则体检九项裁决＋ADR 期限告警＋脱敏判定标准＋首扫机械验收 | 2026-11-23 | 已接受 |
| [ADR-027](ADR-027-legacy-project-onboarding.md) | 既有项目接入：外置引用、只追加不覆盖、快照范围、只读档作用域 | 2026-11-23 | 已接受 |
| [ADR-028](ADR-028-measurement-and-gate-revision.md) | 度量与门禁修订：METRICS 移出工作区、closure_check 非阻断、pre-push 复核、PS 最小层 | 2026-11-23 | 已接受 |
| [ADR-029](ADR-029-layered-agent-chains-and-role-relativization.md) | 层级协作链与角色相对化 | 2026-11-23 | 已接受 |
| [ADR-030](ADR-030-version-identity-and-external-drafts.md) | 规则库版本标识＝commit 号；外部治理草案不入库 | 2026-11-24 | 已接受 |
| [ADR-031](ADR-031-tool-path-judgement.md) | 工具调用路径判定：先探能力、再选路径、失败不漂移 | 2026-11-25 | 已接受 |
| [ADR-032](ADR-032-customer-data-landing.md) | 客户数据入库判定：按去向分档，底稿默认不入 git | 2026-11-25 | 已接受 |
| [ADR-033](ADR-033-precipitation-dispatch-and-mirror.md) | 沉淀分发与读取：扩既有索引补契约＋飞书只读镜像机制化 | 2026-11-25 | 已接受 |
| [ADR-034](ADR-034-retro-ledger-enforcement.md) | 复盘台账强制：覆盖 sha＋阻断，状态/证据机检，fact_digest 强制粘贴 | 2026-11-26 | 已接受 |
| [ADR-035](ADR-035-local-only-rules.md) | 本地专属规则机制（.local-rules 不入 git）与本地决策 L 系列编号 | 2026-11-26 | 已接受 |
| [ADR-036](ADR-036-nightly-full-review.md) | 夜间全库审查：每日随 00:00 复盘，机械自修＋语义只报 | 2026-11-26 | 已接受 |
| [ADR-037](ADR-037-promote-feature-test-coverage.md) | 逐功能点测试覆盖升格为通用条款（rules/16），IRON-0002 退役 | 2026-11-27 | 已接受 |
| [ADR-038](ADR-038-lint-registry-governance.md) | 建立可执行规则（lint）注册表与沉淀治理 | 2026-12-01 | 已接受 |
| [ADR-039](ADR-039-experiment-ledger.md) | 实验台账（可验证改进）与 R-004 机械校验 | 2026-12-01 | 已接受（首期 warn） |
| [ADR-040](ADR-040-r006-uploads-index-guard.md) | R-006 暂存区上传目录拦截（.uploads/ 与 uploads/） | 2026-12-07 | 已接受（error） |
| [ADR-041](ADR-041-qa-ledger.md) | 问答台账：用户回答即沉淀，避免重复提问 | 2026-12-08 | 已接受 |
| [ADR-042](ADR-042-sync-automation.md) | 同步自动化：只读预取（L1）＋开工口令（L2），否决 Agent 定时任务 | 2026-12-08 | 已接受 |
| [ADR-043](ADR-043-daily-retro-publish-path.md) | 每日复盘发布路径：验证型 Agent 仅可写 daily-retro/（唯一只读例外） | 2026-12-10 | 已采纳 |
| [ADR-044](ADR-044-write-target-registry.md) | 写入落点白名单与路径真源：docs/PATHS.md ＋ fail-closed 校验脚本 | 2026-12-11 | 已采纳 |
| [ADR-045](ADR-045-ubiquitous-language.md) | 术语口径表：援引 rules/04:55 不新增条款，模板＋校验器＋R-007（warn） | 2026-12-12 | 已采纳 |
| [ADR-046](ADR-046-approval-vs-review.md) | 批准与评审分离：批准只能由用户本人给出，任何 Agent 只能出评审意见 | 2026-12-16 | 已采纳 |
| [ADR-047](ADR-047-write-entry-cutover-to-itlt095.md) | 写入口移交：唯一写入口与推送者改为 `trae@ITLT095`，原主会话降为只读复审 | 2026-12-16 | 已采纳 |
| [ADR-048](ADR-048-cross-model-second-opinion.md) | 吸收 Agent Cast：跨模型第二意见（可选）、审改动输出约束与两轮上限、派活作业约定 | 2026-12-24 | 已采纳 |
| [ADR-049](ADR-049-technical-terms-and-user-background.md) | 技术术语白话对照表与脱敏职业背景（单文件共享追加例外） | 2026-12-31 | 已采纳 |

## 何时必须写 ADR

- 影响面大、不可逆、成本高的决策（规则库结构调整、技术选型、目录约定变更）。
- 有多个候选方案且被否决的方案后续可能被重新提出的情况。
- 小改动、措辞修订不写 ADR，避免噪音（改变含义的修订必须写 ADR）。
