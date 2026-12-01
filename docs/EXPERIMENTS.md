# 实验台账（可验证改进）

> 一实验一行，先写改前预测再动手；预测一经提交不可改，只补实测、改状态。
> 编号 E-001 起三位连续；指标类型∈比率/计数/布尔；状态∈进行中/已测/已放弃。
> 机器校验：`scripts/lint/R-004-experiment-ledger.sh`（ADR-039，首期 warn）；改 `scripts/`、`skills/`、`workflows/`、`rules/` 未登记即告警；误报时 `LINT_R004=off` 解除并同日登记 E 行。

| 编号 | 根因假设 | 改动(file:line) | 指标+基线 | 指标类型 | 改前预测 | 实测 | 环境 | 状态 | 关联 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| E-001 | 规则库只记结论不记改前预测，导致无法区分"经验证有效"与"事后合理化" | scripts/lint/R-004-experiment-ledger.sh;scripts/lint/registry.conf;rules/09-precipitation.md;docs/EXPERIMENTS.md;docs/LINT-REGISTRY.md;docs/adr/ADR-039-experiment-ledger.md;docs/adr/INDEX.md;docs/BACKLINKS.md;PITFALLS.md | R-004 warn 命中次数 / 基线 0 | 计数 | 上线 30 天内 R-004 至少命中 1 次；人工复核确认为错报的次数 ≤1 | | Linux 沙箱 dash/bash；Git Bash 未测（晋升前必测） | 进行中 | ADR-039 |

- ① 预测一经提交不可改（只可补实测、改状态）。
- ② 放弃原因只写本表。
- ③ 2026-12-01 前不回填。
