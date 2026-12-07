# 当前交接（最后更新：2026-12-07，与交付同一提交内更新）

> 唯一"当前交接"，细则见 [rules/07](../../rules/07-pending-and-handoff.md)、[ADR-013](../adr/ADR-013-handoff-snapshot.md)；只写 git log 与交付报告看不到的内容，限 ~30 行。

## 现状
- HEAD＝本批提交；16 册＋ADR-001~039＋PITFALLS 至 P-065；实验台账 EXPERIMENTS：E-001 已放弃、E-003/E-006 已测、其余进行中（[ADR-039](../adr/ADR-039-experiment-ledger.md)）。
- lint：R-001/R-004/R-005 warn、R-002/R-003 error；R-004 已同检暂存版与工作区（E-009），自测 19 例；link_check 进程 7（E-006）。
- 本机钩子生效：`core.hooksPath=.githooks`（pre-commit 跑 secrets/md/link/budget/threshold/paths/claims；pre-push 跑 BACKLINKS/R-005/本地闸门）。**设备侧 ITLT-088/095 实测未设**，那边门禁须手工等效执行（S-004 第 11 条）。
- 复盘落库：RETRO-LOG 记录至 12-07；12-04~12-06 为事后追记（空窗 3 日，P-065）；12-07 起按 schedules「复盘产物落库终点」执行。
- 六设备：Codex 在 dd61cb6（差 1 笔仅表述）、千问/WorkBuddy 在 20d0d02、DSH/Qoder 停 0001c71 各挂 2 项补跑。

## 已定决策
- lint 三态 off/warn/error；零误报证据充分才直升 error；等价门禁复用 ID 防双源。
- ADR-030 项目 L 对撞延期至 2026-12-31，到期仍未做自动关闭。
- 台账随所在仓库走：规则库与项目侧 EXPERIMENTS 不合并、不互抄 E 编号；只读 Agent 只贴既有 E 行。
- 复盘交付终点（P-065）：会话报告＋`reports/retro-*.md`（有实质结论时）＋RETRO 行（无条件）；分享链接不算落库；零提交日必写一行。

## 到期看板
- 12-06 外部扫描首扫（ADR-026，须过 scan_candidate_check.sh）——当日零提交，是否执行为待核状态，已逾期未验。
- 12-15 R-001 观察期评估；12-21 ADR-023/024/026 复审；12-31 ADR-030 截止；AGENT-ADAPTER 129/130 冻结增补。

## 坑与未决
- P-065：复盘跑在会话里、产物未落库；机制已落 schedules 与 RETRO-LOG 补记。
- DSH / Qoder 两项补跑未回（link_check 中位数、lint 自测）；指令已备，基线 5c44168。
- 设备侧 `core.hooksPath` 未设 → 钩子链不生效，靠手工等效执行，待用户在其本机设置。

## 新鲜度核对
- 读者执行 `git log -1 --format='%h %s' -- docs/handoff/CURRENT.md` 与本文件核对，不一致以 git log 为准（P-018）。
