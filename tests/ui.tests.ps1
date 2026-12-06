Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path (Split-Path -Parent $PSScriptRoot) 'AI-Recover.ps1')

$script:passed = 0
$script:failed = 0

function Assert-Equal($Actual, $Expected, [string]$Message) {
    if ($Actual -cne $Expected) {
        throw "$Message (expected: '$Expected', actual: '$Actual')"
    }
}

function Assert-True($Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
}

function Run-Test([string]$Name, [scriptblock]$Body) {
    try {
        & $Body
        $script:passed++
        Write-Host "PASS $Name"
    }
    catch {
        $script:failed++
        Write-Host "FAIL $Name :: $($_.Exception.Message)"
    }
}

$baseState = [PSCustomObject]@{
    Mode = 'rule'; Group = '良心云'; Current = 'JP-01'; Port = 7897
    SysProxyEnabled = $true; TunEnabled = $false
}

Run-Test 'Probe pill separates 401 EndpointReachable (Sky) from 204 Reachable (Emerald)' {
    $p401 = Get-ProbePillPresentation ([PSCustomObject]@{ Result = 'AuthenticationRequired'; HttpStatus = 401; ElapsedMs = 312; Badge = '端点可达'; Summary = '收到 HTTP 401' })
    $p204 = Get-ProbePillPresentation ([PSCustomObject]@{ Result = 'HttpResponse'; HttpStatus = 204; ElapsedMs = 148; Badge = '畅通'; Summary = '收到 HTTP 204' })
    Assert-Equal $p401.Tone 'Sky' '401 must use Sky tone, not Emerald'
    Assert-True ($p401.Text -match '401' -and $p401.Text -match '312 ms') '401 pill should show status and ms'
    Assert-Equal $p204.Tone 'Emerald' '204 must use Emerald tone'
    Assert-True ($p204.Text -match '148 ms') '204 pill should show ms'
}

Run-Test 'Probe pill maps 429/503/407 to Amber and RegionBlocked/Timeout to Coral' {
    foreach ($res in @('RateLimited', 'ServiceUnavailable', 'HttpError', 'ProxyUnavailable')) {
        $p = Get-ProbePillPresentation ([PSCustomObject]@{ Result = $res; HttpStatus = 429; ElapsedMs = 200; Badge = $res; Summary = $res })
        Assert-Equal $p.Tone 'Amber' "$res should map to Amber"
    }
    foreach ($res in @('RegionBlocked', 'Timeout', 'ConnectionFailed')) {
        $p = Get-ProbePillPresentation ([PSCustomObject]@{ Result = $res; HttpStatus = 451; ElapsedMs = 0; Badge = $res; Summary = $res })
        Assert-Equal $p.Tone 'Coral' "$res should map to Coral"
    }
    $skip = Get-ProbePillPresentation ([PSCustomObject]@{ Result = 'SkippedMethod'; HttpStatus = $null; ElapsedMs = 0; Badge = '预览未执行'; Summary = '跳过' })
    Assert-Equal $skip.Tone 'Idle' 'SkippedMethod should stay Idle'
}

Run-Test 'Hero presentation honors every Gemini handoff status cleanly' {
    $hEndpoint = Get-HeroPresentation $baseState ([PSCustomObject]@{
        Status = 'EndpointReachable'; AllOk = $true; NeedsRouteRepair = $false; MaxElapsedMs = 380
        ExitTrace = [PSCustomObject]@{ Loc = 'JP'; Colo = 'NRT' }; Advice = '匿名探测已到达端点，账号权限和模型需在软件内验证。'
    })
    Assert-Equal $hEndpoint.Level 'Info' 'EndpointReachable should map to Info'
    Assert-True ($hEndpoint.Meta -match 'JP/NRT' -and $hEndpoint.Meta -match '380 ms') 'Hero meta should include exit and latency'

    $hRoute = Get-HeroPresentation $baseState ([PSCustomObject]@{
        Status = 'RouteIssue'; AllOk = $false; NeedsRouteRepair = $true; MaxElapsedMs = 0
        ExitTrace = $null; Advice = '检测到地区响应、超时或连接失败，适合试线。'
    })
    Assert-Equal $hRoute.Level 'Err' 'RouteIssue must map to Err'

    $hService = Get-HeroPresentation $baseState ([PSCustomObject]@{
        Status = 'ServiceIssue'; AllOk = $false; NeedsRouteRepair = $false; MaxElapsedMs = 220
        ExitTrace = $null; Advice = '端点返回 HTTP 异常'
    })
    Assert-Equal $hService.Level 'Warn' 'ServiceIssue must map to Warn'

    $hProxy = Get-HeroPresentation $baseState ([PSCustomObject]@{
        Status = 'ProxyIssue'; AllOk = $false; NeedsRouteRepair = $false; MaxElapsedMs = 50
        ExitTrace = $null; Advice = '代理认证 407'
    })
    Assert-Equal $hProxy.Level 'Warn' 'ProxyIssue must map to Warn'

    $hPort = Get-HeroPresentation $baseState ([PSCustomObject]@{
        Status = 'InvalidProxyPort'; AllOk = $false; NeedsRouteRepair = $false; MaxElapsedMs = 0
        ExitTrace = $null; Advice = '无效端口'
    })
    Assert-Equal $hPort.Level 'Err' 'InvalidProxyPort must map to Err'
}

Run-Test 'Hero presentation alerts when direct leak exists even if endpoints are reachable' {
    $hLeak = Get-HeroPresentation $baseState ([PSCustomObject]@{
        Status = 'EndpointReachable'; AllOk = $true; NeedsRouteRepair = $false; MaxElapsedMs = 250
        ExitTrace = $null; Advice = '端点可达'
    }) ([PSCustomObject]@{ ActiveApps = 1; LeakCount = 1; OtherProxyCount = 0 })
    Assert-Equal $hLeak.Level 'Warn' 'Direct leak must elevate hero to Warn'
    Assert-True ($hLeak.Title -match '直连') 'Hero title should mention direct leak'
}

Run-Test 'Plan presentation translates Action, Proxy, DNS and ConnectionScope accurately' {
    $pTest = Get-QuickFixPlanPresentation ([PSCustomObject]@{
        Action = 'TestCandidates'; EnableSystemProxy = $true; FlushDns = $true
        ConnectionScope = 'OwnedAppsInGroup'; Group = '良心云'; Advice = '适合试线'
    })
    Assert-Equal $pTest.Tone 'Coral' 'TestCandidates should use Coral'
    Assert-True ($pTest.OneLiner -match '开系统代理' -and $pTest.OneLiner -match '仅清守护软件连接') 'OneLiner must show proxy enable and scoped cleanup'
    Assert-True ($pTest.ScopeTxt -match '仅清理守护软件') 'Scope text must match OwnedAppsInGroup'

    $pDiag = Get-QuickFixPlanPresentation ([PSCustomObject]@{
        Action = 'DiagnosticsOnly'; EnableSystemProxy = $false; FlushDns = $false
        ConnectionScope = 'None'; Group = '良心云'; Advice = '仅诊断'
    })
    Assert-Equal $pDiag.Tone 'Amber' 'DiagnosticsOnly should use Amber'
    Assert-True ($pDiag.ScopeTxt -match '不清理') 'None scope must state no cleanup'
}

Run-Test 'Route evidence summary redacts Process-Path rulePayload and classifies OtherProxy/Direct' {
    $rec = [PSCustomObject]@{
        AppId = 'codex'; Name = 'Codex'; ConnectionsAvailable = $true; RunningCount = 2
        HostHintConns = 0; ProcessHintConns = 0
        RouteEvidence = @(
            [PSCustomObject]@{ Id = '1'; Evidence = 'SocketOwner'; Route = 'SelectedGroup'; Host = 'chatgpt.com'; Rule = 'ProcessPath'; RulePayload = 'C:\Secret\codex.exe'; Chains = @('JP-01', '良心云') }
            [PSCustomObject]@{ Id = '2'; Evidence = 'ClashProcess'; Route = 'OtherProxy'; Host = 'api.openai.com'; Rule = 'DomainSuffix'; RulePayload = 'openai.com'; Chains = @('US-Alt', 'OtherGroup') }
        )
    }
    $sum = Get-RouteEvidenceSummary $rec
    Assert-Equal $sum.SelectedCount 1 'Should count 1 SelectedGroup'
    Assert-Equal $sum.OtherProxyCount 1 'Should count 1 OtherProxy'
    Assert-Equal $sum.ChipTone 'Amber' 'Mixed with OtherProxy should alert Amber'
    Assert-True ($sum.Rows[0].RuleText -notmatch 'Secret') 'ProcessPath RulePayload must be redacted'
    Assert-Equal $sum.Rows[1].RuleText 'DomainSuffix(openai.com)' 'DomainSuffix payload should remain visible'
}

Run-Test 'Redacted diagnostic report masks IPv4 last two octets and includes sections' {
    $diag = [PSCustomObject]@{
        Status = 'EndpointReachable'; MaxElapsedMs = 210; Advice = '端点可达'
        ExitTrace = [PSCustomObject]@{ Loc = 'JP'; Colo = 'NRT'; Ip = '203.0.113.42' }
        Results = @(
            [PSCustomObject]@{ Name = 'Codex'; Result = 'AuthenticationRequired'; HttpStatus = 401; ElapsedMs = 210; Summary = 'IP 198.51.100.77 返回 401' }
        )
    }
    $plan = [PSCustomObject]@{ Action = 'RefreshCurrent'; EnableSystemProxy = $false; FlushDns = $true; ConnectionScope = 'Group'; Group = '良心云'; Advice = '刷新' }
    $rows = @([PSCustomObject]@{ AppName = 'Codex'; RouteLabel = '当前组'; EvLabel = 'TCP归属'; Host = 'chatgpt.com'; RuleText = 'DomainSuffix(chatgpt.com)'; ChainText = 'JP-01 → 良心云' })
    $md = Format-RedactedDiagnosticReport $baseState $diag $plan $rows
    Assert-True ($md -notmatch '198\.51\.100\.77' -and $md -match '198\.51\.\*\.\*') 'Report must mask IPv4 addresses'
    Assert-True ($md -match '### 端点探测' -and $md -match '### 修复预演' -and $md -match '### 活跃路由快照') 'Report must include all structured sections'
}

Run-Test 'Route evidence summary collapses duplicate host/rule entries with count badge' {
    $rec = [PSCustomObject]@{
        AppId = 'antigravity'; Name = 'Antigravity'; ConnectionsAvailable = $true; RunningCount = 3
        HostHintConns = 0; ProcessHintConns = 0
        RouteEvidence = @(
            [PSCustomObject]@{ Id = '1'; Evidence = 'SocketOwner'; Route = 'SelectedGroup'; Host = 'daily-cloudcode-pa.googleapis.com'; Rule = 'DomainKeyword'; RulePayload = 'google'; Chains = @('JP-01', '良心云') }
            [PSCustomObject]@{ Id = '2'; Evidence = 'SocketOwner'; Route = 'SelectedGroup'; Host = 'daily-cloudcode-pa.googleapis.com'; Rule = 'DomainKeyword'; RulePayload = 'google'; Chains = @('JP-01', '良心云') }
            [PSCustomObject]@{ Id = '3'; Evidence = 'SocketOwner'; Route = 'SelectedGroup'; Host = 'play.googleapis.com'; Rule = 'DomainKeyword'; RulePayload = 'google'; Chains = @('JP-01', '良心云') }
        )
    }
    $sum = Get-RouteEvidenceSummary $rec
    Assert-Equal $sum.Rows.Count 2 'Identical route tuples should collapse into 2 grouped rows'
    Assert-Equal $sum.Rows[0].Count 2 'First grouped row should have count 2'
    Assert-True ($sum.Rows[0].HostDisplay -match '×2') 'HostDisplay should show ×2 count'
}

Run-Test 'Latency badge maps speed tiers (Emerald <200, Amber <=450, Coral >450/timeout, Idle untested)' {
    Assert-Equal (Get-LatencyBadgePresentation 120).Tone 'Emerald' '<200ms should be Emerald'
    Assert-Equal (Get-LatencyBadgePresentation 310).Tone 'Amber' '200-450ms should be Amber'
    Assert-Equal (Get-LatencyBadgePresentation 620).Tone 'Coral' '>450ms should be Coral'
    Assert-Equal (Get-LatencyBadgePresentation -1).Text '超时' 'Negative delay should read 超时'
    Assert-Equal (Get-LatencyBadgePresentation $null).Tone 'Idle' 'Null delay should be Idle'
}

Run-Test 'Filtered route nodes pins favorites first and filters by keyword/favorite/alive' {
    $items = @(
        [PSCustomObject]@{ Name = 'JP-01'; Label = 'JP-01'; Rank = 2; DelayMs = 180; SortDelay = 180; ReconnectOnly = $false }
        [PSCustomObject]@{ Name = 'SG-VIP'; Label = 'SG-VIP'; Rank = 2; DelayMs = 240; SortDelay = 240; ReconnectOnly = $false }
        [PSCustomObject]@{ Name = 'US-Dead'; Label = 'US-Dead'; Rank = 2; DelayMs = -1; SortDelay = 999999; ReconnectOnly = $false }
    )
    $all = Get-FilteredRouteNodes $items @('SG-VIP')
    Assert-Equal $all[0].Name 'SG-VIP' 'Favorited node must sort to top'
    Assert-Equal $all[0].StarGlyph '★' 'Favorited node must show star glyph'

    $alive = Get-FilteredRouteNodes $items @() '' -OnlyAlive
    Assert-Equal $alive.Count 2 'OnlyAlive should exclude dead node'

    $favOnly = Get-FilteredRouteNodes $items @('SG-VIP') '' -OnlyFavorites
    Assert-Equal $favOnly.Count 1 'OnlyFavorites should return only favorited nodes'

    $kw = Get-FilteredRouteNodes $items @('SG-VIP') 'jp'
    Assert-Equal $kw.Count 1 'Case-insensitive keyword filter should match JP-01'
    Assert-Equal $kw[0].Name 'JP-01' 'Keyword match should be JP-01'
}

Run-Test 'Toggle-FavoriteNode persists and removes node cleanly in temp file' {
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ("fav-" + [Guid]::NewGuid().ToString('N') + '.json')
    try {
        $afterAdd = @(Toggle-FavoriteNode 'JP-01' $tmp)
        Assert-Equal $afterAdd.Length 1 'First toggle should add node'
        $loaded = @(Load-FavoriteNodes $tmp)
        Assert-Equal $loaded[0] 'JP-01' 'Loaded favorite should match saved'
        $afterRemove = @(Toggle-FavoriteNode 'JP-01' $tmp)
        Assert-Equal $afterRemove.Length 0 'Second toggle should remove node'
    } finally {
        if (Test-Path $tmp) { Remove-Item $tmp -Force }
    }
}

Run-Test 'Filtered route nodes Fastest sort mode orders by pure latency after favorites' {
    $items = @(
        [PSCustomObject]@{ Name = 'SG-Pref'; Label = 'SG-Pref'; Rank = 0; DelayMs = 260; SortDelay = 260; ReconnectOnly = $false }
        [PSCustomObject]@{ Name = 'JP-Fast'; Label = 'JP-Fast'; Rank = 2; DelayMs = 95;  SortDelay = 95;  ReconnectOnly = $false }
        [PSCustomObject]@{ Name = 'US-Fav';  Label = 'US-Fav';  Rank = 2; DelayMs = 310; SortDelay = 310; ReconnectOnly = $false }
    )
    $rec = Get-FilteredRouteNodes $items @('US-Fav') '' -SortMode Recommended
    Assert-Equal $rec[0].Name 'US-Fav' 'Favorite always first in Recommended'
    Assert-Equal $rec[1].Name 'SG-Pref' 'Preferred node second in Recommended'

    $fast = Get-FilteredRouteNodes $items @('US-Fav') '' -SortMode Fastest
    Assert-Equal $fast[0].Name 'US-Fav' 'Favorite still first in Fastest'
    Assert-Equal $fast[1].Name 'JP-Fast' 'Fastest non-favorite must outrank slower preferred node'
}

Run-Test 'ConvertFrom-AppProfileEdit normalizes URL, strips .exe, and rejects invalid regex' {
    $base = [PSCustomObject]@{
        Id = 'codex'; Name = 'Codex'; Enabled = $true
        ProcessNames = @('codex'); PathPrefixes = @('%ProgramFiles%\OpenAI\')
        HostRegex = 'openai\.com$'; ProbeMethod = 'GET'; ProbeUrl = 'https://chatgpt.com'; ProbeBody = ''
    }
    $ok = ConvertFrom-AppProfileEdit $base 'Codex Pro' 'api.openai.com/v1/models' 'head' 'Codex.exe, ChatGPT, codex' '(?:^|\.)openai\.com$'
    Assert-Equal $ok.Name 'Codex Pro' 'Name trimmed'
    Assert-Equal $ok.ProbeUrl 'https://api.openai.com/v1/models' 'HTTPS scheme auto-prepended'
    Assert-Equal $ok.ProbeMethod 'HEAD' 'Method normalized uppercase'
    Assert-Equal $ok.ProcessNames.Count 2 'Duplicate process names case-insensitively deduped and .exe stripped'
    Assert-Equal $ok.ProcessNames[0] 'Codex' 'First process name stripped .exe'

    $threw = $false
    try { [void](ConvertFrom-AppProfileEdit $base 'Codex' 'https://openai.com' 'GET' 'codex' '[unclosed') }
    catch { $threw = $true }
    Assert-True $threw 'Invalid regex must throw descriptive error'
}

Run-Test 'Normalize-QuickProbeUrl prepends https and rejects blank or non-http schemes' {
    Assert-Equal (Normalize-QuickProbeUrl 'api.anthropic.com/v1/models') 'https://api.anthropic.com/v1/models' 'Should auto-prepend https'
    Assert-Equal (Normalize-QuickProbeUrl ' http://example.com/test ') 'http://example.com/test' 'Should preserve http and trim'
    foreach ($bad in @('', '   ', 'ftp://example.com/a', 'not a url ::')) {
        $failed = $false
        try { [void](Normalize-QuickProbeUrl $bad) } catch { $failed = $true }
        Assert-True $failed "Should reject invalid URL '$bad'"
    }
}

Run-Test 'Route evidence summary exposes ConnIds only for verified ownership, never HostHint' {
    $rec = [PSCustomObject]@{
        AppId = 'codex'; Name = 'Codex'; ConnectionsAvailable = $true; RunningCount = 2
        HostHintConns = 1; ProcessHintConns = 0
        RouteEvidence = @(
            [PSCustomObject]@{ Id = 'conn-a'; Evidence = 'SocketOwner'; Route = 'SelectedGroup'; Host = 'ws.chatgpt.com'; Rule = 'Match'; RulePayload = ''; Chains = @('JP-01') }
            [PSCustomObject]@{ Id = 'conn-b'; Evidence = 'SocketOwner'; Route = 'SelectedGroup'; Host = 'ws.chatgpt.com'; Rule = 'Match'; RulePayload = ''; Chains = @('JP-01') }
            [PSCustomObject]@{ Id = 'conn-hint'; Evidence = 'HostHint'; Route = 'SelectedGroup'; Host = 'cdn.openai.com'; Rule = 'Match'; RulePayload = ''; Chains = @('JP-01') }
        )
    }
    $sum = Get-RouteEvidenceSummary $rec
    Assert-Equal $sum.Rows[0].ConnIds.Length 2 'Verified SocketOwner group must carry both connection IDs'
    Assert-Equal $sum.Rows[1].ConnIds.Length 0 'Unverified HostHint row must NOT carry closable connection IDs'
}

Run-Test 'Select-FastestNonHkNode skips HK, dead, and ReconnectOnly nodes unless fallback enabled' {
    $nodes = @(
        [PSCustomObject]@{ Name = '香港01'; DelayMs = 35; ReconnectOnly = $false }
        [PSCustomObject]@{ Name = 'AUTO';   DelayMs = 20; ReconnectOnly = $true }
        [PSCustomObject]@{ Name = 'US-Dead'; DelayMs = -1; ReconnectOnly = $false }
        [PSCustomObject]@{ Name = 'JP-02';  DelayMs = 88; ReconnectOnly = $false }
        [PSCustomObject]@{ Name = 'SG-01';  DelayMs = 140; ReconnectOnly = $false }
    )
    $best = Select-FastestNonHkNode $nodes
    Assert-Equal $best.Name 'JP-02' 'Should pick fastest alive non-HK manual node'

    $hkOnly = @([PSCustomObject]@{ Name = '香港专线'; DelayMs = 40; ReconnectOnly = $false })
    Assert-True ($null -eq (Select-FastestNonHkNode $hkOnly)) 'Should return null without fallback when only HK is alive'
    Assert-Equal (Select-FastestNonHkNode $hkOnly -AllowHkFallback).Name '香港专线' 'Should return HK when fallback explicitly enabled'
}

Run-Test 'Filter-RouteRows isolates target app and tallies route distribution accurately' {
    $rows = @(
        [PSCustomObject]@{ AppId = 'antigravity'; Route = 'SelectedGroup' }
        [PSCustomObject]@{ AppId = 'antigravity'; Route = 'Direct' }
        [PSCustomObject]@{ AppId = 'codex';       Route = 'SelectedGroup' }
        [PSCustomObject]@{ AppId = 'codex';       Route = 'OtherProxy' }
    )
    $all = Filter-RouteRows $rows
    Assert-Equal $all.TotalCount 4 'Empty AppId returns all rows'
    Assert-Equal $all.SelectedCount 2 'All SelectedGroup count'
    Assert-Equal $all.DirectCount 1 'All Direct count'
    Assert-Equal $all.OtherCount 1 'All OtherProxy count'

    $onlyCodex = Filter-RouteRows $rows 'codex'
    Assert-Equal $onlyCodex.TotalCount 2 'Codex filter isolates 2 rows'
    Assert-Equal $onlyCodex.SelectedCount 1 'Codex SelectedGroup count'
    Assert-Equal $onlyCodex.DirectCount 0 'Codex Direct count'
    Assert-Equal $onlyCodex.OtherCount 1 'Codex OtherProxy count'
}

Write-Host "$script:passed passed, $script:failed failed."
if ($script:failed -gt 0) { exit 1 }
