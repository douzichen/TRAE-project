# 同步自动化：只读预取（L1）＋ 开工口令（L2）

> 决策依据：[ADR-042](adr/ADR-042-sync-automation.md)。核心判断：**同步的可靠性取决于"开工时可知且可控"，不取决于"凌晨是否有人跑"。**

## 为什么不做"每天凌晨跑 Agent"

| 问题 | 后果 |
| --- | --- |
| 无人值守出错无人处置 | 凌晨 `pull` 撞冲突、钩子报错、路径失效都需要人决定；Agent 会卡住或自行猜方案，两者都危险 |
| 静默失败 | 定时任务最典型的故障是"跑了但没成"却没人看日志（[P-065](../PITFALLS.md) 同族） |
| 身份越界 | 外部 Agent 是只读角色（[rules/03](../rules/03-skill-sync.md)），让它们自动写规则＝多源分叉 |
| 成本错配 | 规则库多数日子零变更，每次却要完整启动一个会话（系统提示＋工具加载＋文档读取） |

## L1：只读预取（零 token，可失败）

脚本：[scripts/prefetch.sh](../scripts/prefetch.sh)。**只做 `git fetch`**，不 pull、不合并、不动工作区、不需要凭据。

```sh
sh scripts/prefetch.sh            # 预取本仓库
sh scripts/prefetch.sh /path/repo # 预取指定仓库
```

日志写在 `.git/prefetch.log`（在 git 目录内，不进工作区、不会被提交）：

```
2026-12-08 01:00:02 OK HEAD=566c7a6 ahead=0 behind=1 origin/main=xxxxxxx
2026-12-08 01:00:05 FAIL fetch 失败 HEAD=566c7a6（引用未更新，仓库状态未变）
```

### 注册为每日 01:00（Windows，管理员 PowerShell 执行一次）

**注册前必须先 `git pull` 到含本脚本的版本**，否则任务建成功、执行时报 `scripts/prefetch.sh: No such file or directory`（2026-12-08 实测踩到）。

```powershell
cd D:\TRAE-project
git pull --ff-only          # 确认 scripts/prefetch.sh 已存在
Test-Path .\scripts\prefetch.sh
```

**推荐做法：包一层 .ps1，避免多级引号**（`schtasks /TR` 里嵌套双引号在跨 Shell 传递时极易变形）

```powershell
# 存为 C:\trae-archive\prefetch-task.ps1
Set-Location 'D:\TRAE-project'
& 'E:\Git\bin\sh.exe' 'scripts\prefetch.sh'
exit $LASTEXITCODE
```

> 末行 `exit $LASTEXITCODE` 必须有：没有它，`prefetch.sh` 的 `exit 1` 被 PowerShell 吞掉，任务计划程序的「上次运行结果」恒为 0，失败被显示成成功（[P-078](../PITFALLS.md)）。判成败只认日志末行。

```powershell
schtasks /Create /TN "TRAE-prefetch" /SC DAILY /ST 01:00 /F `
  /TR "powershell -NoProfile -ExecutionPolicy Bypass -File C:\trae-archive\prefetch-task.ps1"
```

**验证（三步，缺一不算成功）**

```powershell
schtasks /Query /TN "TRAE-prefetch" /FO LIST      # 1) 任务存在、下次运行时间正确
schtasks /Run   /TN "TRAE-prefetch"               # 2) 立即试跑一次
Get-Content D:\TRAE-project\.git\prefetch.log -Tail 2   # 3) 末行须是 OK 开头
```

> 判据：**日志出现 `OK` 行才算真跑过**。出现 `FAIL` 行时必须带 `原因=` 字段（见 [P-068](../PITFALLS.md)）——没有原因的 FAIL 等于没有信息。"任务已创建"与"任务能跑"是两件事——2026-12-08 就出现了"创建成功、执行报文件找不到"。
> 若日志无新行，检查：仓库路径是否正确、`sh.exe` 路径是否存在。**「上次运行结果」不能作判据**——旧 wrapper 不透传退出码时它恒为 0（[P-078](../PITFALLS.md)）；2026-12-09 起 `setup_prefetch_task.ps1` 生成的 wrapper 末行已带 `exit $LASTEXITCODE`，存量设备需重新生成或手工补该行。

### 常见失败：`Recv failure: Connection was reset`

直连 GitHub 不稳定时的典型报错，与任务配置无关（2026-12-08 实测：`git pull` 成功后 8 秒，同一仓库 fetch 即被重置）。脚本已含**最多 1 次**重试（ADR-042 边界，不循环重试）。

频繁出现时检查代理：

```powershell
git config --global --get http.proxy      # 空 = 未配代理
echo $env:HTTP_PROXY                      # 空 = 环境变量未设
```

若公司或本机有代理（如 `127.0.0.1:7890`），配一次即可：`git config --global http.proxy http://127.0.0.1:7890`。

### 不要为 git 单独配 http.proxy（TUN 模式下会双层代理）

实测（2026-12-08，Windows + Clash）：7890 端口由 `clash` 监听，但给 git 配 `http.proxy=http://127.0.0.1:7890` 后报 `Proxy CONNECT aborted` 全量失败；`git config --unset http.proxy` 后直连即刻成功。

原因：Clash 在 TUN / 系统代理模式下已在网络层接管流量，git 再指一次代理等于套两层，隧道被断开。

**处置**：`git config --global --get http.proxy` 为空就不要配；已配过的用 `--unset` 撤掉。代理判断用 `curl.exe -I https://github.com -m 20` 直连测，通了就别动。

### 拉不通先分层：TCP 通但全站 TLS 失败＝本机 TLS 后端故障

实测（2026-12-08 DSH）：`Test-NetConnection` 对多个 GitHub IP 的 443 全部 `TcpTestSucceeded=True`，但 `curl` 与 `git` 对**包括百度在内**的所有 https 均报 `schannel: SEC_E_NO_CREDENTIALS`。这不是封锁、不是 P-069 的 IP 段被拦，而是 Windows schannel 客户端凭据链失效。

```
判据：TCP 通 ＋ 百度 https 也失败 ⇒ 本机 TLS 后端故障（P-072）
修法：git config --global http.sslBackend openssl   （可 --unset 回滚；属 TLS 实现选择，非凭据）
验证：git ls-remote origin main                     （改后立即返回 sha）
```

**探针优先用 `git ls-remote`，不要用 curl**——干活的客户端才是真判据，两者 TLS 后端可能不同。

### 日志一律 ASCII

`sh` 按 UTF-8 写中文、`Get-Content` 按 GBK 读，必然乱码（实测「FAIL fetch 失除了」）。故日志行只用 ASCII 字段：`OK` / `RETRY-OK` / `FAIL ... err=`。中文提示只出现在控制台输出，不入日志。

### 拉不动时的诊断顺序（2026-12-08 四台设备实测）

四台设备同日全部 `pull` 失败，报错各不相同（`Connection was reset` / `schannel: server closed abruptly` / `Could not connect to server`），但根因同一类：**到 github.com 的链路抖动或 DNS 指到不可达 IP**。

按顺序查，别乱试：

```powershell
curl.exe -I https://github.com -m 20                      # ① 直连是否通
nslookup github.com                                       # ② 解析到什么 IP
Test-NetConnection 140.82.112.3 -Port 443                 # ③ GitHub 自有段是否可达
git config --global --get http.lowspeedtime                # ④ 是否被设成超大值（放大器）
```

实测一组对照：`github.com` 解析到 `20.247.166.64`（443 不通），而 `140.82.112.3`、`140.82.113.3` 可达——说明是解析到的 IP 段被拦，不是全网断。

**处置优先级**：

1. 调代理客户端的 TUN 规则覆盖该 IP 段（正解，但需在代理侧改）；
2. 临时 hosts 指向可达段（`140.82.112.3 github.com`，需管理员，IP 会变，属应急）；
3. 离线 bundle 同步（见下"离线通道"）；
4. **不要**给 git 配 `http.proxy`（TUN 模式下双层代理，见上节）。

**放大器**：若 `http.lowspeedtime` 被设成极大值（实测见 `999999`），连不上时不会自动超时，每次失败干等 20 秒以上。建议：

```powershell
git config --global http.lowSpeedLimit 1000
git config --global http.lowSpeedTime 30
```

### 离线通道（网络不可用时）

```sh
# 在有网的机器上
git bundle create trae-main.bundle main
# 在目标机器上（仓库已存在，直接拉取引用）
git pull /path/to/trae-main.bundle main
```

bundle 属构建产物，**不入库**（`.gitignore` 含 `*.bundle`，见 Q-002）。

### 其他设备：一键注册（推荐，别手敲）

每台 Windows 设备只需两条命令（管理员 PowerShell）：

```powershell
cd D:\TRAE-project          # 换成该机仓库路径
git pull --ff-only           # 必须先拉到含本脚本的版本
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\setup_prefetch_task.ps1
```

脚本自动完成：定位 `sh.exe`（跟随 git 安装位置）→ 生成包装脚本 → 注册每日 01:00 任务 → 试跑 → **读日志末行判定 PASS/FAIL**。

参数可覆盖：`-Repo D:\TRAE-project -At 02:30 -TaskName TRAE-prefetch`。

输出 `[SETUP] PASS` 即完成；`[SETUP] FAIL: ...` 会带原因（日志未生成／末行非 OK／schtasks 失败）。

### 注册为每日 01:00（Linux / macOS）

```
0 1 * * * cd /path/to/TRAE-project && sh scripts/prefetch.sh >/dev/null 2>&1
```

**失败处理**：预取失败不需要立刻处理，下次开工 `session_start_check` 会显示引用未更新的风险（本地视角落后数可能偏小）。连续 3 天 FAIL 时检查网络或凭据——但注意本脚本用 HTTPS 公开地址，通常不涉及凭据。

## L2：开工口令（替代每次转发长提示词）

规则改一次，所有设备生效——因为它们读的是同一份仓库文件，不是各自手里的提示词。

**设备开工口令（一句话，粘贴即用）**

```
按 S-004 开工：先 pull --ff-only 到最新并报前后 commit 与 ahead/behind，
再按 docs/QA-LEDGER.md 查历史口径（命中就不再问我），发现版本或口径差异先报我再动手。
```

**主会话派发口令（一句话）**

```
派发：基线取 git ls-remote origin main 实测；按 S-004 执行，只读，报告含前后 commit 与门禁输出。
```

## 边界（不得越过）

- 预取**只更新引用**，任何合并动作（pull / merge / reset）必须由人或会话内 Agent 在有上下文时执行；
- 预取脚本**不得**加入 `pull`、`checkout`、`clean` 等改变工作区的命令；
- 定时任务**不得**以 Agent 形式运行（无会话 = 无判断，出错无人处置）；
- 预取失败**不得**静默重试超过 1 次（连续失败即留日志等人工判断）。

## 路由降级：直连失败时改走本机代理（2026-12-10，E-020）

**事实**：ITLT088 实测——同一命令 10:5x 手动推送成功，12:0x 裸直连 21 秒超时（rc=128）；终端里**没有任何** proxy 环境变量。结论：失败是直连线路的时段性抖动，与"谁在执行"无关。

**实测对照（2026-12-10 12:1x，ITLT088）**：

| 路由 | 结果 |
|---|---|
| 裸直连 | `Failed to connect ... after 21107 ms`，rc=128 |
| `-c http.proxy=http://127.0.0.1:33210` | 成功，rc=0 |
| `-c http.proxy=http://127.0.0.1:7890` | `Proxy CONNECT aborted`，rc=128（该机 7890 不可用，别照抄） |

**做法**：不写全局 `http.proxy`（TUN 激活后会变双层代理，见上一节），只给"唯一那次重试"配后备路由，端口存本地配置：

```bash
git config --local trae.proxy http://127.0.0.1:33210   # 端口按本机实际改
```

- `scripts/prefetch.sh`：第 1 次裸直连；失败后若配了 `trae.proxy`，唯一那次重试改走代理，日志记 `route=direct|proxy`；
- `scripts/retro_publish.sh`：同上，第 2 次推送走代理。
- 未配 `trae.proxy` 的机器行为不变（仍直连重试一次），不会因缺配置而失败。
- **判定口径**：日志里出现 `RETRY-OK ... route=proxy` 即说明后备路由生效；若 `route=proxy` 仍 FAIL，说明代理也不通（多为节点故障），按网络问题处理，不要再加重试次数。
