# Gemini 界面交接

目前的界面入口在 `AI-Recover.ps1` 的 WPF 段。界面开发可用下面的无界面入口读取同一个诊断模型。

~~~powershell
powershell -NoProfile -File .\AI-Recover.ps1 -Mode Diagnose
powershell -NoProfile -File .\AI-Recover.ps1 -Mode Status
~~~

## 诊断结果

| 字段 | 语义 |
| --- | --- |
| `Status` | 整次诊断的状态。用它选择页面主文案 |
| `NeedsRouteRepair` | 已观察到适合试线的连接异常或地区响应 |
| `AllOk` | 当前端点响应满足线路筛选条件。账号和模型的可用性由应用内验证 |
| `Results` | 每个软件的 `AppId`、`Name`、`Result`、`HttpStatus`、`ElapsedMs`、`Badge` 和 `Summary` |
| `Advice` | 针对整次诊断的短说明 |
| `Group`、`Current` | Clash 回报的策略组和当前选中项。探测从本地代理发出，实际命中策略以 Clash 的连接记录为准 |

| `Status` | 界面可传达的信息 |
| --- | --- |
| `Reachable` | 匿名探测端点返回成功响应 |
| `EndpointReachable` | 端点可达。收到 401 的软件需在应用里确认登录及模型 |
| `ServiceIssue` | 查看每个端点的状态码，如 429 限流、5xx 服务异常或其他 HTTP 错误 |
| `RouteIssue` | 显示地区响应、连接失败或超时的详情，可提供一键试线入口 |
| `ProxyIssue` | 代理返回 407，检查 Clash 或上游代理认证 |
| `InvalidProxyPort` | Clash 没有有效的本地 HTTP 代理端口 |
| `NoProbes` | 当前没有启用的探测对象 |

Google Cloud Code Assist 的 400、403 只有在结构化错误中带明确地区信号时才归入 `RegionBlocked`。地区响应还可能涉及账号资格。 [Antigravity CLI 地区错误样例](https://github.com/google-antigravity/antigravity-cli/issues/219)

## 应用实际路由

`powershell -NoProfile -File .\AI-Recover.ps1 -Mode Routes -AppId codex` 返回一次连接快照。省略 `-AppId` 可读取已配置的软件。使用 `ConnectionsAvailable` 区分空快照与读取异常。

- `Apps[].Connections[].Evidence` 记录归属依据。`SocketOwner` 来自环回 TCP 的完整源端点和接入端点，`ClashProcess` 来自 Mihomo 记录的进程。`HostHint` 代表域名线索，`ProcessHint` 代表有同名进程但没有命中已登记的安装路径。
- `Route` 支持 `SelectedGroup`、`OtherProxy`、`Direct` 和 `Unknown`。连接被识别为 `OtherProxy` 时，查看 `Chains` 可确定实际代理链。
- `Host`、`Rule`、`RulePayload` 和 `Chains` 可用于连接详情。进程路径规则的 `RulePayload` 为空。读取结果取决于当时仍活跃的连接，软件空闲时允许列表为空。 [Mihomo 连接快照](https://github.com/MetaCubeX/mihomo/blob/Meta/hub/route/connections.go)

## 修复预览

`-Mode Plan` 返回一次基于当前快照的只读预览。可展示 `Action`（`DiagnosticsOnly`、`RefreshCurrent` 或 `TestCandidates`）、`EnableSystemProxy`、`FlushDns` 和 `ConnectionScope`（`None`、`Group` 或 `OwnedAppsInGroup`）。`Diagnostic` 提供作出规划时的状态。预览只发 GET、HEAD 和内置的匿名 Cloud Code Assist 查询。其他自定义方法显示为 `SkippedMethod`。用户确认后调用 `QuickFix`，由修复入口重新检查线路。

## 修复动作

点击修复后读取 `QuickFix` 的 `Action`、`Selected`、`Diagnostic` 和 `Message`。诊断和读取状态可以作为打开页面时的默认操作。修复可能启用系统代理、短暂试选共享策略组、刷新 DNS 和清理连接，适合作为显式操作。

| `Action` | 结果 |
| --- | --- |
| `DiagnosticsOnly` | 已诊断，使用 `Diagnostic.Advice` 说明需查看的状态 |
| `RefreshedCurrent` | 已刷新当前线路，可由用户在原软件里重试 |
| `SwitchedBest` | 候选节点已选用，`Diagnostic` 返回该次端点探测结果 |

试线或清理期间发现其他操作改选时，显示返回的错误详情和恢复结果，再用 `Status` 更新当前线路。测速只向手动策略组请求，并要求测速地址返回 204。 [Mihomo 分组测速实现](https://github.com/MetaCubeX/mihomo/blob/Meta/hub/route/groups.go)

## 401 示例

~~~json
{
  "Status": "EndpointReachable",
  "NeedsRouteRepair": false,
  "AllOk": true,
  "Group": "示例策略组",
  "Current": "示例线路",
  "Advice": "匿名探测已到达端点，账号权限和模型需在软件内验证。",
  "Results": [
    {
      "AppId": "antigravity",
      "Name": "Antigravity",
      "Result": "AuthenticationRequired",
      "HttpStatus": 401,
      "ElapsedMs": 190,
      "Badge": "端点可达 · 需认证"
    }
  ]
}
~~~
