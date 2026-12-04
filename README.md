# VPN 网络急救台 (VPN Network Rescue Console)

面向 **Clash Verge Rev / Mihomo**（Windows Named Pipe 控制接口）的桌面级隧道切换、软件级流量识别与连通急救工具。零第三方运行时依赖（原生 PowerShell + WPF 暗色信号仪表盘），双击即用，同时提供完整命令行 JSON 接口。

![界面预览](界面预览.png)

## 核心特性

- **暗色信号仪表盘（WPF + Win11 原生沉浸暗色标题栏）**：实时监控系统代理端口、TUN 状态与全组/纳管活跃隧道数。
- **任意需 VPN 软件导入与三层自动识别**：
  - 支持点击「**+ 导入软件**」或直接将桌面 `.lnk` 快捷方式（含微软商店 UWP 应用如 `ChatGPT.lnk`、脚本包装启动器）或 `.exe` **拖入窗口**；
  - 支持点击「**扫描识别**」一键发现当前正在走 Clash 代理的本机活跃进程与桌面常见工具；
  - 内置 19 类常用开发与 AI 工具指纹库（Antigravity、Codex/ChatGPT、Claude、OpenCode、ZCode、VS Code、Cursor、Windsurf、GitHub/Git、ComfyUI、Edge/Chrome/Firefox、Discord、Telegram、Steam 等），并对未知软件支持**实时抓包提取外网域名**；
  - 持久化存储于 `apps.json`，路径自动折叠为 `%LOCALAPPDATA%` / `%ProgramFiles%` 便携变量，跨机器无个人路径泄漏。
- **五维实时流量矩阵**：实时显示每款软件的运行进程数、`走代理 X 条` / `仅直连 !`（漏代理告警）、HTTP/TLS 探测状态与当前真实通信域名。
- **Mihomo 全组并发测速 & 一键智能选优**：
  - 调用 `/group/{组名}/delay` 在 3~4 秒内并发测完所有节点真实延迟；
  - 「**⚡ 智能选优**」按延迟从低到高自动验证非受限地区节点，找到第一个**所有勾选软件均通过 HTTPS/TLS 握手且无地区拦截（非 400/451）的最快节点**，自动切换并清理旧长连接。
- **全组清连 / 按软件精准清连**：支持重连时断开该策略组全部旧连接，或仅精准断开勾选软件的连接而不打断其他后台下载。

## 快速开始

1. 确保本机已运行 **Clash Verge Rev** 并启用订阅。
2. 双击运行 `AI网络急救.cmd`，或生成带自定义高清图标的桌面快捷方式：
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\AI-Recover.ps1 -Mode InstallShortcut
   ```

## 命令行接口（CLI）

```powershell
# 查看代理环境与已纳管软件实时识别状态
powershell -NoProfile -File .\AI-Recover.ps1 -Mode Status

# 扫描本机正在走代理的进程与桌面可导入软件
powershell -NoProfile -File .\AI-Recover.ps1 -Mode ScanApps

# 导入快捷方式或主程序并自动识别
powershell -NoProfile -File .\AI-Recover.ps1 -Mode ImportApp -AppPath "$HOME\Desktop\GitHub Desktop.lnk"

# 对已启用软件执行连通与出口地区诊断
powershell -NoProfile -File .\AI-Recover.ps1 -Mode Diagnose

# 调用 Mihomo 全组并发测速
powershell -NoProfile -File .\AI-Recover.ps1 -Mode Speedtest

# 一键智能选优并清理旧连接
powershell -NoProfile -File .\AI-Recover.ps1 -Mode AutoSwitch
```

## 许可证

[MIT License](LICENSE)
