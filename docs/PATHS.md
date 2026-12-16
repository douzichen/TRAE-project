# 写入落点机制（通用）＋ 本仓登记

> **这份文件承担两个角色，请注意区分：**
> 上半部分是**通用机制**（对任意项目成立，不含任何项目路径）；
> 下半部分是**本规则库仓库自己**的落点登记（它本身也是一个"项目"）。
>
> **其他项目不要把路径写进本文件**——各自在项目仓库里复制 [templates/PATHS.template.md](../templates/PATHS.template.md) 建一份 `docs/PATHS.md`。
> 决策见 [ADR-044](adr/ADR-044-write-target-registry.md)。
> **路径一律用正斜杠**（`D:/proj/out`）：Windows 下反斜杠会被 shell 与 PowerShell 层层吞掉，脚本无法还原。

## 一、通用机制（与项目无关）

**问题**：产出落点由执行者自行认定，导致"内容全对、交付为零"（P-094）。

**机制**：**路径真源下沉到项目 + 写入白名单 + fail-closed**。

| 层 | 放什么 | 不放什么 |
| --- | --- | --- |
| 规则库（本仓） | 格式、校验器、规则条款、模板 | **任何项目的具体路径** |
| 项目仓 | 该项目的 `docs/PATHS.md`（真实路径） | 校验逻辑 |

**校验器**：`scripts/target_path_check.sh`

```bash
# 指定项目登记表（推荐，跨项目工作时显式传）
sh scripts/target_path_check.sh --registry /path/to/project/docs/PATHS.md --validate
sh scripts/target_path_check.sh --registry /path/to/project/docs/PATHS.md --resolve deliver
sh scripts/target_path_check.sh --registry /path/to/project/docs/PATHS.md --check "D:/x/y.md"

# 省略 --registry 时按顺序自动发现：$PWD/docs/PATHS.md → 规则库仓 docs/PATHS.md
```

退出码：`0` 通过／`1` 参数错／`2` 拒绝（未知或未确认落点）／`3` 真源缺失／`4` 登记表非法。

**五条规则（所有项目一致）**

1. 白名单而非黑名单——只有 `ready` 的 key 之下允许写入；
2. 未知即停——没登记就问用户，禁止自拟目录；
3. 声明式写入——交付写 `落点 key=<key> → <路径>`；
4. 不许越界——不新建未登记目录、不改盘符、不改大小写变体；
5. 路径变更先改表——不允许"先写着回头补"。

## 二、本仓（规则库）自己的登记

```paths
# key|状态|路径|用途|写入权限|归属
# 两机克隆路径不同，故各登记一条；不登记 ITLT095 的次级克隆 D:/TRAE-project（与 repo-088 同串，会触发 DUP_PATH）
repo-088|ready|D:/TRAE-project|规则库克隆（ITLT088 主用）|可写|用户 2026-12-10 指定
repo-095|ready|C:/Users/ITLT095/TRAE-project|规则库克隆（ITLT095 主用，同步对象）|可写|CURRENT 2026-12-08 实测
retro-088|ready|D:/TRAE-project/daily-retro|每日复盘报告（仅 .md）|可写|ADR-043
retro-095|ready|C:/Users/ITLT095/TRAE-project/daily-retro|每日复盘报告（仅 .md）|可写|ADR-043
sandbox|ready|/workspace|沙箱工作区（无推送权限，只出补丁）|可写|本库约定
```

> 说明：这五条描述的是**本仓库在两台机器上的克隆**，不是通用路径。别的项目照抄格式、换成自己的路径。
> 已知限制：ITLT095 的次级克隆 `D:/TRAE-project` 不单独登记，在该机对该路径跑 `--check` 会命中 `repo-088`；写入前须人工确认是否为主用克隆（次级克隆不是同步对象）。

## 三、已知反例（P-094）

2026-12-11：某 Agent 把成品写到自己新建的目录（自认为"不动真件"）。用户的审查路径在底稿盘与台账盘，那个目录**根本不会去看**。产物没丢，等于没交付。

结论：**"写哪儿"不是技术细节，是交付的一部分**。位置错＝交付失败，即使内容全对。
