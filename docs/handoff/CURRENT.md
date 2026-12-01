# 当前交接（最后更新：2026-12-01，与交付同一提交内更新）

> 唯一"当前交接"，细则见 [rules/07](../../rules/07-pending-and-handoff.md)、[ADR-013](../adr/ADR-013-handoff-snapshot.md)；只写 git log 与交付报告看不到的内容，限 ~30 行。

## 现状
- HEAD＝本批提交（四日复盘落库＋缺陷修复）；16 册＋ADR-001~037＋PITFALLS 至 P-051；rules/16 逐功能点测试覆盖已于 11-27 发布（[ADR-037](../adr/ADR-037-promote-feature-test-coverage.md)），本地 IRON-0002 退役归档（`.local-rules/archive/`）。
- 调度器实例 `I-KJ0OWCZ2WAVB`（每日 00:00 Asia/Shanghai，登记见 [schedules/daily-retro.md](../../schedules/daily-retro.md) L75）；例行简报 `S.KN9NA53ZX_LB` 照旧。
- 2026-11-27～12-01 四份定时复盘报告落库（reports/nightly-2026-11-27、11-29、11-30、2026-12-01.md），RETRO-LOG 补录 5 行，PITFALLS 记账 P-049~P-051。
- nightly 报告落库 SLA＝1 天，超时升 P 候选（P-051，2026-12-01 起）。

## 已定决策
- ADR-037 甲裁决：ADR-037:32 死链改反引号（符合 ADR-035:27）；`link_check.sh` 同批升级——链接目标存在但未被 git 跟踪判死链变体（P-049）。
- ADR-030 项目 L 对撞延期至 2026-12-31 并转被动核对：不再等路径，该项目 Agent 下次汇报带回脱敏规则清单时顺带对撞；到期仍未做自动关闭。

## 到期看板
- 12-06 ADR-026 外部扫描首扫（候选清单须过 `scan_candidate_check.sh`）；12-21 ADR-023/024/026 复审；12-31 ADR-030 截止；AGENT-ADAPTER 129/130 冻结增补。

## 坑与未决
- metrics --dry-run 脚本待建（P-050）；`rule_conflict_check.sh` 待建（P-011）。
- 调度器实例 `I-KJ0OWCZ2WAVB` 据 schedules L75 登记，主会话未按 P-019 重核；豆包机器（ITLT-088）仍停在 8c76649 ahead 5，待用户本人 reset 对齐后按常驻规则同步。

## 下一步
- 本批 metrics 入账（提交主题含 `metrics_collect.sh --flush` 实际回显的 sha 清单，P-050 口径）；12-06 首扫准备。

## 新鲜度核对
- 读者执行 `git log -1 --format='%h %s' -- docs/handoff/CURRENT.md` 与本文件核对，不一致以 git log 为准（P-018）。
