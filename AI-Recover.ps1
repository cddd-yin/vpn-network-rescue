[CmdletBinding()]
param(
    [ValidateSet('Window', 'Status', 'Diagnose', 'Speedtest', 'Switch', 'AutoSwitch', 'ListApps', 'ScanApps', 'ImportApp', 'RemoveApp', 'InstallShortcut', 'RenderPreview')]
    [string]$Mode = 'Window',
    [string]$Group = '',
    [string]$Node = '',
    [string]$CustomUrl = '',
    [string]$AppPath = '',
    [string]$AppId = '',
    [string]$PreviewOut = '',
    [switch]$CleanAllGroupConns
)

$ErrorActionPreference = 'Stop'
$defaultGroupName = '良心云'
$clashConfig = Join-Path $env:APPDATA 'io.github.clash-verge-rev.clash-verge-rev\clash-verge.yaml'
$appsFile = Join-Path $PSScriptRoot 'apps.json'
$iconFile = Join-Path $PSScriptRoot 'app.ico'
$preferredNodes = @('🇸🇬新加坡专线03|BGP|流媒体', '🇯🇵日本专线03|BGP|流媒体')
$loopback = @('127.0.0.1', '::1', '::ffff:127.0.0.1')
$script:wpfWindow = $null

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
    if (!(Test-Path -LiteralPath $appsFile -PathType Leaf)) {
        $defaults = Get-DefaultApps
        Save-ManagedApps $defaults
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
        Save-ManagedApps $defaults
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
    $lnk.Description = 'VPN 网络急救台 · 支持导入软件与实时代理诊断'
    if (Test-Path -LiteralPath $iconFile) {
        $lnk.IconLocation = "$iconFile,0"
    }
    $lnk.WindowStyle = 7
    $lnk.Save()
    return $lnkPath
}

function Find-ClashPipe {
    if (!(Test-Path -LiteralPath $clashConfig -PathType Leaf)) {
        throw '找不到 Clash Verge 的运行配置。请先打开 Clash Verge 并启用当前订阅。'
    }
    $config = Get-Content -LiteralPath $clashConfig -Raw -Encoding UTF8
    $entry = [regex]::Match($config, '(?m)^external-controller-pipe:[ \t]*([^\r\n]+)')
    $path = $entry.Groups[1].Value.Trim().Trim([char]34, [char]39)
    $prefix = '\\.\pipe\'
    if (!$path.StartsWith($prefix) -or $path.Length -eq $prefix.Length) {
        throw '没有找到 Clash Verge 的本机控制接口。打开 Clash Verge 后再刷新。'
    }
    return $path.Substring($prefix.Length)
}

function Invoke-Clash([string]$PipeName, [string]$Method, [string]$Path, [string]$Body = '', [int]$ReadTimeoutMs = 3000) {
    $pipe = [IO.Pipes.NamedPipeClientStream]::new('.', $PipeName, [IO.Pipes.PipeDirection]::InOut, [IO.Pipes.PipeOptions]::Asynchronous)
    try {
        try { $pipe.Connect(1500) }
        catch { throw 'Clash Verge 内核没有响应。打开 Clash Verge 后再刷新。' }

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
                throw '读取 Clash Verge 本机接口超时。请稍后刷新。'
            }
            Invoke-UiPump
            Start-Sleep -Milliseconds 25
        }

        $response = $read.Result -split "`r`n`r`n", 2
        $statusLine = [regex]::Match($response[0], '^HTTP/1\.[01] (\d{3})')
        if (!$statusLine.Success) { throw 'Clash Verge 本机接口返回了无法识别的内容。' }
        $status = [int]$statusLine.Groups[1].Value
        if ($status -eq 404 -and $Method -eq 'DELETE') { return $false }
        if ($status -lt 200 -or $status -ge 300) { throw "Clash Verge 拒绝了本次操作（HTTP $status）。请刷新后重试。" }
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

function Test-ProcessMatchesApp($ProcInfo, $App) {
    if ($null -eq $ProcInfo) { return $false }
    if ($ProcInfo.Path) {
        foreach ($rawPfx in $App.PathPrefixes) {
            $pfx = Expand-PortablePath $rawPfx
            if ($pfx -and $ProcInfo.Path.StartsWith($pfx, [StringComparison]::OrdinalIgnoreCase)) {
                return $true
            }
        }
    }
    foreach ($pn in $App.ProcessNames) {
        if ($pn -in @('node', 'python', 'powershell', 'pwsh', 'cmd', 'conhost')) { continue }
        if ($ProcInfo.Name -ieq $pn) { return $true }
    }
    return $false
}

function Get-LiveNetworkSnapshot($State) {
    $allProcs = @{}
    foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) {
        $pPath = try { $p.Path } catch { '' }
        $allProcs[$p.Id] = [PSCustomObject]@{ Id = $p.Id; Name = $p.ProcessName; Path = [string]$pPath }
    }

    $portToPid = @{}
    if ($State -and $State.Port -gt 0) {
        Get-NetTCPConnection -RemotePort $State.Port -State Established -ErrorAction SilentlyContinue |
            Where-Object { $_.RemoteAddress -in $loopback } |
            ForEach-Object { $portToPid[[int]$_.LocalPort] = [int]$_.OwningProcess }
    }

    $conns = @()
    if ($State -and $State.Pipe) {
        try { $conns = @((Invoke-Clash $State.Pipe GET '/connections').connections) } catch { $conns = @() }
    }

    return [PSCustomObject]@{
        Procs     = $allProcs
        PortToPid = $portToPid
        Conns     = $conns
    }
}

function Get-AppLiveRecognition($App, $Snapshot, $State) {
    $matchedPids = [Collections.Generic.HashSet[int]]::new()
    foreach ($kv in $Snapshot.Procs.GetEnumerator()) {
        if (Test-ProcessMatchesApp $kv.Value $App) {
            [void]$matchedPids.Add($kv.Key)
        }
    }

    $proxyConns = 0
    $directConns = 0
    $connIds = [Collections.Generic.List[string]]::new()
    $hosts = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)

    foreach ($c in $Snapshot.Conns) {
        $m = $c.metadata
        $sp = [int]$m.sourcePort
        $ownerPid = if ($Snapshot.PortToPid.ContainsKey($sp)) { $Snapshot.PortToPid[$sp] } else { 0 }
        $hostStr = [string]$m.host

        $byPid = ($ownerPid -gt 0) -and $matchedPids.Contains($ownerPid)
        $byHost = (-not $byPid) -and (-not [string]::IsNullOrWhiteSpace($App.HostRegex)) -and ($hostStr -match $App.HostRegex)

        if ($byPid -or $byHost) {
            [void]$connIds.Add([string]$c.id)
            if ($hostStr) { [void]$hosts.Add($hostStr) }
            $isDirect = ($c.chains.Count -gt 0 -and $c.chains[0] -eq 'DIRECT')
            if ($isDirect) { $directConns++ } else { $proxyConns++ }
        }
    }

    $runText = if ($matchedPids.Count -gt 0) { "运行中 ($($matchedPids.Count))" } else { '未运行' }
    $vpnText = if ($proxyConns -gt 0 -and $directConns -gt 0) {
        "代理 $proxyConns · 直连 $directConns"
    } elseif ($proxyConns -gt 0) {
        "走代理 ($proxyConns 条)"
    } elseif ($directConns -gt 0) {
        "仅直连 ($directConns 条) !"
    } elseif ($matchedPids.Count -gt 0) {
        '空闲 / 未经代理'
    } else {
        '-'
    }

    $vpnTone = if ($vpnText -match '仅直连') { 'Warn' } elseif ($proxyConns -gt 0) { 'Ok' } else { 'Muted' }
    $hostArr = @($hosts)
    $domainPreview = if ($hostArr.Count -gt 0) {
        $first = $hostArr[0]
        if ($hostArr.Count -gt 1) { "$first 等 $($hostArr.Count) 个域名" } else { $first }
    } else {
        $App.ProbeUrl
    }

    return [PSCustomObject]@{
        AppId         = $App.Id
        Name          = $App.Name
        Enabled       = $App.Enabled
        RunningCount  = $matchedPids.Count
        RunStatus     = $runText
        ProxyConns    = $proxyConns
        DirectConns   = $directConns
        VpnStatus     = $vpnText
        VpnTone       = $vpnTone
        LiveDomains   = $hostArr
        DomainPreview = $domainPreview
        ConnectionIds = @($connIds)
    }
}

function Resolve-ImportedApp([string]$InputPath, $Snapshot = $null) {
    if (!(Test-Path -LiteralPath $InputPath)) {
        throw "找不到路径：$InputPath"
    }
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
            if ($linkArgs -match '([A-Za-z]:\\[^"]+\.exe)') {
                $exePath = $Matches[1]
            }
        }
        else {
            $exePath = $parsingPath
        }
    }
    elseif ($item.Extension -ieq '.exe') {
        $exePath = $item.FullName
        try {
            $ver = [Diagnostics.FileVersionInfo]::GetVersionInfo($exePath)
            if (-not [string]::IsNullOrWhiteSpace($ver.ProductName)) {
                $displayName = $ver.ProductName.Trim()
            }
        }
        catch { }
    }
    else {
        throw '仅支持导入 .exe 程序、.lnk 快捷方式或软件安装文件夹。'
    }

    if ($exePath -and (Test-Path -LiteralPath $exePath)) {
        [void]$procNames.Add([IO.Path]::GetFileNameWithoutExtension($exePath))
        $pfx = Get-SafeInstallPrefix $exePath
        if ($pfx) { [void]$pathPrefixes.Add($pfx) }
    }

    $searchKey = "$displayName $exePath $($procNames -join ' ') $($pathPrefixes -join ' ')"
    $matchedSig = $null
    foreach ($sig in $appSignatures) {
        if ($searchKey -match $sig.Match) {
            $matchedSig = $sig
            break
        }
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
            if ([string]::IsNullOrWhiteSpace($probeUrl)) {
                $probeUrl = "https://$($goodHosts[0])"
            }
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

    if ([string]::IsNullOrWhiteSpace($probeUrl)) {
        $probeUrl = 'https://www.google.com/generate_204'
    }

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
                        Source     = "实时走代理 $($live.ProxyConns) 条"
                        Path       = $pInfo.Path
                        App        = $resolved
                        Label      = "$($resolved.Name)  ·  实时走代理 $($live.ProxyConns) 条  ($($resolved.ProbeUrl))"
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
                        Source     = '桌面快捷方式识别'
                        Path       = $lnk.FullName
                        App        = $resolved
                        Label      = "$($resolved.Name)  ·  桌面快捷方式  ($($resolved.ProbeUrl))"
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
        0 { '★ 首选 · ' }
        1 { '☆ 备用 · ' }
        default { '' }
    }
    $suffix = if ($null -ne $DelayMs) {
        if ($DelayMs -gt 0) { "   [$DelayMs ms]" } else { '   [超时]' }
    } elseif ($Name -match '香港') {
        '   (地区可能受限)'
    } else {
        ''
    }
    return "$prefix$Name$suffix"
}

function Resolve-TargetGroup($Entries, [string]$ClashMode, [string]$RequestedGroup) {
    $selectors = @($Entries | Where-Object { $_.Value.type -eq 'Selector' } | Select-Object -ExpandProperty Name)
    if ($selectors.Count -eq 0) { throw '当前订阅里没有可切换的代理组（Selector）。' }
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
        Port            = $proxyPort
        TunEnabled      = $tunEnabled
        SysProxyEnabled = $sysProxy.Enabled
        SysProxyServer  = $sysProxy.Server
        Items           = @($items | Sort-Object Rank, SortDelay, Name)
    }
}

function Invoke-GroupSpeedtest($State) {
    $testUrl = [Uri]::EscapeDataString('https://www.gstatic.com/generate_204')
    $path = "/group/$([Uri]::EscapeDataString($State.Group))/delay?url=$testUrl&timeout=3500"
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

function Test-SingleEndpoint($Client, [string]$AppId, [string]$Name, [string]$Method, [string]$Url, [string]$JsonBody = '') {
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $request = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::new($Method), $Url)
    $request.Headers.TryAddWithoutValidation('User-Agent', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) VPN-Recover/3.0') | Out-Null
    if (-not [string]::IsNullOrEmpty($JsonBody)) {
        $request.Content = [Net.Http.StringContent]::new($JsonBody, [Text.Encoding]::UTF8, 'application/json')
    }
    $status = $null
    $result = 'Unknown'
    try {
        $task = $Client.SendAsync($request, [Net.Http.HttpCompletionOption]::ResponseHeadersRead)
        while (!$task.IsCompleted) { Invoke-UiPump; Start-Sleep -Milliseconds 30 }
        $reply = $task.GetAwaiter().GetResult()
        try { $status = [int]$reply.StatusCode }
        finally { $reply.Dispose() }
        $result = switch ($status) {
            407 { 'ProxyUnavailable' }
            451 { 'RegionBlocked' }
            400 { if ($AppId -eq 'antigravity' -or $Url -match 'cloudcode-pa\.googleapis\.com') { 'RegionBlocked' } else { 'HttpResponse' } }
            default { 'HttpResponse' }
        }
    }
    catch [OperationCanceledException] { $result = 'Timeout' }
    catch [Exception] {
        if ($_.Exception.InnerException -is [OperationCanceledException]) { $result = 'Timeout' }
        else { $result = 'ConnectionFailed' }
    }
    finally { $request.Dispose() }

    $elapsed = $watch.ElapsedMilliseconds
    $summary = switch ($result) {
        'HttpResponse' { "正常 · HTTP $status ($elapsed ms)" }
        'RegionBlocked' { "地区受限 · HTTP $status ($elapsed ms)" }
        'Timeout' { "超时 ($elapsed ms)" }
        'ConnectionFailed' { "TLS/连接失败 ($elapsed ms)" }
        'ProxyUnavailable' { '本地代理不可用' }
    }
    return [PSCustomObject]@{
        AppId      = $AppId
        Name       = $Name
        Url        = $Url
        Result     = $result
        HttpStatus = $status
        ElapsedMs  = $elapsed
        Summary    = $summary
    }
}

function Get-ConnectionDiagnostic($State, $AppsToTest = $null, [string]$ExtraUrl = '', [switch]$IncludeTrace) {
    if ($null -eq $AppsToTest) {
        $AppsToTest = @(Load-ManagedApps | Where-Object { $_.Enabled })
    }
    if ($State.Port -lt 1 -or $State.Port -gt 65535) {
        return [PSCustomObject]@{
            Mode = $State.Mode; Group = $State.Group; Current = $State.Current; Port = $State.Port
            ExitTrace = $null; Results = @(); AllOk = $false
            Message = 'Clash 的本地 HTTP 代理端口无效，请检查混合端口设置。'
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
            $cacheKey = "$($app.ProbeMethod)|$($app.ProbeUrl)|$($app.ProbeBody)"
            if ($urlCache.ContainsKey($cacheKey)) {
                $cached = $urlCache[$cacheKey]
                $results += [PSCustomObject]@{
                    AppId = $app.Id; Name = $app.Name; Url = $app.ProbeUrl
                    Result = $cached.Result; HttpStatus = $cached.HttpStatus
                    ElapsedMs = $cached.ElapsedMs; Summary = $cached.Summary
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
            if ($u -notmatch '^https?://') { $u = "https://$u" }
            $results += Test-SingleEndpoint $client 'custom' "附加探测($u)" 'GET' $u ''
        }
        if ($IncludeTrace) {
            $trace = Get-ExitTrace $client
        }
    }
    finally { $client.Dispose() }

    $lines = foreach ($r in $results) { "$($r.Name)：$($r.Summary)" }
    if ($trace) {
        $lines += "出口地区：$($trace.Loc) / $($trace.Colo)  ($($trace.Ip))"
    }
    if (-not $State.SysProxyEnabled -and -not $State.TunEnabled) {
        $lines += '警告：系统代理与 TUN 模式均未开启，未配置环境变量的软件将直连超时！'
    }

    $hasBlock = @($results | Where-Object Result -EQ 'RegionBlocked').Count -gt 0
    $hasFail = @($results | Where-Object Result -In 'Timeout', 'ConnectionFailed', 'ProxyUnavailable').Count -gt 0
    $advice = if ($hasBlock) {
        '建议：当前节点对部分已纳管软件地区受限，请点「智能选优」自动找全部解锁的最快节点。'
    } elseif ($hasFail) {
        '建议：部分软件探测超时或 TLS 断开，可点「仅重连」清旧连接，或点「智能选优」换线。'
    } else {
        '所有已勾选软件的探测目标 HTTPS/TLS 均正常；若某软件列表显示「仅直连」，请开启 TUN 或为其配置代理。'
    }

    return [PSCustomObject]@{
        Mode      = $State.Mode
        Group     = $State.Group
        Current   = $State.Current
        Port      = $State.Port
        ExitTrace = $trace
        Results   = $results
        AllOk     = (-not $hasBlock -and -not $hasFail)
        Message   = ($lines -join "`r`n") + "`r`n" + $advice
    }
}

function Select-RouteChoice($State, [string]$Previous) {
    if ($Previous -and $Previous -cin @($State.Items.Name)) { return $Previous }
    $alternate = $State.Items | Where-Object {
        $_.Rank -lt $preferredNodes.Count -and $_.Name -cne $State.Current
    } | Select-Object -First 1
    if ($alternate) { return $alternate.Name }
    if ($State.Current -cin @($State.Items.Name)) { return $State.Current }
}

function Set-Route($State, [string]$TargetNode, [bool]$CleanAll = $true, $EnabledApps = $null) {
    $groupPath = '/proxies/' + [Uri]::EscapeDataString($State.Group)
    $route = $State.Items | Where-Object Name -CEQ $TargetNode | Select-Object -First 1
    if (!$route) { throw '这条线路已不在当前代理组。请刷新后重新选择。' }

    $didChange = $State.Current -cne $TargetNode
    if ($didChange -and $route.ReconnectOnly) { throw '这条线路是嵌套代理组，仅在当前选中时可重连。' }
    if ($didChange) {
        $body = @{ name = $TargetNode } | ConvertTo-Json -Compress
        Invoke-Clash $State.Pipe PUT $groupPath $body | Out-Null
        $group = Invoke-Clash $State.Pipe GET $groupPath
        if ($group.now -cne $TargetNode) { throw '节点选择未生效。请刷新后重试。' }
    }

    $summary = if ($didChange) { "已在「$($State.Group)」切换到 $TargetNode。" } else { "继续使用「$($State.Group)」当前节点 $TargetNode。" }
    $closedTotal = 0

    try {
        if ($CleanAll) {
            $connections = (Invoke-Clash $State.Pipe GET '/connections').connections
            foreach ($connection in $connections) {
                if ($State.Group -cnotin $connection.chains -or $connection.id -notmatch '^[0-9a-f-]{36}$') { continue }
                if ($didChange -and $TargetNode -cin $connection.chains) { continue }
                if (Invoke-Clash $State.Pipe DELETE ("/connections/" + $connection.id)) { $closedTotal++ }
            }
        }
        else {
            if ($null -eq $EnabledApps) { $EnabledApps = @(Load-ManagedApps | Where-Object { $_.Enabled }) }
            $snap = Get-LiveNetworkSnapshot $State
            $targetIds = [Collections.Generic.HashSet[string]]::new()
            foreach ($app in $EnabledApps) {
                $rec = Get-AppLiveRecognition $app $snap $State
                foreach ($cid in $rec.ConnectionIds) { [void]$targetIds.Add($cid) }
            }
            foreach ($cid in $targetIds) {
                if ($cid -match '^[0-9a-f-]{36}$' -and (Invoke-Clash $State.Pipe DELETE ("/connections/" + $cid))) {
                    $closedTotal++
                }
            }
        }
    }
    catch {
        return "$summary`r`n已关闭 $closedTotal 条旧连接（部分连接已自然结束）。回对应软件重试即可。"
    }

    $scopeTxt = if ($CleanAll) { '全组' } else { '已勾选软件' }
    if ($closedTotal -eq 0) {
        return "$summary`r`n未发现需要关闭的${scopeTxt}旧连接。回对应软件重试即可。"
    }
    return "$summary`r`n已关闭 $closedTotal 条${scopeTxt}旧连接，相关软件将立即走新连接。"
}

function Invoke-AutoSelectBest($State, $AppsToTest, [bool]$CleanAll = $true, [scriptblock]$OnProgress = $null) {
    $groupPath = '/proxies/' + [Uri]::EscapeDataString($State.Group)
    if ($OnProgress) { & $OnProgress "第 1 步：正在并发测速「$($State.Group)」全部节点..." }
    $tested = Invoke-GroupSpeedtest $State

    $candidates = @($tested.Items | Where-Object {
        $_.DelayMs -gt 0 -and -not $_.ReconnectOnly -and $_.Name -notmatch '香港'
    } | Sort-Object SortDelay | Select-Object -First 5)

    if ($candidates.Count -eq 0) {
        throw '测速未发现可用的非香港节点，请检查网络或 Clash 订阅。'
    }

    $original = $State.Current
    foreach ($cand in $candidates) {
        if ($OnProgress) { & $OnProgress "第 2 步：正在按勾选软件验证 $($cand.Name) ($($cand.DelayMs) ms)..." }
        $body = @{ name = $cand.Name } | ConvertTo-Json -Compress
        Invoke-Clash $tested.Pipe PUT $groupPath $body | Out-Null
        $diag = Get-ConnectionDiagnostic $tested $AppsToTest '' -IncludeTrace
        if ($diag.AllOk) {
            $switchMsg = Set-Route $tested $cand.Name $CleanAll $AppsToTest
            return [PSCustomObject]@{
                Success    = $true
                Selected   = $cand.Name
                DelayMs    = $cand.DelayMs
                Diagnostic = $diag
                Message    = "智能选优成功：$($cand.Name) ($($cand.DelayMs) ms)`r`n$($diag.Message)`r`n$switchMsg"
            }
        }
    }

    $restoreBody = @{ name = $original } | ConvertTo-Json -Compress
    Invoke-Clash $tested.Pipe PUT $groupPath $restoreBody | Out-Null
    throw '前 5 个低延迟节点均未通过全部勾选软件的连通/解锁校验，已恢复原线路。'
}

function Set-ClashMode($State, [string]$NewMode) {
    $body = @{ mode = $NewMode } | ConvertTo-Json -Compress
    Invoke-Clash $State.Pipe PATCH '/configs' $body | Out-Null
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
    $apps = Load-ManagedApps
    $appStats = @(foreach ($a in $apps) { Get-AppLiveRecognition $a $snap $state })
    [PSCustomObject]@{
        Mode            = $state.Mode
        Group           = $state.Group
        Selectors       = $state.Selectors
        Current         = $state.Current
        Port            = $state.Port
        TunEnabled      = $state.TunEnabled
        SysProxyEnabled = $state.SysProxyEnabled
        ManagedApps     = $appStats
    } | ConvertTo-Json -Depth 4
    return
}
if ($Mode -eq 'Speedtest') {
    $tested = Invoke-GroupSpeedtest (Get-RouteState $Group)
    $tested.Items | Select-Object Name, DelayMs, Label | ConvertTo-Json -Depth 3
    return
}
if ($Mode -eq 'Diagnose') {
    $state = Get-RouteState $Group
    $enabledApps = @(Load-ManagedApps | Where-Object { $_.Enabled })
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

# ======================== WPF 暗色信号控制台界面 ========================
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

if (-not ('Win32DwmHelper' -as [type])) {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class Win32DwmHelper {
    [DllImport("dwmapi.dll", PreserveSig = true)]
    public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int attrValue, int attrSize);
    public static void EnableDarkTitleBar(IntPtr hwnd) {
        if (hwnd == IntPtr.Zero) return;
        int dark = 1;
        DwmSetWindowAttribute(hwnd, 20, ref dark, sizeof(int));
        DwmSetWindowAttribute(hwnd, 19, ref dark, sizeof(int));
    }
}
"@
}

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="VPN 网络急救台 · 隧道诊断与软件级流量识别"
        Width="860" Height="668" MinWidth="780" MinHeight="580"
        WindowStartupLocation="CenterScreen"
        Background="#0F141B" Foreground="#F1F5F9"
        FontFamily="Microsoft YaHei UI" FontSize="13"
        AllowDrop="True" SnapsToDevicePixels="True" UseLayoutRounding="True">
    <Window.Resources>
        <!-- Primary Action Button (Signal Sky) -->
        <Style x:Key="BtnPrimary" TargetType="Button">
            <Setter Property="Background" Value="#0EA5E9"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="BorderBrush" Value="#38BDF8"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Padding" Value="14,6"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="6" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#0284C7"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#0369A1"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="bd" Property="Background" Value="#1E293B"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#263142"/>
                                <Setter Property="Foreground" Value="#475569"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Emerald Reconnect Button -->
        <Style x:Key="BtnEmerald" TargetType="Button" BasedOn="{StaticResource BtnPrimary}">
            <Setter Property="Background" Value="#065F46"/>
            <Setter Property="BorderBrush" Value="#10B981"/>
            <Setter Property="Foreground" Value="#ECFDF5"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="6" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#047857"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#064E3B"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="bd" Property="Background" Value="#1E293B"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#263142"/>
                                <Setter Property="Foreground" Value="#475569"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Secondary Surface Button -->
        <Style x:Key="BtnSecondary" TargetType="Button">
            <Setter Property="Background" Value="#1E2736"/>
            <Setter Property="Foreground" Value="#E2E8F0"/>
            <Setter Property="BorderBrush" Value="#2E3B4E"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="12,6"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="6" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#283548"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#3E5069"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#161D27"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter Property="Foreground" Value="#475569"/>
                                <Setter TargetName="bd" Property="Background" Value="#141A23"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#1F2937"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Quiet Ghost Utility Button -->
        <Style x:Key="BtnGhost" TargetType="Button" BasedOn="{StaticResource BtnSecondary}">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="BorderBrush" Value="#263142"/>
            <Setter Property="Foreground" Value="#94A3B8"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="Padding" Value="10,4"/>
        </Style>

        <!-- Dark ComboBox & ComboBoxItem -->
        <Style TargetType="ComboBoxItem">
            <Setter Property="Background" Value="#161D27"/>
            <Setter Property="Foreground" Value="#E2E8F0"/>
            <Setter Property="Padding" Value="10,6"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBoxItem">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}">
                            <ContentPresenter/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsHighlighted" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#243247"/>
                                <Setter Property="Foreground" Value="#38BDF8"/>
                            </Trigger>
                            <Trigger Property="IsSelected" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#1E293B"/>
                                <Setter Property="FontWeight" Value="SemiBold"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="DarkCombo" TargetType="ComboBox">
            <Setter Property="Background" Value="#0B0F14"/>
            <Setter Property="Foreground" Value="#F1F5F9"/>
            <Setter Property="BorderBrush" Value="#283548"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="10,6"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBox">
                        <Grid>
                            <ToggleButton x:Name="ToggleButton" Focusable="False"
                                          IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}"
                                          ClickMode="Press" Cursor="Hand">
                                <ToggleButton.Template>
                                    <ControlTemplate TargetType="ToggleButton">
                                        <Border x:Name="bd" Background="#0B0F14" BorderBrush="#283548" BorderThickness="1" CornerRadius="6">
                                            <Grid>
                                                <Grid.ColumnDefinitions>
                                                    <ColumnDefinition Width="*"/>
                                                    <ColumnDefinition Width="28"/>
                                                </Grid.ColumnDefinitions>
                                                <Path Grid.Column="1" Data="M 0 0 L 4 4 L 8 0 Z" Fill="#94A3B8"
                                                      HorizontalAlignment="Center" VerticalAlignment="Center"/>
                                            </Grid>
                                        </Border>
                                        <ControlTemplate.Triggers>
                                            <Trigger Property="IsMouseOver" Value="True">
                                                <Setter TargetName="bd" Property="BorderBrush" Value="#3E5069"/>
                                            </Trigger>
                                        </ControlTemplate.Triggers>
                                    </ControlTemplate>
                                </ToggleButton.Template>
                            </ToggleButton>
                            <ContentPresenter x:Name="ContentSite" IsHitTestVisible="False"
                                              Content="{TemplateBinding SelectionBoxItem}"
                                              ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}"
                                              Margin="10,0,28,0" VerticalAlignment="Center" HorizontalAlignment="Left"/>
                            <Popup x:Name="Popup" Placement="Bottom" IsOpen="{TemplateBinding IsDropDownOpen}"
                                   AllowsTransparency="True" Focusable="False" PopupAnimation="Fade">
                                <Border x:Name="DropDownBorder" Background="#161D27" BorderBrush="#334155" BorderThickness="1"
                                        CornerRadius="6" Margin="0,4,0,0"
                                        MinWidth="{TemplateBinding ActualWidth}" MaxHeight="320">
                                    <ScrollViewer Margin="2" SnapsToDevicePixels="True">
                                        <StackPanel IsItemsHost="True" KeyboardNavigation.DirectionalNavigation="Contained"/>
                                    </ScrollViewer>
                                </Border>
                            </Popup>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Dark CheckBox -->
        <Style TargetType="CheckBox">
            <Setter Property="Foreground" Value="#94A3B8"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="CheckBox">
                        <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                            <Border x:Name="box" Width="16" Height="16" CornerRadius="4"
                                    Background="#0B0F14" BorderBrush="#334155" BorderThickness="1">
                                <Path x:Name="mark" Data="M 2.5,8 L 6,11.5 L 13,4" Stroke="#FFFFFF" StrokeThickness="1.8"
                                      StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round" Visibility="Collapsed"/>
                            </Border>
                            <ContentPresenter x:Name="cp" Margin="7,0,0,0" VerticalAlignment="Center" RecognizesAccessKey="True"/>
                        </StackPanel>
                        <ControlTemplate.Triggers>
                            <Trigger Property="HasContent" Value="False">
                                <Setter TargetName="cp" Property="Margin" Value="0"/>
                            </Trigger>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="box" Property="BorderBrush" Value="#38BDF8"/>
                            </Trigger>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="box" Property="Background" Value="#0EA5E9"/>
                                <Setter TargetName="box" Property="BorderBrush" Value="#38BDF8"/>
                                <Setter TargetName="mark" Property="Visibility" Value="Visible"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Dark TextBox -->
        <Style x:Key="DarkInput" TargetType="TextBox">
            <Setter Property="Background" Value="#0B0F14"/>
            <Setter Property="Foreground" Value="#E2E8F0"/>
            <Setter Property="CaretBrush" Value="#38BDF8"/>
            <Setter Property="BorderBrush" Value="#263142"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="8,5"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="TextBox">
                        <Border x:Name="bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="6">
                            <ScrollViewer x:Name="PART_ContentHost" Margin="2,0"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsKeyboardFocused" Value="True">
                                <Setter TargetName="bd" Property="BorderBrush" Value="#0EA5E9"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Grid Margin="18,16,18,16">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- 1. Top Telemetry Header -->
        <Grid Grid.Row="0" Margin="0,0,0,14">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <Border Width="34" Height="34" CornerRadius="8" Background="#132333" BorderBrush="#1E3A5F" BorderThickness="1" Margin="0,0,12,0">
                    <Path Data="M 4,18 L 10,18 L 13,10 L 18,24 L 21,16 L 28,16" Stroke="#34D399" StrokeThickness="2.2"
                          StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round" VerticalAlignment="Center" HorizontalAlignment="Center"/>
                </Border>
                <StackPanel VerticalAlignment="Center">
                    <TextBlock Text="VPN 网络急救台" FontSize="18" FontWeight="SemiBold" Foreground="#F8FAFC"/>
                    <TextBlock Text="Clash / Mihomo 隧道切换 · 软件级代理流量识别与连通诊断" FontSize="11.5" Foreground="#64748B" Margin="0,1,0,0"/>
                </StackPanel>
            </StackPanel>

            <!-- Telemetry Pills -->
            <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
                <Border Background="#161D27" BorderBrush="#263142" BorderThickness="1" CornerRadius="6" Padding="10,5" Margin="0,0,8,0">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <Ellipse x:Name="SysProxyDot" Width="7" Height="7" Fill="#10B981" Margin="0,0,6,0"/>
                        <TextBlock x:Name="SysProxyText" Text="系统代理: 7897" FontSize="12" Foreground="#CBD5E1" FontFamily="Microsoft YaHei UI, Consolas"/>
                    </StackPanel>
                </Border>
                <Border Background="#161D27" BorderBrush="#263142" BorderThickness="1" CornerRadius="6" Padding="10,5" Margin="0,0,8,0">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <Ellipse x:Name="TunDot" Width="7" Height="7" Fill="#64748B" Margin="0,0,6,0"/>
                        <TextBlock x:Name="TunText" Text="TUN: 关" FontSize="12" Foreground="#94A3B8"/>
                    </StackPanel>
                </Border>
                <Border Background="#161D27" BorderBrush="#263142" BorderThickness="1" CornerRadius="6" Padding="10,5">
                    <TextBlock x:Name="ActiveConnText" Text="活跃隧道: 0 条" FontSize="12" Foreground="#38BDF8" FontWeight="SemiBold"/>
                </Border>
            </StackPanel>
        </Grid>

        <!-- 2. Focal Point: Route & Rescue Switchboard Card -->
        <Border Grid.Row="1" Background="#161D27" BorderBrush="#263142" BorderThickness="1" CornerRadius="10" Padding="14,12" Margin="0,0,0,12">
            <StackPanel>
                <Grid Margin="0,0,0,10">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="156"/>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <TextBlock Text="代理策略组" Foreground="#94A3B8" VerticalAlignment="Center" FontSize="12" Margin="0,0,8,0"/>
                    <ComboBox x:Name="GroupCombo" Grid.Column="1" Style="{StaticResource DarkCombo}" Height="30"/>
                    <TextBlock x:Name="CurrentRouteText" Grid.Column="2" Text="正在读取 Clash 当前线路..."
                               Foreground="#E2E8F0" FontWeight="SemiBold" VerticalAlignment="Center" Margin="14,0,10,0" TextTrimming="CharacterEllipsis"/>
                    <Button x:Name="ModeBtn" Grid.Column="3" Content="切为全局" Style="{StaticResource BtnGhost}" Height="28"/>
                </Grid>

                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <ComboBox x:Name="NodesCombo" Grid.Column="0" Style="{StaticResource DarkCombo}" Height="34" Margin="0,0,10,0"/>
                    <Button x:Name="AutoBtn" Grid.Column="1" Content="⚡ 智能选优" Style="{StaticResource BtnPrimary}" Height="34" Margin="0,0,8,0"/>
                    <Button x:Name="SwitchBtn" Grid.Column="2" Content="切换并重连" Style="{StaticResource BtnEmerald}" Height="34" MinWidth="104" Margin="0,0,8,0" IsEnabled="False"/>
                    <Button x:Name="SpeedBtn" Grid.Column="3" Content="全组测速" Style="{StaticResource BtnSecondary}" Height="34" Margin="0,0,8,0"/>
                    <Button x:Name="CheckBtn" Grid.Column="4" Content="检测勾选软件" Style="{StaticResource BtnSecondary}" Height="34"/>
                </Grid>
            </StackPanel>
        </Border>

        <!-- 3. Managed Apps Live Matrix Card -->
        <Border Grid.Row="2" Background="#161D27" BorderBrush="#263142" BorderThickness="1" CornerRadius="10" Padding="14,12" Margin="0,0,0,12">
            <Grid>
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="*"/>
                </Grid.RowDefinitions>

                <Grid Grid.Row="0" Margin="0,0,0,10">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <TextBlock Text="已纳管软件矩阵" FontSize="13.5" FontWeight="SemiBold" Foreground="#F1F5F9" Margin="0,0,10,0"/>
                        <TextBlock Text="支持直接拖入桌面快捷方式 (.lnk) 或 .exe 自动识别子进程与域名" FontSize="11.5" Foreground="#64748B" VerticalAlignment="Center"/>
                    </StackPanel>
                    <StackPanel Grid.Column="1" Orientation="Horizontal">
                        <Button x:Name="ImportBtn" Content="+ 导入软件" Style="{StaticResource BtnSecondary}" FontSize="12" Padding="10,4" Margin="0,0,6,0"/>
                        <Button x:Name="ScanBtn" Content="扫描识别" Style="{StaticResource BtnSecondary}" FontSize="12" Padding="10,4" Margin="0,0,6,0"/>
                        <Button x:Name="EditUrlBtn" Content="改探测地址" Style="{StaticResource BtnGhost}" Margin="0,0,6,0"/>
                        <Button x:Name="RemoveAppBtn" Content="移除" Style="{StaticResource BtnGhost}"/>
                    </StackPanel>
                </Grid>

                <Border Grid.Row="1" Background="#111720" BorderBrush="#1F2937" BorderThickness="1" CornerRadius="6">
                    <ListView x:Name="AppListView" Background="Transparent" BorderThickness="0" Foreground="#E2E8F0"
                              SelectionMode="Single" AllowDrop="True" ScrollViewer.HorizontalScrollBarVisibility="Disabled">
                        <ListView.Resources>
                            <Style TargetType="GridViewColumnHeader">
                                <Setter Property="Foreground" Value="#94A3B8"/>
                                <Setter Property="FontSize" Value="11.5"/>
                                <Setter Property="FontWeight" Value="SemiBold"/>
                                <Setter Property="HorizontalContentAlignment" Value="Left"/>
                                <Setter Property="Template">
                                    <Setter.Value>
                                        <ControlTemplate TargetType="GridViewColumnHeader">
                                            <Border Background="#0D1219" BorderBrush="#1E293B" BorderThickness="0,0,0,1" Padding="10,7">
                                                <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/>
                                            </Border>
                                        </ControlTemplate>
                                    </Setter.Value>
                                </Setter>
                            </Style>
                            <Style TargetType="ListViewItem">
                                <Setter Property="Background" Value="Transparent"/>
                                <Setter Property="BorderBrush" Value="#18202C"/>
                                <Setter Property="BorderThickness" Value="0,0,0,1"/>
                                <Setter Property="Padding" Value="4,6"/>
                                <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
                                <Style.Triggers>
                                    <Trigger Property="IsMouseOver" Value="True">
                                        <Setter Property="Background" Value="#192230"/>
                                    </Trigger>
                                    <Trigger Property="IsSelected" Value="True">
                                        <Setter Property="Background" Value="#1E293B"/>
                                        <Setter Property="Foreground" Value="#F8FAFC"/>
                                    </Trigger>
                                </Style.Triggers>
                            </Style>
                        </ListView.Resources>
                        <ListView.View>
                            <GridView>
                                <GridViewColumn Header="启用" Width="48">
                                    <GridViewColumn.CellTemplate>
                                        <DataTemplate>
                                            <CheckBox IsChecked="{Binding Enabled, Mode=TwoWay}" HorizontalAlignment="Center" VerticalAlignment="Center" Tag="{Binding AppId}"/>
                                        </DataTemplate>
                                    </GridViewColumn.CellTemplate>
                                </GridViewColumn>
                                <GridViewColumn Header="软件名称" Width="145">
                                    <GridViewColumn.CellTemplate>
                                        <DataTemplate>
                                            <TextBlock Text="{Binding Name}" FontWeight="SemiBold" Foreground="#F1F5F9" TextTrimming="CharacterEllipsis"/>
                                        </DataTemplate>
                                    </GridViewColumn.CellTemplate>
                                </GridViewColumn>
                                <GridViewColumn Header="进程状态" Width="96">
                                    <GridViewColumn.CellTemplate>
                                        <DataTemplate>
                                            <TextBlock Text="{Binding RunStatus}" Foreground="{Binding RunColor}"/>
                                        </DataTemplate>
                                    </GridViewColumn.CellTemplate>
                                </GridViewColumn>
                                <GridViewColumn Header="VPN 流量识别" Width="136">
                                    <GridViewColumn.CellTemplate>
                                        <DataTemplate>
                                            <TextBlock Text="{Binding VpnStatus}" Foreground="{Binding VpnColor}" FontWeight="SemiBold"/>
                                        </DataTemplate>
                                    </GridViewColumn.CellTemplate>
                                </GridViewColumn>
                                <GridViewColumn Header="连通探测" Width="168">
                                    <GridViewColumn.CellTemplate>
                                        <DataTemplate>
                                            <TextBlock Text="{Binding ProbeText}" Foreground="{Binding ProbeColor}" TextTrimming="CharacterEllipsis"/>
                                        </DataTemplate>
                                    </GridViewColumn.CellTemplate>
                                </GridViewColumn>
                                <GridViewColumn Header="实时域名 / 探测目标" Width="210">
                                    <GridViewColumn.CellTemplate>
                                        <DataTemplate>
                                            <TextBlock Text="{Binding DomainPreview}" Foreground="#94A3B8" FontFamily="Consolas, Microsoft YaHei UI" FontSize="11.5" TextTrimming="CharacterEllipsis"/>
                                        </DataTemplate>
                                    </GridViewColumn.CellTemplate>
                                </GridViewColumn>
                            </GridView>
                        </ListView.View>
                    </ListView>
                </Border>
            </Grid>
        </Border>

        <!-- 4. Footer Utility Strip & Diagnostic Console -->
        <StackPanel Grid.Row="3">
            <Grid Margin="0,0,0,8">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="Auto"/>
                    <ColumnDefinition Width="Auto"/>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <CheckBox x:Name="CleanAllCheck" Content="重连清全组连接" IsChecked="True" Foreground="#94A3B8"
                          VerticalAlignment="Center" Margin="0,0,14,0" ToolTip="取消勾选则仅精准断开上方勾选软件的连接"/>
                <TextBlock Grid.Column="1" Text="附加探测 URL:" Foreground="#64748B" FontSize="12" VerticalAlignment="Center" Margin="0,0,6,0"/>
                <TextBox x:Name="CustomUrlBox" Grid.Column="2" Style="{StaticResource DarkInput}" Height="27" Margin="0,0,12,0"
                         ToolTip="可输入任意临时网址（如 huggingface.co）随检测一并验证"/>
                <StackPanel Grid.Column="3" Orientation="Horizontal">
                    <Button x:Name="RefreshBtn" Content="刷新" Style="{StaticResource BtnGhost}" Margin="0,0,6,0"/>
                    <Button x:Name="DnsBtn" Content="清 DNS" Style="{StaticResource BtnGhost}" Margin="0,0,6,0"/>
                    <Button x:Name="EnvCmdBtn" Content="复制终端代理" Style="{StaticResource BtnGhost}" Margin="0,0,6,0"/>
                    <Button x:Name="CopyBtn" Content="复制诊断" Style="{StaticResource BtnGhost}"/>
                </StackPanel>
            </Grid>

            <Border Background="#0B0F14" BorderBrush="#1E2937" BorderThickness="1" CornerRadius="8" Padding="10,8" Height="106">
                <ScrollViewer VerticalScrollBarVisibility="Auto">
                    <TextBox x:Name="LogConsole" Background="Transparent" BorderThickness="0" Foreground="#CBD5E1"
                             FontFamily="Consolas, Microsoft YaHei UI" FontSize="12" IsReadOnly="True" TextWrapping="Wrap"/>
                </ScrollViewer>
            </Border>
        </StackPanel>
    </Grid>
</Window>
'@

$reader = [System.Xml.XmlNodeReader]::new($xaml)
$window = [Windows.Markup.XamlReader]::Load($reader)
$script:wpfWindow = $window

if (Test-Path -LiteralPath $iconFile) {
    $window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri]::new($iconFile))
}
$window.Add_SourceInitialized({
    $hwnd = ([Windows.Interop.WindowInteropHelper]::new($window)).Handle
    [Win32DwmHelper]::EnableDarkTitleBar($hwnd)
})

# Bind named controls
$sysProxyDot      = $window.FindName('SysProxyDot')
$sysProxyText     = $window.FindName('SysProxyText')
$tunDot           = $window.FindName('TunDot')
$tunText          = $window.FindName('TunText')
$activeConnText   = $window.FindName('ActiveConnText')
$groupCombo       = $window.FindName('GroupCombo')
$currentRouteText = $window.FindName('CurrentRouteText')
$modeBtn          = $window.FindName('ModeBtn')
$nodesCombo       = $window.FindName('NodesCombo')
$autoBtn          = $window.FindName('AutoBtn')
$switchBtn        = $window.FindName('SwitchBtn')
$speedBtn         = $window.FindName('SpeedBtn')
$checkBtn         = $window.FindName('CheckBtn')
$importBtn        = $window.FindName('ImportBtn')
$scanBtn          = $window.FindName('ScanBtn')
$editUrlBtn       = $window.FindName('EditUrlBtn')
$removeAppBtn     = $window.FindName('RemoveAppBtn')
$appListView      = $window.FindName('AppListView')
$cleanAllCheck    = $window.FindName('CleanAllCheck')
$customUrlBox     = $window.FindName('CustomUrlBox')
$refreshBtn       = $window.FindName('RefreshBtn')
$dnsBtn           = $window.FindName('DnsBtn')
$envCmdBtn        = $window.FindName('EnvCmdBtn')
$copyBtn          = $window.FindName('CopyBtn')
$logConsole       = $window.FindName('LogConsole')

$brushEmerald = [Windows.Media.BrushConverter]::new().ConvertFromString('#34D399')
$brushSky     = [Windows.Media.BrushConverter]::new().ConvertFromString('#38BDF8')
$brushAmber   = [Windows.Media.BrushConverter]::new().ConvertFromString('#FBBF24')
$brushRed     = [Windows.Media.BrushConverter]::new().ConvertFromString('#F87171')
$brushMuted   = [Windows.Media.BrushConverter]::new().ConvertFromString('#64748B')
$brushSubtle  = [Windows.Media.BrushConverter]::new().ConvertFromString('#94A3B8')

$script:switchAllowed = $false
$script:routeState = $null
$script:managedApps = @(Load-ManagedApps)
$script:probeResults = @{}
$script:lastDiagText = ''
$script:updatingUi = $false

function Set-Busy([bool]$Busy) {
    $window.Cursor = if ($Busy) { [Windows.Input.Cursors]::Wait } else { [Windows.Input.Cursors]::Arrow }
    foreach ($ctrl in @($autoBtn, $speedBtn, $checkBtn, $importBtn, $scanBtn, $editUrlBtn, $removeAppBtn, $modeBtn, $refreshBtn, $dnsBtn, $groupCombo)) {
        $ctrl.IsEnabled = -not $Busy
    }
    if ($Busy) { $switchBtn.IsEnabled = $false } else { Update-SwitchButton }
    Invoke-UiPump
}

function Update-SwitchButton {
    $sel = $nodesCombo.SelectedItem
    $switchBtn.IsEnabled = $script:switchAllowed -and ($null -ne $sel)
    $switchBtn.Content = if ($sel -and $script:routeState -and $sel.Name -ceq $script:routeState.Current) {
        '仅重连'
    } else {
        '切换并重连'
    }
}

function Sync-CheckStatesFromUi {
    if ($script:updatingUi) { return }
    foreach ($row in $appListView.Items) {
        foreach ($a in $script:managedApps) {
            if ($a.Id -ceq $row.AppId) { $a.Enabled = [bool]$row.Enabled }
        }
    }
    Save-ManagedApps $script:managedApps
}

function Refresh-AppMatrix {
    $script:updatingUi = $true
    try {
        $selId = if ($appListView.SelectedItem) { [string]$appListView.SelectedItem.AppId } else { '' }
        $snap = Get-LiveNetworkSnapshot $script:routeState
        $rows = [Collections.ObjectModel.ObservableCollection[object]]::new()
        $totalManagedProxy = 0

        foreach ($app in $script:managedApps) {
            $rec = Get-AppLiveRecognition $app $snap $script:routeState
            $totalManagedProxy += $rec.ProxyConns
            $pTxt = if ($script:probeResults.ContainsKey($app.Id)) { $script:probeResults[$app.Id] } else { '待检测' }
            $pColor = if ($pTxt -match '^正常') { $brushEmerald } elseif ($pTxt -eq '待检测') { $brushMuted } else { $brushRed }
            $vColor = switch ($rec.VpnTone) { 'Ok' { $brushEmerald } 'Warn' { $brushAmber } default { $brushMuted } }
            $rColor = if ($rec.RunningCount -gt 0) { $brushSky } else { $brushMuted }

            $rowObj = [PSCustomObject]@{
                AppId         = $app.Id
                Name          = $app.Name
                Enabled       = [bool]$app.Enabled
                RunStatus     = $rec.RunStatus
                RunColor      = $rColor
                VpnStatus     = $rec.VpnStatus
                VpnColor      = $vColor
                ProbeText     = $pTxt
                ProbeColor    = $pColor
                DomainPreview = $rec.DomainPreview
            }
            [void]$rows.Add($rowObj)
        }
        $appListView.ItemsSource = $rows
        foreach ($r in $rows) {
            if ($r.AppId -ceq $selId) { $appListView.SelectedItem = $r; break }
        }

        if ($script:routeState) {
            $sysProxyDot.Fill = if ($script:routeState.SysProxyEnabled) { $brushEmerald } else { $brushAmber }
            $sysProxyText.Text = if ($script:routeState.SysProxyEnabled) { "系统代理: $($script:routeState.Port)" } else { '系统代理: 关' }
            $tunDot.Fill = if ($script:routeState.TunEnabled) { $brushSky } else { $brushMuted }
            $tunText.Text = if ($script:routeState.TunEnabled) { 'TUN: 开' } else { 'TUN: 关' }
            $totalGroup = @($snap.Conns | Where-Object { $script:routeState.Group -cin $_.chains }).Count
            $activeConnText.Text = "活跃隧道: 全组 $totalGroup · 纳管 $totalManagedProxy"
        }
    }
    finally {
        $script:updatingUi = $false
    }
}

function Apply-StateToUi($State, [string]$LogMsg = '') {
    $script:updatingUi = $true
    try {
        $lastChoice = if ($nodesCombo.SelectedItem) { $nodesCombo.SelectedItem.Name } else { $null }
        $groupCombo.ItemsSource = @($State.Selectors)
        $groupCombo.SelectedItem = $State.Group

        $script:switchAllowed = $false
        $script:routeState = $State
        $currentRouteText.Text = "模式: $($State.Mode)   ·   当前节点: $($State.Current)"
        $modeBtn.Content = if ($State.Mode -eq 'rule') { '切为全局' } else { '切为规则' }

        $nodesCombo.ItemsSource = @($State.Items)
        $lastChoice = Select-RouteChoice $State $lastChoice
        foreach ($item in $State.Items) {
            if ($item.Name -ceq $lastChoice) { $nodesCombo.SelectedItem = $item; break }
        }
        if ($State.Items.Count -gt 0) { $script:switchAllowed = $true }
        if ($LogMsg) { $logConsole.Text = $LogMsg }
    }
    finally {
        $script:updatingUi = $false
        Update-SwitchButton
    }
    Refresh-AppMatrix
}

function Update-Dashboard([string]$RequestedGroup = '') {
    $script:managedApps = @(Load-ManagedApps)
    try {
        $g = if ($RequestedGroup) { $RequestedGroup } elseif ($groupCombo.SelectedItem) { [string]$groupCombo.SelectedItem } else { '' }
        $state = Get-RouteState $g
        Apply-StateToUi $state '控制台已就绪 · 点击「⚡ 智能选优」可全组并发测速并自动切换到所选软件均解锁的最快线路。'
    }
    catch {
        $script:routeState = $null
        $script:switchAllowed = $false
        $sysProxyDot.Fill = $brushRed
        $sysProxyText.Text = 'Clash 未连接'
        $currentRouteText.Text = '无法读取 Clash Verge 本机接口'
        $logConsole.Text = $_.Exception.Message
        Update-SwitchButton
        Refresh-AppMatrix
    }
}

function Show-DarkInputDialog([string]$Title, [string]$Prompt, [string]$DefaultValue) {
    [xml]$dlgXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Width="480" Height="195" WindowStartupLocation="CenterOwner" ResizeMode="NoResize"
        Background="#161D27" Foreground="#F1F5F9" FontFamily="Microsoft YaHei UI" FontSize="13">
    <Grid Margin="18,16">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
        </Grid.RowDefinitions>
        <TextBlock x:Name="PromptLabel" Foreground="#CBD5E1" Margin="0,0,0,10" TextWrapping="Wrap"/>
        <TextBox x:Name="InputBox" Grid.Row="1" Background="#0B0F14" Foreground="#F1F5F9" CaretBrush="#38BDF8"
                 BorderBrush="#334155" BorderThickness="1" Padding="8,6" FontFamily="Consolas, Microsoft YaHei UI"/>
        <StackPanel Grid.Row="2" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Bottom">
            <Button x:Name="OkBtn" Content="保存" Width="84" Height="30" Margin="0,0,8,0" IsDefault="True"
                    Background="#0EA5E9" Foreground="#FFFFFF" BorderThickness="0" Cursor="Hand"/>
            <Button x:Name="CancelBtn" Content="取消" Width="76" Height="30" IsCancel="True"
                    Background="#1E2736" Foreground="#CBD5E1" BorderBrush="#334155" BorderThickness="1" Cursor="Hand"/>
        </StackPanel>
    </Grid>
</Window>
'@
    $d = [Windows.Markup.XamlReader]::Load([System.Xml.XmlNodeReader]::new($dlgXaml))
    $d.Owner = $window
    $d.Title = $Title
    $d.Add_SourceInitialized({
        $h = ([Windows.Interop.WindowInteropHelper]::new($d)).Handle
        [Win32DwmHelper]::EnableDarkTitleBar($h)
    })
    $d.FindName('PromptLabel').Text = $Prompt
    $ib = $d.FindName('InputBox')
    $ib.Text = $DefaultValue
    $d.FindName('OkBtn').Add_Click({ $d.DialogResult = $true })
    if ($d.ShowDialog() -eq $true) { return $ib.Text }
    return $null
}

function Handle-ImportPaths([string[]]$Paths) {
    $snap = Get-LiveNetworkSnapshot $script:routeState
    $logs = [Collections.Generic.List[string]]::new()
    foreach ($p in $Paths) {
        if ([string]::IsNullOrWhiteSpace($p)) { continue }
        try {
            $resolved = Resolve-ImportedApp $p $snap
            $saved = Upsert-ManagedApp $resolved
            [void]$logs.Add("✓ 已识别并纳管：$($saved.Name)   [进程: $($saved.ProcessNames -join ', ')]   [探测: $($saved.ProbeUrl)]")
        }
        catch {
            [void]$logs.Add("✕ 导入失败 ($p)：$($_.Exception.Message)")
        }
    }
    $script:managedApps = @(Load-ManagedApps)
    Refresh-AppMatrix
    if ($logs.Count -gt 0) { $logConsole.Text = ($logs -join "`r`n") }
}

# Event wiring
$appListView.AddHandler([Windows.Controls.Primitives.ToggleButton]::CheckedEvent, [Windows.RoutedEventHandler]{ Sync-CheckStatesFromUi })
$appListView.AddHandler([Windows.Controls.Primitives.ToggleButton]::UncheckedEvent, [Windows.RoutedEventHandler]{ Sync-CheckStatesFromUi })

$dragOver = [Windows.DragEventHandler]{
    param($s, $e)
    if ($e.Data.GetDataPresent([Windows.DataFormats]::FileDrop)) { $e.Effects = [Windows.DragDropEffects]::Copy }
    else { $e.Effects = [Windows.DragDropEffects]::None }
    $e.Handled = $true
}
$dropFiles = [Windows.DragEventHandler]{
    param($s, $e)
    if ($e.Data.GetDataPresent([Windows.DataFormats]::FileDrop)) {
        $files = [string[]]$e.Data.GetData([Windows.DataFormats]::FileDrop)
        if ($files -and $files.Count -gt 0) { Handle-ImportPaths $files }
    }
}
$window.Add_PreviewDragOver($dragOver)
$window.Add_Drop($dropFiles)

$importBtn.Add_Click({
    Sync-CheckStatesFromUi
    $dlg = [Microsoft.Win32.OpenFileDialog]@{
        Title            = '选择需要 VPN 的桌面快捷方式 (.lnk) 或主程序 (.exe)'
        InitialDirectory = [Environment]::GetFolderPath('Desktop')
        Filter           = '快捷方式与程序 (*.lnk;*.exe)|*.lnk;*.exe|所有文件 (*.*)|*.*'
        Multiselect      = $true
        DereferenceLinks = $false
    }
    if ($dlg.ShowDialog($window) -eq $true) {
        Handle-ImportPaths $dlg.FileNames
    }
})

$scanBtn.Add_Click({
    Sync-CheckStatesFromUi
    Set-Busy $true
    $logConsole.Text = '正在扫描本机 Clash 活跃隧道进程与桌面快捷方式...'
    Invoke-UiPump
    try {
        $cands = @(Scan-CandidateApps $script:routeState)
        if ($cands.Count -eq 0) {
            $logConsole.Text = '未发现尚未纳管的新代理软件（所有活跃代理软件均已在矩阵中，或可直接点「+ 导入软件」添加）。'
            return
        }

        [xml]$scanXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="扫描发现可纳管的软件" Width="600" Height="380"
        WindowStartupLocation="CenterOwner" ResizeMode="NoResize"
        Background="#161D27" Foreground="#F1F5F9" FontFamily="Microsoft YaHei UI" FontSize="13">
    <Grid Margin="18,16">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <TextBlock Text="以下软件由实时代理流量或桌面快捷方式自动识别，勾选需要纳管的项：" Foreground="#CBD5E1" Margin="0,0,0,10"/>
        <Border Grid.Row="1" Background="#0B0F14" BorderBrush="#263142" BorderThickness="1" CornerRadius="6" Padding="6">
            <ListBox x:Name="CandList" Background="Transparent" BorderThickness="0" Foreground="#E2E8F0">
                <ListBox.ItemTemplate>
                    <DataTemplate>
                        <CheckBox IsChecked="{Binding IsSelected, Mode=TwoWay}" Content="{Binding Label}"
                                  Foreground="#E2E8F0" Margin="4,5" FontSize="12.5"/>
                    </DataTemplate>
                </ListBox.ItemTemplate>
            </ListBox>
        </Border>
        <StackPanel Grid.Row="2" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,12,0,0">
            <Button x:Name="OkBtn" Content="导入勾选软件" Width="116" Height="32" Margin="0,0,8,0" IsDefault="True"
                    Background="#0EA5E9" Foreground="#FFFFFF" FontWeight="SemiBold" BorderThickness="0" Cursor="Hand"/>
            <Button Content="取消" Width="80" Height="32" IsCancel="True"
                    Background="#1E2736" Foreground="#CBD5E1" BorderBrush="#334155" BorderThickness="1" Cursor="Hand"/>
        </StackPanel>
    </Grid>
</Window>
'@
        $sd = [Windows.Markup.XamlReader]::Load([System.Xml.XmlNodeReader]::new($scanXaml))
        $sd.Owner = $window
        $sd.Add_SourceInitialized({
            $h = ([Windows.Interop.WindowInteropHelper]::new($sd)).Handle
            [Win32DwmHelper]::EnableDarkTitleBar($h)
        })
        $cl = $sd.FindName('CandList')
        $cl.ItemsSource = $cands
        $sd.FindName('OkBtn').Add_Click({ $sd.DialogResult = $true })
        if ($sd.ShowDialog() -eq $true) {
            $cnt = 0
            foreach ($c in $cands) {
                if ($c.IsSelected) { [void](Upsert-ManagedApp $c.App); $cnt++ }
            }
            $script:managedApps = @(Load-ManagedApps)
            Refresh-AppMatrix
            $logConsole.Text = "✓ 已批量导入并自动识别 $cnt 款软件，配置已持久化至 apps.json。"
        }
    }
    catch { $logConsole.Text = $_.Exception.Message }
    finally { Set-Busy $false }
})

$editUrlBtn.Add_Click({
    Sync-CheckStatesFromUi
    if ($null -eq $appListView.SelectedItem) {
        $logConsole.Text = '请先在软件矩阵中点击选中一行软件，再点「改探测地址」。'
        return
    }
    $selId = [string]$appListView.SelectedItem.AppId
    $targetApp = $script:managedApps | Where-Object { $_.Id -ceq $selId } | Select-Object -First 1
    if (!$targetApp) { return }
    $ans = Show-DarkInputDialog '修改连通探测地址' "设置「$($targetApp.Name)」用于验证节点解锁与 TLS 握手的 URL：" $targetApp.ProbeUrl
    if (-not [string]::IsNullOrWhiteSpace($ans)) {
        $u = $ans.Trim()
        if ($u -notmatch '^https?://') { $u = "https://$u" }
        $targetApp.ProbeUrl = $u
        if ($targetApp.Id -ne 'antigravity') { $targetApp.ProbeMethod = 'GET'; $targetApp.ProbeBody = '' }
        Save-ManagedApps $script:managedApps
        Refresh-AppMatrix
        $logConsole.Text = "✓ 已将「$($targetApp.Name)」探测地址更新为：$u"
    }
})

$removeAppBtn.Add_Click({
    Sync-CheckStatesFromUi
    if ($null -eq $appListView.SelectedItem) {
        $logConsole.Text = '请先在矩阵中点击选中要移除的软件。'
        return
    }
    $selId = [string]$appListView.SelectedItem.AppId
    $selName = [string]$appListView.SelectedItem.Name
    $script:managedApps = @($script:managedApps | Where-Object { $_.Id -cne $selId })
    Save-ManagedApps $script:managedApps
    Refresh-AppMatrix
    $logConsole.Text = "已从纳管矩阵中移除「$selName」。"
})

$groupCombo.Add_SelectionChanged({
    if (-not $script:updatingUi -and $groupCombo.SelectedItem) {
        Update-Dashboard ([string]$groupCombo.SelectedItem)
    }
})
$nodesCombo.Add_SelectionChanged({
    if (-not $script:updatingUi) { Update-SwitchButton }
})
$refreshBtn.Add_Click({
    Sync-CheckStatesFromUi
    Update-Dashboard
})

$checkBtn.Add_Click({
    Sync-CheckStatesFromUi
    Update-Dashboard
    if ($null -eq $script:routeState) { return }
    $enabledApps = @($script:managedApps | Where-Object { $_.Enabled })
    if ($enabledApps.Count -eq 0 -and [string]::IsNullOrWhiteSpace($customUrlBox.Text)) {
        $logConsole.Text = '请至少勾选一款软件，或在下方填写附加探测 URL。'
        return
    }
    Set-Busy $true
    $logConsole.Text = "正在通过 Clash 探测 $($enabledApps.Count) 款勾选软件及出口节点信息..."
    Invoke-UiPump
    try {
        $diag = Get-ConnectionDiagnostic $script:routeState $enabledApps $customUrlBox.Text -IncludeTrace
        foreach ($r in $diag.Results) {
            if ($r.AppId -and $r.AppId -ne 'custom') {
                $script:probeResults[$r.AppId] = $r.Summary
            }
        }
        Refresh-AppMatrix
        $script:lastDiagText = "策略组: $($script:routeState.Group) | 线路: $($script:routeState.Current)`r`n$($diag.Message)"
        $logConsole.Text = $diag.Message
    }
    catch { $logConsole.Text = $_.Exception.Message }
    finally { Set-Busy $false }
})

$speedBtn.Add_Click({
    Sync-CheckStatesFromUi
    if ($null -eq $script:routeState) { Update-Dashboard; if ($null -eq $script:routeState) { return } }
    Set-Busy $true
    $logConsole.Text = "正在调用 Mihomo 内核并发测速「$($script:routeState.Group)」全部节点（约 3~4 秒）..."
    Invoke-UiPump
    try {
        $tested = Invoke-GroupSpeedtest $script:routeState
        $okCount = @($tested.Items | Where-Object { $_.DelayMs -gt 0 }).Count
        Apply-StateToUi $tested "✓ 全组测速完成：共 $($tested.Items.Count) 个节点，$okCount 个可达，节点下拉框已按推荐与延迟排序。"
    }
    catch { $logConsole.Text = $_.Exception.Message }
    finally { Set-Busy $false }
})

$autoBtn.Add_Click({
    Sync-CheckStatesFromUi
    if ($null -eq $script:routeState) { Update-Dashboard; if ($null -eq $script:routeState) { return } }
    $enabledApps = @($script:managedApps | Where-Object { $_.Enabled })
    if ($enabledApps.Count -eq 0) {
        $logConsole.Text = '请至少在矩阵中勾选一款需要保证连通的软件，再运行智能选优。'
        return
    }
    Set-Busy $true
    try {
        $res = Invoke-AutoSelectBest $script:routeState $enabledApps ([bool]$cleanAllCheck.IsChecked) {
            param($txt)
            $logConsole.Text = $txt
            Invoke-UiPump
        }
        foreach ($r in $res.Diagnostic.Results) {
            if ($r.AppId) { $script:probeResults[$r.AppId] = $r.Summary }
        }
        $script:lastDiagText = $res.Message
        $fresh = Get-RouteState $script:routeState.Group
        Apply-StateToUi $fresh $res.Message
    }
    catch { $logConsole.Text = $_.Exception.Message }
    finally { Set-Busy $false }
})

$switchBtn.Add_Click({
    Sync-CheckStatesFromUi
    try {
        $state = Get-RouteState $script:routeState.Group
        if ($state.Current -cne $script:routeState.Current) {
            Apply-StateToUi $state '当前节点已在 Clash 外部改变，已同步最新状态，请确认后再次操作。'
            return
        }
        $enabledApps = @($script:managedApps | Where-Object { $_.Enabled })
        $result = Set-Route $state $nodesCombo.SelectedItem.Name ([bool]$cleanAllCheck.IsChecked) $enabledApps
        $fresh = Get-RouteState $state.Group
        Apply-StateToUi $fresh $result
    }
    catch { $logConsole.Text = $_.Exception.Message }
})

$modeBtn.Add_Click({
    if ($null -eq $script:routeState) { Update-Dashboard; if ($null -eq $script:routeState) { return } }
    try {
        $targetMode = if ($script:routeState.Mode -eq 'rule') { 'global' } else { 'rule' }
        Set-ClashMode $script:routeState $targetMode
        $fresh = Get-RouteState
        Apply-StateToUi $fresh "✓ 已将 Clash 转发模式切换为「$targetMode」（当前策略组：$($fresh.Group)）。"
    }
    catch { $logConsole.Text = $_.Exception.Message }
})

$dnsBtn.Add_Click({
    try {
        $out = (& ipconfig.exe /flushdns 2>&1) -join "`r`n"
        $logConsole.Text = "✓ DNS 缓存已刷新：`r`n$($out.Trim())"
    }
    catch { $logConsole.Text = $_.Exception.Message }
})

$envCmdBtn.Add_Click({
    $p = if ($script:routeState -and $script:routeState.Port -gt 0) { $script:routeState.Port } else { 7897 }
    $cmdText = @"
# PowerShell 临时代理
`$env:HTTP_PROXY="http://127.0.0.1:$p"; `$env:HTTPS_PROXY="http://127.0.0.1:$p"; `$env:ALL_PROXY="http://127.0.0.1:$p"

# Git 单次命令临时代理
git -c http.proxy=http://127.0.0.1:$p -c https.proxy=http://127.0.0.1:$p pull
"@
    [Windows.Clipboard]::SetText($cmdText)
    $logConsole.Text = "✓ 已复制 PowerShell 与 Git 临时代理命令到剪贴板（端口 $p）。"
})

$copyBtn.Add_Click({
    $header = "$($sysProxyText.Text) | $($tunText.Text) | $($activeConnText.Text)"
    $txt = if ($script:lastDiagText) { "$header`r`n$($script:lastDiagText)" } else { "$header`r`n$($currentRouteText.Text)`r`n$($logConsole.Text)" }
    [Windows.Clipboard]::SetText($txt)
    $logConsole.Text = "✓ 已复制诊断摘要到剪贴板。`r`n`r`n$($logConsole.Text)"
})

if ($Mode -eq 'RenderPreview') {
    Update-Dashboard
    if ($script:routeState) {
        $enabledApps = @($script:managedApps | Where-Object { $_.Enabled })
        $diag = Get-ConnectionDiagnostic $script:routeState $enabledApps '' -IncludeTrace
        foreach ($r in $diag.Results) { if ($r.AppId) { $script:probeResults[$r.AppId] = $r.Summary } }
        Refresh-AppMatrix
        $logConsole.Text = ($diag.Message -replace '(\d+\.\d+)\.\d+\.\d+', '$1.*.*')
    }
    $w = 860; $h = 668
    $rootGrid = $window.Content
    $rootGrid.Background = $window.Background
    $rootGrid.Measure([Windows.Size]::new($w, $h))
    $rootGrid.Arrange([Windows.Rect]::new(0, 0, $w, $h))
    $rootGrid.UpdateLayout()

    $rtb = [Windows.Media.Imaging.RenderTargetBitmap]::new($w, $h, 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
    $rtb.Render($rootGrid)
    $enc = [Windows.Media.Imaging.PngBitmapEncoder]::new()
    $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($rtb))
    $outFile = if ($PreviewOut) { $PreviewOut } else { Join-Path $PSScriptRoot 'preview.png' }
    $fs = [IO.File]::Create($outFile)
    try { $enc.Save($fs) } finally { $fs.Dispose() }
    Write-Output $outFile
    return
}

$window.Add_ContentRendered({ Update-Dashboard })
[void]$window.ShowDialog()
