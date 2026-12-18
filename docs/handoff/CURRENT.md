# 当前交接（最后更新：2026-12-18，与交付同一提交内更新）

> 唯一"当前交接"，细则见 [rules/07](../../rules/07-pending-and-handoff.md)、[ADR-013](../adr/ADR-013-handoff-snapshot.md)；只写 git log 与交付报告看不到的内容，限 ~30 行。

## 目标
- 规则库交接收尾与旧账清算：写入口已移交 trae@ITLT095，本机主会话（ITLT088）只读复审＋正文起草。

## 现状
- 写入口：唯一写入口＝trae@ITLT095（rules/04「写入口移交」段，ADR-047）；本机不写、不 push。批准只能由用户本人给出（ADR-046）。
- 本批前置 HEAD=1051d26；已落：0-A～0-F、0-F2（rules/15 附注，0617a80，用户 2026-12-18 批准原话）、PROCESS-2026-12（e6ecc18）、PROCESS-2026-11（1051d26）。
- 资产口径：ADR-001～047（INDEX 47 条）；PITFALLS P-001～P-102；EXPERIMENTS 最大 E-021；docs/MOC.md 在库。
- 本批改动：重写本文件；RETRO-LOG 追加 2026-12-11～12-17 七行（覆盖锚由设备侧 git 历史计算，经 cat-file -e 校验）。

## 已定决策
- 写入口移交 trae@ITLT095（ADR-047）；原主会话降为只读复审；MOC/CURRENT 归新写入口维护。
- 旧账口径：PROCESS-2026-11/12 为 git 历史重建稿；BACKUP-SPEC 无来源，标「本项未能取证」，不编造。
- 复盘：daily-retro/ 为验证型 Agent 唯一写入例外（ADR-043）；RETRO-LOG 只追加、不改历史行。

## 到期看板
- 12-21 ADR-023/024/026 复审；12-31 ADR-030 截止；AGENT-ADAPTER 129/130 冻结增补。
- RETRO 12-10 行覆盖锚为沙箱 SHA，设备侧无效（P-087）；未改历史行，待按追加口径处置。

## 坑与未决
- BACKUP-SPEC 无来源（本项未能取证）；docs/MOC.md §⑦ 对应行仍待定。
- docs/MOC.md §⑦ 两处「待落库」（PROCESS-2026-11/12）待改回链接（下一批，需设备先贴 §⑦ 原文）。
- P-092（credential.helper 指向失效路径）未修复，属设备本机配置。
- 12-17 行仅据设备侧当日两笔提交；daily-retro/2026-12-17/ 目录不存在（当日无报告落库）。

## 下一步
- 1) 设备执行本批并回执；2) 下一批处理 MOC §⑦ 两处链接恢复；3) BACKUP-SPEC 待用户给出源或指示。

## 沉淀与记忆收录
- 本轮无新 skill/workflow；记忆不写长期库（交接进度属一次性）。

## 新鲜度核对
- 读者执行 `git log -1 --format='%h %s' -- docs/handoff/CURRENT.md` 与本文件核对，不一致以 git log 为准（P-018）；本批提交后 HEAD＝本批提交。
