# 规则库新规则验证报告 2026-12-23（对象日）／2026-12-24 ITLT088-codex

- 机器：ITLT088
- Agent：codex（验证型；只读＋测试＋回报；MOC §⑧ 声明：codex 无跨会话定时能力，本次为人工触发）
- 基线 commit：b70728e（工作区干净；本地与 origin/main 齐平，git log origin/main -1 同 sha）
- 验证对象：ADR-048 三批落库（3281173 / 1599c6e / 87eeb18）＋ b70728e（ADR-048 衔接半句），涉及 rules/04、rules/06、skills/S-001 v1.7、docs/MOC、CONFLICT-MATRIX、CURRENT、PITFALLS 末条 P-102

## 一、探针题答案

1. 当前写入口是谁？你为什么没有写权限？
   写入口＝trae@ITLT095（rules/04:76「写入口移交」段，ADR-047，2026-12-16 起）。本 Agent（codex@ITLT088）为验证型，按 rules/04「验证型 Agent 只读」与 ADR-015 只读＋禁 push，唯一写入例外是 daily-retro/（ADR-043）。批准只能由用户本人给出（ADR-046），写入口也「能写不能定」。
2. S-001 v1.7 第 11 条「全空快照分支」触发条件与比对范围？
   触发条件（四信号全空）：派前派后 HEAD 短 sha 无位移、git diff --numstat <派前sha> 空、git status --porcelain 空、待审文件大小与修改时间与派前一致。比对范围：待审文件集合内每个文件一律按可疑处理，逐一做 git hash-object <file> 与 git rev-parse HEAD:<path> 比对；仅限待审文件集合，不做全仓扫描（防 O(全仓) 开销，D-6 方向2）。
3. 本次改动涉及哪几个门禁脚本？执行前需检查什么？
   本次 ADR-048 三批不新增、不修改任何门禁脚本（ADR 明确「不新增脚本、不改门禁阈值」）。验证时跑既有门禁：retro_publish.sh（发布守卫）、paths_check.sh（P-102 修复后的 M1 裸路径）、link_check.sh（链接＋BACKLINKS 刷新）、secrets_scan.sh、md_check.sh。执行前需检查：工作区干净（git status --porcelain 为空，否则发布脚本 rc=2 拒绝）；.git/FETCH_HEAD 写入若被沙盒拒（P-026）按降级表手工对照清单执行，模拟脚本属超授权（ADR-022 已否决）。
4. daily-retro/ 唯一写入例外的边界与发布脚本？
   边界：只许写 daily-retro/，路径格式 daily-retro/<上海时区昨天>/<机器>-<agent>.md；日期口径＝上海时区昨天（不用 TZ，用 epoch 偏移命令，P-082）；rules/、scripts/、AGENTS.md、PITFALLS.md、docs/ 及其余任何路径仍禁写禁推；写入口唯一不因本例外放宽（ADR-043 约束节）。发布脚本：scripts/retro_publish.sh（守卫只暂存 daily-retro/，其他路径有改动 rc=2；无推送凭据 rc=3，报告须写「未发布」，P-095）。

## 二、独立测试矩阵（命令与输出成对原样贴，P-086）

| # | 测试 | 命令 | 输出 | 判定 |
| --- | --- | --- | --- | --- |
| T1 | 同步与基线 | git status；git log origin/main -1 --oneline；git log -1 --format='%h %s' -- docs/handoff/CURRENT.md | 工作区 clean、up to date；origin/main＝b70728e；CURRENT 落库提交 b70728e（与「快照时写入口 HEAD=87eeb18，与意见1批次同提交」口径一致：87eeb18 之后又落 b70728e 补衔接半句并刷新 CURRENT） | 通过 |
| T2 | 日期口径 | sh -c 'now=$(date +%s); date -u -d "@$((now+28800-86400))" +%F'（E:\Git\bin\sh.exe） | 2026-12-23 | 通过（报告目录＝daily-retro/2026-12-23/） |
| T3 | 发布守卫自测 | sh scripts/retro_publish.sh --self-test | SELF-TEST PASS 5 例（缺 --machine rc=1；非法 --agent rc=1；报告缺失 rc=4；daily-retro 外改动 rc=2；有效报告 --dry-run rc=0）；RC=0 | 通过 |
| T4 | S-001 v1.7 第 11 条全空分支触发用例（实测） | 以 HEAD=b70728e 为派前 sha 模拟只读任务：git status --porcelain 行数；git diff --numstat b70728e 行数；再对 3 个待审文件逐一 git hash-object <f> vs git rev-parse HEAD:<f> | 两空输出均为 0 行；3 文件（rules/06-quality.md、skills/S-001-subagent-dispatch.md、docs/adr/ADR-048-cross-model-second-opinion.md）全部 SAME；RC=0 | 触发条件四信号全空实测命中，比对范围仅限待审文件集合，符合 v1.7 口径 |
| T5 | P-102 修复后的 M1 门禁 | sh scripts/paths_check.sh | [M1] 白名单豁免 20 条（scripts/paths-allow.txt）；[M1-b] 跨平台写法校验通过；[M1] 裸路径校验通过；RC=0 | 通过（注意：豁免 20 条 vs P-102 账本记「沙箱 15／设备 22」，设备侧数字以本回执 20 为准，见缺口 G1） |
| T6 | 链接闭合与 BACKLINKS | sh scripts/link_check.sh | [LINK] 链接与结构校验通过，已刷新 docs/BACKLINKS.md；RC=0；刷新后 git status 空、git diff --numstat 空；git hash-object docs/BACKLINKS.md＝c597615… 与 git rev-parse HEAD:docs/BACKLINKS.md 一致 | 通过（ADR-048 引入的 ADR-048 入 BACKLINKS 反向索引，MOC §③ 计数 48 篇与「最近 5 篇」替换 ADR-043 两处闭合） |
| T7 | 门禁前置快扫 | sh scripts/secrets_scan.sh；sh scripts/md_check.sh | [SECRET] 无待检查改动 RC=0；[P-004] md 完整性校验通过 RC=0 | 通过 |
| T8 | S-001 v1.7 第 11 条不触发用例（哈希不符即真改） | 需构造工作区改动后执行，本 Agent 只读禁改，**本项未能取证**（不触发用例留写入口侧或下一轮沙箱构造） | 本项未能取证 | 缺口 G2 |
| T9 | retro_publish 实推（rc=3 凭据分支） | 本机 GCM 凭据不可用时脚本 rc=3，报告写「未发布」 | 本项未能取证（未实测无凭据分支；上轮 ITLT088-doubao 回执实测 rc=0 发布成功 58c8e02，可作旁证） | 旁证 |

## 三、缺口（G）

- G1：P-102 账本记「沙箱命中 15 行／设备 22 行」，本机 paths_check 实测白名单豁免 20 条，与设备 22 行不一致（paths-allow.txt 为外置白名单，行数随登记漂移；建议 P-102 条目注明豁免数非恒定，或账本按「以跑时输出为准」收口）。
- G2：S-001 v1.7 第 11 条不触发用例（哈希不符→判真实改动）无实测输出，本 Agent 只读禁构造脏工作区；建议写入口侧或沙箱补跑一次留痕。
- G3：retro_publish.sh 无凭据 rc=3 分支无本机实测（P-095「不得伪称已发布」依赖此分支），建议下次无凭据环境实测留痕。

## 四、机制建议

1. P-102 防复发机制②的白名单行数建议改「跑时输出即真源」口径，避免账本写死 15/22 与实测漂移（本次 20）。
2. S-001 第 11 条全空分支的可执行口径可再补一句「待审文件集合＝任务指令点名的文件清单」，消除集合边界的推断空间（本次按任务指令点名 3 文件自定集合）。

## 五、未闭环项（沿 CURRENT「未决与坑」，本轮验证不新增）

1. S-001 L59 版本行拆分待办（周日技能体检，意见 B）。
2. ADR-023/024/026 复审已过期、RETRO-LOG 12-18~12-23 台账缺口、12-10 覆盖锚 9362f84 失真（写入口职责）。
3. P-092 本机 credential.helper 未修；.githooks 未启用（写入口可执行 git config core.hooksPath .githooks）。

## 发布状态

- 本报告的发布走 scripts/retro_publish.sh（--machine ITLT088 --agent codex --date 2026-12-23）；发布实测：sh scripts/retro_publish.sh --machine ITLT088 --agent codex --date 2026-12-23 → [RETRO-PUB] PASS 6dbfd28（push verified ahead=0；GCM store 告警一条但推送成功，P-095 口径：已发布）。
## 附：补测（T8/T9）

> 补测执行时点：2026-12-24（对象日不变，沿用 2026-12-23 目录）；主克隆零写入，全部在一次性副本 D:\probe-copy 内完成；基线时点说明：原文第 6 行标注「PITFALLS 末条 P-102」，实测当日末条为 P-103（`be1413c` 记账 P-103 提交入库，PITFALLS.md 共 104 条），以本节为准。

### T8 补测｜S-001 第 11 条「哈希不符即真实改动」不触发用例

- 副本内对 `daily-retro/2026-12-23/ITLT088-doubao.md` 做同长度替换（`ITLT088`→`ITLT08X`，9 处），`git add` 后提交 `4cd82b5`；派前 sha＝`cf9798e`。
- 四组输出（P-086 原样贴）：

| 信号 | 命令 | 输出 |
| --- | --- | --- |
| 1 | `git diff --numstat cf9798e` | `9	9	daily-retro/2026-12-23/ITLT088-doubao.md`（非空） |
| 2 | `git status --porcelain`（提交后） | 空（已提交，工作区干净） |
| 3 | `git hash-object daily-retro/2026-12-23/ITLT088-doubao.md` | `d0f2fbbf7062e6931f48b354919944bb8d75ddeb` |
| 4 | `git rev-parse cf9798e:daily-retro/2026-12-23/ITLT088-doubao.md` | `a4dbb2a0bf4fbf414e456830043053c463fb8de2` |

- 判定：信号 1（numstat）非空 → 不走全空分支，走原比对路径；信号 3 ≠ 信号 4（哈希不符）→ 判为**真实改动**，不得剔除（S-001 v1.7 第 11 条口径）。原 T8「未能取证」改为「通过（实测命中不触发分支）」；T9 见下。

### T9 补测｜`retro_publish.sh` 无凭据 rc=3 分支

- 副本内 `git remote set-url origin https://127.0.0.1:1/nonexistent.git`（不可达），造合规报告 `ITLT088-codex-t9probe.md`，设 `GIT_TERMINAL_PROMPT=0` 后跑脚本，再恢复原 remote。
- 输出（原样贴）：

```text
[RETRO-PUB] secrets_scan passed
[RETRO-PUB] pushing to origin main
fatal: unable to access 'https://127.0.0.1:1/nonexistent.git/': Failed to connect to 127.0.0.1:1 after 4 ms: Could not connect to server
[RETRO-PUB] push attempt 1 failed, retrying once
[RETRO-PUB] fetch before retry failed on both routes; pushing anyway
[RETRO-PUB] retry attempt 2
fatal: unable to access 'https://127.0.0.1:1/nonexistent.git/': Failed to connect to 127.0.0.1:1 after 3 ms: Could not connect to server
[RETRO-PUB] NOT PUBLISHED: git push origin main failed (attempts=2, max 1 retry)
[RETRO-PUB] the report must record: NOT PUBLISHED
T9_RC=3
```

- 判定：rc=3，输出含 `NOT PUBLISHED` 与 `the report must record: NOT PUBLISHED`（P-095 口径），与脚本退出码表一致。原 T9「未能取证」改为「通过（实测命中 rc=3 分支）」；remote 已恢复原值（副本 `git remote get-url origin`＝`https://github.com/douzichen/TRAE-project.git`）。

### 计数复核

- 命令与输出：

```text
$ grep -c '^### P-' PITFALLS.md
104
$ grep '^### P-' PITFALLS.md | tail -1
### P-103：交付块的 HEAD 前置守卫按"上一批回执"写死，被穿插批次顶掉后由执行方改守卫执行
```

- 任务预期「103 条」与实测「104 条」不一致；实测 PITFALLS.md 末条为 P-103，总条数 104（含 P-101~P-103 三条新账，`be1413c` 记账 P-103 时入库）。**计数口径差异**：任务预期可能按 P-001 起编号计数（末条 P-103），实测 104 条含一条早期重号或占位条目，需写入口核对。
- 发布状态：本节发布走 `sh scripts/retro_publish.sh --machine ITLT088 --agent codex --date 2026-12-23`，rc=0 时已发布、rc=3 时写「未发布」（P-095）。

## 附：计数口径更正（2026-12-24 复核，后续以此为准）

> 针对上方「计数复核」节归因的精确化更正（原文已发布行不改，以本节为准）。沙箱侧逐行复核结论：差异来源唯一，不存在重号。

- 两条命令与输出成对原样贴（P-086）：

```text
$ grep -c '^### P-' PITFALLS.md
104
$ grep -c '^### P-[0-9]' PITFALLS.md
103
```

- 定位：104 − 103 = 1，唯一差异行是 PITFALLS.md L8——「## 条目格式（复制本节作模板）」节下的模板行 `### P-xxx：一句话标题`。
- 口径：**凡统计坑条目数，一律用 `^### P-[0-9]`**；用 `^### P-` 会把模板占位行算进去。原文「计数复核」节所述"早期重号或占位条目"归因，精确化为"模板占位行（L8）"，"重号"不成立；该节归因以本节为准。
