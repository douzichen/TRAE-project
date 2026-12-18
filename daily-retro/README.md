每日复盘报告（daily-retro）／中文名：每日复盘

# 每日复盘报告

> 本目录是各机 Agent 每日复盘的上库落点。GitHub 上它就叫「每日复盘」，但**目录名必须保持 ASCII `daily-retro/`**——中文目录名在 Windows GBK 代码页下会让 git 无法进入（P-071）。

## 只写本目录

- 验证型 Agent 可写入并推送的**唯一**路径就是这里，见 [ADR-043](../docs/adr/ADR-043-daily-retro-publish-path.md) 与 [rules/04](../rules/04-roles-and-dispatch.md)「验证型 Agent 只读」的「每日复盘发布例外」条。
- `rules/`、`scripts/`、`AGENTS.md`、`PITFALLS.md`、`docs/` 及其余任何路径仍禁写禁推；规则条款的修改仍须经用户批准（[ADR-046](../docs/adr/ADR-046-approval-vs-review.md)），按 [ADR-047](../docs/adr/ADR-047-write-entry-cutover-to-itlt095.md) 自 2026-12-16 起写入口为 `trae@ITLT095`（原主会话降为只读复审，见 [rules/04](../rules/04-roles-and-dispatch.md)「写入口移交」段）。
- 推送须经 `sh scripts/retro_publish.sh` 守卫：脚本只暂存本目录，其他路径有改动即拒绝；每台机同一时刻只允许一名发布者。

## 目录结构

```text
daily-retro/
  2026-12-09/            ← 2026-12-10 下午首轮试跑产物（窗口跨两日，仅此一次，不再新增）
  <YYYY-MM-DD>/          ← 正常口径：复盘对象日＝执行时刻的上海"昨天"
    ITLT088-doubao.md
    ITLT095-qoder.md
  README.md
```

### 日期口径（2026-12-10 用户裁决，唯一口径）

目录名＝**复盘对象日**，即「执行时刻的上海时区昨天」，不用"当日目录"。理由：所有自动任务都在凌晨 00:05～00:40 触发，此时被复盘的那一天必然是昨天；用"当日"会产出一份几乎空的报告。

计算命令（不得用 `TZ=Asia/Shanghai date`，Windows Git Bash 会静默忽略 TZ，见 P-082）：

```bash
sh -c 'now=$(date +%s); date -u -d "@$((now+28800-86400))" +%F'
```

人工补跑（非凌晨）时，必须显式传 `--date`，并保证"所写文件的目录"与"发布者计算出的目录"一致，否则发布脚本会以退出码 4 停住。

## 身份对照

| 机器 | 可用 Agent 身份 |
| --- | --- |
| ITLT088 | `codex`／`doubao`／`qianwen`／`workbuddy`／`trae` |
| ITLT095 | `codex`／`qoder`／`dsh`／`trae` |

### 两种角色（2026-12-10 起）

| 角色 | 每台机 | 能做什么 | 不能做什么 |
| --- | --- | --- | --- |
| 参与者 | 多人 | 只写自己的报告文件 | 任何 git 命令；引用其他 Agent 的报告内容充当事实（P-083）；写 `daily-retro/` 之外的路径 |
| 发布者 | 1 人 | 写自己的报告 + `retro_publish.sh` 统一推送本目录全部文件 | 直接 `git push`；推送 `daily-retro/` 之外的任何路径 |

本日无报告的 Agent，归集时须显式写「本日无 <agent> 视角」，不得默认其无问题。

### 证据口径（2026-12-10，P-086）

- 报告里的任何命令证据，必须**命令与输出成对、原样粘贴**；禁止"重述""整理后输出""示例格式"。
- 无法执行命令时写「本项未能取证」，不得用记忆或推测补写输出。
- **编造证据一经发现，该 Agent 当轮全部结论降为「未取证」，须整批重出**，不得只更正被点破的那一条。

## 报告模板

复制下面骨架，文件名用 `<机器>-<agent>.md`（全 ASCII），放在当日日期目录下。

```markdown
# 每日复盘 <YYYY-MM-DD> <机器>-<agent>

- 日期：
- 机器：
- Agent：
- 基线 commit：
- 近 24h 提交数：
- 根因聚类：
- 建议机制：
- 未闭环项：
- 是否已发布：是／未发布
```

## 发布与如实声明

- 发布命令：`sh scripts/retro_publish.sh --machine <机器> --agent <agent> [--date <YYYY-MM-DD>]`。
- **无推送凭据时，报告里写「未发布」，不得伪称已发布**；脚本以退出码 3 结束即为未发布。
- 沙箱定时复盘不承担上传（无凭据、不持久化），其产物不作为本目录来源。
