# 当前交接（最后更新：2026-12-03，与交付同一提交内更新）

> 唯一"当前交接"，细则见 [rules/07](../../rules/07-pending-and-handoff.md)、[ADR-013](../adr/ADR-013-handoff-snapshot.md)；只写 git log 与交付报告看不到的内容，限 ~30 行。

## 现状
- HEAD＝本批提交；16 册＋ADR-001~039＋PITFALLS 至 P-061；实验台账 EXPERIMENTS：E-001 已放弃（伪定量）、E-002/E-004/E-005 进行中、E-003/E-006 已测（[ADR-039](../adr/ADR-039-experiment-ledger.md)）。
- lint 体系：R-001/R-004/R-005 warn、R-002/R-003 error；R-001 已升逐提交覆盖（窗口下界＝METRICS 首入库日）、R-005 声称对账挂 pre-push（E-005）；link_check 进程 7（E-006 已测：DSH 机中位数 76.63s ≤120s）。
- R-004 触发点已修：`run_r004()` 在 session_start_check 的 exit 3 早退前也执行（P-061）；输出持久化方案待 E-002 复核。
- 推送凭据流程（12-01 起实测）：沙箱无密钥，推送需用户签发 7 天期 fine-grained token（Contents: RW，双仓），用后即 Revoke；设备侧 Agent 一律只读不受影响。
- nightly 报告落库 SLA＝1 天（P-051）；11-27~12-03 全部报告已在 reports/（11-28 缺席如实入账）。

## 已定决策
- lint 规则三态 off/warn/error，零误报证据充分才可直升 error；等价门禁复用 ID 防双源。
- ADR-030 项目 L 对撞延期至 2026-12-31 并转被动核对，到期仍未做自动关闭。
- 台账随所在仓库走：规则库与项目侧 EXPERIMENTS 不合并、不互抄 E 编号；只读 Agent 只贴既有 E 行（S-004 已补，2026-12-03）。

## 到期看板
- 12-06 ADR-026 外部扫描首扫（须过 scan_candidate_check.sh）；12-15 R-001 观察期评估；12-21 ADR-023/024/026 复审；12-31 ADR-030 截止；AGENT-ADAPTER 129/130 冻结增补。

## 已定裁决（12-03，用户授权主审技术项直裁）
- 接入 Agent 档案（[ADR-022](../adr/ADR-022-external-agent-field-test.md) 补充记录）：WorkBuddy＝四棒前身（已通过）；千问＝第四棒（通过）；**Qoder（ITLT-095，Windows 慢档，首跑通过）**＝第五棒，角色验证型只读、基线偏好"锚定 ls-remote 后本轮不中途 pull"。
- R-001 升"逐提交覆盖"（warn，窗口下界=METRICS 首入库日，committer date 同源）；R-004 增"测量前提"判据（新增行限预测列、既有行整行放行）；R-005 新设"声称↔HEAD 对账"（warn，挂 pre-push，旧值放行＋PCRE 边界）；CURRENT 新鲜度 >2 天或落后 >5 提交告警（session_start_check）。四项经起草＋反方子 Agent 链路，反方 9 项误报全修（E-005）。retro ENFORCE 经核已在 pre-commit 生效（夜间 12-03"只告警"系裸调误报），无需改。

## 坑与未决
- metrics --dry-run（P-050）、rule_conflict_check.sh（P-011）待建；新机制上线清单并入 LINT-REGISTRY 待办（P-061②）。
- 调度器实例 I-KJ0OWCZ2WAVB 未按 P-019 重核；豆包机 ITLT-088 仍停 8c76649 ahead 5，待用户本人 reset。
- 设备侧遗留：无——E-006 已验（DSH 机中位数 76.63s ≤120s，三次 42.6s、112.4s、76.6s）；R-004 晋升 error 须双平台实跑＋连续 10 次 0 误报（观察期至 12-15）。

## 新鲜度核对
- 读者执行 `git log -1 --format='%h %s' -- docs/handoff/CURRENT.md` 与本文件核对，不一致以 git log 为准（P-018）。
