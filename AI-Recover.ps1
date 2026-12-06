[CmdletBinding()]
param(
    [ValidateSet('Window', 'Status', 'Routes', 'Diagnose', 'Plan', 'Speedtest', 'Switch', 'AutoSwitch', 'FastestSwitch', 'QuickFix', 'CleanAppConns', 'ListApps', 'ScanApps', 'ImportApp', 'RemoveApp', 'InstallShortcut', 'RenderPreview')]
    [string]$Mode = 'Window',
    [string]$Group = '',
    [string]$Node = '',
    [string]$CustomUrl = '',
    [string]$AppPath = '',
    [string]$AppId = '',
    [string]$PreviewOut = '',
    [switch]$ExpandDrawer,
    [ValidateSet('Routes', 'Plan', 'Tools')]
    [string]$DrawerTab = 'Routes',
    [switch]$CleanAllGroupConns
)

$ErrorActionPreference = 'Stop'
$defaultGroupName = '良心云'
$clashConfig = Join-Path $env:APPDATA 'io.github.clash-verge-rev.clash-verge-rev\clash-verge.yaml'
$appsFile = Join-Path $PSScriptRoot 'apps.json'
$favoritesFile = Join-Path $PSScriptRoot 'favorites.json'
$iconFile = Join-Path $PSScriptRoot 'app.ico'
$preferredNodes = @('🇸🇬新加坡专线03|BGP|流媒体', '🇯🇵日本专线03|BGP|流媒体')
$script:wpfWindow = $null
$script:iconCache = @{}

$appSignatures = @(
    @{ Match = 'antigravity|反重力'; Id = 'antigravity'; Name = 'Antigravity'; Procs = @('Antigravity', 'language_server'); HostRegex = '(?:[a-z0-9-]+-)?cloudcode-pa\.googleapis\.com$'; Method = 'POST'; Url = 'https://daily-cloudcode-pa.googleapis.com/v1internal:loadCodeAssist'; Body = '{}' }
    @{ Match = 'codex|chatgpt|openai\.codex'; Id = 'codex'; Name = 'Codex (ChatGPT)'; Procs = @('ChatGPT', 'codex', 'codex-computer-use-swift'); HostRegex = '(?:^|\.)(?:chatgpt\.com|openai\.com)$'; Method = 'GET'; Url = 'https://chatgpt.com/backend-api/me'; Body = '' }
    @{ Match = 'claude'; Id = 'claude'; Name = 'Claude'; Procs = @('Claude', 'claude'); HostRegex = '(?:^|\.)(?:anthropic\.com|claude\.ai)$'; Method = 'GET'; Url = 'https://api.anthropic.com/v1/models'; Body = '' }
    @{ Match = 'opencode'; Id = 'opencode'; Name = 'OpenCode'; Procs = @('OpenCode', 'opencode', 'node'); HostRegex = '(?:^|\.)(?:openai\.com|anthropic\.com|googleapis\.com|openrouter\.ai|github\.com)$'; Method = 'GET'; Url = 'https://api.openai.com/v1/models'; Body = '' }
    @{ Match = 'zcode'; Id = 'zcode'; Name = 'ZCode'; Procs = @('ZCode', 'zcode', 'node'); HostRegex = '(?:^|\.)(?:googleapis\.com|anthropic\.com|openai\.com|github\.com)$'; Method = 'GET'; Url = 'https://www.google.com/generate_204'; Body = '' }
    @{ Match = 'githubdesktop|github desktop|^git$'; Id = 'github'; Name = 'GitHub Desktop / Git'; Procs = @('GitHubDesktop', 'git', 'git-remote-https', 'gh'); HostRegex = '(?:^|\.)(?:github\.com|githubusercontent\.com|githubassets\.com)$'; Method = 'GET'; Url = 'https://api.github.com'; Body = '' }
    @{ Match = 'cursor'; Id = 'cursor'; Name = 'Cursor'; Procs = @('Cursor'); HostRegex = '(?:^|\.)(?:cursor\.sh|cursorapi\.com|openai\.com|anthropic\.com)$'; Method = 'GET'; Url = 'https://www.cursor.com'; Body = '' }
    @{ Match = 'windsurf'; Id = 'windsurf'; Name = 'Windsurf'; Procs = @('Windsurf', 'language_server_windows_x64'); HostRegex = '(?:^|\.)(?:codeium\.com|windsurf\.com)$'; Method = 'GET'; Url = 'https://codeium.com'; Body = '' }
    @{ Match = '^code$|visual studio code'; Id = 'vscode'; Name = 'VS Code'; Procs = @('Code'); HostRegex = '(?:^|\.)(?:visualstudio\.com|github\.com|githubusercontent\.com|githubcopilot\.com)$'; Method = 'GET'; Url = 'https://api.github.com'; Body = '' }
    @{ Match = 'comfy'; Id = 'comfyui'; Name = 'ComfyUI'; Procs = @('Comfy Desktop', 'python'); HostRegex = '(?:^|\.)(?:huggingface\.co|hf\.co|civitai\.com|github\.com)$'; Method = 'GET'; Url = 'https://huggingface.co/api/whoami-v2'; Body = '' }
    @{ Match = 'lm studio|lmstudio'; Id = 'lmstudio'; Name = 'LM Studio'; Procs = @('LM Studio'); HostRegex = '(?:^|\.)(?:huggingface\.co|hf\.co)$'; Method = 'GET'; Url = 'https://huggingface.co/api/whoami-v2'; Body = '' }
    @{ Match = 'ollama'; Id = 'ollama'; Name = 'Ollama'; Procs = @('ollama', 'ollama app'); HostRegex = '(?:^|\.)(?:ollama\.com)$'; Method = 'GET'; Url = 'https://ollama.com'; Body = '' }
    @{ Match = 'discord'; Id = 'discord'; Name = 'Discord'; Procs = @('Discord'); HostRegex = '(?:^|\.)(?:discord\.com|discordapp\.com|discord\.gg|discord\.media)$'; Method = 'GET'; Url = 'https://discord.com/api/v9/experiments'; Body = '' }
    @{ Match = 'telegram'; Id = 'telegram'; Name = 'Telegram'; Procs = @('Telegram'); HostRegex = '(?:^|\.)(?:telegram\.org|t\.me)$'; Method = 'GET'; Url = 'https://api.telegram.org'; Body = '' }
    @{ Match = 'steam'; Id = 'steam'; Name = 'Steam'; Procs = @('steam', 'steamwebhelper'); HostRegex = '(?:^|\.)(?:steampowered\.com|steamcommunity\.com|steamstatic\.com)$'; Method = 'GET'; Url = 'https://store.steampowered.com'; Body = '' }
    @{ Match = 'notion'; Id = 'notion'; Name = 'Notion'; Procs = @('Notion'); HostRegex = '(?:^|\.)(?:notion\.so|notion\.com)$'; Method = 'GET'; Url = 'https://www.notion.so'; Body = '' }
    @{ Match = 'chrome'; Id = 'chrome'; Name = 'Google Chrome'; Procs = @('chrome'); HostRegex = '(?:^|\.)(?:google\.com|googleapis\.com|gstatic\.com|youtube\.com)$'; Method = 'GET'; Url = 'https://www.google.com/generate_204'; Body = '' }
    @{ Match = 'msedge|microsoft edge'; Id = 'msedge'; Name = 'Microsoft Edge'; Procs = @('msedge'); HostRegex = '(?:^|\.)(?:google\.com|github\.com|chatgpt\.com|youtube\.com)$'; Method = 'GET'; Url = 'https://www.google.com/generate_204'; Body = '' }
    @{ Match = 'firefox'; Id = 'firefox'; Name = 'Firefox'; Procs = @('firefox'); HostRegex = '(?:^|\.)(?:google\.com|github\.com|chatgpt\.com|youtube\.com)$'; Method = 'GET'; Url = 'https://www.google.com/generate_204'; Body = '' }
)

function Invoke-UiPump {
    $dispType = 'System.Windows.Threading.Dispatcher' -as [type]
    if ($dispType -and $script:wpfWindow -and $script:wpfWindow.IsVisible) {
        $frame = [System.Windows.Threading.DispatcherFrame]::new()
        $cb = [System.Windows.Threading.DispatcherOperationCallback]{
            param($f)
            $f.Continue = $false
            return $null
        }
        [void]$dispType::CurrentDispatcher.BeginInvoke([System.Windows.Threading.DispatcherPriority]::Background, $cb, $frame)
        $dispType::PushFrame($frame)
    }
}

function ConvertTo-PortablePath([string]$RawPath) {
    if ([string]::IsNullOrWhiteSpace($RawPath)) { return '' }
    $map = @(
        @{ Val = $env:LOCALAPPDATA; Token = '%LOCALAPPDATA%' }
        @{ Val = $env:APPDATA;      Token = '%APPDATA%' }
        @{ Val = ${env:ProgramFiles(x86)}; Token = '%ProgramFiles(x86)%' }
        @{ Val = $env:ProgramFiles; Token = '%ProgramFiles%' }
        @{ Val = $env:USERPROFILE;  Token = '%USERPROFILE%' }
    )
    foreach ($m in $map) {
        if ($m.Val -and $RawPath.StartsWith($m.Val, [StringComparison]::OrdinalIgnoreCase)) {
            return $m.Token + $RawPath.Substring($m.Val.Length)
        }
    }
    return $RawPath
}

function Expand-PortablePath([string]$PortablePath) {
    if ([string]::IsNullOrWhiteSpace($PortablePath)) { return '' }
    return [Environment]::ExpandEnvironmentVariables($PortablePath)
}

function Get-DefaultApps {
    return @(
        [PSCustomObject]@{
            Id           = 'antigravity'
            Name         = 'Antigravity'
            Enabled      = $true
            ProcessNames = @('Antigravity', 'language_server')
            PathPrefixes = @('%LOCALAPPDATA%\Programs\antigravity\')
            HostRegex    = '(?:[a-z0-9-]+-)?cloudcode-pa\.googleapis\.com$'
            ProbeMethod  = 'POST'
            ProbeUrl     = 'https://daily-cloudcode-pa.googleapis.com/v1internal:loadCodeAssist'
            ProbeBody    = '{}'
        },
        [PSCustomObject]@{
            Id           = 'codex'
            Name         = 'Codex (ChatGPT)'
            Enabled      = $true
            ProcessNames = @('ChatGPT', 'codex', 'codex-computer-use-swift')
            PathPrefixes = @('%ProgramFiles%\WindowsApps\OpenAI.Codex_')
            HostRegex    = '(?:^|\.)(?:chatgpt\.com|openai\.com)$'
            ProbeMethod  = 'GET'
            ProbeUrl     = 'https://chatgpt.com/backend-api/me'
            ProbeBody    = ''
        }
    )
}

function Save-ManagedApps($Apps) {
    $arr = @($Apps | Where-Object { $null -ne $_ } | ForEach-Object {
        [PSCustomObject]@{
            Id           = [string]$_.Id
            Name         = [string]$_.Name
            Enabled      = [bool]$_.Enabled
            ProcessNames = @($_.ProcessNames | Where-Object { $_ } | ForEach-Object { [string]$_ })
            PathPrefixes = @($_.PathPrefixes | Where-Object { $_ } | ForEach-Object { ConvertTo-PortablePath ([string]$_) })
            HostRegex    = [string]$_.HostRegex
            ProbeMethod  = [string]$_.ProbeMethod
            ProbeUrl     = [string]$_.ProbeUrl
            ProbeBody    = [string]$_.ProbeBody
        }
    })
    $json = if ($arr.Count -eq 0) {
        '[]'
    } elseif ($arr.Count -eq 1) {
        '[' + [Environment]::NewLine + ($arr[0] | ConvertTo-Json -Depth 5) + [Environment]::NewLine + ']'
    } else {
        $arr | ConvertTo-Json -Depth 5
    }
    [IO.File]::WriteAllText($appsFile, $json, [Text.UTF8Encoding]::new($false))
}

function Load-ManagedApps {
    param([switch]$ReadOnly)
    if (!(Test-Path -LiteralPath $appsFile -PathType Leaf)) {
        $defaults = Get-DefaultApps
        if (!$ReadOnly) { Save-ManagedApps $defaults }
        return $defaults
    }
    try {
        $raw = Get-Content -LiteralPath $appsFile -Raw -Encoding UTF8
        if ([string]::IsNullOrWhiteSpace($raw)) { throw 'empty' }
        $parsed = $raw | ConvertFrom-Json
        $items = if ($parsed -is [System.Array]) { $parsed } else { @($parsed) }
        $list = foreach ($item in $items) {
            if ($null -eq $item) { continue }
            [PSCustomObject]@{
                Id           = [string]$item.Id
                Name         = [string]$item.Name
                Enabled      = if ($null -eq $item.Enabled) { $true } else { [bool]$item.Enabled }
                ProcessNames = @($item.ProcessNames | Where-Object { $_ } | ForEach-Object { [string]$_ })
                PathPrefixes = @($item.PathPrefixes | Where-Object { $_ } | ForEach-Object { [string]$_ })
                HostRegex    = [string]$item.HostRegex
                ProbeMethod  = if ($item.ProbeMethod) { [string]$item.ProbeMethod } else { 'GET' }
                ProbeUrl     = if ($item.ProbeUrl) { [string]$item.ProbeUrl } else { 'https://www.google.com/generate_204' }
                ProbeBody    = [string]$item.ProbeBody
            }
        }
        return @($list)
    }
    catch {
        $defaults = Get-DefaultApps
        if (!$ReadOnly) { Save-ManagedApps $defaults }
        return $defaults
    }
}

function Install-DesktopShortcut {
    $desktop = [Environment]::GetFolderPath('Desktop')
    $lnkPath = Join-Path $desktop 'AI网络急救.lnk'
    $ws = New-Object -ComObject WScript.Shell
    $lnk = $ws.CreateShortcut($lnkPath)
    $lnk.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $lnk.Arguments = "-NoLogo -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$PSCommandPath`""
    $lnk.WorkingDirectory = $PSScriptRoot
    $lnk.Description = 'VPN 网络急救 · 一键自动修复与软件代理守护'
    if (Test-Path -LiteralPath $iconFile) {
        $lnk.IconLocation = "$iconFile,0"
    }
    $lnk.WindowStyle = 7
    $lnk.Save()
    return $lnkPath
}

function Enable-WindowsSystemProxy([int]$Port) {
    if ($Port -le 0) { $Port = 7897 }
    $regPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
    Set-ItemProperty -Path $regPath -Name ProxyEnable -Value 1
    Set-ItemProperty -Path $regPath -Name ProxyServer -Value "127.0.0.1:$Port"
}

function Find-ClashPipe {
    if (!(Test-Path -LiteralPath $clashConfig -PathType Leaf)) {
        throw '尚未检测到 Clash Verge 配置，请先打开 Clash Verge。'
    }
    $config = Get-Content -LiteralPath $clashConfig -Raw -Encoding UTF8
    $entry = [regex]::Match($config, '(?m)^external-controller-pipe:[ \t]*([^\r\n]+)')
    $path = $entry.Groups[1].Value.Trim().Trim([char]34, [char]39)
    $prefix = '\\.\pipe\'
    if (!$path.StartsWith($prefix) -or $path.Length -eq $prefix.Length) {
        throw '未找到 Clash Verge 控制通道，请确认 Clash Verge 正在运行。'
    }
    return $path.Substring($prefix.Length)
}

function Invoke-Clash([string]$PipeName, [string]$Method, [string]$Path, [string]$Body = '', [int]$ReadTimeoutMs = 3000) {
    $pipe = [IO.Pipes.NamedPipeClientStream]::new('.', $PipeName, [IO.Pipes.PipeDirection]::InOut, [IO.Pipes.PipeOptions]::Asynchronous)
    try {
        try { $pipe.Connect(1500) }
        catch { throw 'Clash Verge 未在运行或内核无响应，请先打开 Clash Verge。' }

        $bodyBytes = [Text.Encoding]::UTF8.GetBytes($Body)
        $header = "$Method $Path HTTP/1.0`r`nHost: localhost`r`nConnection: close`r`nContent-Type: application/json`r`nContent-Length: $($bodyBytes.Length)`r`n`r`n"
        $headerBytes = [Text.Encoding]::ASCII.GetBytes($header)
        $pipe.Write($headerBytes, 0, $headerBytes.Length)
        if ($bodyBytes.Length) { $pipe.Write($bodyBytes, 0, $bodyBytes.Length) }
        $pipe.Flush()

        $reader = [IO.StreamReader]::new($pipe, [Text.Encoding]::UTF8)
        $read = $reader.ReadToEndAsync()
        $deadline = [Diagnostics.Stopwatch]::StartNew()
        while (!$read.IsCompleted) {
            if ($deadline.ElapsedMilliseconds -ge $ReadTimeoutMs) {
                throw '连接 Clash 内核超时，请稍后重试。'
            }
            Invoke-UiPump
            Start-Sleep -Milliseconds 25
        }

        $response = $read.Result -split "`r`n`r`n", 2
        $statusLine = [regex]::Match($response[0], '^HTTP/1\.[01] (\d{3})')
        if (!$statusLine.Success) { throw 'Clash 内核返回了无法识别的数据。' }
        $status = [int]$statusLine.Groups[1].Value
        if ($status -eq 404 -and $Method -eq 'DELETE') { return $false }
        if ($status -lt 200 -or $status -ge 300) { throw "Clash 拒绝了操作（HTTP $status）。" }
        if ($Method -eq 'DELETE') { return $true }
        if ($response.Count -gt 1 -and $response[1].Trim()) { return ($response[1] | ConvertFrom-Json) }
    }
    finally { $pipe.Dispose() }
}

function Get-SystemProxyInfo {
    try {
        $reg = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction Stop
        return [PSCustomObject]@{
            Enabled = ([int]$reg.ProxyEnable -eq 1)
            Server  = [string]$reg.ProxyServer
        }
    }
    catch {
        return [PSCustomObject]@{ Enabled = $false; Server = '' }
    }
}

function Get-SafeInstallPrefix([string]$ExePath) {
    if ([string]::IsNullOrWhiteSpace($ExePath)) { return '' }
    if ($ExePath -match '^([A-Za-z]:\\Program Files\\WindowsApps\\[^_]+_)') {
        return (ConvertTo-PortablePath $Matches[1])
    }
    $dir = [IO.Path]::GetDirectoryName($ExePath)
    if ([string]::IsNullOrWhiteSpace($dir)) { return '' }
    $leaf = [IO.Path]::GetFileName($dir)
    if ($leaf -match '^(?:bin|app|Application|resources)$') {
        $parent = [IO.Path]::GetDirectoryName($dir)
        if ($parent -and $parent.Split('\').Count -ge 4) { $dir = $parent }
    }
    if ($dir -match '^(?:[A-Za-z]:\\Windows|[A-Za-z]:\\Program Files(?: \(x86\))?|[A-Za-z]:\\Users\\[^\\]+)$') {
        return (ConvertTo-PortablePath $ExePath)
    }
    if (!$dir.EndsWith('\')) { $dir += '\' }
    return (ConvertTo-PortablePath $dir)
}

function Test-ProcessMatchesApp($ProcInfo, $App, [switch]$RequireRegisteredPath) {
    if ($null -eq $ProcInfo) { return $false }
    if ($ProcInfo.Path) {
        foreach ($rawPfx in $App.PathPrefixes) {
            $pfx = Expand-PortablePath $rawPfx
            if (!$pfx) { continue }
            if ($pfx.EndsWith('.exe', [StringComparison]::OrdinalIgnoreCase)) {
                if ($ProcInfo.Path -ieq $pfx) { return $true }
            } elseif ($ProcInfo.Path.StartsWith($pfx, [StringComparison]::OrdinalIgnoreCase) -and
                (!$RequireRegisteredPath -or $ProcInfo.Name -iin $App.ProcessNames)) {
                return $true
            }
        }
    }
    if ($RequireRegisteredPath) { return $false }
    foreach ($pn in $App.ProcessNames) {
        if ($pn -in @('node', 'python', 'powershell', 'pwsh', 'cmd', 'conhost', 'language_server', 'language_server_windows_x64')) { continue }
        if ($ProcInfo.Name -ieq $pn) { return $true }
    }
    return $false
}

function Get-LoopbackSocketKey([string]$Address, [string]$Port) {
    $ip = $null
    $number = 0
    if (![Net.IPAddress]::TryParse($Address, [ref]$ip) -or
        ![int]::TryParse($Port, [ref]$number) -or $number -lt 1 -or $number -gt 65535) { return }
    if ($ip.IsIPv4MappedToIPv6) { $ip = $ip.MapToIPv4() }
    if ([Net.IPAddress]::IsLoopback($ip)) { return "$ip|$number" }
}

function Get-LiveNetworkSnapshot($State) {
    $allProcs = @{}
    foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) {
        $pPath = try { $p.Path } catch { '' }
        $allProcs[$p.Id] = [PSCustomObject]@{ Id = $p.Id; Name = $p.ProcessName; Path = [string]$pPath }
    }

    $portToPid = @{}
    if ($State -and $State.Port -gt 0) {
        foreach ($socket in (Get-NetTCPConnection -RemotePort $State.Port -State Established -ErrorAction SilentlyContinue)) {
            $inbound = Get-LoopbackSocketKey $socket.RemoteAddress $socket.RemotePort
            if (!$inbound) { continue }
            $source = Get-LoopbackSocketKey $socket.LocalAddress $socket.LocalPort
            if ($source) { $portToPid["$source>$inbound"] = [int]$socket.OwningProcess }
        }
    }

    $conns = @()
    $available = $false
    if ($State -and $State.Pipe) {
        try {
            $response = Invoke-Clash $State.Pipe GET '/connections'
            if ($response.PSObject.Properties['connections']) {
                $conns = @($response.connections | Where-Object { $_ })
                $available = $true
            }
        }
        catch { }
    }

    [PSCustomObject]@{
        Procs                = $allProcs
        PortToPid            = $portToPid
        Conns                = $conns
        ConnectionsAvailable = $available
    }
}

function Get-AppConnectionEvidence($Metadata, $Snapshot, $App) {
    $key = if ($Metadata.network -eq 'tcp') {
        $source = Get-LoopbackSocketKey $Metadata.sourceIP $Metadata.sourcePort
        $inbound = Get-LoopbackSocketKey $Metadata.inboundIP $Metadata.inboundPort
        if ($source -and $inbound) { "$source>$inbound" }
    }
    $socketOwner = if ($key -and $Snapshot.PortToPid.ContainsKey($key)) {
        $Snapshot.Procs[$Snapshot.PortToPid[$key]]
    }
    $clashOwner = if ($Metadata.processPath -or $Metadata.process) {
        $procName = if ($Metadata.process) { $Metadata.process } else { $Metadata.processPath }
        [PSCustomObject]@{
            Name = [IO.Path]::GetFileName([string]$procName) -replace '\.exe$', ''
            Path = [string]$Metadata.processPath
        }
    }

    if ($socketOwner -or $clashOwner) {
        $hasRegisteredPath = @($App.PathPrefixes | Where-Object { $_ }).Count -gt 0
        foreach ($process in @($socketOwner, $clashOwner)) {
            if (!$process) { continue }
            if (!(Test-ProcessMatchesApp $process $App -RequireRegisteredPath:($hasRegisteredPath -and [bool]$process.Path))) { return }
        }
        if ($socketOwner -and (Test-ProcessMatchesApp $socketOwner $App -RequireRegisteredPath)) {
            return 'SocketOwner'
        }
        if ($clashOwner -and (Test-ProcessMatchesApp $clashOwner $App -RequireRegisteredPath)) {
            return 'ClashProcess'
        }
        return 'ProcessHint'
    }

    if ($Metadata.host -and $App.HostRegex -and $Metadata.host -match $App.HostRegex) { return 'HostHint' }
}

function Get-AppLiveRecognition($App, $Snapshot, $State) {
    $running = @($Snapshot.Procs.Values | Where-Object { Test-ProcessMatchesApp $_ $App })
    $sampleExe = ($running | Where-Object Path | Select-Object -First 1).Path
    $routes = @(
        foreach ($c in $Snapshot.Conns) {
            if (!$c.metadata) { continue }
            $evidence = Get-AppConnectionEvidence $c.metadata $Snapshot $App
            if (!$evidence) { continue }
            $chains = @($c.chains | Where-Object { $_ })
            $route = if (!$chains.Count) { 'Unknown' }
                elseif ($chains[0] -ceq 'DIRECT' -or $chains[0] -cin $State.DirectNodes) { 'Direct' }
                elseif ($State.Group -and $State.Group -cin $chains) { 'SelectedGroup' }
                else { 'OtherProxy' }
            [PSCustomObject]@{
                Id          = [string]$c.id
                Evidence    = $evidence
                Route       = $route
                Host        = [string]$c.metadata.host
                Rule        = [string]$c.rule
                RulePayload = [string]$c.rulePayload
                Chains      = $chains
            }
        }
    )
    $owned = @($routes | Where-Object Evidence -In 'SocketOwner', 'ClashProcess')
    $hostHintCount = @($routes | Where-Object Evidence -EQ 'HostHint').Count
    $processHintCount = $routes.Count - $owned.Count - $hostHintCount
    $proxyConns = @($owned | Where-Object Route -In 'SelectedGroup', 'OtherProxy').Count
    $directConns = @($owned | Where-Object Route -EQ 'Direct').Count
    $hostArr = @($owned | Where-Object Host | Select-Object -ExpandProperty Host -Unique)

    $humanSub = if (!$Snapshot.ConnectionsAvailable) {
        '暂时无法读取 Clash 连接记录'
    } elseif ($proxyConns -gt 0 -and $directConns -gt 0) {
        "已确认 $proxyConns 条走代理，$directConns 条由规则选择直连"
    } elseif ($proxyConns -gt 0) {
        "已确认 $proxyConns 条走代理"
    } elseif ($directConns -gt 0) {
        "已确认 $directConns 条由规则选择直连"
    } elseif ($owned.Count) {
        "已确认 $($owned.Count) 条连接，等待路由信息"
    } elseif ($hostHintCount -or $processHintCount) {
        "发现 $($hostHintCount + $processHintCount) 条归属线索，等待确认"
    } elseif ($running.Count) {
        '软件运行中 · 暂无已识别的 Clash 连接'
    } else {
        '暂未识别到软件进程或连接'
    }

    $vpnTone = if ($directConns -gt 0) { 'Warn' } elseif ($proxyConns -gt 0) { 'Ok' } else { 'Muted' }
    $runText = if ($running.Count -gt 0) { "运行中 ($($running.Count))" } else { '未识别到进程' }
    $vpnText = if ($proxyConns -gt 0) { "走代理 ($proxyConns 条)" } elseif ($directConns -gt 0) { "直连 ($directConns 条)" } else { '-' }

    [PSCustomObject]@{
        AppId                = $App.Id
        Name                 = $App.Name
        Enabled              = $App.Enabled
        SampleExe            = [string]$sampleExe
        RunningCount         = $running.Count
        RunStatus            = $runText
        ProxyConns           = $proxyConns
        DirectConns          = $directConns
        HostHintConns        = $hostHintCount
        ProcessHintConns     = $processHintCount
        ConnectionsAvailable = [bool]$Snapshot.ConnectionsAvailable
        VpnStatus            = $vpnText
        HumanSubtitle        = $humanSub
        VpnTone              = $vpnTone
        LiveDomains          = $hostArr
        DomainPreview        = if ($hostArr.Count) { $hostArr[0] } else { $App.ProbeUrl }
        ConnectionIds        = @($owned | Select-Object -ExpandProperty Id)
        RouteEvidence        = $routes
    }
}

function Get-AppRoutingReport($State, $Snapshot, $Apps) {
    [PSCustomObject]@{
        CheckedAt            = [DateTimeOffset]::UtcNow.ToString('o')
        Mode                 = $State.Mode
        Group                = $State.Group
        Current              = $State.Current
        ConnectionsAvailable = [bool]$Snapshot.ConnectionsAvailable
        Apps                 = @(
            foreach ($app in $Apps) {
                $observed = Get-AppLiveRecognition $app $Snapshot $State
                [PSCustomObject]@{
                    AppId         = $observed.AppId
                    Name          = $observed.Name
                    Enabled       = $observed.Enabled
                    RunningCount  = $observed.RunningCount
                    HostHintConns    = $observed.HostHintConns
                    ProcessHintConns = $observed.ProcessHintConns
                    Connections   = @($observed.RouteEvidence | Select-Object Evidence, Route, Host, Rule, Chains, @{
                        Name = 'RulePayload'
                        Expression = { if ($_.Rule -notmatch '^Process-?Path') { $_.RulePayload } }
                    })
                }
            }
        )
    }
}

function Resolve-ImportedApp([string]$InputPath, $Snapshot = $null) {
    if (!(Test-Path -LiteralPath $InputPath)) { throw "找不到路径：$InputPath" }
    $item = Get-Item -LiteralPath $InputPath
    $displayName = [IO.Path]::GetFileNameWithoutExtension($item.Name)
    $exePath = ''
    $procNames = [Collections.Generic.List[string]]::new()
    $pathPrefixes = [Collections.Generic.List[string]]::new()

    if ($item.PSIsContainer) {
        $dir = $item.FullName
        if (!$dir.EndsWith('\')) { $dir += '\' }
        [void]$pathPrefixes.Add((ConvertTo-PortablePath $dir))
        Get-ChildItem -LiteralPath $item.FullName -Filter '*.exe' -File -ErrorAction SilentlyContinue |
            Select-Object -First 5 | ForEach-Object { [void]$procNames.Add([IO.Path]::GetFileNameWithoutExtension($_.Name)) }
    }
    elseif ($item.Extension -ieq '.lnk') {
        $sh = New-Object -ComObject Shell.Application
        $folder = $sh.NameSpace($item.DirectoryName)
        $fItem = $folder.ParseName($item.Name)
        $parsingPath = [string]$fItem.ExtendedProperty('System.Link.TargetParsingPath')
        $linkArgs = [string]$fItem.ExtendedProperty('System.Link.Arguments')

        if ($parsingPath -match '^([^\\!]+![^\\]+)$' -or [string]::IsNullOrWhiteSpace($parsingPath)) {
            $pfn = if ($parsingPath -match '^([^!]+)!') { $Matches[1] } else { '' }
            $appx = if ($pfn) {
                Get-AppxPackage | Where-Object { $_.PackageFamilyName -ieq $pfn } | Select-Object -First 1
            } else {
                Get-AppxPackage "*$displayName*" | Select-Object -First 1
            }
            if ($appx -and $appx.InstallLocation) {
                $uwpPrefix = "%ProgramFiles%\WindowsApps\$($appx.Name)_"
                [void]$pathPrefixes.Add($uwpPrefix)
                Get-ChildItem -LiteralPath $appx.InstallLocation -Filter '*.exe' -Recurse -Depth 2 -ErrorAction SilentlyContinue |
                    ForEach-Object { [void]$procNames.Add([IO.Path]::GetFileNameWithoutExtension($_.Name)) }
            }
        }
        elseif ($parsingPath -match '\\(?:powershell|pwsh|cmd|wscript|cscript)\.exe$') {
            $guessDirs = @(
                (Join-Path "$env:LOCALAPPDATA\Programs" $displayName),
                (Join-Path $env:ProgramFiles $displayName)
            )
            foreach ($gd in $guessDirs) {
                if (Test-Path -LiteralPath $gd) {
                    $p = if ($gd.EndsWith('\')) { $gd } else { "$gd\" }
                    [void]$pathPrefixes.Add((ConvertTo-PortablePath $p))
                    Get-ChildItem -LiteralPath $gd -Filter '*.exe' -Recurse -Depth 2 -ErrorAction SilentlyContinue |
                        Select-Object -First 5 | ForEach-Object { [void]$procNames.Add([IO.Path]::GetFileNameWithoutExtension($_.Name)) }
                }
            }
            if ($linkArgs -match '([A-Za-z]:\\[^"]+\.exe)') { $exePath = $Matches[1] }
        }
        else {
            $exePath = $parsingPath
        }
    }
    elseif ($item.Extension -ieq '.exe') {
        $exePath = $item.FullName
        try {
            $ver = [Diagnostics.FileVersionInfo]::GetVersionInfo($exePath)
            if (-not [string]::IsNullOrWhiteSpace($ver.ProductName)) { $displayName = $ver.ProductName.Trim() }
        }
        catch { }
    }
    else {
        throw '请拖入或选择软件快捷方式 (.lnk)、主程序 (.exe) 或安装文件夹。'
    }

    if ($exePath -and (Test-Path -LiteralPath $exePath)) {
        [void]$procNames.Add([IO.Path]::GetFileNameWithoutExtension($exePath))
        $pfx = Get-SafeInstallPrefix $exePath
        if ($pfx) { [void]$pathPrefixes.Add($pfx) }
    }

    $searchKey = "$displayName $exePath $($procNames -join ' ') $($pathPrefixes -join ' ')"
    $matchedSig = $null
    foreach ($sig in $appSignatures) {
        if ($searchKey -match $sig.Match) { $matchedSig = $sig; break }
    }

    $id = if ($matchedSig) {
        $matchedSig.Id
    } else {
        $slug = ($displayName.ToLowerInvariant() -replace '[^a-z0-9\u4e00-\u9fa5]+', '-').Trim('-')
        if ($slug) { $slug } else { "app-$([Guid]::NewGuid().ToString('N').Substring(0,6))" }
    }
    if ($matchedSig) {
        $displayName = $matchedSig.Name
        foreach ($sp in $matchedSig.Procs) { [void]$procNames.Add($sp) }
    }

    $uniqueProcs = @($procNames | Select-Object -Unique)
    $uniquePrefixes = @($pathPrefixes | Select-Object -Unique)
    $hostRegex = if ($matchedSig) { $matchedSig.HostRegex } else { '' }
    $probeMethod = if ($matchedSig) { $matchedSig.Method } else { 'GET' }
    $probeUrl = if ($matchedSig) { $matchedSig.Url } else { '' }
    $probeBody = if ($matchedSig) { $matchedSig.Body } else { '' }

    if ($Snapshot) {
        $tempApp = [PSCustomObject]@{
            Id = $id; Name = $displayName; Enabled = $true
            ProcessNames = $uniqueProcs; PathPrefixes = $uniquePrefixes
            HostRegex = $hostRegex; ProbeUrl = ''
        }
        $live = Get-AppLiveRecognition $tempApp $Snapshot $null
        $goodHosts = @($live.LiveDomains | Where-Object {
            $_ -and $_ -notmatch 'microsoft\.com|windowsupdate\.com|office\.com|bing\.com|digicert\.com|scorecardresearch\.com|doubleclick\.net'
        })
        if ($goodHosts.Count -gt 0) {
            if ([string]::IsNullOrWhiteSpace($probeUrl)) { $probeUrl = "https://$($goodHosts[0])" }
            if ([string]::IsNullOrWhiteSpace($hostRegex)) {
                $escaped = @($goodHosts | Select-Object -First 4 | ForEach-Object {
                    $parts = $_.Split('.')
                    $root = if ($parts.Count -ge 2) { "$($parts[-2]).$($parts[-1])" } else { $_ }
                    [regex]::Escape($root)
                } | Select-Object -Unique)
                $hostRegex = '(?:^|\.)(?:' + ($escaped -join '|') + ')$'
            }
        }
    }

    if ([string]::IsNullOrWhiteSpace($probeUrl)) { $probeUrl = 'https://www.google.com/generate_204' }

    return [PSCustomObject]@{
        Id           = $id
        Name         = $displayName
        Enabled      = $true
        ProcessNames = $uniqueProcs
        PathPrefixes = $uniquePrefixes
        HostRegex    = $hostRegex
        ProbeMethod  = $probeMethod
        ProbeUrl     = $probeUrl
        ProbeBody    = $probeBody
    }
}

function Upsert-ManagedApp($NewApp) {
    $apps = [Collections.Generic.List[object]]::new()
    foreach ($a in (Load-ManagedApps)) { [void]$apps.Add($a) }
    $existingIdx = -1
    for ($i = 0; $i -lt $apps.Count; $i++) {
        if ($apps[$i].Id -ieq $NewApp.Id -or $apps[$i].Name -ieq $NewApp.Name) {
            $existingIdx = $i; break
        }
    }
    if ($existingIdx -ge 0) {
        $old = $apps[$existingIdx]
        $NewApp.ProcessNames = @(@($old.ProcessNames) + @($NewApp.ProcessNames) | Where-Object { $_ } | Select-Object -Unique)
        $NewApp.PathPrefixes = @(@($old.PathPrefixes) + @($NewApp.PathPrefixes) | Where-Object { $_ } | Select-Object -Unique)
        $apps[$existingIdx] = $NewApp
    }
    else {
        [void]$apps.Add($NewApp)
    }
    Save-ManagedApps $apps
    return $NewApp
}

function Scan-CandidateApps($State) {
    $snapshot = Get-LiveNetworkSnapshot $State
    $existing = Load-ManagedApps
    $candidates = [Collections.Generic.List[object]]::new()
    $seenKeys = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($e in $existing) { [void]$seenKeys.Add($e.Id); [void]$seenKeys.Add($e.Name) }

    $ignoreProcs = @('svchost', 'System', 'Idle', 'clash-verge', 'verge-mihomo', 'OneDrive', 'SearchHost', 'Widgets', 'RuntimeBroker', 'backgroundTaskHost', 'explorer')

    $activePids = @($snapshot.PortToPid.Values | Select-Object -Unique)
    foreach ($pidVal in $activePids) {
        if (!$snapshot.Procs.ContainsKey($pidVal)) { continue }
        $pInfo = $snapshot.Procs[$pidVal]
        if ($pInfo.Name -in $ignoreProcs) { continue }
        $alreadyManaged = $false
        foreach ($e in $existing) {
            if (Test-ProcessMatchesApp $pInfo $e) { $alreadyManaged = $true; break }
        }
        if ($alreadyManaged) { continue }
        if ($pInfo.Path -and (Test-Path -LiteralPath $pInfo.Path)) {
            try {
                $resolved = Resolve-ImportedApp $pInfo.Path $snapshot
                $live = Get-AppLiveRecognition $resolved $snapshot $State
                if ($live.ProxyConns -le 0) { continue }
                if ($seenKeys.Add($resolved.Id)) {
                    [void]$candidates.Add([PSCustomObject]@{
                        IsSelected = $true
                        Source     = "正在走代理 $($live.ProxyConns) 条"
                        Path       = $pInfo.Path
                        App        = $resolved
                        Label      = "$($resolved.Name)   ·   正在走代理 ($($live.ProxyConns) 条连接)"
                    })
                }
            }
            catch { }
        }
    }

    $desktop = [Environment]::GetFolderPath('Desktop')
    if (Test-Path -LiteralPath $desktop) {
        foreach ($lnk in (Get-ChildItem -LiteralPath $desktop -Filter '*.lnk' -File -ErrorAction SilentlyContinue)) {
            if ($lnk.Name -match '急救|卸载|Uninstall|Control Panel|Excel|Word|PowerPoint|WPS|百度网盘|迅雷|微信|QQ|夸克|抖音|嘉立创|串口|Keil|STM32|FlyMcu') { continue }
            $base = [IO.Path]::GetFileNameWithoutExtension($lnk.Name)
            $matchedKnown = $false
            foreach ($sig in $appSignatures) {
                if ($base -match $sig.Match) { $matchedKnown = $true; break }
            }
            if (-not $matchedKnown) { continue }
            try {
                $resolved = Resolve-ImportedApp $lnk.FullName $snapshot
                if ($seenKeys.Add($resolved.Id)) {
                    [void]$candidates.Add([PSCustomObject]@{
                        IsSelected = $false
                        Source     = '桌面图标发现'
                        Path       = $lnk.FullName
                        App        = $resolved
                        Label      = "$($resolved.Name)   ·   从桌面快捷方式识别"
                    })
                }
            }
            catch { }
        }
    }
    return @($candidates)
}

function Format-NodeLabel([string]$Name, [int]$Rank, $DelayMs) {
    $prefix = switch ($Rank) {
        0 { '★ 推荐 · ' }
        1 { '☆ 备用 · ' }
        default { '' }
    }
    $suffix = if ($null -ne $DelayMs) {
        if ($DelayMs -gt 0) { "   ($DelayMs ms)" } else { '   (超时)' }
    } elseif ($Name -match '香港') {
        '   (部分AI受限)'
    } else {
        ''
    }
    return "$prefix$Name$suffix"
}

function Resolve-TargetGroup($Entries, [string]$ClashMode, [string]$RequestedGroup) {
    $selectors = @($Entries | Where-Object { $_.Value.type -eq 'Selector' } | Select-Object -ExpandProperty Name)
    if ($selectors.Count -eq 0) { throw '当前订阅里没有可切换的节点组。' }
    if ($RequestedGroup -and ($RequestedGroup -cin $selectors)) { return $RequestedGroup }
    if ($ClashMode -eq 'global' -and ('GLOBAL' -cin $selectors)) { return 'GLOBAL' }
    if ($defaultGroupName -cin $selectors) { return $defaultGroupName }
    $nonGlobal = $selectors | Where-Object { $_ -ne 'GLOBAL' } | Select-Object -First 1
    if ($nonGlobal) { return $nonGlobal }
    return $selectors[0]
}

function Get-RouteState([string]$RequestedGroup = '', $DelayMap = $null) {
    $pipeName = Find-ClashPipe
    $config = Invoke-Clash $pipeName GET '/configs'
    $entries = (Invoke-Clash $pipeName GET '/proxies').proxies.PSObject.Properties
    $selectors = @($entries | Where-Object { $_.Value.type -eq 'Selector' } | Select-Object -ExpandProperty Name |
        Sort-Object { if ($_ -eq $defaultGroupName) { 0 } elseif ($_ -eq 'GLOBAL') { 2 } else { 1 } }, { $_ })
    $activeGroupName = Resolve-TargetGroup $entries $config.mode $RequestedGroup
    $group = $entries[$activeGroupName].Value

    $items = foreach ($name in $group.all) {
        $entry = $entries[$name].Value
        if (!$entry -or $name -match '剩余流量|套餐到期|更新订阅|官方网站') { continue }
        $reconnectOnly = [bool]$entry.all
        if ($reconnectOnly -and $name -cne $group.now) { continue }
        if ($entry.type -in 'Direct', 'Reject', 'RejectDrop', 'Pass', 'Compatible') { continue }

        $prefIdx = [Array]::IndexOf($preferredNodes, $name)
        $rank = if ($prefIdx -ge 0) { $prefIdx } elseif ($name -match '香港') { 3 } else { 2 }
        $delayMs = $null
        if ($null -ne $DelayMap) {
            if ($DelayMap.PSObject.Properties[$name]) { $delayMs = [int]$DelayMap.$name }
            else { $delayMs = -1 }
        } elseif ($entry.PSObject.Properties['history'] -and $entry.history) {
            $hist = @($entry.history)
            if ($hist.Count -gt 0) {
                $lastHist = $hist[$hist.Count - 1]
                if ($lastHist -and $lastHist.PSObject.Properties['delay'] -and [int]$lastHist.delay -gt 0) {
                    $delayMs = [int]$lastHist.delay
                }
            }
        }
        $sortDelay = if ($null -eq $delayMs) { 99999 } elseif ($delayMs -le 0) { 999999 } else { $delayMs }
        $nodeObj = [PSCustomObject]@{
            Name          = $name
            Label         = Format-NodeLabel $name $rank $delayMs
            Rank          = $rank
            DelayMs       = $delayMs
            SortDelay     = $sortDelay
            ReconnectOnly = $reconnectOnly
        }
        $nodeObj | Add-Member -MemberType ScriptMethod -Name ToString -Value { $this.Label } -Force
        $nodeObj
    }

    $proxyPort = [int]$config.'mixed-port'
    if ($proxyPort -le 0) { $proxyPort = [int]$config.port }
    $tunEnabled = [bool]($config.tun -and $config.tun.enable)
    $sysProxy = Get-SystemProxyInfo

    return [PSCustomObject]@{
        Pipe            = $pipeName
        Mode            = $config.mode
        Group           = $activeGroupName
        Selectors       = $selectors
        Current         = $group.now
        DirectNodes     = @($entries | Where-Object { $_.Value.type -in 'Direct', 'Compatible' } | Select-Object -ExpandProperty Name)
        Port            = $proxyPort
        TunEnabled      = $tunEnabled
        SysProxyEnabled = $sysProxy.Enabled
        SysProxyServer  = $sysProxy.Server
        Items           = @($items | Sort-Object Rank, SortDelay, Name)
    }
}

function Invoke-GroupSpeedtest($State) {
    $groupName = [Uri]::EscapeDataString($State.Group)
    $proxyGroup = Invoke-Clash $State.Pipe GET "/proxies/$groupName"
    if ($proxyGroup.type -ne 'Selector') { throw '当前组已不是可手动选线的策略组，请重新检测。' }
    $testUrl = [Uri]::EscapeDataString('https://www.gstatic.com/generate_204')
    $path = "/group/$groupName/delay?url=$testUrl&timeout=3500&expected=204"
    $delayMap = Invoke-Clash $State.Pipe GET $path '' 7500
    return (Get-RouteState $State.Group $delayMap)
}

function Get-ExitTrace($Client) {
    try {
        $req = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Get, 'https://chatgpt.com/cdn-cgi/trace')
        try {
            $task = $Client.SendAsync($req)
            while (!$task.IsCompleted) { Invoke-UiPump; Start-Sleep -Milliseconds 25 }
            $resp = $task.GetAwaiter().GetResult()
            try {
                if ([int]$resp.StatusCode -ne 200) { return $null }
                $text = $resp.Content.ReadAsStringAsync().GetAwaiter().GetResult()
                $ip = ([regex]::Match($text, '(?m)^ip=(.+)$')).Groups[1].Value.Trim()
                $loc = ([regex]::Match($text, '(?m)^loc=(.+)$')).Groups[1].Value.Trim()
                $colo = ([regex]::Match($text, '(?m)^colo=(.+)$')).Groups[1].Value.Trim()
                if ($loc -or $ip) { return [PSCustomObject]@{ Ip = $ip; Loc = $loc; Colo = $colo } }
            }
            finally { $resp.Dispose() }
        }
        finally { $req.Dispose() }
    }
    catch { return $null }
    return $null
}

function Wait-ProbeTask($Task, [Threading.CancellationToken]$Token) {
    while (!$Task.IsCompleted) {
        $Token.ThrowIfCancellationRequested()
        Invoke-UiPump
        Start-Sleep -Milliseconds 25
    }
    return $Task.GetAwaiter().GetResult()
}

function Test-GoogleLocationRejection($Reply, [Uri]$Uri, [Threading.CancellationToken]$Token) {
    if ($Uri.DnsSafeHost -notmatch '^(?:[a-z0-9-]+-)?cloudcode-pa\.googleapis\.com$') { return $false }
    $content = $Reply.Content
    $maxBytes = 8192
    if (!$content -or $content.Headers.ContentLength -gt $maxBytes -or
        $content.Headers.ContentType.MediaType -notmatch '^application/(?:json|[^/]+\+json)$') {
        return $false
    }

    try {
        $stream = Wait-ProbeTask ($content.ReadAsStreamAsync()) $Token
        $buffer = [byte[]]::new($maxBytes + 1)
        $offset = 0
        while ($offset -lt $buffer.Length) {
            $count = Wait-ProbeTask ($stream.ReadAsync($buffer, $offset, $buffer.Length - $offset, $Token)) $Token
            if ($count -eq 0) {
                $json = [Text.Encoding]::UTF8.GetString($buffer, 0, $offset) | ConvertFrom-Json
                $googleError = $json.error
                return ($googleError.message -match '\bUser location is not supported for the API use\b' -or
                    'UNSUPPORTED_LOCATION' -in $googleError.details.reason)
            }
            $offset += $count
        }
    }
    catch {
        # The HTTP response remains useful even when the optional error detail times out.
    }
    return $false
}

function Test-SingleEndpoint($Client, [string]$AppId, [string]$Name, [string]$Method, [string]$Url, [string]$JsonBody = '') {
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $request = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::new($Method), $Url)
    $request.Headers.TryAddWithoutValidation('User-Agent', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) VPN-Recover/4.0') | Out-Null
    if (-not [string]::IsNullOrEmpty($JsonBody)) {
        $request.Content = [Net.Http.StringContent]::new($JsonBody, [Text.Encoding]::UTF8, 'application/json')
    }

    $status = $null
    $deadline = [Threading.CancellationTokenSource]::new($Client.Timeout)
    try {
        $reply = Wait-ProbeTask ($Client.SendAsync($request, [Net.Http.HttpCompletionOption]::ResponseHeadersRead, $deadline.Token)) $deadline.Token
        try {
            $status = [int]$reply.StatusCode
            $result = switch ($status) {
                401 { 'AuthenticationRequired' }
                407 { 'ProxyUnavailable' }
                429 { 'RateLimited' }
                451 { 'RegionBlocked' }
                { $_ -ge 200 -and $_ -lt 300 } { 'HttpResponse' }
                { $_ -ge 500 -and $_ -lt 600 } { 'ServiceUnavailable' }
                default {
                    if (($status -in 400,403) -and (Test-GoogleLocationRejection $reply $request.RequestUri $deadline.Token)) {
                        'RegionBlocked'
                    } else { 'HttpError' }
                }
            }
        }
        finally { $reply.Dispose() }
    }
    catch [OperationCanceledException] { $result = 'Timeout' }
    catch {
        $result = if ($deadline.IsCancellationRequested) { 'Timeout' } else { 'ConnectionFailed' }
        $proxyAuth = [Net.HttpStatusCode]::ProxyAuthenticationRequired
        for ($cause = $_.Exception; $cause; $cause = $cause.InnerException) {
            if ($cause.StatusCode -eq $proxyAuth -or
                ($cause -is [Net.WebException] -and $cause.Response.StatusCode -eq $proxyAuth)) {
                $status = [int]$proxyAuth
                $result = 'ProxyUnavailable'
                break
            }
            if ($cause -is [OperationCanceledException]) { $result = 'Timeout' }
        }
    }
    finally { $deadline.Dispose(); $request.Dispose() }

    $elapsed = $watch.ElapsedMilliseconds
    $badge = switch ($result) {
        'HttpResponse'           { "端点有响应 · $elapsed ms" }
        'AuthenticationRequired' { '端点可达 · 需认证' }
        'RateLimited'            { '请求受限 (429)' }
        'ServiceUnavailable'     { "服务异常 ($status)" }
        'HttpError'              { "HTTP $status" }
        'RegionBlocked'          { "地区限制 ($status)" }
        'Timeout'                { '连接超时' }
        'ConnectionFailed'       { '连接或 TLS 失败' }
        'ProxyUnavailable'       { '代理认证失败 (407)' }
    }
    $summary = if ($null -eq $status) { "$badge ($elapsed ms)" } else { "$badge · HTTP $status ($elapsed ms)" }
    return [PSCustomObject]@{
        AppId      = $AppId
        Name       = $Name
        Url        = $Url
        Result     = $result
        HttpStatus = $status
        ElapsedMs  = $elapsed
        Badge      = $badge
        Summary    = $summary
    }
}

function Test-PreviewProbe($App) {
    if ($App.ProbeMethod -in 'GET', 'HEAD') { return $true }
    return ($App.ProbeMethod -eq 'POST' -and
        $App.ProbeUrl -ceq 'https://daily-cloudcode-pa.googleapis.com/v1internal:loadCodeAssist' -and
        ([string]$App.ProbeBody).Trim() -ceq '{}')
}

function Get-ConnectionDiagnostic($State, $AppsToTest = $null, [string]$ExtraUrl = '', [switch]$IncludeTrace, [switch]$PreviewOnly) {
    if ($null -eq $AppsToTest) {
        $AppsToTest = @(Load-ManagedApps -ReadOnly | Where-Object Enabled)
    }
    if ($State.Port -lt 1 -or $State.Port -gt 65535) {
        return [PSCustomObject]@{
            Mode = $State.Mode; Group = $State.Group; Current = $State.Current; Port = $State.Port
            ExitTrace = $null; Results = @(); AllOk = $false; MaxElapsedMs = 0
            Status = 'InvalidProxyPort'; NeedsRouteRepair = $false
            Advice = 'Clash 的本地代理端口无效，请检查 Clash Verge 设置。'
            Message = 'Clash 的本地代理端口无效，请检查 Clash Verge 设置。'
        }
    }

    Add-Type -AssemblyName System.Net.Http
    $handler = [Net.Http.HttpClientHandler]::new()
    $handler.Proxy = [Net.WebProxy]::new("http://127.0.0.1:$($State.Port)")
    $handler.AllowAutoRedirect = $false
    $client = [Net.Http.HttpClient]::new($handler)
    $client.Timeout = [TimeSpan]::FromSeconds(6)

    $results = @()
    $urlCache = @{}
    $trace = $null
    try {
        foreach ($app in $AppsToTest) {
            if ($PreviewOnly -and !(Test-PreviewProbe $app)) {
                $results += [PSCustomObject]@{
                    AppId = $app.Id; Name = $app.Name; Url = $app.ProbeUrl
                    Result = 'SkippedMethod'; HttpStatus = $null; ElapsedMs = 0
                    Badge = '预览未执行'; Summary = '该检测方法需要显式操作'
                }
                continue
            }
            $cacheKey = "$($app.ProbeMethod)|$($app.ProbeUrl)|$($app.ProbeBody)"
            if ($urlCache.ContainsKey($cacheKey)) {
                $cached = $urlCache[$cacheKey]
                $results += [PSCustomObject]@{
                    AppId = $app.Id; Name = $app.Name; Url = $app.ProbeUrl
                    Result = $cached.Result; HttpStatus = $cached.HttpStatus
                    ElapsedMs = $cached.ElapsedMs; Badge = $cached.Badge; Summary = $cached.Summary
                }
            }
            else {
                $r = Test-SingleEndpoint $client $app.Id $app.Name $app.ProbeMethod $app.ProbeUrl $app.ProbeBody
                $urlCache[$cacheKey] = $r
                $results += $r
            }
        }
        if (-not [string]::IsNullOrWhiteSpace($ExtraUrl)) {
            $u = $ExtraUrl.Trim()
            if ($u -notmatch '^[a-zA-Z][a-zA-Z0-9+.-]*://') { $u = "https://$u" }
            $results += Test-SingleEndpoint $client 'custom' "附加网址($u)" 'GET' $u ''
        }
        if ($IncludeTrace) {
            $trace = Get-ExitTrace $client
        }
    }
    finally { $client.Dispose() }

    $lines = foreach ($r in $results) { "$($r.Name)：$($r.Summary)" }
    if ($trace) { $lines += "出口地区：$($trace.Loc) / $($trace.Colo)  ($($trace.Ip))" }
    if (-not $State.SysProxyEnabled -and -not $State.TunEnabled) {
        $lines += '提示：系统代理与 TUN 均未开启，点「⚡ 一键自动修复」可自动恢复。'
    }

    $statuses = @($results | Select-Object -ExpandProperty Result)
    $status = if (!$statuses.Count) { 'NoProbes' }
        elseif ('ProxyUnavailable' -in $statuses) { 'ProxyIssue' }
        elseif ($statuses | Where-Object { $_ -in 'RegionBlocked', 'Timeout', 'ConnectionFailed' }) { 'RouteIssue' }
        elseif ($statuses | Where-Object { $_ -in 'RateLimited', 'ServiceUnavailable', 'HttpError' }) { 'ServiceIssue' }
        elseif ('SkippedMethod' -in $statuses) { 'PartialProbe' }
        elseif ('AuthenticationRequired' -in $statuses) { 'EndpointReachable' }
        else { 'Reachable' }
    $maxMs = if ($results.Count -gt 0) { ($results | Measure-Object -Property ElapsedMs -Maximum).Maximum } else { 0 }

    $advice = switch ($status) {
        'NoProbes'          { '当前没有可检查的端点。' }
        'ProxyIssue'        { '代理请求收到认证要求，请检查 Clash 或上游代理设置。' }
        'RouteIssue'        { '检测到地区响应、超时或连接失败，适合试线。' }
        'ServiceIssue'      { '端点返回 HTTP 异常，请结合具体状态检查服务。' }
        'PartialProbe'      { '部分自定义检测需要显式操作。修复决策将在完整探测后更新。' }
        'EndpointReachable' { '匿名探测已到达端点，账号权限和模型需在软件内验证。' }
        'Reachable'         { '已收到所有匿名探测端点的成功响应。' }
    }

    return [PSCustomObject]@{
        Mode         = $State.Mode
        Group        = $State.Group
        Current      = $State.Current
        Port         = $State.Port
        ExitTrace    = $trace
        Results      = $results
        AllOk        = $status -in 'EndpointReachable', 'Reachable'
        Status       = $status
        NeedsRouteRepair = $status -eq 'RouteIssue'
        MaxElapsedMs = [int]$maxMs
        Advice       = $advice
        Message      = (@($lines) + $advice) -join "`r`n"
    }
}

function Get-GroupSelection($State) {
    $groupPath = '/proxies/' + [Uri]::EscapeDataString($State.Group)
    $selection = (Invoke-Clash $State.Pipe GET $groupPath).now
    if (!$selection) { throw 'Clash 未返回当前节点。' }
    return $selection
}

function Set-GroupSelection($State, [string]$TargetNode) {
    $path = '/proxies/' + [Uri]::EscapeDataString($State.Group)
    $body = @{ name = $TargetNode } | ConvertTo-Json -Compress
    Invoke-Clash $State.Pipe PUT $path $body | Out-Null
    Confirm-GroupSelection $State $TargetNode
}

function Confirm-GroupSelection($State, [string]$ExpectedNode) {
    if ((Get-GroupSelection $State) -cne $ExpectedNode) { throw '当前节点与预期不同，已停止操作。' }
}

function Set-Route($State, [string]$TargetNode, [bool]$CleanAll = $true, $EnabledApps = $null, [switch]$VerifiedSelection) {
    $route = $State.Items | Where-Object Name -CEQ $TargetNode | Select-Object -First 1
    if (!$route) { throw '该节点已不在当前列表中，请重新打开试试。' }

    $didChange = $State.Current -cne $TargetNode
    if ($didChange -and $route.ReconnectOnly) { throw '该项为自动策略组，仅在当前选中时支持重连。' }
    if ($didChange -and !$VerifiedSelection) { Set-GroupSelection $State $TargetNode }
    else { Confirm-GroupSelection $State $TargetNode }

    $summary = if ($didChange) { "已切换到「$TargetNode」" } else { "已保持「$TargetNode」并刷新连接" }
    $closedTotal = 0
    try {
        if ($CleanAll) {
            $connections = (Invoke-Clash $State.Pipe GET '/connections').connections
            $ids = @(
                foreach ($connection in $connections) {
                    if ($State.Group -cnotin $connection.chains) { continue }
                    if ($didChange -and $TargetNode -cin $connection.chains) { continue }
                    $connection.id
                }
            )
        } else {
            if ($null -eq $EnabledApps) { $EnabledApps = @(Load-ManagedApps | Where-Object Enabled) }
            $snap = Get-LiveNetworkSnapshot $State
            if (!$snap.ConnectionsAvailable) { throw 'Clash 连接记录不可用。' }
            $ids = @(
                foreach ($app in $EnabledApps) {
                    $observed = Get-AppLiveRecognition $app $snap $State
                    $observed.RouteEvidence | Where-Object {
                        $_.Evidence -in 'SocketOwner', 'ClashProcess' -and $State.Group -cin $_.Chains -and
                            (!$didChange -or $TargetNode -cnotin $_.Chains)
                    } | Select-Object -ExpandProperty Id
                }
            ) | Select-Object -Unique
        }
    }
    catch {
        Confirm-GroupSelection $State $TargetNode
        return "$summary，未能获取待清理连接。"
    }

    foreach ($cid in $ids) {
        if ($cid -notmatch '^[0-9a-f-]{36}$') { continue }
        Confirm-GroupSelection $State $TargetNode
        try {
            if (Invoke-Clash $State.Pipe DELETE ("/connections/" + $cid)) { $closedTotal++ }
        }
        catch {
            Confirm-GroupSelection $State $TargetNode
            return "$summary，连接清理中断，已清理 $closedTotal 条。"
        }
    }
    Confirm-GroupSelection $State $TargetNode

    return "$summary，已清理 $closedTotal 条旧连接，直接回软件重试即可。"
}

function Invoke-AutoSelectBest($State, $AppsToTest, [bool]$CleanAll = $true, [scriptblock]$OnProgress = $null) {
    if ($null -eq $AppsToTest) { $AppsToTest = @(Load-ManagedApps | Where-Object Enabled) }
    if (!@($AppsToTest).Count) { throw '请先开启至少一个软件的连通探测。' }
    if ($OnProgress) { & $OnProgress '正在测速筛选最快节点...' }
    $tested = Invoke-GroupSpeedtest $State
    if ($tested.Group -cne $State.Group -or $tested.Current -cne $State.Current) {
        throw '测速期间策略组或节点已变化，请重新诊断。'
    }

    $candidates = @($tested.Items | Where-Object {
        $_.DelayMs -gt 0 -and -not $_.ReconnectOnly -and $_.Name -notmatch '香港'
    } | Sort-Object SortDelay | Select-Object -First 5)
    if ($candidates.Count -eq 0) { throw '没有找到通过测速的候选节点。' }

    $original = $tested.Current
    $expected = $original
    $pending = $null
    $wroteSelection = $false
    try {
        foreach ($cand in $candidates) {
            if ($OnProgress) { & $OnProgress "正在验证高速节点：$($cand.Name) ($($cand.DelayMs) ms)..." }
            Confirm-GroupSelection $tested $expected
            if ($cand.Name -cne $expected) {
                $pending = $cand.Name
                $wroteSelection = $true
                Set-GroupSelection $tested $pending
                $expected = $pending
                $pending = $null
            }
            $probeState = $tested.PSObject.Copy()
            $probeState.Current = $expected
            $diag = Get-ConnectionDiagnostic $probeState $AppsToTest '' -IncludeTrace
            if (!$diag.AllOk) { continue }

            $switchMsg = Set-Route $tested $cand.Name $CleanAll $AppsToTest -VerifiedSelection
            return [PSCustomObject]@{
                Success    = $true
                Selected   = $cand.Name
                DelayMs    = $cand.DelayMs
                TestedList = $tested
                Diagnostic = $diag
                Message    = "候选节点「$($cand.Name)」通过端点探测 ($($cand.DelayMs) ms)。$switchMsg" +
                    [Environment]::NewLine + $diag.Message
            }
        }
        throw '候选节点均未通过端点探测。'
    }
    catch {
        if (!$wroteSelection) { throw }
        $failure = $_.Exception.Message
        try {
            $active = Get-GroupSelection $tested
            if ($active -ceq $original) {
                $recovery = '原节点仍在使用。'
            } elseif ($active -ceq $expected -or $active -ceq $pending) {
                Set-GroupSelection $tested $original
                $recovery = '已恢复原节点。'
            } else {
                $recovery = '检测到其他操作已改动节点，保留当前选择。'
            }
        }
        catch {
            throw "$failure 无法确认原节点已恢复：$($_.Exception.Message)"
        }
        throw "$failure $recovery"
    }
}

function Test-SystemProxyNeedsEnable($State) {
    return ($State.Port -ge 1 -and $State.Port -le 65535 -and !$State.SysProxyEnabled -and !$State.TunEnabled)
}

function Get-QuickFixPlan($State, $Diagnostic, [bool]$CleanAll = $true) {
    $action = 'DiagnosticsOnly'
    $advice = $Diagnostic.Advice
    if ($Diagnostic.NeedsRouteRepair -or
        ($Diagnostic.AllOk -and $Diagnostic.Status -eq 'Reachable' -and $Diagnostic.MaxElapsedMs -gt 1100)) {
        $action = 'TestCandidates'
    } elseif ($Diagnostic.AllOk) {
        if ($State.Items | Where-Object Name -CEQ $State.Current | Select-Object -First 1) {
            $action = 'RefreshCurrent'
        } else {
            $advice = '当前组没有可刷新的已识别节点。'
        }
    }

    $scope = if ($action -eq 'DiagnosticsOnly') { 'None' }
        elseif ($CleanAll) { 'Group' }
        else { 'OwnedAppsInGroup' }
    [PSCustomObject]@{
        Action            = $action
        ConnectionScope   = $scope
        EnableSystemProxy = Test-SystemProxyNeedsEnable $State
        FlushDns          = $action -ne 'DiagnosticsOnly'
        Mode              = $State.Mode
        Group             = $State.Group
        Current           = $State.Current
        Advice            = $advice
        Diagnostic        = $Diagnostic
    }
}

function Get-QuickFixPreview([string]$RequestedGroup = '', $AppsToTest = $null, [bool]$CleanAll = $true) {
    $state = Get-RouteState $RequestedGroup
    if ($null -eq $AppsToTest) { $AppsToTest = @(Load-ManagedApps -ReadOnly | Where-Object Enabled) }
    $diag = Get-ConnectionDiagnostic $state $AppsToTest -PreviewOnly
    Get-QuickFixPlan $state $diag $CleanAll
}

function Invoke-SmartQuickFix([string]$RequestedGroup = '', $AppsToTest = $null, [bool]$CleanAll = $true, [scriptblock]$OnProgress = $null) {
    if ($OnProgress) { & $OnProgress '正在检查本地代理开关与 Clash 状态...' }
    $state = Get-RouteState $RequestedGroup
    $fixedProxy = $false
    if (Test-SystemProxyNeedsEnable $state) {
        Enable-WindowsSystemProxy $state.Port
        $fixedProxy = $true
        $state = Get-RouteState $RequestedGroup
    }

    if ($null -eq $AppsToTest) { $AppsToTest = @(Load-ManagedApps | Where-Object Enabled) }
    if ($OnProgress) { & $OnProgress "正在检测当前节点「$($state.Current)」..." }
    $curDiag = Get-ConnectionDiagnostic $state $AppsToTest '' -IncludeTrace
    $prefix = if ($fixedProxy) { '已开启系统代理。' } else { '' }
    $plan = Get-QuickFixPlan $state $curDiag $CleanAll

    if ($plan.Action -eq 'DiagnosticsOnly') {
        return [PSCustomObject]@{
            Action     = 'DiagnosticsOnly'
            Selected   = $state.Current
            TestedList = $null
            Diagnostic = $curDiag
            Headline   = '已完成诊断'
            Subtitle   = "$prefix$($plan.Advice)"
            Message    = "$prefix$($curDiag.Message)"
        }
    }

    if ($plan.FlushDns) { $null = & ipconfig.exe /flushdns 2>$null }
    if ($plan.Action -eq 'RefreshCurrent') {
        $cleanMsg = Set-Route $state $state.Current $CleanAll $AppsToTest -VerifiedSelection
        return [PSCustomObject]@{
            Action     = 'RefreshedCurrent'
            Selected   = $state.Current
            TestedList = $null
            Diagnostic = $curDiag
            Headline   = '已刷新当前线路'
            Subtitle   = "$prefix$($curDiag.Advice)"
            Message    = "$prefix$cleanMsg" + [Environment]::NewLine + $curDiag.Message
        }
    }

    $autoRes = Invoke-AutoSelectBest $state $AppsToTest $CleanAll $OnProgress
    return [PSCustomObject]@{
        Action     = 'SwitchedBest'
        Selected   = $autoRes.Selected
        TestedList = $autoRes.TestedList
        Diagnostic = $autoRes.Diagnostic
        Headline   = "已选用 $($autoRes.Selected)"
        Subtitle   = "$prefix$($autoRes.Diagnostic.Advice)"
        Message    = "$prefix$($autoRes.Message)"
    }
}

function Set-ClashMode($State, [string]$NewMode) {
    $body = @{ mode = $NewMode } | ConvertTo-Json -Compress
    Invoke-Clash $State.Pipe PATCH '/configs' $body | Out-Null
}

function Get-ProbePillPresentation($ProbeResult) {
    if ($null -eq $ProbeResult) {
        return [PSCustomObject]@{
            Tone    = 'Idle'
            Text    = '待体检'
            Tooltip = '点击可自定义该软件的检测网址'
        }
    }
    $res = [string]$ProbeResult.Result
    $ms = [int]$ProbeResult.ElapsedMs
    $http = $ProbeResult.HttpStatus
    $badge = if ([string]::IsNullOrWhiteSpace([string]$ProbeResult.Badge)) { $res } else { [string]$ProbeResult.Badge }
    $summary = if ([string]::IsNullOrWhiteSpace([string]$ProbeResult.Summary)) { $badge } else { [string]$ProbeResult.Summary }

    $tone = switch ($res) {
        'HttpResponse'           { 'Emerald' }
        'AuthenticationRequired' { 'Sky' }
        'RateLimited'            { 'Amber' }
        'ServiceUnavailable'     { 'Amber' }
        'HttpError'              { 'Amber' }
        'ProxyUnavailable'       { 'Amber' }
        'SkippedMethod'          { 'Idle' }
        'Idle'                   { 'Idle' }
        default                  { 'Coral' }
    }
    $text = switch ($res) {
        'HttpResponse'           { if ($ms -gt 0) { "畅通 · $ms ms" } else { '畅通' } }
        'AuthenticationRequired' { if ($ms -gt 0) { "可达(401) · $ms ms" } else { '端点可达 · 401' } }
        'RateLimited'            { if ($ms -gt 0) { "限流(429) · $ms ms" } else { '限流 · 429' } }
        'ServiceUnavailable'     { if ($http) { "服务异常($http)" } else { '服务异常' } }
        'HttpError'              { if ($http) { "HTTP $http" } else { 'HTTP 异常' } }
        'ProxyUnavailable'       { '代理认证 · 407' }
        'RegionBlocked'          { '地区受限' }
        'Timeout'                { '连接超时' }
        'ConnectionFailed'       { '连接失败' }
        'SkippedMethod'          { '预览未执行' }
        default                  { $badge }
    }
    return [PSCustomObject]@{
        Tone    = $tone
        Text    = $text
        Tooltip = "$summary`r`n点击可自定义该软件的检测网址"
    }
}

function Get-HeroPresentation($RouteState, $Diagnostic, $RouteStats = $null) {
    if ($null -eq $RouteState) {
        return [PSCustomObject]@{
            Level   = 'Err'
            Title   = '尚未连接 Clash Verge'
            Sub     = '请先启动 Clash Verge，再点击「重新体检」'
            Meta    = 'Clash 管道未就绪'
            CtaText = '⚡ 重新检测'
        }
    }
    if ($null -eq $Diagnostic) {
        return [PSCustomObject]@{
            Level   = 'Info'
            Title   = "当前线路：$($RouteState.Current)"
            Sub     = '开启下方软件右侧开关，即可自动验证连通状态'
            Meta    = "策略组 $($RouteState.Group) · 模式 $($RouteState.Mode)"
            CtaText = '⚡ 一键自动修复'
        }
    }

    $locPart = if ($Diagnostic.ExitTrace -and $Diagnostic.ExitTrace.Loc) {
        $colo = if ($Diagnostic.ExitTrace.Colo) { "/$($Diagnostic.ExitTrace.Colo)" } else { '' }
        "出口 $($Diagnostic.ExitTrace.Loc)$colo"
    } else { '' }
    $msPart = if ($Diagnostic.MaxElapsedMs -gt 0) { "最慢 $($Diagnostic.MaxElapsedMs) ms" } else { '' }
    $metaParts = @()
    if ($locPart) { $metaParts += $locPart }
    if ($msPart) { $metaParts += $msPart }
    $metaParts += "策略组 $($RouteState.Group)"
    $meta = $metaParts -join ' · '

    $leakCount = if ($RouteStats -and $null -ne $RouteStats.LeakCount) { [int]$RouteStats.LeakCount } else { 0 }
    $otherProxyCount = if ($RouteStats -and $null -ne $RouteStats.OtherProxyCount) { [int]$RouteStats.OtherProxyCount } else { 0 }

    if ($Diagnostic.Status -eq 'InvalidProxyPort') {
        return [PSCustomObject]@{ Level = 'Err'; Title = 'Clash 本地代理端口无效'; Sub = $Diagnostic.Advice; Meta = $meta; CtaText = '⚡ 检查修复' }
    }
    if ($Diagnostic.Status -eq 'ProxyIssue') {
        return [PSCustomObject]@{ Level = 'Warn'; Title = '本地或上游代理需要认证 (407)'; Sub = $Diagnostic.Advice; Meta = $meta; CtaText = '⚡ 复查代理' }
    }
    if (-not $RouteState.SysProxyEnabled -and -not $RouteState.TunEnabled) {
        return [PSCustomObject]@{ Level = 'Warn'; Title = '系统代理未开启'; Sub = '软件可能无法连上外网，点击右侧「一键自动修复」即可自动开启并连通'; Meta = $meta; CtaText = '⚡ 一键自动修复' }
    }
    if ($Diagnostic.Status -eq 'NoProbes') {
        return [PSCustomObject]@{ Level = 'Info'; Title = '当前没有启用的检测对象'; Sub = $Diagnostic.Advice; Meta = $meta; CtaText = '⚡ 重新体检' }
    }
    if ($Diagnostic.NeedsRouteRepair) {
        return [PSCustomObject]@{ Level = 'Err'; Title = '线路受限或连接异常 · 建议试线'; Sub = $Diagnostic.Advice; Meta = $meta; CtaText = '⚡ 一键试线修复' }
    }
    if ($Diagnostic.Status -eq 'ServiceIssue') {
        return [PSCustomObject]@{ Level = 'Warn'; Title = '上游服务端异常 · 暂不盲目换线'; Sub = $Diagnostic.Advice; Meta = $meta; CtaText = '⚡ 仅刷新诊断' }
    }
    if ($Diagnostic.Status -eq 'PartialProbe') {
        return [PSCustomObject]@{ Level = 'Info'; Title = '预览模式跳过部分自定义方法'; Sub = $Diagnostic.Advice; Meta = $meta; CtaText = '⚡ 完整体检修复' }
    }
    if ($Diagnostic.Status -eq 'Reachable' -and $Diagnostic.MaxElapsedMs -gt 1100) {
        return [PSCustomObject]@{ Level = 'Warn'; Title = "网络可达但响应偏慢 ($($Diagnostic.MaxElapsedMs) ms)"; Sub = '当前线路延迟偏高，可一键测速并试选更快的可用节点'; Meta = $meta; CtaText = '⚡ 智能换更快线' }
    }
    if ($leakCount -gt 0) {
        return [PSCustomObject]@{ Level = 'Warn'; Title = '端点可达 · 检测到直连流量'; Sub = '下方有守护软件命中了直连规则，可展开「路由透视」核对规则与代理链'; Meta = $meta; CtaText = '⚡ 一键刷新重连' }
    }
    if ($Diagnostic.Status -eq 'EndpointReachable') {
        $extra = if ($otherProxyCount -gt 0) { '（另有部分连接经由其他代理组，可在路由透视核对）' } else { '' }
        return [PSCustomObject]@{ Level = 'Info'; Title = '端点可达 · 软件内确认登录与模型'; Sub = "$($Diagnostic.Advice)$extra"; Meta = $meta; CtaText = '⚡ 刷新当前线路' }
    }
    return [PSCustomObject]@{ Level = 'Ok'; Title = '网络畅通 · 全部端点响应正常'; Sub = $Diagnostic.Advice; Meta = $meta; CtaText = '⚡ 一键刷新重连' }
}

function Get-QuickFixPlanPresentation($Plan) {
    if ($null -eq $Plan) {
        return [PSCustomObject]@{
            Badge     = '待生成预演'
            Tone      = 'Idle'
            OneLiner  = '等待首次体检完成后自动生成修复预演'
            ActionTxt = '未计算'
            ProxyTxt  = '-'
            DnsTxt    = '-'
            ScopeTxt  = '-'
            Advice    = ''
        }
    }
    $actionTxt = switch ([string]$Plan.Action) {
        'TestCandidates'   { '测速并试选最优候选节点' }
        'RefreshCurrent'   { '保持当前线路并刷新重连' }
        default            { '仅展示诊断，不改动节点' }
    }
    $tone = switch ([string]$Plan.Action) {
        'TestCandidates'   { 'Coral' }
        'RefreshCurrent'   { 'Sky' }
        default            { 'Amber' }
    }
    $proxyTxt = if ($Plan.EnableSystemProxy) { '自动开启系统代理' } else { '保持现有代理模式' }
    $dnsTxt   = if ($Plan.FlushDns) { '刷新本机 DNS 缓存' } else { '不刷新 DNS' }
    $scopeTxt = switch ([string]$Plan.ConnectionScope) {
        'Group'            { "清理「$($Plan.Group)」全组旧连接" }
        'OwnedAppsInGroup' { '仅清理守护软件已归属旧连接' }
        default            { '不清理现有连接' }
    }
    $steps = [Collections.Generic.List[string]]::new()
    if ($Plan.EnableSystemProxy) { [void]$steps.Add('开系统代理') }
    [void]$steps.Add($actionTxt)
    if ($Plan.FlushDns) { [void]$steps.Add('清 DNS') }
    if ($Plan.ConnectionScope -ne 'None') {
        [void]$steps.Add($(if ($Plan.ConnectionScope -eq 'Group') { '清全组连接' } else { '仅清守护软件连接' }))
    }
    return [PSCustomObject]@{
        Badge     = [string]$Plan.Action
        Tone      = $tone
        OneLiner  = "修复预演：$($steps -join ' → ')"
        ActionTxt = $actionTxt
        ProxyTxt  = $proxyTxt
        DnsTxt    = $dnsTxt
        ScopeTxt  = $scopeTxt
        Advice    = [string]$Plan.Advice
    }
}

function Get-RouteEvidenceSummary($Recognition) {
    $routes = @($Recognition.RouteEvidence)
    $selectedCnt = @($routes | Where-Object { $_.Evidence -in 'SocketOwner', 'ClashProcess' -and $_.Route -eq 'SelectedGroup' }).Count
    $otherCnt    = @($routes | Where-Object { $_.Evidence -in 'SocketOwner', 'ClashProcess' -and $_.Route -eq 'OtherProxy' }).Count
    $directCnt   = @($routes | Where-Object { $_.Evidence -in 'SocketOwner', 'ClashProcess' -and $_.Route -eq 'Direct' }).Count
    $hintCnt     = [int]$Recognition.HostHintConns + [int]$Recognition.ProcessHintConns

    $chipText = if (!$Recognition.ConnectionsAvailable) { '连接读取失败' }
        elseif ($directCnt -gt 0) { "直连 $directCnt 条" }
        elseif ($selectedCnt -gt 0 -and $otherCnt -gt 0) { "当前组 $selectedCnt · 他组 $otherCnt" }
        elseif ($selectedCnt -gt 0) { "当前组 $selectedCnt 条" }
        elseif ($otherCnt -gt 0) { "其他代理 $otherCnt 条" }
        elseif ($hintCnt -gt 0) { "线索 $hintCnt 条" }
        elseif ($Recognition.RunningCount -gt 0) { '运行中 · 空闲' }
        else { '未运行' }

    $chipTone = if (!$Recognition.ConnectionsAvailable) { 'Coral' }
        elseif ($directCnt -gt 0 -or $otherCnt -gt 0) { 'Amber' }
        elseif ($selectedCnt -gt 0) { 'Emerald' }
        elseif ($hintCnt -gt 0) { 'Sky' }
        else { 'Idle' }

    $grouped = [ordered]@{}
    foreach ($r in $routes) {
        $routeLabel = switch ([string]$r.Route) {
            'SelectedGroup' { '当前组' }
            'OtherProxy'    { '其他代理' }
            'Direct'        { '直连' }
            default         { '未知' }
        }
        $evLabel = switch ([string]$r.Evidence) {
            'SocketOwner'  { 'TCP归属' }
            'ClashProcess' { '进程匹配' }
            'HostHint'     { '域名线索' }
            'ProcessHint'  { '同名线索' }
            default        { [string]$r.Evidence }
        }
        $safePayload = if ([string]$r.Rule -match '^Process-?Path') { '' } else { [string]$r.RulePayload }
        $ruleText = if ($safePayload) { "$($r.Rule)($safePayload)" } else { [string]$r.Rule }
        $chainText = if ($r.Chains -and @($r.Chains).Count -gt 0) { (@($r.Chains) -join ' → ') } else { '-' }
        $hostVal = if ($r.Host) { [string]$r.Host } else { '-' }
        $ruleOut = if ($ruleText) { $ruleText } else { '-' }
        $gKey = "$($r.Route)|$($r.Evidence)|$hostVal|$ruleOut|$chainText"
        $verifiableId = if (($r.Evidence -in 'SocketOwner', 'ClashProcess') -and $r.PSObject.Properties['Id'] -and -not [string]::IsNullOrWhiteSpace([string]$r.Id)) { [string]$r.Id } else { $null }
        if ($grouped.Contains($gKey)) {
            $grouped[$gKey].Count++
            if ($verifiableId) { [void]$grouped[$gKey].ConnIds.Add($verifiableId) }
        } else {
            $idList = [Collections.Generic.List[string]]::new()
            if ($verifiableId) { [void]$idList.Add($verifiableId) }
            $grouped[$gKey] = [PSCustomObject]@{
                AppId      = [string]$Recognition.AppId
                AppName    = [string]$Recognition.Name
                Route      = [string]$r.Route
                RouteLabel = $routeLabel
                Evidence   = [string]$r.Evidence
                EvLabel    = $evLabel
                Host       = $hostVal
                RuleText   = $ruleOut
                ChainText  = $chainText
                Count      = 1
                ConnIds    = $idList
            }
        }
    }
    $rows = @(
        foreach ($entry in ($grouped.Values | Select-Object -First 8)) {
            $hostDisplay = if ($entry.Count -gt 1) { "$($entry.Host)  ×$($entry.Count)" } else { $entry.Host }
            [PSCustomObject]@{
                AppId       = $entry.AppId
                AppName     = $entry.AppName
                Route       = $entry.Route
                RouteLabel  = $entry.RouteLabel
                Evidence    = $entry.Evidence
                EvLabel     = $entry.EvLabel
                Host        = $entry.Host
                HostDisplay = $hostDisplay
                RuleText    = $entry.RuleText
                ChainText   = $entry.ChainText
                Count       = $entry.Count
                ConnIds     = [string[]]$entry.ConnIds.ToArray()
            }
        }
    )
    return [PSCustomObject]@{
        SelectedCount   = $selectedCnt
        OtherProxyCount = $otherCnt
        DirectCount     = $directCnt
        HintCount       = $hintCnt
        ChipText        = $chipText
        ChipTone        = $chipTone
        Rows            = $rows
    }
}

function Format-RedactedDiagnosticReport($RouteState, $Diagnostic, $Plan, $RouteRows = @()) {
    $lines = [Collections.Generic.List[string]]::new()
    [void]$lines.Add('## AI 网络急救诊断摘要')
    if ($RouteState) {
        $pMode = if ($RouteState.TunEnabled) { 'TUN' } elseif ($RouteState.SysProxyEnabled) { "系统代理 ($($RouteState.Port))" } else { '未开代理' }
        [void]$lines.Add("- 代理状态：$pMode | Clash 模式：$($RouteState.Mode) | 策略组：$($RouteState.Group) | 当前线路：$($RouteState.Current)")
    }
    if ($Diagnostic) {
        $loc = if ($Diagnostic.ExitTrace) { "$($Diagnostic.ExitTrace.Loc)/$($Diagnostic.ExitTrace.Colo)" } else { '未获取' }
        [void]$lines.Add("- 诊断状态：$($Diagnostic.Status) | 出口地区：$loc | 最慢耗时：$($Diagnostic.MaxElapsedMs) ms")
        [void]$lines.Add("- 诊断建议：$($Diagnostic.Advice)")
        if ($Diagnostic.Results -and @($Diagnostic.Results).Count -gt 0) {
            [void]$lines.Add('')
            [void]$lines.Add('### 端点探测')
            foreach ($r in $Diagnostic.Results) {
                $code = if ($null -ne $r.HttpStatus) { "HTTP $($r.HttpStatus)" } else { '-' }
                [void]$lines.Add("- $($r.Name): $($r.Result) ($code, $($r.ElapsedMs) ms) - $($r.Summary)")
            }
        }
    }
    if ($Plan) {
        $pp = Get-QuickFixPlanPresentation $Plan
        [void]$lines.Add('')
        [void]$lines.Add("### 修复预演 ($($Plan.Action))")
        [void]$lines.Add("- $($pp.OneLiner)")
    }
    $safeRows = @($RouteRows | Select-Object -First 12)
    if ($safeRows.Count -gt 0) {
        [void]$lines.Add('')
        [void]$lines.Add('### 活跃路由快照（已脱敏）')
        foreach ($row in $safeRows) {
            [void]$lines.Add("- [$($row.AppName)] $($row.RouteLabel)($($row.EvLabel)) | $($row.Host) | $($row.RuleText) | $($row.ChainText)")
        }
    }
    $raw = $lines -join "`r`n"
    return ($raw -replace '(\d{1,3}\.\d{1,3})\.\d{1,3}\.\d{1,3}', '$1.*.*')
}

function Load-FavoriteNodes([string]$Path = $favoritesFile) {
    if (-not (Test-Path -LiteralPath $Path)) { return ,([string[]]@()) }
    try {
        $raw = Get-Content -LiteralPath $Path -Raw -Encoding UTF8
        if ([string]::IsNullOrWhiteSpace($raw)) { return ,([string[]]@()) }
        $parsed = $raw | ConvertFrom-Json
        $clean = [string[]]@($parsed | Where-Object { $_ -is [string] -and -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique)
        return ,$clean
    } catch { return ,([string[]]@()) }
}

function Save-FavoriteNodes($Names, [string]$Path = $favoritesFile) {
    $clean = [string[]]@($Names | Where-Object { $_ -is [string] -and -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique)
    $json = if ($clean.Length -eq 0) {
        '[]'
    } elseif ($clean.Length -eq 1) {
        '[' + (ConvertTo-Json -InputObject $clean[0] -Compress) + ']'
    } else {
        ConvertTo-Json -InputObject $clean -Depth 2
    }
    [IO.File]::WriteAllText($Path, $json, [Text.UTF8Encoding]::new($false))
    return ,$clean
}

function Toggle-FavoriteNode([string]$NodeName, [string]$Path = $favoritesFile) {
    $cur = Load-FavoriteNodes $Path
    if ([string]::IsNullOrWhiteSpace($NodeName)) { return ,$cur }
    $next = if ($NodeName -cin $cur) {
        [string[]]@($cur | Where-Object { $_ -cne $NodeName })
    } else {
        [string[]](@($NodeName) + $cur)
    }
    [void](Save-FavoriteNodes $next $Path)
    return ,$next
}

function Get-LatencyBadgePresentation($DelayMs) {
    if ($null -eq $DelayMs) {
        return [PSCustomObject]@{ Tone = 'Idle'; Text = '未测' }
    }
    $val = [int]$DelayMs
    if ($val -le 0) {
        return [PSCustomObject]@{ Tone = 'Coral'; Text = '超时' }
    }
    if ($val -lt 200) {
        return [PSCustomObject]@{ Tone = 'Emerald'; Text = "$val ms" }
    }
    if ($val -le 450) {
        return [PSCustomObject]@{ Tone = 'Amber'; Text = "$val ms" }
    }
    return [PSCustomObject]@{ Tone = 'Coral'; Text = "$val ms" }
}

function Get-FilteredRouteNodes($Items, [string[]]$Favorites = @(), [string]$FilterText = '', [switch]$OnlyFavorites, [switch]$OnlyAlive, [ValidateSet('Recommended', 'Fastest')][string]$SortMode = 'Recommended') {
    $kw = if ($FilterText) { $FilterText.Trim() } else { '' }
    $favSet = @($Favorites)
    $enriched = @(
        foreach ($item in @($Items)) {
            $isFav = $item.Name -cin $favSet
            $lat = Get-LatencyBadgePresentation $item.DelayMs
            if ($OnlyFavorites -and -not $isFav) { continue }
            if ($OnlyAlive -and ($null -eq $item.DelayMs -or [int]$item.DelayMs -le 0)) { continue }
            if ($kw -and ($item.Name.IndexOf($kw, [StringComparison]::OrdinalIgnoreCase) -lt 0)) { continue }
            $favOrder = if ($isFav) { 0 } else { 1 }
            $obj = [PSCustomObject]@{
                Name          = $item.Name
                Label         = $item.Label
                Rank          = $item.Rank
                DelayMs       = $item.DelayMs
                SortDelay     = $item.SortDelay
                ReconnectOnly = $item.ReconnectOnly
                IsFavorite    = $isFav
                FavOrder      = $favOrder
                StarGlyph     = if ($isFav) { '★' } else { '' }
                LatencyTone   = $lat.Tone
                LatencyText   = $lat.Text
            }
            $obj | Add-Member -MemberType ScriptMethod -Name ToString -Value { $this.Name } -Force
            $obj
        }
    )
    if ($SortMode -eq 'Fastest') {
        return ,@($enriched | Sort-Object FavOrder, SortDelay, Rank, Name)
    }
    return ,@($enriched | Sort-Object FavOrder, Rank, SortDelay, Name)
}

function ConvertFrom-AppProfileEdit($BaseApp, [string]$Name, [string]$ProbeUrl, [string]$ProbeMethod, [string]$ProcessNamesCsv, [string]$HostRegex) {
    $cleanName = if ([string]::IsNullOrWhiteSpace($Name)) { [string]$BaseApp.Name } else { $Name.Trim() }
    $cleanUrl = if ($null -eq $ProbeUrl) { '' } else { $ProbeUrl.Trim() }
    if ([string]::IsNullOrWhiteSpace($cleanUrl)) { throw '探测网址不能为空。' }
    if ($cleanUrl -notmatch '^[a-zA-Z][a-zA-Z0-9+.-]*://') { $cleanUrl = "https://$cleanUrl" }
    $parsedUri = $null
    if (-not [Uri]::TryCreate($cleanUrl, [UriKind]::Absolute, [ref]$parsedUri) -or ($parsedUri.Scheme -notin 'http', 'https')) {
        throw '探测网址格式无效，请输入有效的 http/https 地址。'
    }

    $cleanMethod = if ([string]::IsNullOrWhiteSpace($ProbeMethod)) { 'GET' } else { $ProbeMethod.Trim().ToUpperInvariant() }
    if ($cleanMethod -notin 'GET', 'HEAD', 'POST') { throw "不支持的探测方法：$cleanMethod（仅支持 GET / HEAD / POST）。" }

    $cleanRegex = if ($null -eq $HostRegex) { '' } else { $HostRegex.Trim() }
    if ($cleanRegex) {
        try { [void][regex]::new($cleanRegex) }
        catch { throw "域名正则语法无效：$($_.Exception.Message)" }
    }

    $procs = [Collections.Generic.List[string]]::new()
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($part in (($ProcessNamesCsv -split '[,;，；\r\n]+') | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })) {
        $p = $part.Trim() -replace '\.exe$', ''
        if ($p -and $seen.Add($p)) { [void]$procs.Add($p) }
    }
    $finalProcs = if ($procs.Count -gt 0) { [string[]]$procs.ToArray() } else { [string[]]@($BaseApp.ProcessNames) }

    $body = if ($cleanMethod -eq 'POST') {
        if (-not [string]::IsNullOrWhiteSpace([string]$BaseApp.ProbeBody)) { [string]$BaseApp.ProbeBody } else { '{}' }
    } else { '' }

    return [PSCustomObject]@{
        Id           = [string]$BaseApp.Id
        Name         = $cleanName
        Enabled      = [bool]$BaseApp.Enabled
        ProcessNames = $finalProcs
        PathPrefixes = @($BaseApp.PathPrefixes)
        HostRegex    = $cleanRegex
        ProbeMethod  = $cleanMethod
        ProbeUrl     = $cleanUrl
        ProbeBody    = $body
    }
}

function Normalize-QuickProbeUrl([string]$RawUrl) {
    $u = if ($null -eq $RawUrl) { '' } else { $RawUrl.Trim() }
    if ([string]::IsNullOrWhiteSpace($u)) { throw '请输入要探测的网址（如 api.anthropic.com）。' }
    if ($u -notmatch '^[a-zA-Z][a-zA-Z0-9+.-]*://') { $u = "https://$u" }
    $parsed = $null
    if (-not [Uri]::TryCreate($u, [UriKind]::Absolute, [ref]$parsed) -or ($parsed.Scheme -notin 'http', 'https') -or [string]::IsNullOrWhiteSpace($parsed.DnsSafeHost)) {
        throw '网址格式无效，请输入有效的域名或 http/https 链接。'
    }
    return $parsed.AbsoluteUri
}

function Select-FastestNonHkNode($Items, [switch]$AllowHkFallback) {
    $alive = @($Items | Where-Object { -not $_.ReconnectOnly -and $null -ne $_.DelayMs -and [int]$_.DelayMs -gt 0 })
    if ($alive.Count -eq 0) { return $null }
    $nonHk = @($alive | Where-Object { $_.Name -notmatch '香港' } | Sort-Object { [int]$_.DelayMs }, Name)
    if ($nonHk.Count -gt 0) { return $nonHk[0] }
    if ($AllowHkFallback) { return ($alive | Sort-Object { [int]$_.DelayMs }, Name | Select-Object -First 1) }
    return $null
}

function Close-ClashConnectionIds($State, [string[]]$Ids) {
    $unique = @($Ids | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique)
    $closed = 0
    foreach ($cid in $unique) {
        if (Invoke-Clash $State.Pipe DELETE "/connections/$([Uri]::EscapeDataString($cid))") {
            $closed++
        }
    }
    return $closed
}

function Filter-RouteRows($Rows, [string]$AppId = '') {
    $all = @($Rows)
    $filtered = if ([string]::IsNullOrWhiteSpace($AppId)) {
        $all
    } else {
        @($all | Where-Object { $_.AppId -ceq $AppId })
    }
    $selCnt = @($filtered | Where-Object { $_.Route -eq 'SelectedGroup' }).Count
    $dirCnt = @($filtered | Where-Object { $_.Route -eq 'Direct' }).Count
    $othCnt = @($filtered | Where-Object { $_.Route -eq 'OtherProxy' }).Count
    return [PSCustomObject]@{
        Rows          = $filtered
        TotalCount    = $filtered.Count
        SelectedCount = $selCnt
        DirectCount   = $dirCnt
        OtherCount    = $othCnt
    }
}

if ($MyInvocation.InvocationName -eq '.') { return }

# ======================== 命令行模式入口 ========================
if ($Mode -eq 'InstallShortcut') {
    $outLnk = Install-DesktopShortcut
    [PSCustomObject]@{ Shortcut = $outLnk; Icon = $iconFile } | ConvertTo-Json -Depth 3
    return
}
if ($Mode -eq 'ListApps') {
    $state = try { Get-RouteState $Group } catch { $null }
    $snap = Get-LiveNetworkSnapshot $state
    $apps = Load-ManagedApps
    $out = @(foreach ($a in $apps) { Get-AppLiveRecognition $a $snap $state })
    $out | ConvertTo-Json -Depth 4
    return
}
if ($Mode -eq 'ScanApps') {
    $state = try { Get-RouteState $Group } catch { $null }
    $cands = Scan-CandidateApps $state
    $cands | Select-Object Source, Path, @{N='Id';E={$_.App.Id}}, @{N='Name';E={$_.App.Name}}, @{N='ProbeUrl';E={$_.App.ProbeUrl}}, @{N='ProcessNames';E={$_.App.ProcessNames}} |
        ConvertTo-Json -Depth 4
    return
}
if ($Mode -eq 'ImportApp') {
    if ([string]::IsNullOrWhiteSpace($AppPath)) { throw '请通过 -AppPath 指定 .exe、.lnk 或目录路径。' }
    $state = try { Get-RouteState $Group } catch { $null }
    $snap = Get-LiveNetworkSnapshot $state
    $app = Resolve-ImportedApp $AppPath $snap
    $saved = Upsert-ManagedApp $app
    $rec = Get-AppLiveRecognition $saved $snap $state
    [PSCustomObject]@{ Imported = $saved; LiveStatus = $rec } | ConvertTo-Json -Depth 5
    return
}
if ($Mode -eq 'RemoveApp') {
    if ([string]::IsNullOrWhiteSpace($AppId)) { throw '请通过 -AppId 指定要移除的软件 Id 或名称。' }
    $apps = @(Load-ManagedApps | Where-Object { $_.Id -ine $AppId -and $_.Name -ine $AppId })
    Save-ManagedApps $apps
    [PSCustomObject]@{ Remaining = @($apps | Select-Object Id, Name) } | ConvertTo-Json -Depth 3
    return
}
if ($Mode -eq 'Status') {
    $state = Get-RouteState $Group
    $snap = Get-LiveNetworkSnapshot $state
    $apps = Load-ManagedApps -ReadOnly
    $appStats = @(foreach ($a in $apps) {
        Get-AppLiveRecognition $a $snap $state | Select-Object -Property * -ExcludeProperty RouteEvidence
    })
    [PSCustomObject]@{
        Mode            = $state.Mode
        Group           = $state.Group
        Selectors       = $state.Selectors
        Current         = $state.Current
        Port            = $state.Port
        TunEnabled      = $state.TunEnabled
        SysProxyEnabled = $state.SysProxyEnabled
        ManagedApps     = $appStats
        ConnectionsAvailable = $snap.ConnectionsAvailable
    } | ConvertTo-Json -Depth 4
    return
}
if ($Mode -eq 'Routes') {
    $state = Get-RouteState $Group
    $apps = @(Load-ManagedApps -ReadOnly)
    if ($AppId) {
        $apps = @($apps | Where-Object { $_.Id -ieq $AppId -or $_.Name -ieq $AppId })
        if (!$apps.Count) { throw '没有找到指定的软件。' }
    }
    Get-AppRoutingReport $state (Get-LiveNetworkSnapshot $state) $apps | ConvertTo-Json -Depth 7
    return
}
if ($Mode -eq 'Speedtest') {
    $tested = Invoke-GroupSpeedtest (Get-RouteState $Group)
    $tested.Items | Select-Object Name, DelayMs, Label | ConvertTo-Json -Depth 3
    return
}
if ($Mode -eq 'Diagnose') {
    $state = Get-RouteState $Group
    $enabledApps = @(Load-ManagedApps -ReadOnly | Where-Object Enabled)
    Get-ConnectionDiagnostic $state $enabledApps $CustomUrl -IncludeTrace | ConvertTo-Json -Depth 4
    return
}
if ($Mode -eq 'Switch') {
    $cleanAll = if ($PSBoundParameters.ContainsKey('CleanAllGroupConns')) { [bool]$CleanAllGroupConns } else { $true }
    $enabledApps = @(Load-ManagedApps | Where-Object { $_.Enabled })
    Set-Route (Get-RouteState $Group) $Node $cleanAll $enabledApps
    return
}
if ($Mode -eq 'AutoSwitch') {
    $cleanAll = if ($PSBoundParameters.ContainsKey('CleanAllGroupConns')) { [bool]$CleanAllGroupConns } else { $true }
    $enabledApps = @(Load-ManagedApps | Where-Object { $_.Enabled })
    Invoke-AutoSelectBest (Get-RouteState $Group) $enabledApps $cleanAll | ConvertTo-Json -Depth 4
    return
}
if ($Mode -eq 'FastestSwitch') {
    $cleanAll = if ($PSBoundParameters.ContainsKey('CleanAllGroupConns')) { [bool]$CleanAllGroupConns } else { $true }
    $enabledApps = @(Load-ManagedApps | Where-Object { $_.Enabled })
    $before = Get-RouteState $Group
    $tested = Invoke-GroupSpeedtest $before
    $best = Select-FastestNonHkNode $tested.Items
    if ($null -eq $best) { throw '未测出可用的非香港节点，已保持当前线路。' }
    $msg = Set-Route $tested $best.Name $cleanAll $enabledApps
    [PSCustomObject]@{
        Group    = $tested.Group
        Previous = $before.Current
        Selected = $best.Name
        DelayMs  = [int]$best.DelayMs
        Message  = $msg
    } | ConvertTo-Json -Depth 3
    return
}
if ($Mode -eq 'Plan') {
    $cleanAll = if ($PSBoundParameters.ContainsKey('CleanAllGroupConns')) { [bool]$CleanAllGroupConns } else { $true }
    Get-QuickFixPreview $Group $null $cleanAll | ConvertTo-Json -Depth 6
    return
}
if ($Mode -eq 'QuickFix') {
    $cleanAll = if ($PSBoundParameters.ContainsKey('CleanAllGroupConns')) { [bool]$CleanAllGroupConns } else { $true }
    $enabledApps = @(Load-ManagedApps | Where-Object { $_.Enabled })
    Invoke-SmartQuickFix $Group $enabledApps $cleanAll | ConvertTo-Json -Depth 4
    return
}
if ($Mode -eq 'CleanAppConns') {
    $state = Get-RouteState $Group
    $apps = @(Load-ManagedApps -ReadOnly | Where-Object { $_.Enabled })
    if ($AppId) {
        $apps = @($apps | Where-Object { $_.Id -ieq $AppId -or $_.Name -ieq $AppId })
        if (!$apps.Count) { throw "未找到指定守护软件：$AppId" }
    }
    $msg = Set-Route $state $state.Current $false $apps
    [PSCustomObject]@{
        Group    = $state.Group
        Current  = $state.Current
        Scope    = 'OwnedAppsInGroup'
        AppCount = $apps.Count
        Message  = $msg
    } | ConvertTo-Json -Depth 3
    return
}

# ======================== 极简无边框圆角卡片式 WPF 界面 ========================
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Drawing

function Get-AppIconImage($App, [string]$LiveExePath = '') {
    if ($script:iconCache.ContainsKey($App.Id)) { return $script:iconCache[$App.Id] }

    $pngStream = $null
    try {
        # 1. 尝试提取 .exe 原生高清图标
        $candidateExe = $LiveExePath
        if (-not $candidateExe -or !(Test-Path -LiteralPath $candidateExe)) {
            foreach ($rawPfx in $App.PathPrefixes) {
                $dir = Expand-PortablePath $rawPfx
                if ($dir -and (Test-Path -LiteralPath $dir -PathType Container)) {
                    foreach ($pn in $App.ProcessNames) {
                        $tryExe = Join-Path $dir "$pn.exe"
                        if (Test-Path -LiteralPath $tryExe) { $candidateExe = $tryExe; break }
                    }
                    if (-not $candidateExe) {
                        $anyExe = Get-ChildItem -LiteralPath $dir -Filter '*.exe' -File -ErrorAction SilentlyContinue | Select-Object -First 1
                        if ($anyExe) { $candidateExe = $anyExe.FullName }
                    }
                }
                elseif ($dir -and $dir -like '*WindowsApps\*') {
                    # 2. UWP 微软商店应用包提取高清透明 Logo
                    $pkgName = ([IO.Path]::GetFileName($dir)).TrimEnd('_')
                    $pkg = Get-AppxPackage -Name $pkgName -ErrorAction SilentlyContinue | Select-Object -First 1
                    if ($pkg -and $pkg.InstallLocation) {
                        $logo = Get-ChildItem -Path (Join-Path $pkg.InstallLocation 'assets') -Filter 'Square44x44Logo*.png' -ErrorAction SilentlyContinue |
                            Sort-Object Length -Descending | Select-Object -First 1
                        if (-not $logo) {
                            $logo = Get-ChildItem -Path $pkg.InstallLocation -Recurse -Filter '*Logo*.png' -ErrorAction SilentlyContinue |
                                Select-Object -First 1
                        }
                        if ($logo) {
                            $bytes = [IO.File]::ReadAllBytes($logo.FullName)
                            $pngStream = [IO.MemoryStream]::new($bytes)
                        }
                    }
                }
            }
        }

        if (-not $pngStream -and $candidateExe -and (Test-Path -LiteralPath $candidateExe)) {
            $ico = [Drawing.Icon]::ExtractAssociatedIcon($candidateExe)
            if ($ico) {
                $bmp = $ico.ToBitmap()
                $pngStream = [IO.MemoryStream]::new()
                $bmp.Save($pngStream, [Drawing.Imaging.ImageFormat]::Png)
                $pngStream.Position = 0
                $bmp.Dispose()
                $ico.Dispose()
            }
        }

        if ($pngStream) {
            $bi = [Windows.Media.Imaging.BitmapImage]::new()
            $bi.BeginInit()
            $bi.CacheOption = [Windows.Media.Imaging.BitmapCacheOption]::OnLoad
            $bi.StreamSource = $pngStream
            $bi.EndInit()
            $bi.Freeze()
            $pngStream.Dispose()
            $script:iconCache[$App.Id] = $bi
            return $bi
        }
    }
    catch {
        if ($pngStream) { $pngStream.Dispose() }
    }
    $script:iconCache[$App.Id] = $null
    return $null
}

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="AI 网络急救"
        Width="616" SizeToContent="Height"
        WindowStartupLocation="CenterScreen"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        ResizeMode="CanMinimize" AllowDrop="True"
        FontFamily="Microsoft YaHei UI" FontSize="13"
        SnapsToDevicePixels="True" UseLayoutRounding="True">
    <Window.Resources>
        <!-- Dark Minimal ScrollBar -->
        <Style TargetType="ScrollBar">
            <Setter Property="Width" Value="6"/>
            <Setter Property="MinWidth" Value="6"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ScrollBar">
                        <Grid Background="Transparent" Margin="2,2,0,2">
                            <Track x:Name="PART_Track" IsDirectionReversed="True">
                                <Track.Thumb>
                                    <Thumb>
                                        <Thumb.Template>
                                            <ControlTemplate TargetType="Thumb">
                                                <Border x:Name="thumbBd" Background="#24334A" CornerRadius="3"/>
                                                <ControlTemplate.Triggers>
                                                    <Trigger Property="IsMouseOver" Value="True">
                                                        <Setter TargetName="thumbBd" Property="Background" Value="#3B5378"/>
                                                    </Trigger>
                                                </ControlTemplate.Triggers>
                                            </ControlTemplate>
                                        </Thumb.Template>
                                    </Thumb>
                                </Track.Thumb>
                            </Track>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Refined High-Contrast Signal CTA (No neon rainbow glow) -->
        <Style x:Key="BtnHero" TargetType="Button">
            <Setter Property="Background" Value="#0284C7"/>
            <Setter Property="Foreground" Value="#F8FAFC"/>
            <Setter Property="BorderBrush" Value="#38BDF8"/>
            <Setter Property="FontSize" Value="13.5"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" CornerRadius="10" Padding="18,9" BorderThickness="1"
                                Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#0EA5E9"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#7DD3FC"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#0369A1"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="bd" Property="Background" Value="#162030"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#25344D"/>
                                <Setter Property="Foreground" Value="#64748B"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Secondary Surface Pill Button -->
        <Style x:Key="BtnPill" TargetType="Button">
            <Setter Property="Background" Value="#141D2B"/>
            <Setter Property="Foreground" Value="#CBD5E1"/>
            <Setter Property="BorderBrush" Value="#243247"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="Padding" Value="11,5"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#1C283B"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#364B6B"/>
                                <Setter Property="Foreground" Value="#F8FAFC"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#0F1622"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter Property="Opacity" Value="0.45"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Quiet Inline Link Button -->
        <Style x:Key="BtnGhost" TargetType="Button">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#7DD3FC"/>
            <Setter Property="FontSize" Value="11.5"/>
            <Setter Property="Padding" Value="6,2"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="6" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#132236"/>
                                <Setter Property="Foreground" Value="#BAE6FD"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Drawer Segmented Tab Button -->
        <Style x:Key="BtnTab" TargetType="Button">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#94A3B8"/>
            <Setter Property="BorderBrush" Value="Transparent"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="Padding" Value="12,5"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="7" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Foreground" Value="#F1F5F9"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Window Chrome Icon Button -->
        <Style x:Key="BtnWindowCtrl" TargetType="Button">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#94A3B8"/>
            <Setter Property="Width" Value="30"/>
            <Setter Property="Height" Value="26"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="6">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#1A2538"/>
                                <Setter Property="Foreground" Value="#F8FAFC"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Dark Filter Chip Toggle (Zero harsh white checkboxes!) -->
        <Style x:Key="FilterChipCheck" TargetType="CheckBox">
            <Setter Property="Foreground" Value="#94A3B8"/>
            <Setter Property="FontSize" Value="11"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="CheckBox">
                        <Border x:Name="bd" Background="#0D1420" BorderBrush="#1F2D42" BorderThickness="1" CornerRadius="6" Padding="8,3">
                            <ContentPresenter VerticalAlignment="Center" HorizontalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="BorderBrush" Value="#364B6B"/>
                                <Setter Property="Foreground" Value="#E2E8F0"/>
                            </Trigger>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#0E253A"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#2563EB"/>
                                <Setter Property="Foreground" Value="#7DD3FC"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Compact Pill Toggle Switch -->
        <Style x:Key="PillToggle" TargetType="CheckBox">
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="CheckBox">
                        <Border x:Name="track" Width="36" Height="20" CornerRadius="10"
                                Background="#1A2434" BorderBrush="#2D3D56" BorderThickness="1">
                            <Ellipse x:Name="thumb" Width="14" Height="14" Fill="#94A3B8"
                                     HorizontalAlignment="Left" Margin="2,0,0,0"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="track" Property="Background" Value="#059669"/>
                                <Setter TargetName="track" Property="BorderBrush" Value="#34D399"/>
                                <Setter TargetName="thumb" Property="Fill" Value="#FFFFFF"/>
                                <Setter TargetName="thumb" Property="HorizontalAlignment" Value="Right"/>
                                <Setter TargetName="thumb" Property="Margin" Value="0,0,2,0"/>
                            </Trigger>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="track" Property="Opacity" Value="0.9"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Dark ComboBox -->
        <Style TargetType="ComboBoxItem">
            <Setter Property="Background" Value="#111824"/>
            <Setter Property="Foreground" Value="#E2E8F0"/>
            <Setter Property="Padding" Value="12,7"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBoxItem">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}" CornerRadius="6" Margin="2,1">
                            <ContentPresenter/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsHighlighted" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#1B283C"/>
                                <Setter Property="Foreground" Value="#38BDF8"/>
                            </Trigger>
                            <Trigger Property="IsSelected" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#162233"/>
                                <Setter Property="FontWeight" Value="SemiBold"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="DarkCombo" TargetType="ComboBox">
            <Setter Property="Foreground" Value="#F1F5F9"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBox">
                        <Grid>
                            <ToggleButton IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}"
                                          Focusable="False" ClickMode="Press" Cursor="Hand">
                                <ToggleButton.Template>
                                    <ControlTemplate TargetType="ToggleButton">
                                        <Border x:Name="bd" Background="#0A0F18" BorderBrush="#212E42" BorderThickness="1" CornerRadius="8">
                                            <Grid>
                                                <Grid.ColumnDefinitions>
                                                    <ColumnDefinition Width="*"/>
                                                    <ColumnDefinition Width="28"/>
                                                </Grid.ColumnDefinitions>
                                                <Path Grid.Column="1" Data="M 0 0 L 4.5 4.5 L 9 0" Stroke="#94A3B8" StrokeThickness="1.5"
                                                      HorizontalAlignment="Center" VerticalAlignment="Center"/>
                                            </Grid>
                                        </Border>
                                        <ControlTemplate.Triggers>
                                            <Trigger Property="IsMouseOver" Value="True">
                                                <Setter TargetName="bd" Property="BorderBrush" Value="#364B6B"/>
                                            </Trigger>
                                        </ControlTemplate.Triggers>
                                    </ControlTemplate>
                                </ToggleButton.Template>
                            </ToggleButton>
                            <ContentPresenter IsHitTestVisible="False"
                                              Content="{TemplateBinding SelectionBoxItem}"
                                              ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}"
                                              Margin="11,0,28,0" VerticalAlignment="Center" HorizontalAlignment="Stretch"/>
                            <Popup Placement="Bottom" IsOpen="{TemplateBinding IsDropDownOpen}" AllowsTransparency="True" Focusable="False" PopupAnimation="Fade">
                                <Border Background="#111824" BorderBrush="#2C3D57" BorderThickness="1" CornerRadius="10" Margin="0,4,0,0"
                                        MinWidth="{TemplateBinding ActualWidth}" MaxHeight="310" Padding="4">
                                    <ScrollViewer SnapsToDevicePixels="True">
                                        <StackPanel IsItemsHost="True"/>
                                    </ScrollViewer>
                                </Border>
                            </Popup>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <!-- Outer Nocturnal Console Shell -->
    <Border Margin="12" CornerRadius="16" Background="#090D14" BorderBrush="#1E2B3E" BorderThickness="1">
        <Border.Effect>
            <DropShadowEffect Color="#000000" BlurRadius="20" ShadowDepth="4" Opacity="0.6"/>
        </Border.Effect>

        <StackPanel Margin="20,14,20,16">
            <!-- 1. Header Bar -->
            <Grid x:Name="TitleBar" Background="Transparent" Margin="0,0,0,12">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                    <Border Width="26" Height="26" CornerRadius="7" Background="#0E1D2F" BorderBrush="#1D3A5B" BorderThickness="1" Margin="0,0,9,0">
                        <Path Data="M 3,13 L 8,13 L 10.5,7 L 14,18 L 16.5,12 L 22,12" Stroke="#38BDF8" StrokeThickness="1.9"
                              StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    </Border>
                    <TextBlock Text="AI 网络急救" FontSize="14.5" FontWeight="SemiBold" Foreground="#F1F5F9" VerticalAlignment="Center"/>
                    <Border Background="#101722" BorderBrush="#1E2B3E" BorderThickness="1" CornerRadius="6" Padding="8,2" Margin="10,0,0,0" VerticalAlignment="Center">
                        <TextBlock x:Name="TopEnvBadge" Text="正在连接 Clash..." FontSize="11" Foreground="#94A3B8" FontFamily="Consolas, Microsoft YaHei UI"/>
                    </Border>
                </StackPanel>
                <StackPanel Grid.Column="1" Orientation="Horizontal">
                    <Button x:Name="MinBtn" Content="—" Style="{StaticResource BtnWindowCtrl}" Margin="0,0,4,0" ToolTip="最小化"/>
                    <Button x:Name="CloseBtn" Content="✕" Style="{StaticResource BtnWindowCtrl}" ToolTip="关闭"/>
                </StackPanel>
            </Grid>

            <!-- 2. HERO TELEMETRY & RESCUE CARD -->
            <Border x:Name="HeroCard" CornerRadius="12" Padding="16,14" Margin="0,0,0,8" BorderThickness="1" BorderBrush="#1C3952" Background="#0F1826">
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>

                    <!-- Semantic Status Ring -->
                    <Border x:Name="HeroOrb" Width="42" Height="42" CornerRadius="21" Background="#10293E" BorderBrush="#38BDF8" BorderThickness="1.5" Margin="0,0,14,0" VerticalAlignment="Center">
                        <TextBlock x:Name="HeroOrbIcon" Text="◎" FontSize="19" FontWeight="Bold" Foreground="#38BDF8" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    </Border>

                    <!-- Semantic Headline + Plain Advice + Tabular Meta -->
                    <StackPanel Grid.Column="1" VerticalAlignment="Center" Margin="0,0,14,0">
                        <TextBlock x:Name="HeroTitle" Text="正在检测网络状况..." FontSize="16" FontWeight="Bold" Foreground="#F8FAFC" TextTrimming="CharacterEllipsis"/>
                        <TextBlock x:Name="HeroSub" Text="正在验证守护软件的匿名端点与真实路由归属" FontSize="12" Foreground="#94A3B8" Margin="0,3,0,0" TextWrapping="Wrap"/>
                        <TextBlock x:Name="HeroMeta" Text="等待 Clash 状态..." FontSize="11" Foreground="#64748B" FontFamily="Consolas, Microsoft YaHei UI" Margin="0,5,0,0" TextTrimming="CharacterEllipsis"/>
                    </StackPanel>

                    <!-- Primary Action + Read-Only Dry-Run Link -->
                    <StackPanel Grid.Column="2" VerticalAlignment="Center" HorizontalAlignment="Right">
                        <Button x:Name="QuickFixBtn" Content="⚡ 一键自动修复" Style="{StaticResource BtnHero}" MinWidth="136"/>
                        <Button x:Name="PlanLinkBtn" Content="只读预演方案" Style="{StaticResource BtnGhost}" Margin="0,4,0,0" HorizontalAlignment="Center"
                                ToolTip="执行只读 Plan 预演，不修改系统代理、DNS 或线路"/>
                    </StackPanel>
                </Grid>
            </Border>

            <!-- 2.5 TRANSPARENT PLAN STRIP (Whisper-quiet preview of what QuickFix will do) -->
            <Border x:Name="PlanStrip" Background="#0D131E" BorderBrush="#1A2538" BorderThickness="1" CornerRadius="9" Padding="11,6" Margin="0,0,0,11">
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <Border x:Name="PlanDot" Width="7" Height="7" CornerRadius="3.5" Background="#38BDF8" VerticalAlignment="Center" Margin="0,0,8,0"/>
                    <TextBlock x:Name="PlanStripText" Grid.Column="1" Text="修复预演：等待体检完成..." FontSize="11.5" Foreground="#94A3B8" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
                    <Button x:Name="OpenPlanTabBtn" Grid.Column="2" Content="查看明细 ›" Style="{StaticResource BtnGhost}" Padding="6,1" Margin="6,0,0,0"/>
                </Grid>
            </Border>

            <!-- 3. ROUTE CONTROL BAR (Favorites + Color-Tiered Latency + Live Filter) -->
            <Border Background="#101722" BorderBrush="#1D293D" BorderThickness="1" CornerRadius="10" Padding="11,8" Margin="0,0,0,13">
                <StackPanel>
                    <Grid>
                        <Grid.ColumnDefinitions>
                            <ColumnDefinition Width="Auto"/>
                            <ColumnDefinition Width="*"/>
                            <ColumnDefinition Width="Auto"/>
                            <ColumnDefinition Width="Auto"/>
                            <ColumnDefinition Width="Auto"/>
                            <ColumnDefinition Width="Auto"/>
                        </Grid.ColumnDefinitions>
                        <TextBlock Text="当前线路" FontSize="12" Foreground="#94A3B8" VerticalAlignment="Center" Margin="2,0,9,0"/>
                        <ComboBox x:Name="NodesCombo" Grid.Column="1" Style="{StaticResource DarkCombo}" Height="31" Margin="0,0,6,0"
                                  HorizontalContentAlignment="Stretch"
                                  ToolTip="直接选择任意节点即可立即切换并自动重连（已接入 Clash 延迟缓存与收藏置顶）">
                            <ComboBox.ItemTemplate>
                                <DataTemplate>
                                    <Grid HorizontalAlignment="Stretch">
                                        <Grid.ColumnDefinitions>
                                            <ColumnDefinition Width="Auto"/>
                                            <ColumnDefinition Width="*"/>
                                            <ColumnDefinition Width="Auto"/>
                                        </Grid.ColumnDefinitions>
                                        <TextBlock Text="{Binding StarGlyph}" FontSize="11.5" Foreground="#FBBF24" VerticalAlignment="Center" Margin="0,0,5,0" Visibility="{Binding StarVis}"/>
                                        <TextBlock Grid.Column="1" Text="{Binding Name}" FontSize="12" Foreground="#E2E8F0" VerticalAlignment="Center" TextTrimming="CharacterEllipsis" Margin="0,0,8,0"/>
                                        <Border Grid.Column="2" Background="{Binding LatBg}" BorderBrush="{Binding LatBd}" BorderThickness="1" CornerRadius="4" Padding="5,1" VerticalAlignment="Center">
                                            <TextBlock Text="{Binding LatencyText}" FontSize="10.5" Foreground="{Binding LatFg}" FontFamily="Consolas, Microsoft YaHei UI"/>
                                        </Border>
                                    </Grid>
                                </DataTemplate>
                            </ComboBox.ItemTemplate>
                        </ComboBox>
                        <Button x:Name="FavNodeBtn" Grid.Column="2" Content="☆" Style="{StaticResource BtnPill}" Width="31" Height="31" Padding="0" Margin="0,0,5,0"
                                FontSize="13.5" ToolTip="收藏 / 取消置顶当前节点（收藏节点自动排在列表顶部）"/>
                        <Button x:Name="SpeedBtn" Grid.Column="3" Content="测速" Style="{StaticResource BtnPill}" Height="31" Padding="10,5" Margin="0,0,5,0" ToolTip="并发测出全部手动组节点延迟并排序"/>
                        <Button x:Name="FastestBtn" Grid.Column="4" Content="⚡ 选最快" Style="{StaticResource BtnPill}" Height="31" Padding="10,5" Margin="0,0,5,0" ToolTip="并发测速并一键切换到延迟最低的可用非港节点"/>
                        <Button x:Name="ReconnectBtn" Grid.Column="5" Content="重连" Style="{StaticResource BtnPill}" Height="31" Padding="10,5" ToolTip="不换节点，仅清理旧连接并刷新 DNS"/>
                    </Grid>
                    <!-- Whisper-quiet inline node filter strip -->
                    <Grid Margin="0,7,0,0">
                        <Grid.ColumnDefinitions>
                            <ColumnDefinition Width="*"/>
                            <ColumnDefinition Width="Auto"/>
                            <ColumnDefinition Width="Auto"/>
                            <ColumnDefinition Width="Auto"/>
                            <ColumnDefinition Width="Auto"/>
                        </Grid.ColumnDefinitions>
                        <Border Background="#0A0F18" BorderBrush="#1C273A" BorderThickness="1" CornerRadius="6" Padding="8,2" Margin="0,0,6,0">
                            <Grid>
                                <TextBlock x:Name="NodeFilterHint" Text="快筛节点（日本 / 新加坡 / BGP）" FontSize="11" Foreground="#475569" VerticalAlignment="Center" IsHitTestVisible="False"/>
                                <TextBox x:Name="NodeFilterBox" Background="Transparent" BorderThickness="0" Foreground="#E2E8F0" CaretBrush="#38BDF8" FontSize="11.5" VerticalAlignment="Center"/>
                            </Grid>
                        </Border>
                        <CheckBox x:Name="FilterFavCheck" Grid.Column="1" Content="★ 仅收藏" Style="{StaticResource FilterChipCheck}" VerticalAlignment="Center" Margin="0,0,5,0"/>
                        <CheckBox x:Name="FilterAliveCheck" Grid.Column="2" Content="● 仅可用" Style="{StaticResource FilterChipCheck}" VerticalAlignment="Center" Margin="0,0,5,0"/>
                        <CheckBox x:Name="SortFastCheck" Grid.Column="3" Content="⚡ 延迟升序" Style="{StaticResource FilterChipCheck}" VerticalAlignment="Center" Margin="0,0,7,0"
                                  ToolTip="开启：收藏置顶后纯按延迟由快到慢排序；关闭：优先保留推荐/备用节点位"/>
                        <TextBlock x:Name="NodeCountLabel" Grid.Column="4" Text="" FontSize="11" Foreground="#64748B" FontFamily="Consolas, Microsoft YaHei UI" VerticalAlignment="Center"/>
                    </Grid>
                </StackPanel>
            </Border>

            <!-- 4. GUARDED APPS HEADER -->
            <Grid Margin="2,0,2,8">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                    <TextBlock Text="守护中的软件" FontSize="13.5" FontWeight="SemiBold" Foreground="#E2E8F0"/>
                    <TextBlock Text="（可拖入桌面快捷方式 · 点击路由标签看真实链路）" FontSize="11" Foreground="#64748B" VerticalAlignment="Center" Margin="7,0,0,0"/>
                </StackPanel>
                <StackPanel Grid.Column="1" Orientation="Horizontal">
                    <Button x:Name="ScanBtn" Content="✦ 自动发现" Style="{StaticResource BtnPill}" Padding="10,4" Margin="0,0,6,0"/>
                    <Button x:Name="ImportBtn" Content="＋ 添加" Style="{StaticResource BtnPill}" Padding="10,4"/>
                </StackPanel>
            </Grid>

            <!-- App Cards -->
            <ScrollViewer MaxHeight="240" VerticalScrollBarVisibility="Auto" Margin="0,0,0,10">
                <ItemsControl x:Name="AppCardsControl">
                    <ItemsControl.ItemTemplate>
                        <DataTemplate>
                            <Border Background="#101722" BorderBrush="#1D293D" BorderThickness="1" CornerRadius="10" Padding="12,9" Margin="0,0,0,7">
                                <Grid>
                                    <Grid.ColumnDefinitions>
                                        <ColumnDefinition Width="Auto"/>
                                        <ColumnDefinition Width="*"/>
                                        <ColumnDefinition Width="Auto"/>
                                        <ColumnDefinition Width="Auto"/>
                                        <ColumnDefinition Width="Auto"/>
                                    </Grid.ColumnDefinitions>

                                    <!-- Real App Icon -->
                                    <Grid Width="36" Height="36" Margin="0,0,11,0" VerticalAlignment="Center">
                                        <Border CornerRadius="8" Background="{Binding AvatarBg}" BorderBrush="#26344B" BorderThickness="1">
                                            <TextBlock Text="{Binding Monogram}" FontSize="14.5" FontWeight="Bold" Foreground="#E2E8F0"
                                                       HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="{Binding MonogramVis}"/>
                                        </Border>
                                        <Image Source="{Binding IconSource}" Width="26" Height="26" Stretch="Uniform"
                                               RenderOptions.BitmapScalingMode="HighQuality" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                                    </Grid>

                                    <!-- App Name + Live Route Attribution Chip + Human Subtitle -->
                                    <StackPanel Grid.Column="1" VerticalAlignment="Center" Margin="0,0,10,0">
                                        <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                                            <TextBlock Text="{Binding Name}" FontSize="13.5" FontWeight="SemiBold" Foreground="#F1F5F9" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
                                            <Button Tag="{Binding RouteChipTag}" Cursor="Hand" Margin="8,0,0,0" VerticalAlignment="Center" ToolTip="点击展开路由透视查看该软件的实时规则与代理链">
                                                <Button.Template>
                                                    <ControlTemplate TargetType="Button">
                                                        <Border Background="{Binding RouteChipBg}" BorderBrush="{Binding RouteChipBd}" BorderThickness="1" CornerRadius="5" Padding="6,1">
                                                            <TextBlock Text="{Binding RouteChipText}" FontSize="10.5" Foreground="{Binding RouteChipFg}" FontFamily="Consolas, Microsoft YaHei UI"/>
                                                        </Border>
                                                    </ControlTemplate>
                                                </Button.Template>
                                            </Button>
                                        </StackPanel>
                                        <TextBlock Text="{Binding Subtitle}" FontSize="11.5" Foreground="{Binding SubtitleColor}" Margin="0,3,0,0" TextTrimming="CharacterEllipsis"/>
                                    </StackPanel>

                                    <!-- Semantic Probe Pill (Click to edit probe URL) -->
                                    <Button Grid.Column="2" Tag="{Binding ProbeBtnTag}" Cursor="Hand" VerticalAlignment="Center" Margin="0,0,11,0"
                                            ToolTip="{Binding PillTooltip}">
                                        <Button.Template>
                                            <ControlTemplate TargetType="Button">
                                                <Border Background="{Binding PillBg}" BorderBrush="{Binding PillBorder}" BorderThickness="1" CornerRadius="7" Padding="9,4">
                                                    <TextBlock Text="{Binding PillText}" FontSize="11.5" FontWeight="SemiBold" Foreground="{Binding PillFg}" FontFamily="Consolas, Microsoft YaHei UI"/>
                                                </Border>
                                            </ControlTemplate>
                                        </Button.Template>
                                    </Button>

                                    <!-- Toggle Switch -->
                                    <CheckBox Grid.Column="3" Style="{StaticResource PillToggle}" IsChecked="{Binding Enabled, Mode=TwoWay}"
                                              Tag="{Binding AppId}" VerticalAlignment="Center" Margin="0,0,7,0" ToolTip="开启/暂停守护该软件"/>

                                    <!-- Remove Button -->
                                    <Button Grid.Column="4" Content="✕" Tag="{Binding RemoveBtnTag}" Style="{StaticResource BtnWindowCtrl}"
                                            Width="24" Height="24" FontSize="11" Foreground="#475569" VerticalAlignment="Center" ToolTip="从列表移除"/>
                                </Grid>
                            </Border>
                        </DataTemplate>
                    </ItemsControl.ItemTemplate>
                </ItemsControl>
            </ScrollViewer>

            <!-- 5. FOOTER & 3-TAB INSPECTOR DRAWER -->
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="Auto"/>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <Button x:Name="DrawerToggleBtn" Content="路由透视 · 预演 · 工具 ▾" Style="{StaticResource BtnPill}" Background="Transparent" BorderThickness="0" Padding="6,4" Foreground="#94A3B8"/>
                <StackPanel Grid.Column="2" Orientation="Horizontal">
                    <Button x:Name="CheckBtn" Content="重新体检" Style="{StaticResource BtnPill}" Padding="10,4" Margin="0,0,6,0" ToolTip="快捷键 F5"/>
                    <Button x:Name="EnvCmdBtn" Content="复制终端代理" Style="{StaticResource BtnPill}" Padding="10,4"/>
                </StackPanel>
            </Grid>

            <!-- Collapsible 3-Tab Telemetry Inspector Drawer -->
            <Border x:Name="AdvancedDrawer" Visibility="Collapsed" Background="#0C111B" BorderBrush="#1E2B3E" BorderThickness="1" CornerRadius="11" Padding="12,10" Margin="0,10,0,0">
                <StackPanel>
                    <!-- Tab Header Bar -->
                    <Grid Margin="0,0,0,9">
                        <Grid.ColumnDefinitions>
                            <ColumnDefinition Width="Auto"/>
                            <ColumnDefinition Width="*"/>
                            <ColumnDefinition Width="Auto"/>
                        </Grid.ColumnDefinitions>
                        <Border Background="#070A10" BorderBrush="#1A2538" BorderThickness="1" CornerRadius="8" Padding="2">
                            <StackPanel Orientation="Horizontal">
                                <Button x:Name="TabRoutesBtn" Content="路由透视" Style="{StaticResource BtnTab}"/>
                                <Button x:Name="TabPlanBtn" Content="修复预演" Style="{StaticResource BtnTab}"/>
                                <Button x:Name="TabToolsBtn" Content="工具与日志" Style="{StaticResource BtnTab}"/>
                            </StackPanel>
                        </Border>
                        <TextBlock x:Name="DrawerHintText" Grid.Column="2" Text="实时连接归属已脱敏" FontSize="11" Foreground="#64748B" VerticalAlignment="Center"/>
                    </Grid>

                    <!-- TAB 1: LIVE ROUTE ATTRIBUTION INSPECTOR -->
                    <StackPanel x:Name="PanelRoutes" Visibility="Visible">
                        <Grid Margin="0,0,0,6">
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                                <ColumnDefinition Width="Auto"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <TextBlock x:Name="RoutesStatusText" Text="等待读取 Clash 活跃连接快照..." FontSize="11.5" Foreground="#94A3B8" VerticalAlignment="Center" TextTrimming="CharacterEllipsis" Margin="0,0,6,0"/>
                            <Button x:Name="ClearRouteFilterBtn" Grid.Column="1" Content="全部 ✕" Style="{StaticResource BtnPill}" Padding="8,3" FontSize="11" Margin="0,0,5,0"
                                    Visibility="Collapsed" Background="#0E253A" BorderBrush="#2563EB" Foreground="#7DD3FC"
                                    ToolTip="点击清除单软件筛选，查看全部守护软件连接"/>
                            <Button x:Name="CloseAppConnsBtn" Grid.Column="2" Content="仅清守护旧连接" Style="{StaticResource BtnPill}" Padding="9,3" FontSize="11.5" Margin="0,0,5,0"
                                    ToolTip="不换节点，仅关闭已确认归属守护软件的旧连接（不打断浏览器等其他软件）"/>
                            <Button x:Name="RefreshRoutesBtn" Grid.Column="3" Content="刷新连接快照" Style="{StaticResource BtnPill}" Padding="9,3" FontSize="11.5"/>
                        </Grid>
                        <Border Background="#070A10" BorderBrush="#182233" BorderThickness="1" CornerRadius="8" Padding="8,6">
                            <Grid>
                                <TextBlock x:Name="RoutesEmptyText" Text="当前守护软件暂无活跃连接（软件空闲时允许为空）" FontSize="11.5" Foreground="#64748B"
                                           HorizontalAlignment="Center" VerticalAlignment="Center" Margin="0,18" Visibility="Collapsed"/>
                                <ScrollViewer MaxHeight="146" VerticalScrollBarVisibility="Auto">
                                    <ItemsControl x:Name="RoutesListControl">
                                        <ItemsControl.ItemTemplate>
                                            <DataTemplate>
                                                <Border BorderBrush="#141E2E" BorderThickness="0,0,0,1" Padding="2,5">
                                                    <Grid>
                                                        <Grid.ColumnDefinitions>
                                                            <ColumnDefinition Width="86"/>
                                                            <ColumnDefinition Width="64"/>
                                                            <ColumnDefinition Width="62"/>
                                                            <ColumnDefinition Width="*"/>
                                                            <ColumnDefinition Width="26"/>
                                                        </Grid.ColumnDefinitions>
                                                        <TextBlock Text="{Binding AppName}" FontSize="11.5" FontWeight="SemiBold" Foreground="#E2E8F0" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
                                                        <Border Grid.Column="1" Background="{Binding RouteBg}" BorderBrush="{Binding RouteBd}" BorderThickness="1" CornerRadius="4" Padding="5,1" HorizontalAlignment="Left" VerticalAlignment="Center">
                                                            <TextBlock Text="{Binding RouteLabel}" FontSize="10.5" Foreground="{Binding RouteFg}"/>
                                                        </Border>
                                                        <TextBlock Grid.Column="2" Text="{Binding EvLabel}" FontSize="10.5" Foreground="#64748B" VerticalAlignment="Center"/>
                                                        <StackPanel Grid.Column="3" VerticalAlignment="Center" Margin="0,0,4,0">
                                                            <TextBlock Text="{Binding HostDisplay}" FontSize="11" Foreground="#CBD5E1" FontFamily="Consolas, Microsoft YaHei UI" TextTrimming="CharacterEllipsis"/>
                                                            <TextBlock Text="{Binding RuleAndChain}" FontSize="10.5" Foreground="#64748B" FontFamily="Consolas, Microsoft YaHei UI" TextTrimming="CharacterEllipsis"/>
                                                        </StackPanel>
                                                        <Button Grid.Column="4" Content="✕" Tag="{Binding CloseRowTag}" Style="{StaticResource BtnWindowCtrl}"
                                                                Width="22" Height="22" FontSize="10" Foreground="#64748B" VerticalAlignment="Center"
                                                                Visibility="{Binding CloseRowVis}" ToolTip="{Binding CloseRowTip}"/>
                                                    </Grid>
                                                </Border>
                                            </DataTemplate>
                                        </ItemsControl.ItemTemplate>
                                    </ItemsControl>
                                </ScrollViewer>
                            </Grid>
                        </Border>
                    </StackPanel>

                    <!-- TAB 2: READ-ONLY REPAIR PLAN PREVIEW -->
                    <StackPanel x:Name="PanelPlan" Visibility="Collapsed">
                        <UniformGrid Columns="2" Margin="0,0,0,8">
                            <Border Background="#070A10" BorderBrush="#182233" BorderThickness="1" CornerRadius="8" Padding="10,7" Margin="0,0,4,6">
                                <StackPanel>
                                    <TextBlock Text="计划动作 (Action)" FontSize="10.5" Foreground="#64748B"/>
                                    <TextBlock x:Name="PlanActionVal" Text="-" FontSize="12.5" FontWeight="SemiBold" Foreground="#F1F5F9" Margin="0,3,0,0" TextWrapping="Wrap"/>
                                </StackPanel>
                            </Border>
                            <Border Background="#070A10" BorderBrush="#182233" BorderThickness="1" CornerRadius="8" Padding="10,7" Margin="4,0,0,6">
                                <StackPanel>
                                    <TextBlock Text="连接清理范围 (ConnectionScope)" FontSize="10.5" Foreground="#64748B"/>
                                    <TextBlock x:Name="PlanScopeVal" Text="-" FontSize="12.5" FontWeight="SemiBold" Foreground="#F1F5F9" Margin="0,3,0,0" TextWrapping="Wrap"/>
                                </StackPanel>
                            </Border>
                            <Border Background="#070A10" BorderBrush="#182233" BorderThickness="1" CornerRadius="8" Padding="10,7" Margin="0,0,4,0">
                                <StackPanel>
                                    <TextBlock Text="系统代理 (EnableSystemProxy)" FontSize="10.5" Foreground="#64748B"/>
                                    <TextBlock x:Name="PlanProxyVal" Text="-" FontSize="12" Foreground="#CBD5E1" Margin="0,3,0,0"/>
                                </StackPanel>
                            </Border>
                            <Border Background="#070A10" BorderBrush="#182233" BorderThickness="1" CornerRadius="8" Padding="10,7" Margin="4,0,0,0">
                                <StackPanel>
                                    <TextBlock Text="本机 DNS (FlushDns)" FontSize="10.5" Foreground="#64748B"/>
                                    <TextBlock x:Name="PlanDnsVal" Text="-" FontSize="12" Foreground="#CBD5E1" Margin="0,3,0,0"/>
                                </StackPanel>
                            </Border>
                        </UniformGrid>
                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <TextBlock x:Name="PlanAdviceVal" Text="只读预演仅发 GET/HEAD 与内置匿名探针，不改动任何代理设置。" FontSize="11.5" Foreground="#94A3B8" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,10,0"/>
                            <Button x:Name="RefreshPlanBtn" Grid.Column="1" Content="重新预演" Style="{StaticResource BtnPill}" Padding="10,4" Margin="0,0,6,0"/>
                            <Button x:Name="ExecutePlanBtn" Grid.Column="2" Content="按此执行" Style="{StaticResource BtnHero}" Padding="12,5" FontSize="12"/>
                        </Grid>
                    </StackPanel>

                    <!-- TAB 3: TOOLS & LOGS -->
                    <StackPanel x:Name="PanelTools" Visibility="Collapsed">
                        <Grid Margin="0,0,0,8">
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="Auto"/>
                                <ColumnDefinition Width="106"/>
                                <ColumnDefinition Width="Auto"/>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <TextBlock Text="策略组" FontSize="11.5" Foreground="#94A3B8" VerticalAlignment="Center" Margin="0,0,5,0"/>
                            <ComboBox x:Name="GroupCombo" Grid.Column="1" Style="{StaticResource DarkCombo}" Height="28" Margin="0,0,6,0"/>
                            <Button x:Name="ModeBtn" Grid.Column="2" Content="切为全局" Style="{StaticResource BtnPill}" Padding="8,4" FontSize="11.5" Margin="0,0,6,0"/>
                            <StackPanel Grid.Column="3" Orientation="Horizontal" VerticalAlignment="Center">
                                <CheckBox x:Name="CleanAllCheck" Content="清全组" Style="{StaticResource FilterChipCheck}" IsChecked="True" VerticalAlignment="Center" Margin="0,0,5,0"
                                          ToolTip="开启：清理整个策略组旧连接；关闭：仅清理已确认归属的守护软件连接"/>
                                <CheckBox x:Name="WatchdogCheck" Content="60s 巡检" Style="{StaticResource FilterChipCheck}" IsChecked="False" VerticalAlignment="Center"
                                          ToolTip="开启后每 60 秒自动静默体检一次，仅在异常时提醒"/>
                            </StackPanel>
                            <Button x:Name="DnsBtn" Grid.Column="4" Content="清 DNS" Style="{StaticResource BtnPill}" Padding="8,4" FontSize="11.5" Margin="0,0,5,0"/>
                            <Button x:Name="CopyBtn" Grid.Column="5" Content="复制报告" Style="{StaticResource BtnPill}" Padding="8,4" FontSize="11.5" ToolTip="快捷键 Ctrl+Shift+C（自动脱敏 IP）"/>
                        </Grid>
                        <!-- Inline Read-Only Single URL Probe Bar -->
                        <Grid Margin="0,0,0,7">
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <Border Background="#070A10" BorderBrush="#1C273A" BorderThickness="1" CornerRadius="6" Padding="8,3" Margin="0,0,6,0">
                                <Grid>
                                    <TextBlock x:Name="QuickUrlHint" Text="单址探针：输入任意网址（如 api.anthropic.com / github.com）按回车直测" FontSize="11" Foreground="#475569" VerticalAlignment="Center" IsHitTestVisible="False"/>
                                    <TextBox x:Name="QuickUrlBox" Background="Transparent" BorderThickness="0" Foreground="#E2E8F0" CaretBrush="#38BDF8" FontSize="11.5" FontFamily="Consolas, Microsoft YaHei UI" VerticalAlignment="Center"/>
                                </Grid>
                            </Border>
                            <Border x:Name="QuickUrlBadge" Grid.Column="1" Visibility="Collapsed" Background="#141D2B" BorderBrush="#243247" BorderThickness="1" CornerRadius="6" Padding="7,2" Margin="0,0,6,0" VerticalAlignment="Center">
                                <TextBlock x:Name="QuickUrlBadgeText" Text="" FontSize="11" Foreground="#CBD5E1" FontFamily="Consolas, Microsoft YaHei UI"/>
                            </Border>
                            <Button x:Name="QuickUrlBtn" Grid.Column="2" Content="单址探针" Style="{StaticResource BtnPill}" Padding="9,3" FontSize="11.5"
                                    ToolTip="经当前 Clash 端口发起一次只读 GET 探测，验证任意网站/API 是否可达"/>
                        </Grid>
                        <Border Background="#06090F" BorderBrush="#182233" BorderThickness="1" CornerRadius="7" Padding="9,7" Height="96">
                            <ScrollViewer VerticalScrollBarVisibility="Auto">
                                <TextBox x:Name="LogConsole" Background="Transparent" BorderThickness="0" Foreground="#94A3B8"
                                         FontFamily="Consolas, Microsoft YaHei UI" FontSize="11.5" IsReadOnly="True" TextWrapping="Wrap"/>
                            </ScrollViewer>
                        </Border>
                    </StackPanel>
                </StackPanel>
            </Border>
        </StackPanel>
    </Border>
</Window>
'@

$reader = [System.Xml.XmlNodeReader]::new($xaml)
$window = [Windows.Markup.XamlReader]::Load($reader)
$script:wpfWindow = $window

if (Test-Path -LiteralPath $iconFile) {
    $window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri]::new($iconFile))
}

# Controls
$titleBar          = $window.FindName('TitleBar')
$minBtn            = $window.FindName('MinBtn')
$closeBtn          = $window.FindName('CloseBtn')
$topEnvBadge       = $window.FindName('TopEnvBadge')
$heroCard          = $window.FindName('HeroCard')
$heroOrb           = $window.FindName('HeroOrb')
$heroOrbIcon       = $window.FindName('HeroOrbIcon')
$heroTitle         = $window.FindName('HeroTitle')
$heroSub           = $window.FindName('HeroSub')
$heroMeta          = $window.FindName('HeroMeta')
$quickFixBtn       = $window.FindName('QuickFixBtn')
$planLinkBtn       = $window.FindName('PlanLinkBtn')
$planDot           = $window.FindName('PlanDot')
$planStripText     = $window.FindName('PlanStripText')
$openPlanTabBtn    = $window.FindName('OpenPlanTabBtn')
$nodesCombo        = $window.FindName('NodesCombo')
$favNodeBtn        = $window.FindName('FavNodeBtn')
$nodeFilterBox     = $window.FindName('NodeFilterBox')
$nodeFilterHint    = $window.FindName('NodeFilterHint')
$filterFavCheck    = $window.FindName('FilterFavCheck')
$filterAliveCheck  = $window.FindName('FilterAliveCheck')
$sortFastCheck     = $window.FindName('SortFastCheck')
$nodeCountLabel    = $window.FindName('NodeCountLabel')
$speedBtn          = $window.FindName('SpeedBtn')
$fastestBtn        = $window.FindName('FastestBtn')
$reconnectBtn      = $window.FindName('ReconnectBtn')
$scanBtn           = $window.FindName('ScanBtn')
$importBtn         = $window.FindName('ImportBtn')
$appCardsControl   = $window.FindName('AppCardsControl')
$drawerToggleBtn   = $window.FindName('DrawerToggleBtn')
$checkBtn          = $window.FindName('CheckBtn')
$envCmdBtn         = $window.FindName('EnvCmdBtn')
$advancedDrawer    = $window.FindName('AdvancedDrawer')
$tabRoutesBtn      = $window.FindName('TabRoutesBtn')
$tabPlanBtn        = $window.FindName('TabPlanBtn')
$tabToolsBtn       = $window.FindName('TabToolsBtn')
$drawerHintText    = $window.FindName('DrawerHintText')
$panelRoutes       = $window.FindName('PanelRoutes')
$panelPlan         = $window.FindName('PanelPlan')
$panelTools        = $window.FindName('PanelTools')
$routesStatusText    = $window.FindName('RoutesStatusText')
$clearRouteFilterBtn = $window.FindName('ClearRouteFilterBtn')
$closeAppConnsBtn    = $window.FindName('CloseAppConnsBtn')
$refreshRoutesBtn  = $window.FindName('RefreshRoutesBtn')
$routesEmptyText   = $window.FindName('RoutesEmptyText')
$routesListControl = $window.FindName('RoutesListControl')
$planActionVal     = $window.FindName('PlanActionVal')
$planScopeVal      = $window.FindName('PlanScopeVal')
$planProxyVal      = $window.FindName('PlanProxyVal')
$planDnsVal        = $window.FindName('PlanDnsVal')
$planAdviceVal     = $window.FindName('PlanAdviceVal')
$refreshPlanBtn    = $window.FindName('RefreshPlanBtn')
$executePlanBtn    = $window.FindName('ExecutePlanBtn')
$groupCombo        = $window.FindName('GroupCombo')
$modeBtn           = $window.FindName('ModeBtn')
$cleanAllCheck     = $window.FindName('CleanAllCheck')
$watchdogCheck     = $window.FindName('WatchdogCheck')
$dnsBtn            = $window.FindName('DnsBtn')
$copyBtn           = $window.FindName('CopyBtn')
$quickUrlBox       = $window.FindName('QuickUrlBox')
$quickUrlHint      = $window.FindName('QuickUrlHint')
$quickUrlBadge     = $window.FindName('QuickUrlBadge')
$quickUrlBadgeText = $window.FindName('QuickUrlBadgeText')
$quickUrlBtn       = $window.FindName('QuickUrlBtn')
$logConsole        = $window.FindName('LogConsole')

$conv = [Windows.Media.BrushConverter]::new()
$bEmerald    = $conv.ConvertFromString('#34D399')
$bEmeraldBg  = $conv.ConvertFromString('#0C2822')
$bEmeraldBd  = $conv.ConvertFromString('#155745')
$bSky        = $conv.ConvertFromString('#38BDF8')
$bSkyBg      = $conv.ConvertFromString('#0D2337')
$bSkyBd      = $conv.ConvertFromString('#1B496E')
$bAmber      = $conv.ConvertFromString('#FBBF24')
$bAmberBg    = $conv.ConvertFromString('#2D200B')
$bAmberBd    = $conv.ConvertFromString('#6E4912')
$bCoral      = $conv.ConvertFromString('#FB7185')
$bCoralBg    = $conv.ConvertFromString('#30121C')
$bCoralBd    = $conv.ConvertFromString('#7A1C33')
$bMuted      = $conv.ConvertFromString('#64748B')
$bSubtle     = $conv.ConvertFromString('#94A3B8')
$bPillIdle   = $conv.ConvertFromString('#141D2B')
$bPillIdleBd = $conv.ConvertFromString('#243247')
$bTabActiveBg= $conv.ConvertFromString('#142033')
$bTabActiveBd= $conv.ConvertFromString('#2A3E5E')
$bTabActiveFg= $conv.ConvertFromString('#F1F5F9')
$bTransparent= [Windows.Media.Brushes]::Transparent

$avatarPalette = @('#182E4A', '#173236', '#25245C', '#331A30', '#1B2433')

$script:routeState = $null
$script:managedApps = @(Load-ManagedApps)
$script:favoriteNodes = Load-FavoriteNodes
$script:probeByApp = @{}
$script:lastDiag = $null
$script:lastPlan = $null
$script:lastRouteRows = @()
$script:lastConnectionsAvailable = $true
$script:routeFilterAppId = ''
$script:routeFilterAppName = ''
$script:activeDrawerTab = 'Routes'
$script:updatingUi = $false

function Get-ToneBrushes([string]$Tone) {
    switch ($Tone) {
        'Emerald' { return @{ Bg = $bEmeraldBg; Bd = $bEmeraldBd; Fg = $bEmerald } }
        'Sky'     { return @{ Bg = $bSkyBg;     Bd = $bSkyBd;     Fg = $bSky } }
        'Amber'   { return @{ Bg = $bAmberBg;   Bd = $bAmberBd;   Fg = $bAmber } }
        'Coral'   { return @{ Bg = $bCoralBg;   Bd = $bCoralBd;   Fg = $bCoral } }
        default   { return @{ Bg = $bPillIdle;  Bd = $bPillIdleBd;Fg = $bSubtle } }
    }
}

function Set-DrawerTab([ValidateSet('Routes', 'Plan', 'Tools')][string]$Tab, [switch]$EnsureOpen) {
    $script:activeDrawerTab = $Tab
    if ($EnsureOpen -and $advancedDrawer.Visibility -eq [Windows.Visibility]::Collapsed) {
        $advancedDrawer.Visibility = [Windows.Visibility]::Visible
    }
    $panelRoutes.Visibility = if ($Tab -eq 'Routes') { [Windows.Visibility]::Visible } else { [Windows.Visibility]::Collapsed }
    $panelPlan.Visibility   = if ($Tab -eq 'Plan')   { [Windows.Visibility]::Visible } else { [Windows.Visibility]::Collapsed }
    $panelTools.Visibility  = if ($Tab -eq 'Tools')  { [Windows.Visibility]::Visible } else { [Windows.Visibility]::Collapsed }

    foreach ($pair in @(@($tabRoutesBtn, 'Routes'), @($tabPlanBtn, 'Plan'), @($tabToolsBtn, 'Tools'))) {
        $btn = $pair[0]; $key = $pair[1]
        if ($key -eq $Tab) {
            $btn.Background = $bTabActiveBg
            $btn.BorderBrush = $bTabActiveBd
            $btn.Foreground = $bTabActiveFg
        } else {
            $btn.Background = $bTransparent
            $btn.BorderBrush = $bTransparent
            $btn.Foreground = $bSubtle
        }
    }
    $drawerHintText.Text = switch ($Tab) {
        'Routes' { '已脱敏进程路径 · 区分确认归属与线索' }
        'Plan'   { '只读预演不改代理、DNS 与线路' }
        'Tools'  { '策略组切换与脱敏报告导出' }
    }
    Update-DrawerToggleLabel
}

function Update-DrawerToggleLabel {
    $cnt = @($script:lastRouteRows).Count
    $cntTxt = if ($cnt -gt 0) { " ($cnt)" } else { '' }
    if ($advancedDrawer.Visibility -eq [Windows.Visibility]::Visible) {
        $drawerToggleBtn.Content = "收起诊断透视$cntTxt ▴"
    } else {
        $drawerToggleBtn.Content = "路由透视$cntTxt · 预演 · 工具 ▾"
    }
}

$titleBar.Add_MouseLeftButtonDown({ $window.DragMove() })
$minBtn.Add_Click({ $window.WindowState = [Windows.WindowState]::Minimized })
$closeBtn.Add_Click({ $window.Close() })

$drawerToggleBtn.Add_Click({
    if ($advancedDrawer.Visibility -eq [Windows.Visibility]::Collapsed) {
        $advancedDrawer.Visibility = [Windows.Visibility]::Visible
        Set-DrawerTab $script:activeDrawerTab
    } else {
        $advancedDrawer.Visibility = [Windows.Visibility]::Collapsed
        Update-DrawerToggleLabel
    }
})
$tabRoutesBtn.Add_Click({ Set-DrawerTab 'Routes' })
$tabPlanBtn.Add_Click({ Set-DrawerTab 'Plan' })
$tabToolsBtn.Add_Click({ Set-DrawerTab 'Tools' })
$openPlanTabBtn.Add_Click({ Set-DrawerTab 'Plan' -EnsureOpen })

function Set-HeroVisual([ValidateSet('Ok', 'Info', 'Warn', 'Err', 'Busy')][string]$Level, [string]$Title, [string]$Sub, [string]$Meta = '', [string]$CtaText = '') {
    $heroTitle.Text = $Title
    $heroSub.Text = $Sub
    if ($Meta) { $heroMeta.Text = $Meta }
    if ($CtaText) { $quickFixBtn.Content = $CtaText }
    switch ($Level) {
        'Ok' {
            $heroCard.Background = $conv.ConvertFromString('#0D1D1C')
            $heroCard.BorderBrush = $conv.ConvertFromString('#1A493E')
            $heroOrb.Background = $conv.ConvertFromString('#10332B')
            $heroOrb.BorderBrush = $bEmerald
            $heroOrbIcon.Text = '✓'
            $heroOrbIcon.Foreground = $bEmerald
        }
        'Info' {
            $heroCard.Background = $conv.ConvertFromString('#0E1927')
            $heroCard.BorderBrush = $conv.ConvertFromString('#1C4163')
            $heroOrb.Background = $conv.ConvertFromString('#10293E')
            $heroOrb.BorderBrush = $bSky
            $heroOrbIcon.Text = '◉'
            $heroOrbIcon.FontSize = 20
            $heroOrbIcon.Foreground = $bSky
        }
        'Warn' {
            $heroCard.Background = $conv.ConvertFromString('#1E180D')
            $heroCard.BorderBrush = $conv.ConvertFromString('#5E4213')
            $heroOrb.Background = $conv.ConvertFromString('#33230C')
            $heroOrb.BorderBrush = $bAmber
            $heroOrbIcon.Text = '!'
            $heroOrbIcon.Foreground = $bAmber
        }
        'Err' {
            $heroCard.Background = $conv.ConvertFromString('#221017')
            $heroCard.BorderBrush = $conv.ConvertFromString('#6D1B30')
            $heroOrb.Background = $conv.ConvertFromString('#3A1420')
            $heroOrb.BorderBrush = $bCoral
            $heroOrbIcon.Text = '✕'
            $heroOrbIcon.Foreground = $bCoral
        }
        'Busy' {
            $heroCard.Background = $conv.ConvertFromString('#0F1B2B')
            $heroCard.BorderBrush = $conv.ConvertFromString('#1D4368')
            $heroOrb.Background = $conv.ConvertFromString('#132C47')
            $heroOrb.BorderBrush = $bSky
            $heroOrbIcon.Text = '↻'
            $heroOrbIcon.Foreground = $bSky
        }
    }
}

function Apply-PlanPresentation($Plan) {
    $script:lastPlan = $Plan
    $pp = Get-QuickFixPlanPresentation $Plan
    $planStripText.Text = $pp.OneLiner
    $tb = Get-ToneBrushes $pp.Tone
    $planDot.Background = $tb.Fg
    $planActionVal.Text = $pp.ActionTxt
    $planScopeVal.Text  = $pp.ScopeTxt
    $planProxyVal.Text  = $pp.ProxyTxt
    $planDnsVal.Text    = $pp.DnsTxt
    $planAdviceVal.Text = if ($pp.Advice) { $pp.Advice } else { '只读预演完成，确认后可按此方案执行。' }
}

function Set-Busy([bool]$Busy) {
    $window.Cursor = if ($Busy) { [Windows.Input.Cursors]::Wait } else { [Windows.Input.Cursors]::Arrow }
    foreach ($c in @($quickFixBtn, $planLinkBtn, $nodesCombo, $speedBtn, $fastestBtn, $reconnectBtn, $scanBtn, $importBtn, $checkBtn, $groupCombo, $modeBtn, $dnsBtn, $quickUrlBtn, $closeAppConnsBtn, $refreshRoutesBtn, $refreshPlanBtn, $executePlanBtn)) {
        $c.IsEnabled = -not $Busy
    }
    Invoke-UiPump
}

function Refresh-AppCards {
    $script:updatingUi = $true
    try {
        $snap = Get-LiveNetworkSnapshot $script:routeState
        $cards = [Collections.ObjectModel.ObservableCollection[object]]::new()
        $routeItems = [Collections.ObjectModel.ObservableCollection[object]]::new()
        $activeAppCount = 0
        $leakCount = 0
        $otherProxyCount = 0
        $idx = 0

        foreach ($app in $script:managedApps) {
            $rec = Get-AppLiveRecognition $app $snap $script:routeState
            $evSum = Get-RouteEvidenceSummary $rec
            if ($rec.ProxyConns -gt 0) { $activeAppCount++ }
            if ($evSum.DirectCount -gt 0) { $leakCount++ }
            if ($evSum.OtherProxyCount -gt 0) { $otherProxyCount++ }

            foreach ($row in $evSum.Rows) {
                $rtTone = switch ($row.Route) {
                    'SelectedGroup' { 'Emerald' }
                    'OtherProxy'    { 'Amber' }
                    'Direct'        { 'Coral' }
                    default         { 'Idle' }
                }
                $rtBrush = Get-ToneBrushes $rtTone
                $canCloseRow = ($row.ConnIds -and $row.ConnIds.Length -gt 0)
                [void]$routeItems.Add([PSCustomObject]@{
                    AppId        = $row.AppId
                    AppName      = $row.AppName
                    Route        = $row.Route
                    RouteLabel   = $row.RouteLabel
                    RouteBg      = $rtBrush.Bg
                    RouteBd      = $rtBrush.Bd
                    RouteFg      = $rtBrush.Fg
                    EvLabel      = $row.EvLabel
                    Host         = $row.Host
                    HostDisplay  = $row.HostDisplay
                    RuleText     = $row.RuleText
                    ChainText    = $row.ChainText
                    RuleAndChain = "$($row.RuleText)  ·  $($row.ChainText)"
                    ConnIds      = $row.ConnIds
                    CloseRowTag  = if ($canCloseRow) { $row } else { $null }
                    CloseRowVis  = if ($canCloseRow) { [Windows.Visibility]::Visible } else { [Windows.Visibility]::Collapsed }
                    CloseRowTip  = if ($canCloseRow) { "仅关闭 $($row.Host) 下已确认归属的 $($row.ConnIds.Length) 条连接" } else { '' }
                })
            }

            $iconImg = Get-AppIconImage $app $rec.SampleExe
            $mono = if ($app.Name.Length -gt 0) { $app.Name.Substring(0, 1).ToUpper() } else { 'A' }
            $avBg = $conv.ConvertFromString($avatarPalette[$idx % $avatarPalette.Count])
            $idx++

            $subColor = switch ($rec.VpnTone) { 'Ok' { $bEmerald } 'Warn' { $bAmber } default { $bMuted } }
            $chipBrush = Get-ToneBrushes $evSum.ChipTone

            $probeObj = if ($script:probeByApp.ContainsKey($app.Id)) { $script:probeByApp[$app.Id] } else { $null }
            $pill = Get-ProbePillPresentation $probeObj
            $pillBrush = Get-ToneBrushes $pill.Tone

            $subtitle = if ($rec.LiveDomains.Count -gt 0) { "$($rec.HumanSubtitle) · $($rec.LiveDomains[0])" } else { $rec.HumanSubtitle }

            [void]$cards.Add([PSCustomObject]@{
                AppId         = $app.Id
                Name          = $app.Name
                Enabled       = [bool]$app.Enabled
                IconSource    = $iconImg
                Monogram      = $mono
                MonogramVis   = if ($null -eq $iconImg) { [Windows.Visibility]::Visible } else { [Windows.Visibility]::Collapsed }
                AvatarBg      = $avBg
                Subtitle      = $subtitle
                SubtitleColor = $subColor
                RouteChipTag  = "route::$($app.Id)"
                RouteChipText = $evSum.ChipText
                RouteChipBg   = $chipBrush.Bg
                RouteChipBd   = $chipBrush.Bd
                RouteChipFg   = $chipBrush.Fg
                ProbeBtnTag   = "probe::$($app.Id)"
                RemoveBtnTag  = "remove::$($app.Id)"
                PillText      = $pill.Text
                PillTooltip   = $pill.Tooltip
                PillBg        = $pillBrush.Bg
                PillBorder    = $pillBrush.Bd
                PillFg        = $pillBrush.Fg
            })
        }
        $appCardsControl.ItemsSource = $cards
        $script:lastRouteRows = @($routeItems)
        $script:lastConnectionsAvailable = [bool]$snap.ConnectionsAvailable
        Apply-RoutesListView
        Update-DrawerToggleLabel

        if ($script:routeState) {
            $pMode = if ($script:routeState.TunEnabled) { 'TUN' } elseif ($script:routeState.SysProxyEnabled) { "代理 $($script:routeState.Port)" } else { '代理未开!' }
            $mLabel = if ($script:routeState.Mode -eq 'rule') { '规则' } else { $script:routeState.Mode }
            $topEnvBadge.Text = "$pMode · $mLabel · $activeAppCount 款走代理"
        }
        return [PSCustomObject]@{ ActiveApps = $activeAppCount; LeakCount = $leakCount; OtherProxyCount = $otherProxyCount }
    }
    finally {
        $script:updatingUi = $false
    }
}

function Apply-RoutesListView {
    $res = Filter-RouteRows $script:lastRouteRows $script:routeFilterAppId
    $view = [Collections.ObjectModel.ObservableCollection[object]]::new()
    foreach ($r in $res.Rows) { [void]$view.Add($r) }
    $routesListControl.ItemsSource = $view

    if ([string]::IsNullOrWhiteSpace($script:routeFilterAppId)) {
        $clearRouteFilterBtn.Visibility = [Windows.Visibility]::Collapsed
    } else {
        $clearRouteFilterBtn.Content = "$($script:routeFilterAppName) ✕"
        $clearRouteFilterBtn.Visibility = [Windows.Visibility]::Visible
    }

    if (-not $script:lastConnectionsAvailable) {
        $routesStatusText.Text = '连接快照读取失败（无法连接 Clash /connections 接口）'
        $routesEmptyText.Text = '未能读取 Clash 连接记录，请检查 Clash Verge 运行状态'
        $routesEmptyText.Visibility = [Windows.Visibility]::Visible
    } elseif ($res.TotalCount -eq 0) {
        if ([string]::IsNullOrWhiteSpace($script:routeFilterAppId)) {
            $grpTxt = if ($script:routeState) { $script:routeState.Group } else { '-' }
            $routesStatusText.Text = "连接快照正常 · 当前策略组「$grpTxt」下暂无守护软件活跃连接"
            $routesEmptyText.Text = '守护软件当前空闲，暂无活跃连接（属于正常现象）'
        } else {
            $routesStatusText.Text = "$($script:routeFilterAppName)：当前暂无活跃连接"
            $routesEmptyText.Text = "$($script:routeFilterAppName) 当前空闲（点击上方「✕」查看全部软件）"
        }
        $routesEmptyText.Visibility = [Windows.Visibility]::Visible
    } else {
        $parts = @()
        if ($res.SelectedCount -gt 0) { $parts += "当前组 $($res.SelectedCount)" }
        if ($res.DirectCount -gt 0) { $parts += "直连 $($res.DirectCount)" }
        if ($res.OtherCount -gt 0) { $parts += "他组 $($res.OtherCount)" }
        $detail = if ($parts.Count -gt 0) { "（$($parts -join ' · ')）" } else { '' }
        $prefix = if ([string]::IsNullOrWhiteSpace($script:routeFilterAppId)) { "共 $($res.TotalCount) 条快照" } else { "$($script:routeFilterAppName)：$($res.TotalCount) 条" }
        $routesStatusText.Text = "$prefix$detail"
        $routesEmptyText.Visibility = [Windows.Visibility]::Collapsed
    }
}

function Refresh-NodeComboView {
    if ($null -eq $script:routeState) { return }
    $wasUpdating = $script:updatingUi
    $script:updatingUi = $true
    try {
        $sortMode = if ([bool]$sortFastCheck.IsChecked) { 'Fastest' } else { 'Recommended' }
        $filtered = Get-FilteredRouteNodes $script:routeState.Items $script:favoriteNodes $nodeFilterBox.Text `
            -OnlyFavorites:([bool]$filterFavCheck.IsChecked) -OnlyAlive:([bool]$filterAliveCheck.IsChecked) -SortMode $sortMode
        $viewItems = [Collections.ObjectModel.ObservableCollection[object]]::new()
        $selectedObj = $null
        foreach ($n in $filtered) {
            $lb = Get-ToneBrushes $n.LatencyTone
            $vm = [PSCustomObject]@{
                Name          = $n.Name
                Label         = $n.Label
                Rank          = $n.Rank
                DelayMs       = $n.DelayMs
                SortDelay     = $n.SortDelay
                ReconnectOnly = $n.ReconnectOnly
                IsFavorite    = $n.IsFavorite
                StarGlyph     = $n.StarGlyph
                StarVis       = if ($n.IsFavorite) { [Windows.Visibility]::Visible } else { [Windows.Visibility]::Collapsed }
                LatencyText   = $n.LatencyText
                LatBg         = $lb.Bg
                LatBd         = $lb.Bd
                LatFg         = $lb.Fg
            }
            $vm | Add-Member -MemberType ScriptMethod -Name ToString -Value { $this.Name } -Force
            [void]$viewItems.Add($vm)
            if ($n.Name -ceq $script:routeState.Current) { $selectedObj = $vm }
        }
        $nodesCombo.ItemsSource = $viewItems
        if ($null -ne $selectedObj) {
            $nodesCombo.SelectedItem = $selectedObj
        } elseif ($viewItems.Count -gt 0) {
            $nodesCombo.SelectedIndex = -1
        }
        $totalCnt = @($script:routeState.Items).Count
        $nodeCountLabel.Text = "$($viewItems.Count)/$totalCnt"
        $isCurFav = $script:routeState.Current -cin $script:favoriteNodes
        $favNodeBtn.Content = if ($isCurFav) { '★' } else { '☆' }
        $favNodeBtn.Foreground = if ($isCurFav) { $bAmber } else { $bSubtle }
    }
    finally {
        $script:updatingUi = $wasUpdating
    }
}

function Apply-RouteState($State) {
    $script:updatingUi = $true
    try {
        $script:routeState = $State
        $groupCombo.ItemsSource = @($State.Selectors)
        $groupCombo.SelectedItem = $State.Group
        $modeBtn.Content = if ($State.Mode -eq 'rule') { '切为全局' } else { '切为规则' }
        Refresh-NodeComboView
    }
    finally {
        $script:updatingUi = $false
    }
}

function Run-FullHealthCheck {
    try {
        $reqGrp = if ($groupCombo.SelectedItem) { [string]$groupCombo.SelectedItem } else { '' }
        $state = Get-RouteState $reqGrp
        Apply-RouteState $state
    }
    catch {
        $script:routeState = $null
        $script:lastDiag = $null
        Apply-PlanPresentation $null
        $topEnvBadge.Text = 'Clash 未运行'
        Set-HeroVisual 'Err' '尚未连接 Clash Verge' $_.Exception.Message 'Clash 管道未就绪' '⚡ 重新检测'
        $logConsole.Text = $_.Exception.Message
        [void](Refresh-AppCards)
        return
    }

    $enabledApps = @($script:managedApps | Where-Object { $_.Enabled })
    if ($enabledApps.Count -eq 0) {
        $stats = Refresh-AppCards
        $hero = Get-HeroPresentation $script:routeState $null $stats
        Set-HeroVisual $hero.Level $hero.Title $hero.Sub $hero.Meta $hero.CtaText
        Apply-PlanPresentation $null
        return
    }

    Set-Busy $true
    Set-HeroVisual 'Busy' '正在检查网络与路由归属...' "正在验证 $($enabledApps.Count) 款守护软件在「$($script:routeState.Current)」上的端点响应" "策略组 $($script:routeState.Group) · $($script:routeState.Current)"
    try {
        $diag = Get-ConnectionDiagnostic $script:routeState $enabledApps '' -IncludeTrace
        $script:lastDiag = $diag
        $script:probeByApp = @{}
        foreach ($r in $diag.Results) {
            if ($r.AppId) { $script:probeByApp[$r.AppId] = $r }
        }
        $stats = Refresh-AppCards
        $plan = Get-QuickFixPlan $script:routeState $diag ([bool]$cleanAllCheck.IsChecked)
        Apply-PlanPresentation $plan
        $hero = Get-HeroPresentation $script:routeState $diag $stats
        Set-HeroVisual $hero.Level $hero.Title $hero.Sub $hero.Meta $hero.CtaText
        $logConsole.Text = $diag.Message
    }
    catch {
        Set-HeroVisual 'Err' '网络检查出错' $_.Exception.Message
        $logConsole.Text = $_.Exception.Message
    }
    finally {
        Set-Busy $false
    }
}

function Run-ReadOnlyPlanPreview {
    if ($null -eq $script:routeState) { Run-FullHealthCheck; return }
    Set-Busy $true
    try {
        $reqGrp = if ($groupCombo.SelectedItem) { [string]$groupCombo.SelectedItem } else { '' }
        $enabledApps = @($script:managedApps | Where-Object { $_.Enabled })
        $plan = Get-QuickFixPreview $reqGrp $enabledApps ([bool]$cleanAllCheck.IsChecked)
        Apply-PlanPresentation $plan
        foreach ($r in $plan.Diagnostic.Results) {
            if ($r.AppId) { $script:probeByApp[$r.AppId] = $r }
        }
        [void](Refresh-AppCards)
        Set-DrawerTab 'Plan' -EnsureOpen
        $logConsole.Text = "[只读预演] $($plan.Action) | Scope=$($plan.ConnectionScope) | FlushDns=$($plan.FlushDns) | EnableProxy=$($plan.EnableSystemProxy)`r`n$($plan.Diagnostic.Message)"
    }
    catch {
        Set-HeroVisual 'Err' '预演失败' $_.Exception.Message
        $logConsole.Text = $_.Exception.Message
    }
    finally {
        Set-Busy $false
    }
}

function Show-AppProfileDialog($App) {
    [xml]$dlgXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Width="492" SizeToContent="Height" WindowStartupLocation="CenterOwner"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" FontFamily="Microsoft YaHei UI">
    <Border Margin="10" CornerRadius="14" Background="#101722" BorderBrush="#2A3B56" BorderThickness="1" Padding="18,16">
        <Border.Effect><DropShadowEffect Color="#000000" BlurRadius="18" Opacity="0.65"/></Border.Effect>
        <StackPanel>
            <Grid x:Name="DlgTitleBar" Background="Transparent" Margin="0,0,0,12">
                <StackPanel>
                    <TextBlock Text="守护软件探测与归属规则" FontSize="14.5" FontWeight="Bold" Foreground="#F8FAFC"/>
                    <TextBlock Text="修改探测端点、HTTP 方法、进程名或域名正则，保存后立即重新体检" FontSize="11.5" Foreground="#64748B" Margin="0,2,0,0"/>
                </StackPanel>
            </Grid>

            <TextBlock Text="显示名称" FontSize="11.5" Foreground="#94A3B8" Margin="0,0,0,4"/>
            <TextBox x:Name="NameBox" Background="#070A10" Foreground="#F8FAFC" CaretBrush="#38BDF8"
                     BorderBrush="#243247" BorderThickness="1" Padding="9,6" FontSize="12.5" Margin="0,0,0,10"/>

            <Grid Margin="0,0,0,10">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="126"/>
                </Grid.ColumnDefinitions>
                <StackPanel Margin="0,0,8,0">
                    <TextBlock Text="匿名探测网址 (ProbeUrl)" FontSize="11.5" Foreground="#94A3B8" Margin="0,0,0,4"/>
                    <TextBox x:Name="UrlBox" Background="#070A10" Foreground="#F8FAFC" CaretBrush="#38BDF8"
                             BorderBrush="#243247" BorderThickness="1" Padding="9,6" FontSize="12" FontFamily="Consolas, Microsoft YaHei UI"/>
                </StackPanel>
                <StackPanel Grid.Column="1">
                    <TextBlock Text="请求方法" FontSize="11.5" Foreground="#94A3B8" Margin="0,0,0,4"/>
                    <Border Background="#070A10" BorderBrush="#243247" BorderThickness="1" CornerRadius="6" Padding="2" Height="31">
                        <UniformGrid Columns="3">
                            <RadioButton x:Name="MethodGet" Content="GET" GroupName="ProbeMethod" Foreground="#E2E8F0" FontSize="11" FontFamily="Consolas" Cursor="Hand">
                                <RadioButton.Template>
                                    <ControlTemplate TargetType="RadioButton">
                                        <Border x:Name="bd" CornerRadius="4" Background="Transparent">
                                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                                        </Border>
                                        <ControlTemplate.Triggers>
                                            <Trigger Property="IsChecked" Value="True">
                                                <Setter TargetName="bd" Property="Background" Value="#0E253A"/>
                                                <Setter Property="Foreground" Value="#7DD3FC"/>
                                                <Setter Property="FontWeight" Value="SemiBold"/>
                                            </Trigger>
                                        </ControlTemplate.Triggers>
                                    </ControlTemplate>
                                </RadioButton.Template>
                            </RadioButton>
                            <RadioButton x:Name="MethodHead" Content="HEAD" GroupName="ProbeMethod" Foreground="#E2E8F0" FontSize="11" FontFamily="Consolas" Cursor="Hand">
                                <RadioButton.Template>
                                    <ControlTemplate TargetType="RadioButton">
                                        <Border x:Name="bd" CornerRadius="4" Background="Transparent">
                                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                                        </Border>
                                        <ControlTemplate.Triggers>
                                            <Trigger Property="IsChecked" Value="True">
                                                <Setter TargetName="bd" Property="Background" Value="#0E253A"/>
                                                <Setter Property="Foreground" Value="#7DD3FC"/>
                                                <Setter Property="FontWeight" Value="SemiBold"/>
                                            </Trigger>
                                        </ControlTemplate.Triggers>
                                    </ControlTemplate>
                                </RadioButton.Template>
                            </RadioButton>
                            <RadioButton x:Name="MethodPost" Content="POST" GroupName="ProbeMethod" Foreground="#E2E8F0" FontSize="11" FontFamily="Consolas" Cursor="Hand">
                                <RadioButton.Template>
                                    <ControlTemplate TargetType="RadioButton">
                                        <Border x:Name="bd" CornerRadius="4" Background="Transparent">
                                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                                        </Border>
                                        <ControlTemplate.Triggers>
                                            <Trigger Property="IsChecked" Value="True">
                                                <Setter TargetName="bd" Property="Background" Value="#0E253A"/>
                                                <Setter Property="Foreground" Value="#7DD3FC"/>
                                                <Setter Property="FontWeight" Value="SemiBold"/>
                                            </Trigger>
                                        </ControlTemplate.Triggers>
                                    </ControlTemplate>
                                </RadioButton.Template>
                            </RadioButton>
                        </UniformGrid>
                    </Border>
                </StackPanel>
            </Grid>

            <TextBlock Text="匹配进程名（逗号分隔，可省 .exe）" FontSize="11.5" Foreground="#94A3B8" Margin="0,0,0,4"/>
            <TextBox x:Name="ProcBox" Background="#070A10" Foreground="#F8FAFC" CaretBrush="#38BDF8"
                     BorderBrush="#243247" BorderThickness="1" Padding="9,6" FontSize="12" FontFamily="Consolas, Microsoft YaHei UI" Margin="0,0,0,10"/>

            <TextBlock Text="域名匹配正则 HostRegex（选填，用于识别主机线索）" FontSize="11.5" Foreground="#94A3B8" Margin="0,0,0,4"/>
            <TextBox x:Name="RegexBox" Background="#070A10" Foreground="#F8FAFC" CaretBrush="#38BDF8"
                     BorderBrush="#243247" BorderThickness="1" Padding="9,6" FontSize="11.5" FontFamily="Consolas, Microsoft YaHei UI" Margin="0,0,0,8"/>

            <TextBlock x:Name="ErrLabel" Text="" FontSize="11.5" Foreground="#FB7185" TextWrapping="Wrap" Visibility="Collapsed" Margin="0,0,0,8"/>

            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,4,0,0">
                <Button x:Name="SaveBtn" Content="保存并体检" Padding="14,6" Margin="0,0,8,0" IsDefault="True"
                        Background="#0284C7" Foreground="#FFFFFF" FontWeight="SemiBold" BorderThickness="0" Cursor="Hand"/>
                <Button Content="取消" Width="74" Padding="10,6" IsCancel="True"
                        Background="#1A2434" Foreground="#CBD5E1" BorderThickness="0" Cursor="Hand"/>
            </StackPanel>
        </StackPanel>
    </Border>
</Window>
'@
    $d = [Windows.Markup.XamlReader]::Load([System.Xml.XmlNodeReader]::new($dlgXaml))
    $d.Owner = $window
    $d.FindName('DlgTitleBar').Add_MouseLeftButtonDown({ $d.DragMove() })
    $nameBox    = $d.FindName('NameBox')
    $urlBox     = $d.FindName('UrlBox')
    $methodGet  = $d.FindName('MethodGet')
    $methodHead = $d.FindName('MethodHead')
    $methodPost = $d.FindName('MethodPost')
    $procBox    = $d.FindName('ProcBox')
    $regexBox   = $d.FindName('RegexBox')
    $errLabel   = $d.FindName('ErrLabel')

    $nameBox.Text = [string]$App.Name
    $urlBox.Text  = [string]$App.ProbeUrl
    $procBox.Text = (@($App.ProcessNames) -join ', ')
    $regexBox.Text = [string]$App.HostRegex
    switch (([string]$App.ProbeMethod).ToUpperInvariant()) {
        'HEAD' { $methodHead.IsChecked = $true }
        'POST' { $methodPost.IsChecked = $true }
        default { $methodGet.IsChecked = $true }
    }

    $resultObj = [ref]$null
    $d.FindName('SaveBtn').Add_Click({
        try {
            $selMethod = if ($methodHead.IsChecked) { 'HEAD' } elseif ($methodPost.IsChecked) { 'POST' } else { 'GET' }
            $resultObj.Value = ConvertFrom-AppProfileEdit $App $nameBox.Text $urlBox.Text $selMethod $procBox.Text $regexBox.Text
            $d.DialogResult = $true
        }
        catch {
            $errLabel.Text = $_.Exception.Message
            $errLabel.Visibility = [Windows.Visibility]::Visible
        }
    })
    if ($d.ShowDialog() -eq $true) { return $resultObj.Value }
    return $null
}

function Handle-ImportPaths([string[]]$Paths) {
    $snap = Get-LiveNetworkSnapshot $script:routeState
    $addedNames = [Collections.Generic.List[string]]::new()
    foreach ($p in $Paths) {
        if ([string]::IsNullOrWhiteSpace($p)) { continue }
        try {
            $resolved = Resolve-ImportedApp $p $snap
            $saved = Upsert-ManagedApp $resolved
            $script:iconCache.Remove($saved.Id)
            [void]$addedNames.Add($saved.Name)
        }
        catch {
            $logConsole.Text = "添加失败：$($_.Exception.Message)"
        }
    }
    $script:managedApps = @(Load-ManagedApps)
    if ($addedNames.Count -gt 0) {
        Run-FullHealthCheck
        Set-HeroVisual 'Ok' "已添加 $($addedNames -join '、')" '已自动识别软件进程与连通规则并纳入守护'
    }
}

# Routed events inside AppCardsControl (Toggle, Route Chip, Probe Pill, Remove X)
$appCardsControl.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler]{
    param($sender, $e)
    if ($script:updatingUi) { return }
    $src = $e.OriginalSource
    if ($src -is [Windows.Controls.CheckBox] -and $src.Tag) {
        $id = [string]$src.Tag
        foreach ($a in $script:managedApps) {
            if ($a.Id -ceq $id) { $a.Enabled = [bool]$src.IsChecked }
        }
        Save-ManagedApps $script:managedApps
        return
    }
    if ($src -is [Windows.Controls.Button] -and $src.Tag) {
        $tagStr = [string]$src.Tag
        if ($tagStr.StartsWith('route::')) {
            $appId = $tagStr.Substring(7)
            $appObj = $script:managedApps | Where-Object { $_.Id -ceq $appId } | Select-Object -First 1
            $script:routeFilterAppId = $appId
            $script:routeFilterAppName = if ($appObj) { [string]$appObj.Name } else { $appId }
            [void](Refresh-AppCards)
            Set-DrawerTab 'Routes' -EnsureOpen
            return
        }
        if ($tagStr.StartsWith('remove::')) {
            $id = $tagStr.Substring(8)
            $script:managedApps = @($script:managedApps | Where-Object { $_.Id -cne $id })
            Save-ManagedApps $script:managedApps
            [void](Refresh-AppCards)
            return
        }
        if ($tagStr.StartsWith('probe::')) {
            $id = $tagStr.Substring(7)
            $targetApp = $script:managedApps | Where-Object { $_.Id -ceq $id } | Select-Object -First 1
            if ($targetApp) {
                $edited = Show-AppProfileDialog $targetApp
                if ($null -ne $edited) {
                    $script:managedApps = @(foreach ($a in $script:managedApps) { if ($a.Id -ceq $id) { $edited } else { $a } })
                    Save-ManagedApps $script:managedApps
                    Run-FullHealthCheck
                }
            }
        }
    }
})

# Drag & Drop anywhere on Window
$window.Add_PreviewDragOver({
    param($s, $e)
    if ($e.Data.GetDataPresent([Windows.DataFormats]::FileDrop)) { $e.Effects = [Windows.DragDropEffects]::Copy }
    else { $e.Effects = [Windows.DragDropEffects]::None }
    $e.Handled = $true
})
$window.Add_Drop({
    param($s, $e)
    if ($e.Data.GetDataPresent([Windows.DataFormats]::FileDrop)) {
        $files = [string[]]$e.Data.GetData([Windows.DataFormats]::FileDrop)
        if ($files -and $files.Count -gt 0) { Handle-ImportPaths $files }
    }
})

# Keyboard shortcuts (F5 = recheck, Ctrl+Shift+C = copy redacted report)
$window.Add_KeyDown({
    param($s, $e)
    if ($e.Key -eq [Windows.Input.Key]::F5 -and $checkBtn.IsEnabled) {
        $e.Handled = $true
        Run-FullHealthCheck
    } elseif ($e.Key -eq [Windows.Input.Key]::C -and
              ([Windows.Input.Keyboard]::Modifiers -band ([Windows.Input.ModifierKeys]::Control -bor [Windows.Input.ModifierKeys]::Shift)) -eq ([Windows.Input.ModifierKeys]::Control -bor [Windows.Input.ModifierKeys]::Shift)) {
        $e.Handled = $true
        $report = Format-RedactedDiagnosticReport $script:routeState $script:lastDiag $script:lastPlan $script:lastRouteRows
        [Windows.Clipboard]::SetText($report)
        Set-HeroVisual 'Info' '脱敏诊断报告已复制' '可直接粘贴用于排查（已自动隐去 IP 后两段与进程绝对路径）'
    }
})

function Invoke-UiQuickFix {
    $enabledApps = @($script:managedApps | Where-Object { $_.Enabled })
    Set-Busy $true
    try {
        $reqGrp = if ($groupCombo.SelectedItem) { [string]$groupCombo.SelectedItem } else { '' }
        $res = Invoke-SmartQuickFix $reqGrp $enabledApps ([bool]$cleanAllCheck.IsChecked) {
            param($txt)
            Set-HeroVisual 'Busy' '正在执行一键修复...' $txt
        }
        $script:lastDiag = $res.Diagnostic
        $script:probeByApp = @{}
        foreach ($r in $res.Diagnostic.Results) {
            if ($r.AppId) { $script:probeByApp[$r.AppId] = $r }
        }
        $fresh = Get-RouteState $reqGrp
        Apply-RouteState $fresh
        [void](Refresh-AppCards)
        Apply-PlanPresentation (Get-QuickFixPlan $fresh $res.Diagnostic ([bool]$cleanAllCheck.IsChecked))
        $level = switch ([string]$res.Action) {
            'DiagnosticsOnly' { if ($res.Diagnostic.Status -in 'ProxyIssue', 'ServiceIssue') { 'Warn' } elseif ($res.Diagnostic.Status -eq 'InvalidProxyPort') { 'Err' } else { 'Info' } }
            'RefreshedCurrent' { if ($res.Diagnostic.Status -eq 'EndpointReachable') { 'Info' } else { 'Ok' } }
            default { 'Ok' }
        }
        Set-HeroVisual $level $res.Headline $res.Subtitle "策略组 $($fresh.Group) · 当前线路 $($fresh.Current)"
        $logConsole.Text = $res.Message
    }
    catch {
        Set-HeroVisual 'Err' '自动修复遇到问题' $_.Exception.Message
        $logConsole.Text = $_.Exception.Message
        try {
            $reqGrp = if ($groupCombo.SelectedItem) { [string]$groupCombo.SelectedItem } else { '' }
            Apply-RouteState (Get-RouteState $reqGrp)
            [void](Refresh-AppCards)
        } catch {}
    }
    finally { Set-Busy $false }
}

$quickFixBtn.Add_Click({ Invoke-UiQuickFix })
$executePlanBtn.Add_Click({ Invoke-UiQuickFix })
$planLinkBtn.Add_Click({ Run-ReadOnlyPlanPreview })
$refreshPlanBtn.Add_Click({ Run-ReadOnlyPlanPreview })
$refreshRoutesBtn.Add_Click({ [void](Refresh-AppCards) })
$clearRouteFilterBtn.Add_Click({
    $script:routeFilterAppId = ''
    $script:routeFilterAppName = ''
    Apply-RoutesListView
})
$routesListControl.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler]{
    param($sender, $e)
    if ($script:updatingUi -or $null -eq $script:routeState) { return }
    $src = $e.OriginalSource
    if ($src -is [Windows.Controls.Button] -and $src.Tag -and $src.Tag.PSObject.Properties['ConnIds']) {
        $row = $src.Tag
        Set-Busy $true
        try {
            $closed = Close-ClashConnectionIds $script:routeState $row.ConnIds
            [void](Refresh-AppCards)
            $msg = "已精准关闭 $($row.AppName) → $($row.Host) 共 $closed 条连接"
            Set-HeroVisual 'Ok' '单域旧连接已清理' $msg
            $logConsole.Text = "[单域清连] $msg"
        }
        catch {
            Set-HeroVisual 'Err' '关闭单域连接失败' $_.Exception.Message
            $logConsole.Text = $_.Exception.Message
        }
        finally { Set-Busy $false }
    }
})
$closeAppConnsBtn.Add_Click({
    if ($null -eq $script:routeState) { Run-FullHealthCheck; return }
    Set-Busy $true
    Set-HeroVisual 'Busy' '正在精准清理守护软件旧连接...' '不更换节点，也不打断浏览器等其他软件连接'
    try {
        $enabledApps = @($script:managedApps | Where-Object { $_.Enabled })
        $msg = Set-Route $script:routeState $script:routeState.Current $false $enabledApps
        [void](Refresh-AppCards)
        Set-HeroVisual 'Ok' '已精准清理守护软件旧连接' $msg
        $logConsole.Text = "[精准清连] $msg"
    }
    catch {
        Set-HeroVisual 'Err' '清理旧连接失败' $_.Exception.Message
        $logConsole.Text = $_.Exception.Message
    }
    finally { Set-Busy $false }
})

$favNodeBtn.Add_Click({
    if ($null -eq $script:routeState -or [string]::IsNullOrWhiteSpace($script:routeState.Current)) { return }
    $script:favoriteNodes = Toggle-FavoriteNode $script:routeState.Current
    Refresh-NodeComboView
})
$nodeFilterBox.Add_TextChanged({
    $nodeFilterHint.Visibility = if ([string]::IsNullOrEmpty($nodeFilterBox.Text)) { [Windows.Visibility]::Visible } else { [Windows.Visibility]::Collapsed }
    Refresh-NodeComboView
})
$filterFavCheck.Add_Click({ Refresh-NodeComboView })
$filterAliveCheck.Add_Click({ Refresh-NodeComboView })
$sortFastCheck.Add_Click({ Refresh-NodeComboView })

$watchdogTimer = [Windows.Threading.DispatcherTimer]::new()
$watchdogTimer.Interval = [TimeSpan]::FromSeconds(60)
$watchdogTimer.Add_Tick({
    if ($checkBtn.IsEnabled) { Run-FullHealthCheck }
})
$watchdogCheck.Add_Click({
    if ($watchdogCheck.IsChecked) { $watchdogTimer.Start() } else { $watchdogTimer.Stop() }
})
$window.Add_Closed({ $watchdogTimer.Stop() })

# Instant Switch when user picks a node in ComboBox
$nodesCombo.Add_SelectionChanged({
    if ($script:updatingUi -or $null -eq $script:routeState -or $null -eq $nodesCombo.SelectedItem) { return }
    $chosen = $nodesCombo.SelectedItem.Name
    if ($chosen -ceq $script:routeState.Current) { return }

    Set-Busy $true
    Set-HeroVisual 'Busy' "正在切换到 $chosen..." '正在切换节点并重新验证守护软件连通性'
    try {
        $enabledApps = @($script:managedApps | Where-Object { $_.Enabled })
        $msg = Set-Route $script:routeState $chosen ([bool]$cleanAllCheck.IsChecked) $enabledApps
        $logConsole.Text = $msg
        Run-FullHealthCheck
    }
    catch {
        Set-HeroVisual 'Err' '切换节点失败' $_.Exception.Message
        $logConsole.Text = $_.Exception.Message
        try { Apply-RouteState (Get-RouteState ([string]$groupCombo.SelectedItem)) } catch {}
    }
    finally { Set-Busy $false }
})

$reconnectBtn.Add_Click({
    if ($null -eq $script:routeState) { Run-FullHealthCheck; return }
    Set-Busy $true
    Set-HeroVisual 'Busy' '正在刷新重连...' '正在清理旧连接并刷新本机 DNS 缓存'
    try {
        $null = & ipconfig.exe /flushdns 2>$null
        $enabledApps = @($script:managedApps | Where-Object { $_.Enabled })
        $msg = Set-Route $script:routeState $script:routeState.Current ([bool]$cleanAllCheck.IsChecked) $enabledApps
        [void](Refresh-AppCards)
        Set-HeroVisual 'Ok' '已刷新重连' $msg
        $logConsole.Text = $msg
    }
    catch { Set-HeroVisual 'Err' '重连失败' $_.Exception.Message }
    finally { Set-Busy $false }
})

$speedBtn.Add_Click({
    if ($null -eq $script:routeState) { Run-FullHealthCheck; if ($null -eq $script:routeState) { return } }
    Set-Busy $true
    Set-HeroVisual 'Busy' '正在并发测速全部节点...' '大约需要 3 秒，仅对手动策略组请求 204 测速并按延迟排序'
    try {
        $tested = Invoke-GroupSpeedtest $script:routeState
        $okCount = @($tested.Items | Where-Object { $_.DelayMs -gt 0 }).Count
        Apply-RouteState $tested
        Set-HeroVisual 'Ok' "测速完成 · $okCount 个节点可用" '点开下方「当前线路」下拉框，节点已按推荐与延迟从快到慢排好序'
    }
    catch { Set-HeroVisual 'Err' '测速未完成' $_.Exception.Message }
    finally { Set-Busy $false }
})

$fastestBtn.Add_Click({
    if ($null -eq $script:routeState) { Run-FullHealthCheck; if ($null -eq $script:routeState) { return } }
    Set-Busy $true
    Set-HeroVisual 'Busy' '正在测速并挑选最快非港节点...' '并发测试全部手动组节点，自动跳过香港与超时节点并切换'
    try {
        $tested = Invoke-GroupSpeedtest $script:routeState
        $best = Select-FastestNonHkNode $tested.Items
        if ($null -eq $best) {
            Apply-RouteState $tested
            Set-HeroVisual 'Warn' '未找到可用非港节点' '全部非港节点均超时或不可达，可查看下拉列表手动选择或点「⚡ 一键自动修复」'
            return
        }
        if ($best.Name -ceq $tested.Current) {
            Apply-RouteState $tested
            Set-HeroVisual 'Ok' "当前已是最快非港节点 · $($best.DelayMs) ms" "$($best.Name) 已是当前策略组延迟最低的可用非港节点"
            $logConsole.Text = "[选最快非港] 当前已是最佳：$($best.Name) ($($best.DelayMs) ms)"
            return
        }
        $enabledApps = @($script:managedApps | Where-Object { $_.Enabled })
        $msg = Set-Route $tested $best.Name ([bool]$cleanAllCheck.IsChecked) $enabledApps
        $logConsole.Text = "[选最快非港] 已切换到 $($best.Name) ($($best.DelayMs) ms)`r`n$msg"
        Run-FullHealthCheck
    }
    catch { Set-HeroVisual 'Err' '选最快节点失败' $_.Exception.Message }
    finally { Set-Busy $false }
})

$checkBtn.Add_Click({ Run-FullHealthCheck })

$cleanAllCheck.Add_Click({
    if ($script:routeState -and $script:lastDiag) {
        Apply-PlanPresentation (Get-QuickFixPlan $script:routeState $script:lastDiag ([bool]$cleanAllCheck.IsChecked))
    }
})

$importBtn.Add_Click({
    $dlg = [Microsoft.Win32.OpenFileDialog]@{
        Title            = '选择需要守护的软件快捷方式 (.lnk) 或程序 (.exe)'
        InitialDirectory = [Environment]::GetFolderPath('Desktop')
        Filter           = '快捷方式与程序 (*.lnk;*.exe)|*.lnk;*.exe|所有文件 (*.*)|*.*'
        Multiselect      = $true
        DereferenceLinks = $false
    }
    if ($dlg.ShowDialog($window) -eq $true) { Handle-ImportPaths $dlg.FileNames }
})

$scanBtn.Add_Click({
    Set-Busy $true
    try {
        $cands = @(Scan-CandidateApps $script:routeState)
        if ($cands.Count -eq 0) {
            Set-HeroVisual 'Info' '没有发现新的待添加软件' '正在走代理的软件都已在守护列表中，也可直接把桌面图标拖进来'
            return
        }

        [xml]$scanXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Width="500" Height="360" WindowStartupLocation="CenterOwner"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" FontFamily="Microsoft YaHei UI">
    <Border Margin="10" CornerRadius="14" Background="#101722" BorderBrush="#26364F" BorderThickness="1" Padding="18,16">
        <Border.Effect><DropShadowEffect Color="#000000" BlurRadius="18" Opacity="0.65"/></Border.Effect>
        <Grid>
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>
            <StackPanel Margin="0,0,0,10">
                <TextBlock Text="自动发现以下软件" FontSize="15" FontWeight="Bold" Foreground="#F8FAFC"/>
                <TextBlock Text="勾选需要纳入网络守护的软件，点击「一键添加」即可：" FontSize="12" Foreground="#94A3B8" Margin="0,3,0,0"/>
            </StackPanel>
            <Border Grid.Row="1" Background="#070A10" BorderBrush="#1D293D" BorderThickness="1" CornerRadius="9" Padding="6">
                <ListBox x:Name="CandList" Background="Transparent" BorderThickness="0">
                    <ListBox.ItemTemplate>
                        <DataTemplate>
                            <CheckBox IsChecked="{Binding IsSelected, Mode=TwoWay}" Content="{Binding Label}"
                                      Foreground="#E2E8F0" Margin="4,6" FontSize="12.5" Cursor="Hand"/>
                        </DataTemplate>
                    </ListBox.ItemTemplate>
                </ListBox>
            </Border>
            <StackPanel Grid.Row="2" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,12,0,0">
                <Button x:Name="OkBtn" Content="一键添加" Width="106" Height="32" Margin="0,0,8,0" IsDefault="True"
                        Background="#0284C7" Foreground="#FFFFFF" FontWeight="SemiBold" BorderThickness="0" Cursor="Hand"/>
                <Button Content="取消" Width="76" Height="32" IsCancel="True"
                        Background="#1A2434" Foreground="#CBD5E1" BorderThickness="0" Cursor="Hand"/>
            </StackPanel>
        </Grid>
    </Border>
</Window>
'@
        $sd = [Windows.Markup.XamlReader]::Load([System.Xml.XmlNodeReader]::new($scanXaml))
        $sd.Owner = $window
        $sd.FindName('CandList').ItemsSource = $cands
        $sd.FindName('OkBtn').Add_Click({ $sd.DialogResult = $true })
        if ($sd.ShowDialog() -eq $true) {
            $cnt = 0
            foreach ($c in $cands) {
                if ($c.IsSelected) {
                    [void](Upsert-ManagedApp $c.App)
                    $script:iconCache.Remove($c.App.Id)
                    $cnt++
                }
            }
            $script:managedApps = @(Load-ManagedApps)
            if ($cnt -gt 0) { Run-FullHealthCheck }
        }
    }
    finally { Set-Busy $false }
})

$groupCombo.Add_SelectionChanged({
    if (-not $script:updatingUi -and $groupCombo.SelectedItem) { Run-FullHealthCheck }
})

$modeBtn.Add_Click({
    if ($null -eq $script:routeState) { return }
    try {
        $targetMode = if ($script:routeState.Mode -eq 'rule') { 'global' } else { 'rule' }
        Set-ClashMode $script:routeState $targetMode
        Run-FullHealthCheck
    }
    catch { $logConsole.Text = $_.Exception.Message }
})

$dnsBtn.Add_Click({
    $out = (& ipconfig.exe /flushdns 2>&1) -join "`r`n"
    Set-HeroVisual 'Ok' 'DNS 缓存已清理' '已刷新本机域名解析缓存'
    $logConsole.Text = $out.Trim()
})

$envCmdBtn.Add_Click({
    $p = if ($script:routeState -and $script:routeState.Port -gt 0) { $script:routeState.Port } else { 7897 }
    $cmdText = @"
`$env:HTTP_PROXY="http://127.0.0.1:$p"; `$env:HTTPS_PROXY="http://127.0.0.1:$p"; `$env:ALL_PROXY="http://127.0.0.1:$p"
"@
    [Windows.Clipboard]::SetText($cmdText.Trim())
    Set-HeroVisual 'Info' '已复制终端代理命令' "去 PowerShell 窗口粘贴回车，命令行工具即可走 $p 端口代理"
})

$copyBtn.Add_Click({
    $report = Format-RedactedDiagnosticReport $script:routeState $script:lastDiag $script:lastPlan $script:lastRouteRows
    [Windows.Clipboard]::SetText($report)
    Set-HeroVisual 'Info' '脱敏诊断报告已复制' '可直接粘贴发送以供排查（已自动脱敏 IP 与路径）'
})

function Invoke-QuickUrlProbe {
    if ($null -eq $script:routeState) { Run-FullHealthCheck; if ($null -eq $script:routeState) { return } }
    $targetUrl = $null
    try { $targetUrl = Normalize-QuickProbeUrl $quickUrlBox.Text }
    catch {
        $tb = Get-ToneBrushes 'Coral'
        $quickUrlBadge.Background = $tb.Bg; $quickUrlBadge.BorderBrush = $tb.Bd
        $quickUrlBadgeText.Foreground = $tb.Fg; $quickUrlBadgeText.Text = '网址无效'
        $quickUrlBadge.Visibility = [Windows.Visibility]::Visible
        $logConsole.Text = "[单址探针] $($_.Exception.Message)"
        return
    }
    Set-Busy $true
    try {
        $d = Get-ConnectionDiagnostic $script:routeState @() $targetUrl
        $r = $d.Results | Select-Object -First 1
        $pill = Get-ProbePillPresentation $r
        $tb = Get-ToneBrushes $pill.Tone
        $quickUrlBadge.Background = $tb.Bg; $quickUrlBadge.BorderBrush = $tb.Bd
        $quickUrlBadgeText.Foreground = $tb.Fg; $quickUrlBadgeText.Text = $pill.Text
        $quickUrlBadge.Visibility = [Windows.Visibility]::Visible
        $logConsole.Text = "[单址探针 · $($script:routeState.Current)] $targetUrl`r`n$($d.Message)"
    }
    catch {
        $tb = Get-ToneBrushes 'Coral'
        $quickUrlBadge.Background = $tb.Bg; $quickUrlBadge.BorderBrush = $tb.Bd
        $quickUrlBadgeText.Foreground = $tb.Fg; $quickUrlBadgeText.Text = '探测异常'
        $quickUrlBadge.Visibility = [Windows.Visibility]::Visible
        $logConsole.Text = "[单址探针失败] $($_.Exception.Message)"
    }
    finally { Set-Busy $false }
}

$quickUrlBox.Add_TextChanged({
    $quickUrlHint.Visibility = if ([string]::IsNullOrEmpty($quickUrlBox.Text)) { [Windows.Visibility]::Visible } else { [Windows.Visibility]::Collapsed }
})
$quickUrlBox.Add_KeyDown({
    param($s, $e)
    if ($e.Key -eq [Windows.Input.Key]::Return -and $quickUrlBtn.IsEnabled) {
        $e.Handled = $true
        Invoke-QuickUrlProbe
    }
})
$quickUrlBtn.Add_Click({ Invoke-QuickUrlProbe })

if ($Mode -eq 'RenderPreview') {
    Run-FullHealthCheck
    if ($ExpandDrawer) {
        Set-DrawerTab $DrawerTab -EnsureOpen
    }
    $logConsole.Text = ($logConsole.Text -replace '(\d+\.\d+)\.\d+\.\d+', '$1.*.*')

    $outer = $window.Content
    $w = 616
    $outer.Measure([Windows.Size]::new($w, [Double]::PositiveInfinity))
    $h = [int][Math]::Ceiling($outer.DesiredSize.Height)
    $outer.Arrange([Windows.Rect]::new(0, 0, $w, $h))
    $outer.UpdateLayout()

    $dv = [Windows.Media.DrawingVisual]::new()
    $dc = $dv.RenderOpen()
    $dc.DrawRectangle($conv.ConvertFromString('#06090F'), $null, [Windows.Rect]::new(0, 0, $w, $h))
    $vb = [Windows.Media.VisualBrush]::new($outer)
    $dc.DrawRectangle($vb, $null, [Windows.Rect]::new(0, 0, $w, $h))
    $dc.Close()

    $rtb = [Windows.Media.Imaging.RenderTargetBitmap]::new($w, $h, 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
    $rtb.Render($dv)
    $enc = [Windows.Media.Imaging.PngBitmapEncoder]::new()
    $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($rtb))
    $outFile = if ($PreviewOut) { $PreviewOut } else { Join-Path $PSScriptRoot '界面预览.png' }
    $fs = [IO.File]::Create($outFile)
    try { $enc.Save($fs) } finally { $fs.Dispose() }
    Write-Output $outFile
    return
}

$window.Add_ContentRendered({ Run-FullHealthCheck })
[void]$window.ShowDialog()
