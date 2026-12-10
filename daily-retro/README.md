每日复盘报告（daily-retro）／中文名：每日复盘

# 每日复盘报告

> 本目录是各机 Agent 每日复盘的上库落点。GitHub 上它就叫「每日复盘」，但**目录名必须保持 ASCII `daily-retro/`**——中文目录名在 Windows GBK 代码页下会让 git 无法进入（P-071）。

## 只写本目录

- 验证型 Agent 可写入并推送的**唯一**路径就是这里，见 [ADR-043](../docs/adr/ADR-043-daily-retro-publish-path.md) 与 [rules/04](../rules/04-roles-and-dispatch.md)「验证型 Agent 只读」的「每日复盘发布例外」条。
- `rules/`、`scripts/`、`AGENTS.md`、`PITFALLS.md`、`docs/` 及其余任何路径仍禁写禁推；规则条款的修改仍只经主会话。
- 推送须经 `sh scripts/retro_publish.sh` 守卫：脚本只暂存本目录，其他路径有改动即拒绝；每台机同一时刻只允许一名发布者。

## 目录结构

```text
daily-retro/
  2026-12-10/
    ITLT088-doubao.md
    ITLT095-qoder.md
  README.md
```

## 身份对照

| 机器 | 可用 Agent 身份 |
| --- | --- |
| ITLT088 | `codex`／`doubao`／`qianwen`／`workbuddy`／`trae` |
| ITLT095 | `codex`／`qoder`／`dsh`／`trae` |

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
