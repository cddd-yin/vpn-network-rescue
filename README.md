# AI 网络急救 (VPN Network Rescue)

面向 **Clash Verge Rev / Mihomo** 的极简傻瓜式网络急救与软件代理守护工具。原生 PowerShell + 无边框圆角卡片式 WPF 界面，零第三方依赖，**打开即自动体检、遇障只需点一个按钮**。

![界面预览](界面预览.png)

## 为什么足够傻瓜好用

1. **打开自动体检与精准语义状态**：启动后自动检查本地代理开关、出口地区、当前节点与守护软件端点状态，按语义区分 `Reachable`（翠绿）、`EndpointReachable`（天蓝 · 401 需软件内确认登录）、`ServiceIssue`/`ProxyIssue`（琥珀 · 429/5xx/407 不盲目换线）与 `RouteIssue`（珊瑚红 · 明确地区拦截/超时/断连）。
2. **修复前只读预演条 + 一键自动修复**：
   - 主卡下方常驻一行透明「**修复预演条**」，直接展示只读 `Plan` 结论（刷新当前线路 / 测速试选候选节点 / 仅诊断、是否开系统代理、是否清 DNS、清全组还是仅清守护软件连接）；
   - 点击「**只读预演方案**」可先执行零副作用只读预览，确认后再执行修复；
   - 遇到连接超时、握手失败或明确地区响应时，测速后验证候选节点；试线失败自动恢复原节点，检测到外部改线立即停止覆盖。
3. **选节点即刻生效 + 收藏置顶与延迟色标**：启动自动读取 Clash 延迟缓存并在下拉框展示绿/琥珀/红分档延迟胶囊；支持 `☆/★` 收藏节点置顶（保存在本机 `favorites.json`）、关键词快筛、`★ 仅收藏` / `● 仅可用` / `⚡ 延迟升序` 过滤排序，以及一键「**测速**」、「**⚡ 选最快**」（跳过香港直切最快可用节点）与「**重连**」。
4. **真图标软件守护 + 规则编辑器 + 实时路由归属**：
   - 自动提取 `.exe` 原生图标与微软商店 UWP 应用高清图标，支持拖拽桌面图标与「**✦ 自动发现**」；
   - 每张卡片并排显示**实时路由归属标签**（`当前组 N 条` / `其他代理 N 条` / `直连 N 条` / `线索待核`，点击直达路由透视）、**语义探测胶囊**（点击可打开多字段规则编辑器，调整显示名、探测网址、GET/HEAD/POST 方法、进程名与域名正则）与守护开关。
5. **三标签折叠诊断透视抽屉**：底部默认收起保持清爽，展开后提供 **「路由透视」**（同域聚合显示真实 `Host`、规则、`Chains` 与 `TCP归属`/`进程匹配`/`线索` 证据，自动脱敏进程路径，支持单域 `✕` 精准断连与一键「**仅清守护旧连接**」不打断浏览器等其他软件）、**「修复预演」**（四格结构化预演卡 + 按此执行）与 **「工具与日志」**（策略组/规则全局切换、清连范围切换、可选 `60s 巡检`、单址即时探针、清 DNS、`Ctrl+Shift+C` 一键复制脱敏 Markdown 诊断报告、`F5` 快速重检）。

## 快速开始

1. 确保本机已打开 **Clash Verge Rev**。
2. 双击运行 `AI网络急救.cmd`，或一键创建带自定义高清图标的桌面快捷方式：
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\AI-Recover.ps1 -Mode InstallShortcut
   ```

## 命令行接口（CLI）

```powershell
# 傻瓜式一键全自动急救（自动开代理 + 智能判断刷连接或测速换最优线）
powershell -NoProfile -File .\AI-Recover.ps1 -Mode QuickFix

# 查看代理环境与已守护软件实时识别状态
powershell -NoProfile -File .\AI-Recover.ps1 -Mode Status

# 扫描本机正在走代理的进程与桌面可添加软件
powershell -NoProfile -File .\AI-Recover.ps1 -Mode ScanApps

# 导入桌面快捷方式或主程序
powershell -NoProfile -File .\AI-Recover.ps1 -Mode ImportApp -AppPath "$HOME\Desktop\GitHub Desktop.lnk"

# 对已开启守护的软件执行连通诊断
powershell -NoProfile -File .\AI-Recover.ps1 -Mode Diagnose

# 调用 Mihomo 全组并发测速
powershell -NoProfile -File .\AI-Recover.ps1 -Mode Speedtest

# 并发测速并直接切换至延迟最低的非香港可用节点
powershell -NoProfile -File .\AI-Recover.ps1 -Mode FastestSwitch

# 不换节点，仅清理当前策略组内已确认归属守护软件的旧连接（可加 -AppId codex 指定单款软件）
powershell -NoProfile -File .\AI-Recover.ps1 -Mode CleanAppConns
```

[Gemini 界面交接](Gemini界面交接.md)

### 修复前预览

`powershell -NoProfile -File .\AI-Recover.ps1 -Mode Plan` 先诊断并返回本次预计动作，包括系统代理、DNS、是否试线以及清理范围。执行修复时会重新检查当前状态。

### 查看应用实际走过的线路

`powershell -NoProfile -File .\AI-Recover.ps1 -Mode Routes` 读取当前的 Clash 连接快照。可加 `-AppId codex` 查看单个软件的命中规则、策略组和连接归属证据。只有域名线索时，保留为待核实。按软件清理只处理有进程归属证据、经过当前策略组的旧连接。 [Mihomo 连接字段](https://github.com/MetaCubeX/mihomo/blob/Meta/tunnel/statistic/tracker.go)

## 许可证

[MIT License](LICENSE)
