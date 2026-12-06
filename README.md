# AI 网络急救 (VPN Network Rescue)

面向 **Clash Verge Rev / Mihomo** 的极简傻瓜式网络急救与软件代理守护工具。原生 PowerShell + 无边框圆角卡片式 WPF 界面，零第三方依赖，**打开即自动体检、遇障只需点一个按钮**。

![界面预览](界面预览.png)

## 为什么足够傻瓜好用

1. **打开自动体检**：启动后自动检查本地代理开关、当前节点与守护软件连通状态，用红/黄/绿大状态卡直接给出人话结论。
2. **全场唯一主按钮「⚡ 一键自动修复」**：
   - 若系统代理意外被关（且未开 TUN）→ **自动恢复开启系统代理**；
   - 匿名探测可达时，可刷新当前线路的旧连接和 DNS。HTTP 401 说明端点要求认证，账号和模型在应用内验证。
   - 遇到连接超时、握手失败或明确地区响应时，测速后验证候选节点。试线失败会尝试恢复原节点。
   - HTTP 429、普通 400、5xx 及代理认证失败会显示对应的诊断结果。
3. **选节点即刻生效**：在「当前线路」下拉框点选任意节点即自动切换并重连，省去二次确认按钮；支持一键「**测速排序**」。
4. **真图标卡片式软件守护**：
   - 自动提取 `.exe` 原生程序图标与微软商店 UWP 应用高清图标（如 Antigravity、Codex）；
   - 支持直接将桌面图标**拖进窗口**，或点「**✦ 自动发现软件**」一键扫描正在走代理的程序与桌面常见软件；
   - 每张卡片直观展示活跃加速连接数、漏代理告警、毫秒级畅通胶囊与圆角拨动开关。
5. **渐进式折叠高级抽屉**：策略组切换、全局/规则模式切换、重连范围控制、清 DNS 与原始诊断日志默认收起在底部「`更多工具与诊断日志 ▾`」中，界面清爽零干扰。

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
```

[Gemini 界面交接](Gemini界面交接.md)

### 修复前预览

`powershell -NoProfile -File .\AI-Recover.ps1 -Mode Plan` 先诊断并返回本次预计动作，包括系统代理、DNS、是否试线以及清理范围。执行修复时会重新检查当前状态。

### 查看应用实际走过的线路

`powershell -NoProfile -File .\AI-Recover.ps1 -Mode Routes` 读取当前的 Clash 连接快照。可加 `-AppId codex` 查看单个软件的命中规则、策略组和连接归属证据。只有域名线索时，保留为待核实。按软件清理只处理有进程归属证据、经过当前策略组的旧连接。 [Mihomo 连接字段](https://github.com/MetaCubeX/mihomo/blob/Meta/tunnel/statistic/tracker.go)

## 许可证

[MIT License](LICENSE)
