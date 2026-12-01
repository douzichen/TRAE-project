# 当前交接（最后更新：2026-12-01，与交付同一提交内更新）

> 唯一"当前交接"，细则见 [rules/07](../../rules/07-pending-and-handoff.md)、[ADR-013](../adr/ADR-013-handoff-snapshot.md)；只写 git log 与交付报告看不到的内容，限 ~30 行。

## 现状
- HEAD＝本批提交（08390a8）；16 册＋ADR-001~038＋PITFALLS 至 P-052；rules/16 逐功能点测试覆盖 11-27 发布（[ADR-037](../adr/ADR-037-promote-feature-test-coverage.md)）。
- lint 体系已落地（[ADR-038](../adr/ADR-038-lint-registry-governance.md)）：R-001 warn（METRICS 入账）、R-002/R-003 error（未跟踪敏感文件/ADR 编号与登记），`scripts/lint_runner.sh --error-only` 已挂 pre-commit。
- 本批为 lint 体系的重级补正：ADR-038、功能点测试矩阵 reports/lint-system-test-matrix.md、P-052 操作顺序坑同步落库。
- 调度器实例 I-KJ0OWCZ2WAVB（每日 00:00 Asia/Shanghai，登记见 schedules/daily-retro.md L75）；例行简报 S.KN9NA53ZX_LB 照旧。
- nightly 报告落库 SLA＝1 天，超时升 P 候选（P-051，2026-12-01 起）。

## 已定决策
- lint 规则三态 off/warn/error，新规则先 off/warn，观察期零误报再升 error；已有等价门禁复用 ID 防双源。
- ADR-030 项目 L 对撞延期至 2026-12-31 并转被动核对，到期仍未做自动关闭。

## 到期看板
- 12-06 ADR-026 外部扫描首扫（候选清单须过 scan_candidate_check.sh）；12-21 ADR-023/024/026 复审；12-31 ADR-030 截止；AGENT-ADAPTER 129/130 冻结增补。

## 坑与未决
- metrics --dry-run 脚本待建（P-050）；rule_conflict_check.sh 待建（P-011）。
- 调度器实例 I-KJ0OWCZ2WAVB 据 schedules L75 登记，主会话未按 P-019 重核；豆包机器（ITLT-088）仍停在 8c76649 ahead 5，待用户本人 reset 对齐后按常驻规则同步。

## 下一步
- 12-06 首扫准备；lint 体系观察 R-001 两周（至 12-15）后评估晋升；metrics 入账主题按 flush 实际回显 sha 生成。

## 新鲜度核对
- 读者执行 `git log -1 --format='%h %s' -- docs/handoff/CURRENT.md` 与本文件核对，不一致以 git log 为准（P-018）。
