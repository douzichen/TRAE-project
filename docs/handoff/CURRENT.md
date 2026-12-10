# 当前交接（最后更新：2026-12-10，与交付同一提交内更新）

> 唯一"当前交接"，细则见 [rules/07](../../rules/07-pending-and-handoff.md)、[ADR-013](../adr/ADR-013-handoff-snapshot.md)；只写 git log 与交付报告看不到的内容，限 ~30 行。

## 现状
- HEAD＝619d7e3（本地）。**未推送，ahead 2**（6635dbd、619d7e3）；远端 main 仍 2308559，ssh 22/443 多轮超时、https 读取间歇不通（2026-12-09 起）。
- 16 册＋ADR-001~042＋PITFALLS 至 P-079；实验 E-012~E-015、E-016~E-019 进行中（E-018 已测、E-019 已回填首夜）。
- lint：R-001/R-004/R-005 warn，R-002/R-003/R-006 error；R-004 同检暂存与工作区（E-009）。
- 本机钩子生效（core.hooksPath=.githooks）；ITLT-088/095 设备侧实测未设，须手工等效（S-004 第 11 条）。
- 物理机仅 2 台：ITLT-088（Codex/豆包/千问/WorkBuddy，D:\TRAE-project=56bb94f）与 ITLT095（DSH/Qoder/Codex/TRAR，同克隆=f0e0834）；2026-12-10 由 TRAR 报 hostname 与日志全文确认同机同文件。
- 预取（ADR-042）：12-09 本台 FAIL（curl 28 直连超时）、ITLT095 OK；12-10 两机 01:00:05 均 OK。wrapper 已补 `exit $LASTEXITCODE`（P-078），成功路径 8 份报告验证 0↔OK，失败路径待自然样本。
- 复盘落库：RETRO 至 12-09；nightly-2026-12-09.md 会话侧生成未落库，不补写（同 retro-2026-12-07.md 先例）。

## 已定决策
- lint 三态 off/warn/error；零误报证据充分才直升 error；等价门禁复用 ID 防双源。
- ADR-030 项目 L 对撞延期至 2026-12-31，到期仍未做自动关闭。
- 台账随所在仓库走：规则库与项目侧 EXPERIMENTS 不合并、不互抄 E 编号；只读 Agent 只贴既有 E 行。
- 复盘交付终点（P-065）：会话报告＋`reports/retro-*.md`（有实质结论时）＋RETRO 行（无条件）；分享链接不算落库；零提交日必写一行。
- 复盘"零提交"结论须经主会话本地 `git log` 复核才可入台账；夜间报告结论须可回溯到具体 diff（P-079、P-060 复发，2026-12-10）。

## 到期看板
- 推送恢复后立即补推并核对 ahead 0（当前 ahead 2）。
- 每日核对 01:00 预取，采集 P-078 失败路径（FAIL↔非 0）自然样本。
- 12-06 外部扫描首扫仍未执行，逾期（非首个周日不能补跑，待裁决）。
- R-007 触发条件＝12-15 前再现第 3 次同类计数漂移（2026-12-10 记 1 次）。
- 12-15 R-001 观察期评估；12-21 ADR-023/024/026 复审；12-31 ADR-030 截止；AGENT-ADAPTER 129/130 冻结增补。

## 坑与未决
- 服务端门禁 CI（`.github/workflows`，夜间报告 P0 建议）属重级，需 ADR＋用户批准，推送恢复后办。
- `retro_log_append.sh` 生成器（含 3~5 测试）登记待办；本轮只加 RETRO-LOG 模板，不新建脚本。
- `retro_pending_check.sh` 是否容忍 `- RETRO` 前缀：裁决"不改"，保持严格契约，用模板＋将来生成器防错。
- 12-09 起 nightly 报告落库受推送阻断（沙箱无凭据）。

## 新鲜度核对
- 读者执行 `git log -1 --format='%h %s' -- docs/handoff/CURRENT.md` 与本文件核对，不一致以 git log 为准（P-018）。

> ITLT095 双克隆拓扑：主用＝`C:\Users\ITLT095\TRAE-project`（同步对象）；`D:\TRAE-project` 为次级克隆，非同步对象（2026-12-08 Codex 实测，见 Q-006 延伸）。
