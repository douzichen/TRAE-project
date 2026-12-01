# ADR-038：建立可执行规则（lint）注册表与沉淀治理

- 日期：2026-12-01
- 状态：已接受（2026-12-01）
- 关联：[rules/06](../../rules/06-quality.md)、[rules/09](../../rules/09-precipitation.md)、[rules/10](../../rules/10-lessons.md)、[rules/16](../../rules/16-feature-test-coverage.md)、[P-049](../../PITFALLS.md#p-049)、[P-050](../../PITFALLS.md#p-050)、[P-052](../../PITFALLS.md#p-052)

## 背景

1. 现有 23 个门禁脚本（`scripts/*.sh`，不含本 ADR 落地的 `lint_runner.sh`）只有"过/不过"两态，没有规则 ID、严重级与参数 schema；新增约束只能整体阻断或整体放行，无法做渐进治理。
2. 用户要求一条完整链路："发现问题 → 子 Agent 写规则 → 汇总去重 → 主审 → 成为标准 lint 规则"，且沉淀形态必须是可执行规则，不是再加一段文本条款。
3. **流程违规补正**：本体系的首次交付（提交 7bd19ed、e9e832c）由主会话按轻/中级处理，未走 rules/06 要求的对抗审查 + ADR + D-1~D-7，也未按 rules/16 产出功能点测试矩阵。本 ADR 为事后补正，属流程违规的整改产物；此处如实记录，不掩盖、不追认原交付合规。
4. 补正必须回答四件事：规则落在哪一册、如何分级开关、如何防止双源漂移、如何退役；并说明为什么不在本仓直接引入 ESLint 类工具。
5. 约束：本仓当前实测 0 个 `.js/.ts/.py` 源码文件，规则对象是文档结构、链接与台账，不是 AST；同时不得因建设 lint 而扩爆最小必读集或 CONFLICT-MATRIX。

## 候选方案

| 方案 | 内容 | 结论 | 理由 |
| --- | --- | --- | --- |
| A | 新建 `rules/17` 独立分册 + 全套执行器 | 否决 | 需把 CONFLICT-MATRIX 扩至 22×22，结构膨胀；且规则沉淀本质属 rules/09 的经验沉淀，另立分册与总纲路由表冲突 |
| B | 并入 rules/09 + `docs/LINT-REGISTRY.md` + `scripts/lint`（registry.conf + 规则脚本） | 采纳 | 沉淀归沉淀册，机器真源与人读版分离，执行器独立可测；不新增分册、不扩预算 |
| C | 只写流程文档、不建执行器 | 否决 | 仍是文本条款，违反 rules/10「自动检查 > 模板 > 文本」，且无法机检误报 |
| D | 直接引入 ESLint 等外部工具 | 否决 | 本仓无可 lint 源码（0 个 .js/.ts/.py），规则对象是文档结构与台账，不是 AST；引入工具属空转 |
| E | 全量建设（含项目侧 ESLint/Prettier/CI 模板） | 否决 | 当前无真实业务代码可验证，先建模板只会产生无人使用的设施；待有源码再按 D 复活 |
| F | 改用 CI 或 pre-push 承载 | 否决 | 仓库无 CI；pre-push 只在本机生效且更晚暴露。保留 pre-commit 为第一道，CI 列为后续可选项 |

## 决策

1. **落点**：沉淀流程写入 [rules/09](../../rules/09-precipitation.md)「可执行规则（lint）的沉淀」；机器真源 `scripts/lint/registry.conf`；人读版 [docs/LINT-REGISTRY.md](../LINT-REGISTRY.md)；执行器 `scripts/lint_runner.sh`。
2. **三态严重级**：`off` / `warn` / `error`，禁止只有开关；`off` 跳过执行但保留编号与条目，`warn` 只报不阻断，`error` 命中使退出码为 1。
3. **准入门槛**：无正例与反例（`--self-test`）不得入表；新规则默认 `off`/`warn`，若合入前已提供**零误报证据**（正反例含边界用例＋全仓实跑通过），可直接定 `error` 并在本 ADR 记录证据，否则必须先 `warn` 观察。
4. **防双源**：新增规则前先查 `scripts/` 是否已有等价门禁；已有则复用其 ID 并在注册表登记，不另写一份，避免同一判据两处维护。
5. **执行口径**：`--list` 列注册表、`--rule` 跑单条、`--error-only` 供 pre-commit、`--strict` 把 warn 也视为失败、`--self-test` 跑正反例；默认运行仅 error 命中使退出码为 1。
6. **当前三条**：R-001（warn，HEAD 当天须有 METRICS 入账行）、R-002（error，工作区不得有未跟踪敏感/临时文件）、R-003（error，ADR 编号连续且全部登记 INDEX）；三条均不可自动修。
7. **观察期**：R-001 以 warn 挂 pre-commit，不阻断提交；观察两周零误报后再按 rules/09 链路评估晋升。

## 影响面表

| 改动 | 直接效果 | 二阶 | 三阶 | 风险与缓解 |
| --- | --- | --- | --- | --- |
| 新建 `scripts/lint/registry.conf` | 规则 ID、严重级、脚本、正反例集中为唯一真源 | 执行器与文档都从同一处读取 | 新增规则不再散落于各脚本的硬编码 | 手工写坏格式 → 执行器跳过空行/注释，`--list` 可自查 |
| 新建 `scripts/lint_runner.sh` | 统一执行、分级退出、支持单条与自测 | pre-commit 只需接一个入口 | 规则增减不再改 hook | 执行器本身出错会挡全部规则 → 独立 `--self-test` 先验 |
| 新建 R-001/R-002/R-003 | 三条判据可机械执行并带正反例 | 台账、敏感文件、ADR 编号从人工检查转为机器检查 | 误报可定位到具体规则 ID 并单独降级 | 误报 → 观察期与误报率阈值（见推翻条件）兜底 |
| `.githooks/pre-commit` 接入 `--error-only` | error 级阻断提交，warn 级不阻断 | 新增 error 规则自动纳入，无需改 hook | 提交体验与规则严格度可分级调节 | 阻断过频 → 按推翻条件改 pre-push/夜间执行 |
| rules/09 新增 lint 沉淀节 | 沉淀流程有唯一落点 | 子 Agent 按链路写规则、主审只做审批 | 减少"口头规则"与重复造轮子 | 文本级流程仍可能被绕过 → 由注册表与测试矩阵补证 |
| `hooksPath` 仅存 `.git/config`（未跟踪） | 本机 pre-commit 生效，干净克隆/只读 Agent 默认无钩子 | lint 对其静默失效，误以为"已挂门禁" | 跨环境结论不一致 | 交付与同步提示词要求手工跑 `--error-only`，并在交付中报出结果 |

## 否决项与推翻条件

- **否决 A**：新建 rules/17 会扩 CONFLICT-MATRIX 至 22×22，且沉淀本属 rules/09，拆分只增加结构噪声。
- **否决 C**：只写文档不建执行器，等于回到"规则文本"，违反 rules/10 的优先级，且误报无法量化。
- **否决 D/E**：本仓当前无 `.js/.ts/.py` 源码，AST 级工具无用武之地；全量模板在无真实代码时属空转设施。
- **推翻条件 1**：若仓库出现真实业务源码（`.js/.ts/.py` 任一类成规模），应改走 AST 级 lint，候选 D 复活，本注册表降为文档结构规则子集。
- **推翻条件 2**：任一规则在连续 10 次全仓实跑中出现 ≥1 次假阳性（人工复核确认），即降级 `warn` 并修复（保留编号，条目不删）。
- **推翻条件 3**：若 R-001 观察两周仍红且属误报，不得升 `error`，须改判据或退役，不得以"观察期已满"强行晋升。
- **推翻条件 4**：若 pre-commit 的 lint 段耗时 >5 秒或阻断频次明显影响提交，改为 pre-push/夜间执行，不牺牲提交体验。
- **推翻条件 5**：若注册表条目 >30 且人工维护成本超过收益，按域分卷或拆册，另立 ADR。

## 已知限制

- R-001 当前为 `warn`，不阻断提交；"METRICS 落后"仍可能在观察期内被放行。
- 三条规则均不可自动修（无 `--fix`），命中后只能人工修改，规则只负责发现。
- 当前无豁免注释机制（保持判定确定性）；确需豁免只能改参数（如 `--file` 指向排除后的清单），会牺牲判定完整性。
- 判定依赖脚本模式匹配，语义级误报不能为零；观察期仍需人工复核，不得把"自测全绿"当作零误报证明。
- 生效前提是 `git config core.hooksPath .githooks` 已设置；未设置时 lint 只能手动运行，属环境前提而非规则缺陷。

## 交付与验证

- 功能点测试矩阵见 [reports/lint-system-test-matrix.md](../../reports/lint-system-test-matrix.md)：F1~F4 各 4~5 项，双视角、五字段，另单列 3 项未实现缺口。
- 自测：`sh scripts/lint_runner.sh --self-test` 全绿；`--error-only` 已接入 `.githooks/pre-commit`。
- 未实现缺口（空注册表告警、并发写锁、豁免授权机制）在矩阵中如实标注，不包装为已通过。

## 相关链接

- 沉淀流程：[rules/09](../../rules/09-precipitation.md)
- 人读版注册表：[docs/LINT-REGISTRY.md](../LINT-REGISTRY.md)
- 机器真源：[scripts/lint/registry.conf](../../scripts/lint/registry.conf)
- 执行器：[scripts/lint_runner.sh](../../scripts/lint_runner.sh)
- 坑与测试：[P-049](../../PITFALLS.md#p-049)、[P-050](../../PITFALLS.md#p-050)、[P-052](../../PITFALLS.md#p-052)、[lint 测试矩阵](../../reports/lint-system-test-matrix.md)

## 对抗审查（2026-12-01）

独立反方子 Agent 判"不通过"，8 条意见与处置：

| # | 反方意见 | 处置 |
| --- | --- | --- |
| 1 | R-002 按空白分词，中文/空格路径漏报 | 已修：改 `git status --porcelain -z`＋`read -d ''`，self-test 扩为中文/空格/普通/豁免 4 用例 |
| 2 | registry 末行无换行会丢、字段数不校验 | 已修：`read || [ -n "$line" ]`、行 trim、非 6 字段报错 exit 2 |
| 3 | `--error-only` 仍打印"warn 命中 0 条"造成统计失真 | 已修：error 模式改报"warn 未扫描（--error-only）" |
| 4 | R-003 收 ADR-0010/ADR-1/ADR-002.bak.md，且前导 0 按八进制 | 已修：仅认 `^ADR-[0-9]{3}-`，用 `10#` 十进制；无合法文件 exit 2 |
| 5 | R-001 未固定时区，跨日误判 | 已修：`TZ=Asia/Shanghai`＋`format-local` |
| 6 | `--rule R-999` 与 `--self-test R-999` 假绿 | 已修：未注册 ID 输出报错并 exit 2 |
| 7 | link_check 对"未暂存"一律提示改用反引号，误导 P-052 场景 | 已改文案：区分本地专属路径与本次新增未暂存，判定仍为失败 |
| 8 | rules/09、LINT-REGISTRY、ADR 与测试矩阵口径漂移 | 已改：error 准入补"零误报证据"例外，门禁数改为以钩子为准，矩阵重写并标 3 项缺口 |
| 9 | 自测依赖 `rm` 清理绝对路径，Windows 安全删除包装器下正例失败（WorkBuddy 实测） | 已修：改进程替换读取＋用例独立子目录，不再逐例删除；trap 清理失败不影响判定（P-053） |
| 10 | Windows CRLF 伪改动显示 M 但 numstat 为空，阻断快进 | 已定判据与动作：`restore --source=HEAD` 后重试，禁 commit/reset（P-054）；`.gitattributes` 待评估 |

审查日期 2026-12-01，结论：整改后通过（8 条均已实测复现并修复/改文案）。
