# ADR-040：R-006 暂存区上传目录拦截（.uploads/ 与 uploads/）

- 日期：2026-12-07
- 状态：已接受（error 级，首日即定；零误报证据见下）
- 关联：[rules/09](../../rules/09-precipitation.md)、[ADR-038](ADR-038-lint-registry-governance.md)、[P-046](../../PITFALLS.md)、[P-066](../../PITFALLS.md)、[rules/08](../../rules/08-alignment-and-versioning.md)

## 背景

1. 客户材料（申报底稿、核对报告、会话导出）经上传通道落到仓库工作区 `.uploads/`。实测该目录 50 个文件 6.0M，含客户实名（企业简称、申报路径）。
2. `.gitignore` 只阻止**自动**加入；`git add -f` 与部分图形工具一律绕过。2026-12-07 已发生一次险些入库的处置（移出仓库并归档），属"没泄漏但位置不对"。
3. 已有 R-002 查的是**未跟踪**文件；对"已暂存"的客户材料完全看不见——索引里的东西对 R-002 不存在。存在检测盲区。

## 候选方案

- A. 只加强 `.gitignore`：无效，`-f` 绕过（已证）。
- B. 在 pre-commit 里内联一段路径检查：可行，但规则散落在钩子里，无法 `--list`、无法单独自测、无法统计命中，与 ADR-038「单一注册表」冲突。
- C. 注册为 R-006，读 `git diff --cached --name-only`，命中 `.uploads/` 或 `uploads/`（含任意层级）即 `error`：与既有治理结构一致，可自测、可统计、可单独关闭。

采纳 C。

## 决定

1. 规则 ID `R-006`，严重级 `error`，脚本 `scripts/lint/R-006-uploads-index-guard.sh`。
2. 判定面＝**索引**（`--cached`），不是工作区：未跟踪文件不拦（那是 R-002 与 `.gitignore` 的职责），避免与 R-002 双源。
3. 路径判据为前缀精确匹配，四类：`.uploads/*`、`*/.uploads/*`、`uploads/*`、`*/uploads/*`。不猜内容、不看扩展名，因此不存在"内容误判"。
4. 命中后提示为 `移出仓库并 git rm --cached`，不自动修（可自动修列＝no）。

## 零误报证据（直接定 error 的依据）

`--self-test` 6 用例全过：

| 用例 | 输入 | 期望 | 实测 |
| --- | --- | --- | --- |
| 1 | 暂存 `.uploads/a.pdf` | 命中 | 命中 |
| 2 | 暂存 `uploads/a.xlsx` | 命中 | 命中 |
| 3 | 暂存 `x/.uploads/b.docx` | 命中 | 命中 |
| 4 | 暂存 `docs/uploads-guide.md` | 不命中 | 不命中 |
| 5 | 暂存 `skills/S-008-x.md` | 不命中 | 不命中 |
| 6 | `.uploads/c.pdf` 仅存在未暂存 | 不命中 | 不命中 |

全仓实跑：error 命中 0 条、warn 命中 0 条、exit 0。误报概率来源只有"路径前缀误撞"，用例 4 专门覆盖（`uploads-guide.md` 不含 `uploads/` 段，故不撞）。

## 边界与未决

- 只管 git。工作区外的归档目录（如 `E:\` 备份）不在本规则范围。
- 若将来引入 `uploads/` 正当用途（如产品附件目录），须先改判据为白名单式，不得直接关规则。
- 本规则不解决"上传通道每次都往仓库目录写"的根因；根因处置需在平台侧改落点，属外部依赖，未决。
