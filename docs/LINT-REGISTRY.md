# LINT 规则注册表（可执行代码规范）

> 定位：本表是**机器可执行规则**的唯一清单，与「门禁脚本」分工不同——门禁是固定体检，本表是可按 ID 开关、分级、带参数与正反例的规范。
> 机器真源：`scripts/lint/registry.conf`；执行器：`scripts/lint_runner.sh`；本文件为人读版，两者不一致时以 registry.conf 为准并立即修正本文。
> 归属流程：[rules/09](../rules/09-precipitation.md)「可执行规则（lint）的沉淀」；坑账本依据：[PITFALLS.md](../PITFALLS.md)。

## 一、规则条目五要素（对齐 ESLint）

| 要素 | 本库对应物 |
| --- | --- |
| 规则 ID | `R-001` 起连续编号，不复用已退役编号 |
| 元数据 | 注册表记录：名称、严重级、是否可自动修、依据条号/P 条目 |
| 匹配逻辑 | `scripts/lint/R-xxx-*.sh` 中的判定函数（对文件/仓库做模式匹配＋语义判断） |
| 参数 schema | 脚本支持 `--file/--root/--dir` 等参数；阈值类参数集中放 `scripts/lint/*.conf`，不硬编码 |
| 修复器（可选） | 仅当修复可证明不改变语义时才提供 `--fix`；当前 3 条规则均不可自动修 |

## 二、严重级三态（禁止只有开关）

| 级别 | 含义 | 行为 |
| --- | --- | --- |
| `off` | 关闭 | 不入执行；退役规则保留编号并标 off，不删除条目 |
| `warn` | 观察期 | 只报不阻断；配合「警告数只减不增」逐步收紧 |
| `error` | 阻断 | `lint_runner.sh` 退出码 1，可挂进 pre-commit |

**晋级规则**：新规则默认 `off` 或 `warn`；若合入前已提供**零误报证据**（正反例含边界用例＋全仓实跑通过），可直接定 `error` 并在 ADR 记录证据，否则必须先 `warn` 观察，观察期零误报后方可升 `error`（防止"一次开上百条、团队直接放弃"）。

## 三、规则表（当前）

| ID | 严重级 | 规则名 | 判定 | 依据 | 零误报证据 |
| --- | --- | --- | --- | --- | --- |
| R-001 | warn | 最新提交须有 METRICS 入账行 | METRICS 最后一行日期 < HEAD 提交日期即报 | P-050 | 无（观察期） |
| R-002 | error | 工作区不得有未跟踪的敏感/临时文件 | `git status` 的 `??` 中命中 `.env/*.bak/*.key/*.pem` 等即报；`.env.example`、`.local-rules/` 豁免 | P-046 | 本次 `--self-test` 4 用例（中文/空格/普通/豁免）＋全仓实跑通过 |
| R-003 | error | ADR 编号连续且全部登记 INDEX | `docs/adr/ADR-*.md` 编号断档或未登记 `INDEX.md` 即报 | rules/06、夜间七查 | 本次 `--self-test`（含 ADR-0010、ADR-001.md.bak）＋全仓实跑通过 |

每条规则必须带 `--self-test`，内含正例与反例两组；`sh scripts/lint_runner.sh --self-test` 必须全绿才允许 `error` 级。

## 四、规则从哪来（唯一合法链路）

1. **发现**：Agent 在校验/复盘中发现可机械判定的问题，当轮登记候选（不得只在会话里口头描述）。
2. **聚合**：按根因去重，同一根因合并为一条规则，附全部命中实例；不同 Agent 各写一份视为违规。
3. **起草**：派子 Agent 落盘规则脚本＋正例＋反例＋报错文案（文案须说清"为什么错、怎么改"）。
4. **评估**：独立反方只做一件事——找误报。连续 10 次全仓实跑出现 ≥1 次假阳性即退回重写。
5. **审批**：主 Agent 审核通过才写入 `registry.conf`，默认 `off` 或 `warn`；零误报证据充分者可直接 `error`（见 §二）。
6. **晋级**：warn 观察期零误报 → error；长期零命中 → off（保留编号）。
7. **退役**：频繁被豁免或长期零命中，判定规则不适用，标 `off` 并记录退役理由，不删除审计痕迹。

## 五、豁免规范

- 只允许**单行**豁免，禁止整文件豁免；豁免必须写清原因与到期条件。
- 豁免不改变规则判定，只跳过报告；被豁免次数作为"规则是否适用"的评估输入。
- 当前 3 条规则不提供豁免注释机制（保持判定确定性）；确需豁免时改参数（如 `--file` 指向排除后的清单）。

## 六、与既有门禁的关系（不要重复造）

- 门禁（`scripts/*.sh`，当前实测 24 个 `.sh`；pre-commit 实际阻断项以 `.githooks/pre-commit` 为准，不在此写死数字）＝固定体检，任何情况下都跑，结论只有过/不过。
- 本表规则＝可按 ID 关闭/降级/参数化的规范，用于渐进治理与新增约束。
- 新增规则前必须先查 `scripts/` 是否已有等价检查；已有则复用并在本表登记其 ID，不得另写一份（防双源漂移）。

## 七、操作顺序

- 新建或修改 Markdown 后，**必须先 `git add` 再运行 `link_check.sh`**：该检查以 git 索引为判据，新文件被引用但未暂存时会判死链（P-052）。同一步骤已在 11-27 与 12-01 各踩一次，属操作顺序知识，不写进流程就必然复发。
- Windows 上 `git status` 显示脚本已修改、而 `git diff --numstat` 为空时，属行尾（CRLF）伪改动：执行 `git restore --source=HEAD <path>` 后重试 `git pull --ff-only`；**不得 commit、不得 reset**（P-054）。
- 自测必须在**同时覆盖 Linux 与 Windows Git Bash** 的前提下通过：脚本不得依赖删除临时文件的成功与否（P-053）。

## 八、启用要求（P-056）

- 钩子只在 `git config core.hooksPath` 指向 `.githooks` 时生效。未配置的克隆里，`.githooks/pre-commit` 内容即使已接 `lint_runner.sh --error-only`，提交时也不会触发——**接入了不等于生效了**。
- 本机启用：`git config core.hooksPath .githooks`（只改本地 `.git/config`，不写进仓库，也不影响他人）。
- `scripts/session_start_check.sh` 会在开工自检时检查该配置：不等于 `.githooks` 时显式告警并给出修正命令。
- 只读 Agent（验证型）不配置钩子，但**必须在报告中申报该值**，并手工跑 `--error-only` 作为等效验证；不得因"钩子已接入"而声称有阻断能力。

## 相关

- 流程与触发：[rules/09](../rules/09-precipitation.md)
- 坑账本：[PITFALLS.md](../PITFALLS.md)（P-046、P-050）
- 执行器：`scripts/lint_runner.sh`（`--list` / `--rule` / `--strict` / `--self-test`）
