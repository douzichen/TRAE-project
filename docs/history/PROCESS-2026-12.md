# 2026-12 过程记录（重建稿）

> **口径（重建稿）**：本稿由 git 历史重建，依据沙箱克隆 D:/TRAE-project 可见的 git 历史整理，范围为 2026-12-01 的 `7bd19ed` 至 2026-12-17 的 `fc25e14`（期间提交 104 笔）。可追溯处按提交与仓库文件原文记述；沙箱对象库不可见的设备侧后续提交（用户回执称远端 main=3ec5a3b，含 0-E、0-F 两批）及无法取证的内容一律标「未能取证」，不作推断。
> **关联**：[PITFALLS.md](../../PITFALLS.md)｜[EXPERIMENTS.md](../EXPERIMENTS.md)｜[ADR 索引](../adr/INDEX.md)｜[RETRO-LOG.md](../handoff/RETRO-LOG.md)｜[CURRENT.md](../handoff/CURRENT.md)

## 一、逐日过程（按提交日）

- **12-01（16 笔）**：建立可执行规则（lint）注册表与 3 条规则（`7bd19ed`，[ADR-038](../adr/ADR-038-lint-registry-governance.md)）；实验台账建立（`b67b76c`，[ADR-039](../adr/ADR-039-experiment-ledger.md)，E-001 起）；error 级规则接入 pre-commit（`e9e832c`）；重级补正与测试矩阵（`5392032`，P-052）；自测跨平台缺陷与 CRLF 判据（P-053、P-054）；跟踪清单性能修复（P-055）与钩子启用（P-056）；并发门禁不稳与自指门禁阻断（P-057、P-058）。
- **12-02（2 笔）**：R-004 接入会话启动触发点；E-001 判伪定量置放弃，E-002 承接（`172b1b1`）。
- **12-03（7 笔）**：link_check 改单次 awk（`d28d6e0`，E-003）；进程数压至 7（`0001c71`，E-006）；R-001/R-004/R-005 落地（`ed2b45f`，E-005）；Qoder 首接建档（`e13d3d7`）；P-059～P-061 记账。
- **12-04（7 笔）**：外部 CLI 双版本共存择严（`aa41313`，P-062／E-007）；R-004 同检工作区（`e4c75c8`，P-063）；P-064 记账（`40b1b40`）；S-004 增离线 bundle 通道与门禁零写入条款（E-010、E-011）；移除误入库 bundle（`dd61cb6`）。
- **12-05～12-06**：无提交（空窗）；复盘产物未落库，12-07 补记（P-065、E-012）。
- **12-07（5 笔）**：复盘落库终点落地（`4142718`）；S-008 月度归集技能（`008be72`，E-013）；R-006 暂存区上传目录拦截（`bb6f52c`，[ADR-040](../adr/ADR-040-r006-uploads-index-guard.md)，E-014）；ADR-035 冷备规则增补（`130d2d2`，P-067）；P-066 记账。
- **12-08（24 笔）**：QA 台账（`566c7a6`，[ADR-041](../adr/ADR-041-qa-ledger.md)，E-015）；同步自动化 L1/L2（`deac471`，[ADR-042](../adr/ADR-042-sync-automation.md)）；`scripts/prefetch.sh`、`scripts/setup_prefetch_task.ps1` 相关落库；P-068～P-076、E-016～E-019 入账。
- **12-09（2 笔）**：预取报行前移与退出码透传（`c8f77cb`，P-077／P-078）；RETRO 12-08 格式补登。
- **12-10（18 笔）**：每日复盘发布路径与守卫脚本（`e308ac1`，[ADR-043](../adr/ADR-043-daily-retro-publish-path.md)）；pre-push 按协议分流（`3342d0d`，P-080）；发布链故障 P-081～P-085；E-020 实测入表（`e4072cc`）；复盘裁决与 CURRENT 重写（`34e7ec6`，四项裁决、8 任务基线）；P-086 记账（`d1ff51b`）。
- **12-11（3 笔）**：重试分支 fetch 与 push 同源降级（`4b83aa6`，P-091）；12-10 复盘报告入库（`bded442`、`fe2e3fd`）。
- **12-12～12-15**：仅每日复盘提交（12-12 两笔、12-13 三笔、12-14 三笔、12-15 两笔）。
- **12-16（8 笔）**：ADR-044／ADR-045（`117b601`）；ADR-046／ADR-047 与 rules/04「写入口移交」段（`31770f2`）；0-B-2 措辞修正（`e5da986`）；路径真源校验器与术语口径表（`06ae889`，含 `scripts/target_path_check.sh`、`scripts/terms_check.sh`、`scripts/lint/R-007-terms.sh`）；LINT-REGISTRY 计数修正（`74053f4`）；P-087～P-101 入库（`21fb48a`）；12-15 复盘两笔（`e888374`、`d91f764`）。
- **12-17（2 笔）**：ITLT088-doubao 12-16 复盘入库（`2bb9570`、`fc25e14`）。此后设备侧提交（0-E、0-F 等）沙箱不可见：**未能取证**。

## 二、本月账本变动（沙箱可核范围）

| 账本 | 本月变动 | 核对口径 |
| --- | --- | --- |
| ADR | 新增 10 篇：ADR-038～ADR-047 | 沙箱 `docs/adr/` 47 篇，[INDEX](../adr/INDEX.md) 47 条 |
| PITFALLS | 新增 P-052～P-101（50 条） | 沙箱末条 P-101；P-102 及以后**未能取证** |
| EXPERIMENTS | E-001～E-020 | [EXPERIMENTS.md](../EXPERIMENTS.md) 最大编号 E-020；E-021 **未能取证** |
| 规则／模板／脚本 | rules/04 增「写入口移交」段；新增 PATHS/TERMS 模板与路径、术语校验器 | 文件存在性核验（沙箱 HEAD `fc25e14`） |

## 三、本月关键变化

- 月初把人工自查升级为机械门禁与实验台账（ADR-038、ADR-039），随后 link_check 降耗时（E-003、E-006）并上线 R-006（ADR-040）。
- 12-10 建立每日复盘发布路径（ADR-043），当日暴露并记录 P-081～P-085，次日修 P-091。
- 12-16 四篇 ADR（044～047）入库：写入口移交 `trae@ITLT095`（[ADR-047](../adr/ADR-047-write-entry-cutover-to-itlt095.md)），批准仍只能由用户本人给出（[ADR-046](../adr/ADR-046-approval-vs-review.md)）。

## 四、未决与未能取证

- RETRO-LOG.md 最后一条为 12-10；12-11 起无新增行。
- CURRENT.md 最后更新停在 2026-12-10（提交 `34e7ec6`）。
- 沙箱对象库不含 `3ec5a3b`；0-E、0-F 两批提交及 docs/MOC.md、P-102、E-021、docs/BACKUP-SPEC.md、docs/history/PROCESS-2026-11.md 在沙箱均不存在：**未能取证**，待设备侧回填。
- P-097 状态行称「templates/HANDOFF.md 增交付自证三行；rules/15 增附注」；沙箱内 `rules/15-delivery-dod.md` 未检出「附注」，`templates/HANDOFF.md` 未检出「交付自证」：文实是否已对齐**未能取证**，以设备侧 `3ec5a3b` 实测为准。
