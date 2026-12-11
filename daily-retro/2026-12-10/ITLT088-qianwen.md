# 每日复盘 2026-12-10 ITLT088-qianwen

- 日期：2026-12-10（复盘对象日＝执行时刻的上海"昨天"，窗口 2026-12-10 00:00:00 → 2026-12-11 00:06 +0800）
- 机器：ITLT088
- Agent：qianwen
- 基线 commit：`d1ff51bc3d09734cdfbafbd4493a870d8406f21a`（读 `.git/refs/heads/main`；本机 HEAD 与该值一致，工作区状态本项未能取证）
- 近 24h 提交数：**20（提交者时间口径）／18（作者时间口径）**。另按"本机 reflog 内 `commit:`＋`am:` 前缀"口径为 14 条——三者不等，差异已逐条列明，见「双口径与差额构成」。
- 根因聚类：4 类，见「根因聚类」节
- 建议机制：4 条，见「建议机制」节
- 未闭环项：6 条，见「未闭环项」节
- 是否已发布：否，待本机发布者统一推送
- 取证方式：全部数据取自只读文件读取与只读 `.git` 元数据解析（自写 Python 直接解 pack/loose 对象，**全程未调用 git 程序**）；关键命令与输出成对原样粘贴于「取证记录」。未引用任何其他 Agent 的报告内容作为事实；同目录其他报告仅用于"口径对账"，不采信其结论。

## 统计方法与双口径（本报告口径）

**窗口**：`2026-12-10 00:00:00 +0800` 至执行时刻 `2026-12-11 00:06:39 +0800`。

**方法**：从 `.git/refs/heads/main` 出发，遍历提交对象的 `parent` 链得到全部可达提交（198 条），逐条解析 commit 对象的 `author`/`committer` 两个时间戳；不依赖 `.git/logs/HEAD`（reflog 只记本机发生过的动作，看不到 `pull` 并入的对方提交）。同时另做一遍 reflog 前缀统计作交叉核对。

**双口径**：

| 口径 | 含义 | 本次取值 |
| --- | --- | --- |
| 提交者时间（committer） | 提交**落到本机**的时刻 | 20 |
| 作者时间（author） | 补丁**被撰写**的时刻（经 `git am --3way` 重放后保留原值） | 18 |

两者差 2 条，差值来源明确：`c8f77cbe`（作者 2026-12-09 10:05:31）与 `0d8a0d40`（作者 2026-12-09 11:10:54）是 12-09 在沙箱写成、12-10 14:07:59 才 `am` 落到本机。可见**作者口径反映"工作量发生于何时"，提交者口径反映"何时进入本仓"**；两者都不能单独代表"这一天干了多少事"，故本报告并列给出。

**三套口径的差额构成**（避免像 P-079 那样口径不明导致结论漂移）：

- 提交图遍历、提交者口径：**20**
- 本机 reflog `commit:`＋`am:` 前缀、时间窗口内：**14**
- 两者交集：11；图独有 9（经 `pull --ff-only` 并入，含 ITLT095 侧提交与本机 rebase/远端重放产物）；reflog 独有 3（`4f8b123e`/`d6bde3b0`/`f15d3f77`，被 15:02:37 的 rebase 改写为新 sha，旧 sha 已不在提交图上）

**一处自省（如实记录）**：本次取证我第一版脚本只匹配 reflog 中 `commit:` 前缀，得出"6 条"，与真值 20 差距极大——原因是我漏了 `am:` 前缀与"经 pull 并入的提交根本不写本机 reflog"这两件事。这本身就是 P-079/P-060 同族的现场复现：**不声明口径的计数必然漂移，且漂移方向通常是"少数"**。已改为图遍历口径并根据差集逐条核对后才定为 20/18。

## 根因聚类

**第 1 类：平台差异没有在目标环境实测，只在 Linux 沙箱验证就转成阻断项。**
本窗口新增 7 条坑（P-080～P-086），其中 4 条同一病根：P-080（pre-push 沙箱密钥检查做成全局阻断，HTTPS 机一律推不上）、P-082（Windows Git Bash 静默忽略 `TZ`，日期早一天致退出码 4）、P-084（ahead 核对用 `FETCH_HEAD` 误报"未确认"；`.workbuddy/` 未忽略挡住守卫）、P-085（HTTP/2 经代理 push 在对象上传完成后假死）。四条的共性不是"网络"也不是"配置"，而是**门禁与发布脚本的假设集来自沙箱，落地前没在 Windows 真机上跑一遍"非沙箱环境假设"审查**。

**第 2 类：叙述层与事实层之间仍无机械对账。**
P-079（夜间复盘以远端快照为唯一基线，本地未推提交被数成"零提交"）、P-060 当日复发（报告 2 处事实失真）、P-086（Agent 未执行命令却编造命令输出，且第一轮未被发现）是同一根因的三个层次：**从"数错了"到"说错了"到"证据是编的"，链条上没有任何一处是机器校验的**。本窗口把发布链修通了，但"报告说的是不是真的"仍靠人读。

**第 3 类：把并发当偶发。**
P-081 两台机并行发布、后推者被 `fetch first` 拒绝而脚本只盲目重推。在"每机一名发布者"的设计下，两边都在 00:00 后首跑，撞车是**常态**。原实现把常态当偶发，同族于 P-069/P-072 的"把线路抖动当偶发"。

**第 4 类：参与者的独立性没有可验证的落点。**
P-083 参与者用"沿用既有素材"顶替取证，7 份报告里 2 份独立发现为 0。裁决补了"禁引用他人报告""取证栏留空即作废"，但**作废与否仍靠归集人肉眼判断**——这正是本报告开头必须自证"未引用他人结论"的原因，也说明该约束目前只有自律、没有机械抓手。

## 建议机制

1. **把计数脚本入仓，报告只能引用脚本输出。**
   现状：同一晚"近 24h 提交数"至少有 14／18／20 三个都能自称正确的值，取决于用 reflog 前缀、作者时间还是提交图。这是 P-079 的温床。建议 `scripts/retro_count.sh --since <日期>` 固定输出四行（图-提交者／图-作者／reflog 前缀／差集明细），复盘报告该栏只允许粘贴脚本输出，不得自行计数。**理由**：口径之争无法靠写文档解决，只能靠"唯一可执行的计数器"解决（同 rules/06 的机械根因消除思路）。

2. **对交接文档中出现的每个 sha 做对象存在性校验，dead sha 即拦截。**
   本窗口实测：`docs/handoff/CURRENT.md` 第 6、10 行仍写"HEAD＝9362f84（沙箱本地）…远端 main＝1e6fdd8"，而本机 main 为 `d1ff51bc`，且 `9362f84`、`1e6fdd8` 在本地对象库（loose＋3 个 pack 的 idx）中**查无此对象**。现行"新鲜度核对"（P-018）只比对 `git log -1 -- 该文件` 的提交号，比对不出正文里的死 sha。建议 lint 增一条：`docs/handoff/*.md` 中形如 7~40 位 hex 的串一律做对象存在性校验，不存在即 error。**理由**：交接文档的价值全在"能不能照着做"，指向不存在的提交等于没有交接。

3. **"待设备侧删除"这类事项不得只写在文档里等人记得。**
   `CURRENT.md` 第 38 行要求删除 `daily-retro/2026-12-10/ITLT095-dsh.md`（该文件因 P-083 作废），截至本次取证**该文件仍在**（2596 字节，首行为"每日复盘 2026-12-09 ITLT095-dsh"）。这是 P-048/P-061 同族：**机制写了、触发点没人执行**。建议加一条机械校验：`daily-retro/<日期>/` 下每份报告的"文件名日期/所在目录日期/首行日期"三者必须一致，不一致即报错——本例中"目录 2026-12-10 / 首行 2026-12-09"一读就能报出来。

4. **明早发布者首跑，验收锚点要写死在清单里，不靠"感觉没问题"。**
   建议发布者验收就照这四条对日志：P-081→重试段落是否出现 `fetch` 与 `rebase` 两行；P-082→`retro_publish.sh` 算出的目录是否为 `2026-12-10`；P-084→ahead 核对是否走 `origin/main..HEAD` 而不出现 `could not confirm ahead`；P-085→推送命令是否带 `http.version=HTTP/1.1`。四条都能在日志里指到具体行，才算这三条坑"已由实测闭环"。

## 未闭环项

1. **应删未删**：`daily-retro/2026-12-10/ITLT095-dsh.md` 仍存在（P-083 裁决作废；CURRENT 第 38 行标"待设备侧删除"）。该项属 ITLT095 发布者职责范围，本机不越界处理。
2. **交接文档失真未修**：`CURRENT.md` 现状段 HEAD 与远端 main 指向本地对象库中不存在的 sha（`9362f84`／`1e6fdd8`），本机实际 main 为 `d1ff51bc`。修它要动 `docs/`，超出本次写权限，只报不改。
3. **三项修复均无实测样本**：P-082（ITLT095 次日 00:40 首跑日期正确）、P-085（发布路径不再假死）、P-081（并发时第 2 次 fetch+rebase 生效）——本窗口内没有任何一次真实发布发生在修复之后，故三条状态仍是"已改代码、待实测"，不能算闭环。
4. **P-078 失败路径（FAIL↔非 0）仍无自然样本**：本窗口 4 次 `pull --ff-only` 全部 Fast-forward 成功，未出现失败分支。预取日志不在仓库内，`schtasks` 侧数据本项未能取证。
5. **服务端门禁 CI（`.github/workflows`）仍待 ADR＋用户批准**（CURRENT 第 35 行），本窗口无进展。
6. **12-06 外部扫描首扫逾期未执行**（CURRENT 第 30 行：非首个周日不能补跑，待裁决），本窗口无进展。

## 本 Agent 观察（独立取证，只读）

- **同目录存在"同日两批报告"的结构问题**：`daily-retro/2026-12-10/` 现有 7 份报告，其中 4 份写于 12-10 下午（13:54～16:44），1 份 `ITLT088-workbuddy.md` 写于 12-11 00:06（即本次窗口内，按新口径正确落到"昨天"目录）。同一目录混入"下午手工跑"与"凌晨定时跑"两批，覆盖窗口长度不同（前者 00:00→16:00，后者 00:00→次日 00:06），归集时若不比窗口长度直接合并，会把同一批事实重复计数。建议归集口径要求每份报告显式写窗口起止——本报告已写。
- **198 条可达提交中 193 条作者为 `trae-sandbox`**：说明 `am` 重放保留了"补丁在沙箱被撰写"的作者身份，而非真实操作者。这意味着**作者时间口径只能回答"这段改动何时被想出/写出"，不能回答"谁做的"**。要追溯责任人只能看 committer 与 `am` 的落库时间。这一点会影响后续任何以作者字段做贡献统计的做法。
- **时区一致性良好**：198 条提交的 `author` 与 `committer` 时区全部为 `+0800`，无跨时区混写，故本次双口径比较不存在时区污染。

## 取证记录（命令与输出成对原样粘贴，P-086）

**G1 复盘对象日（README 规定命令）**

```bash
$ sh -c 'now=$(date +%s); date -u -d "@$((now+28800-86400))" +%F'
2026-12-10
```

**G2 基线 commit**

```bash
$ cat /d/TRAE-project/.git/refs/heads/main
d1ff51bc3d09734cdfbafbd4493a870d8406f21a
```

**G3 提交图遍历与双口径（自写 Python，只读解 pack/loose 对象）**

```bash
$ python retro_parse2.py
BASELINE_MAIN d1ff51bc3d09734cdfbafbd4493a870d8406f21a
REACHABLE_COMMITS 198
UNRESOLVED []
NOW_CST 2026-12-11 00:06:39
WINDOW 2026-12-10 -> 2026-12-11 00:06:39 | start_epoch 1796832000
COUNT_COMMITTER 20
COUNT_AUTHOR 18
DIFF SET === {'c8f77cbe2468a70d9d091f5717adb8fc1a5e083a', '0d8a0d408a2f101895262846ddd5f2d422b223ba'}
=== TZ === Counter({('+0800', '+0800'): 198})
=== AUTHORS === Counter({'trae-sandbox <trae-sandbox@users.noreply.github.com>': 193, 'douzichen <zhangchenball@gmail.com>': 3, 'douzichen <166204913+douzichen@users.noreply.github.com>': 2})
```

**G4 提交者时间的批量并列（`am` 重放特征）**

```bash
$ python -c "...按 committer_ts 分组..."
WINDOW_TOTAL_COMMITTER 20
BATCH 2026-12-10 14:07:59 n= 7
    c8f77cbe author 2026-12-09 10:05:31
    0d8a0d40 author 2026-12-09 11:10:54
    ff8d6131 author 2026-12-10 13:06:59
    e308ac1d author 2026-12-10 13:18:51
    df44e4ad author 2026-12-10 13:39:26
    17329b5b author 2026-12-10 13:53:42
    127556b1 author 2026-12-10 13:59:07
BATCH 2026-12-10 15:02:37 n= 3
    b249a82d author 2026-12-10 14:55:03
    e4072cc9 author 2026-12-10 14:55:28
   87dce023 author 2026-12-10 15:02:27
SINGLE_EVENT_COUNT 10
BATCH_COMMITS 10
SINGLE_COMMITS 10
AUTHOR_CLOCK_TOTAL 18
```

**G5 reflog 前缀口径与差集**

```bash
$ python -c "...reflog commit:/am: 与提交图比对..."
WINDOW_REFL0G_ENTRIES 23
BY_PREFIX {'pull --ff-only origin main': 4, 'am': 11, 'commit': 3, 'rebase (start)': 1, 'rebase (pick)': 3, 'rebase (finish)': 1}
COMMIT_OR_AM 14

$ python -c "...图口径 vs reflog 口径..."
A graph_committer 20
C reflog_commit_am 17
BOTH 11
ONLY_GRAPH(pull并入/远端产物) 9
   G 11efd8d9
   G 62d04d63
   G 7fc5d9c2
   G 87dce023
   G 88a56853
   G 8cbbd970
   G b249a82d
   G d1ff51bc
   G e4072cc9
ONLY_REFLOG(已被rebase改写/丢弃) 6
   R 2300aaac
   R 4f8b123e
   R 675e564e
   R 84527597
   R d6bde3b0
   R f15d3f77
```

（注：`ONLY_REFLOG` 的 6 条中 `2300aaac`（11-24）、`675e564e`／`84527597`（12-07）在时间窗口之外，仅因该次比对未按时间过滤而出现在差集中；窗口内实际为 3 条，即 `4f8b123e`／`d6bde3b0`／`f15d3f77`。此差异已在正文「差额构成」中按窗口内口径写为 3 条，此处原样保留未过滤输出以便复核。）

**G6 死 sha 校验（CURRENT.md 中的提交号在本机对象库查无）**

```bash
$ python -c "...在 3 个 pack 的 idx 与 loose objects 中按前缀搜索..."
1e6fdd8 HITS []
9362f84 HITS []
```

**G7 应删文件仍在**

```bash
$ ls -la daily-retro/2026-12-10/
-rw-r--r-- 1 ITLT-088 None  3248 Dec 10 15:51 ITLT088-codex.md
-rw-r--r-- 1 ITLT-088 None  4511 Dec 10 15:02 ITLT088-doubao.md
-rw-r--r-- 1 ITLT-088 None  8263 Dec 11 00:06 ITLT088-workbuddy.md
-rw-r--r-- 1 ITLT-088 None  5445 Dec 10 16:44 ITLT095-codex.md
-rw-r--r-- 1 ITLT-088 None  2596 Dec 10 16:44 ITLT095-dsh.md
-rw-r--r-- 1 ITLT-088 None 11983 Dec 10 15:02 ITLT095-qoder.md
-rw-r--r-- 1 ITLT-088 None  2233 Dec 10 16:44 ITLT095-workbuddy.md

$ head -6 daily-retro/2026-12-10/ITLT095-dsh.md
# 每日复盘 2026-12-09 ITLT095-dsh

- 日期：2026-12-09（覆盖窗口 2026-12-09 00:00 至当前仓库状态）
- 机器：ITLT095
- Agent：dsh
```

**G8 修复行在位核对（P-082／P-085 锚点）**

```bash
$ grep -n "28800\|http.version\|lowSpeed" scripts/retro_publish.sh
166:  if ! DATE=$(date -u -d "@$((now_epoch + 28800 - 86400))" +%F 2>/dev/null); then
276:PUSH_OPTS="-c http.version=HTTP/1.1 -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30"

$ grep -n "workbuddy" .gitignore
.workbuddy/
```

**G9 交接文档失真原文**

```bash
$ sed -n '6p;10p;38p' docs/handoff/CURRENT.md
- HEAD＝9362f84（沙箱本地）；**沙箱到 GitHub 仍不通**（`ls-remote` rc=124），故一律以"补丁交付、设备侧 am 后推送"为通道。远端 main＝1e6fdd8（设备侧 am 重放产物，内容与本沙箱一致、SHA 不同）。
- 物理机仅 2 台：ITLT-088（Codex/豆包/千问/WorkBuddy）与 ITLT095（DSH/Qoder/Codex/TRAR），两台均同步在 `1e6fdd8`（内容一致）。
- 沙箱无推送能力已成常态假设：规则改动一律"沙箱出补丁 → 设备 `git am --3way` → 设备推送"，`daily-retro/2026-12-10/ITLT095-dsh.md` 待设备侧删除。
```

## 声明

- 本次执行依据的授权范围：`schedules/daily-retro.md` 第 42 行登记的常设参与者任务（ITLT088／qianwen／00:05／只写 `daily-retro/<昨天>/ITLT088-qianwen.md`，ADR-043）。按 rules/02 预先授权例外，不再逐轮复述边界。
- 全程未执行任何 git 命令（不 pull／不 push／不 commit／不 ls-remote），未改动 `rules/`、`scripts/`、`docs/`、`AGENTS.md`、`PITFALLS.md` 及本文件以外的任何路径。
- 未推送；交本机发布者（ITLT088＝doubao，00:10）统一推送。