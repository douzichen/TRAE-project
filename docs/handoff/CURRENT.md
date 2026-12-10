# 当前交接（最后更新：2026-12-10，与交付同一提交内更新）

> 唯一"当前交接"，细则见 [rules/07](../../rules/07-pending-and-handoff.md)、[ADR-013](../adr/ADR-013-handoff-snapshot.md)；只写 git log 与交付报告看不到的内容，限 ~30 行。

## 现状
- HEAD＝9362f84（沙箱本地）；**沙箱到 GitHub 仍不通**（`ls-remote` rc=124），故一律以"补丁交付、设备侧 am 后推送"为通道。远端 main＝1e6fdd8（设备侧 am 重放产物，内容与本沙箱一致、SHA 不同）。
- 16 册＋ADR-001~043＋PITFALLS 至 P-085；实验 E-012~E-020（E-018/E-020 已实测）。
- lint：R-001/R-004/R-005 warn，R-002/R-003/R-006 error；R-004 同检暂存与工作区（E-009）。
- 本机钩子生效（core.hooksPath=.githooks）；pre-push 已按远端协议分流（P-080），HTTPS 机不再被密钥检查阻断。
- 物理机仅 2 台：ITLT-088（Codex/豆包/千问/WorkBuddy）与 ITLT095（DSH/Qoder/Codex/TRAR），两台均同步在 `1e6fdd8`（内容一致）。
- 预取（ADR-042）：12-10 两机 01:00:05 均 OK；已加 `trae.proxy` 后备路由（E-020），第 1 次直连失败时唯一重试改走代理，日志记 `route=direct|proxy`。失败路径（FAIL↔非 0）仍无自然样本。
- 复盘落库（ADR-043）：发布链已闭环，8 个定时任务登记于 `schedules/daily-retro.md`——参与者 00:05（088 workbuddy/qianwen、095 workbuddy/dsh/trae）、发布者 00:10 豆包 / 00:40 Qoder；两台 codex 无跨会话定时能力，归集须显式声明缺失。
- 复盘报告截止 12-10：入库 088（doubao/workbuddy/qianwen/codex）、095（qoder/workbuddy/codex）；095-dsh 因 P-083 作废（12-09 已删，12-10 目录待删）。

## 已定决策
- lint 三态 off/warn/error；零误报证据充分才直升 error；等价门禁复用 ID 防双源。
- ADR-030 项目 L 对撞延期至 2026-12-31，到期仍未做自动关闭。
- 台账随所在仓库走：规则库与项目侧 EXPERIMENTS 不合并、不互抄 E 编号；只读 Agent 只贴既有 E 行。
- 复盘交付终点（P-065）：会话报告＋`reports/retro-*.md`（有实质结论时）＋RETRO 行（无条件）；分享链接不算落库；零提交日必写一行。
- 复盘"零提交"结论须经主会话本地 `git log` 复核才可入台账；夜间报告结论须可回溯到具体 diff（P-079、P-060 复发，2026-12-10）。
- 复盘目录日期口径唯一（2026-12-10 用户裁决）：**执行时刻的上海"昨天"**，不得用"当日目录"；计算用 epoch 偏移（`now+28800-86400`），禁用 `TZ=Asia/Shanghai date`（P-082）。
- 复盘两种角色（ADR-043 补充二）：参与者只写 `daily-retro/` 且禁一切 git 命令、禁引用他人报告作事实（P-083）；发布者每机 1 名，只经 `retro_publish.sh` 推整目录；取证栏为空或自述沿用他人素材的报告**直接作废、不重写**。
- 推送/拉取一律带 `-c http.version=HTTP/1.1 -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30`（P-085）；**命令卡住先 `ls-remote` 核实远端是否已有，再决定是否重推**。
- 不给参与者"同步更新规则库"的权限：规则终审权属主会话（红线 6），多机并发改 `rules/` 必互相覆盖。

## 到期看板
- 12-11 00:05/00:10/00:40：验收首次全自动复盘闭环（参与者写→发布者推→01:00 预取），核对报告份数＝5～7 份。
- 待验证：P-082（ITLT095 次日 00:40 首跑日期正确）、P-085（发布路径不再假死）、P-081（并发时第 2 次 fetch+rebase 生效）。
- 每日核对 01:00 预取，采集 P-078 失败路径（FAIL↔非 0）自然样本。
- 12-06 外部扫描首扫仍未执行，逾期（非首个周日不能补跑，待裁决）。
- R-007 触发条件＝12-15 前再现第 3 次同类计数漂移（2026-12-10 记 1 次）。
- 12-15 R-001 观察期评估；12-21 ADR-023/024/026 复审；12-31 ADR-030 截止；AGENT-ADAPTER 129/130 冻结增补。

## 坑与未决
- 服务端门禁 CI（`.github/workflows`）属重级，需 ADR＋用户批准。
- `retro_log_append.sh` 生成器与"提交信息↔diff 数字对账"脚本（P-060 防复发③）排到 2026-12-17 之后，本轮只登记不动手（2026-12-10 用户裁决）。
- `retro_pending_check.sh` 保持严格契约不前缀容忍，用模板＋将来生成器防错。
- 沙箱无推送能力已成常态假设：规则改动一律"沙箱出补丁 → 设备 `git am --3way` → 设备推送"，`daily-retro/2026-12-10/ITLT095-dsh.md` 待设备侧删除。

## 新鲜度核对
- 读者执行 `git log -1 --format='%h %s' -- docs/handoff/CURRENT.md` 与本文件核对，不一致以 git log 为准（P-018）。

> ITLT095 双克隆拓扑：主用＝`C:\Users\ITLT095\TRAE-project`（同步对象）；`D:\TRAE-project` 为次级克隆，非同步对象（2026-12-08 Codex 实测，见 Q-006 延伸）。
