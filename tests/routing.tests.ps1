param([string]$ScriptPath = (Join-Path $PSScriptRoot '..\AI-Recover.ps1'))

$ErrorActionPreference = 'Stop'
$tokens = $null
$parseErrors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($ScriptPath, [ref]$tokens, [ref]$parseErrors)
if ($parseErrors.Count) { throw ($parseErrors -join [Environment]::NewLine) }
foreach ($statement in $ast.EndBlock.Statements) {
    if ($statement -is [System.Management.Automation.Language.FunctionDefinitionAst]) {
        . ([scriptblock]::Create($statement.Extent.Text))
    }
}

$app = [PSCustomObject]@{
    Id = 'ai'; Name = 'AI'; Enabled = $true; ProcessNames = @('ai', 'language_server')
    PathPrefixes = @('C:\AI\'); HostRegex = '\.example\.test$'; ProbeUrl = 'https://ai.example.test/'
}
$script:state = [PSCustomObject]@{
    Mode = 'rule'; Group = 'AI group'; Current = 'New node'; Pipe = 'test'; Port = 7897
    DirectNodes = @('Local breakout')
    Items = @([PSCustomObject]@{ Name = 'New node'; ReconnectOnly = $false })
}
$ai = [PSCustomObject]@{ Id = 10; Name = 'ai'; Path = 'C:\AI\ai.exe' }
$browser = [PSCustomObject]@{ Id = 11; Name = 'browser'; Path = 'C:\Browser\browser.exe' }
$script:snapshot = [PSCustomObject]@{
    Procs = @{ 10 = $ai; 11 = $browser }
    PortToPid = @{ '127.0.0.1|56001>127.0.0.1|7897' = 10; '127.0.0.1|56002>127.0.0.1|7897' = 11; '::1|56001>::1|7897' = 11 }
    Conns = @()
    ConnectionsAvailable = $true
}
function Flow(
    [int]$Id, [string]$SourceIp, [int]$SourcePort, [string]$Network = 'tcp',
    [string[]]$Chains = @('Old node', 'AI group'), [string]$ProcessName = '', [string]$ProcessPath = ''
) {
    [PSCustomObject]@{
        id = '00000000-0000-0000-0000-' + $Id.ToString('000000000000')
        chains = $Chains; rule = 'DomainSuffix'; rulePayload = 'example.test'
        metadata = [PSCustomObject]@{
            sourceIP = $SourceIp; sourcePort = "$SourcePort"; network = $Network
            inboundIP = if ($SourceIp -eq '::1') { '::1' } else { '127.0.0.1' }
            inboundPort = '7897'
            host = 'ai.example.test'; process = $ProcessName; processPath = $ProcessPath
        }
    }
}

$ours = Flow 1 '127.0.0.1' 56001
$theirs = Flow 2 '127.0.0.1' 56002
$v6Theirs = Flow 3 '::1' 56001
$remote = Flow 4 '192.168.42.5' 56001
$udp = Flow 5 '127.0.0.1' 56001 'udp'
$clashOwned = Flow 6 '198.18.0.1' 56100 'udp' @('Old node', 'AI group') 'ai.exe' 'C:\AI\ai.exe'
$otherGroup = Flow 7 '127.0.0.1' 56001 'tcp' @('Some node', 'General group')
$direct = Flow 8 '127.0.0.1' 56001 'tcp' @('Local breakout', 'Bypass group')
$oldDirectInGroup = Flow 17 '127.0.0.1' 56001 'tcp' @('DIRECT', 'AI group')
$unknown = Flow 9 '127.0.0.1' 56001 'tcp' @()
$current = Flow 10 '127.0.0.1' 56001 'tcp' @('New node', 'AI group')
$mapped = Flow 11 '::ffff:127.0.0.1' 56001
$generic = Flow 12 '198.18.0.1' 56101 'tcp' @('Old node', 'AI group') 'language_server.exe' 'C:\OtherIDE\language_server.exe'

$script:passed = 0
$script:failures = 0
function Check([string]$Name, [scriptblock]$Test) {
    try { & $Test; $script:passed++; Write-Host "PASS $Name" }
    catch { $script:failures++; Write-Host "FAIL $Name - $($_.Exception.Message)" }
}
function Equal($Expected, $Actual) {
    if ($Actual -cne $Expected) { throw "Expected [$Expected], got [$Actual]" }
}
function Recognize([object[]]$Connections) {
    $snapshot.Conns = $Connections
    Get-AppLiveRecognition $app $snapshot $state
}

Check 'Same host is not the same app if TCP ownership proves otherwise' {
    $result = Recognize @($ours, $theirs, $v6Theirs)
    Equal 1 $result.ProxyConns
    Equal $ours.id ($result.ConnectionIds -join ',')
}
Check 'Non-loopback or UDP endpoints never inherit a matching TCP PID by port' {
    $result = Recognize @($remote, $udp)
    Equal 0 $result.ProxyConns
    Equal 2 $result.HostHintConns
    Equal 0 @($result.ConnectionIds).Count
}
Check 'Different or missing Clash inbound endpoint cannot borrow the proxy socket PID' {
    $different = Flow 15 '127.0.0.1' 56001
    $unreported = Flow 16 '127.0.0.1' 56001
    $different.metadata.inboundPort = '7898'
    $unreported.metadata.inboundIP = ''
    $result = Recognize @($different, $unreported)
    Equal 0 $result.ProxyConns
    Equal 2 $result.HostHintConns
}
Check 'Clash process evidence can identify UDP traffic and shared runtimes need an app path' {
    $result = Recognize @($clashOwned, $generic)
    Equal 1 $result.ProxyConns
    Equal $clashOwned.id ($result.ConnectionIds -join ',')
    Equal 'ClashProcess' $result.RouteEvidence[0].Evidence
}
Check 'A different install path with the same executable name stays out of the app' {
    $wrongAi = Flow 13 '198.18.0.1' 56100 'tcp' @('Old node', 'AI group') 'ai.exe' 'C:\OtherFolder\ai.exe'
    $result = Recognize @($wrongAi)
    Equal 0 $result.ProxyConns
    Equal 0 @($result.ConnectionIds).Count
}
Check 'A broad install folder does not give an unrelated executable ownership' {
    $unrelated = Flow 19 '198.18.0.1' 56102 'udp' @('Old node', 'AI group') 'unrelated.exe' 'C:\AI\unrelated.exe'
    $helper = Flow 20 '198.18.0.1' 56103 'udp' @('Old node', 'AI group') 'language_server.exe' 'C:\AI\language_server.exe'
    $result = Recognize @($unrelated, $helper)
    Equal 1 $result.ProxyConns
    Equal $helper.id ($result.ConnectionIds -join ',')
}
Check 'Apps configured with only a name produce a name hint even with a reported executable' {
    $nameOnlyApp = $app.PSObject.Copy()
    $nameOnlyApp.PathPrefixes = @()
    $snapshot.Conns = @((Flow 21 '198.18.0.1' 56102 'tcp' @('Old node', 'AI group') 'ai.exe' 'C:\OtherApp\ai.exe'))
    $result = Get-AppLiveRecognition $nameOnlyApp $snapshot $state
    Equal 0 $result.ProxyConns
    Equal 'ProcessHint' $result.RouteEvidence[0].Evidence
    Equal 0 @($result.ConnectionIds).Count
}
Check 'A process name without its registered path is only a clue' {
    $nameOnly = Flow 14 '198.18.0.1' 56100 'tcp' @('Old node', 'AI group') 'ai.exe'
    $result = Recognize @($nameOnly)
    Equal 0 $result.ProxyConns
    Equal 'ProcessHint' $result.RouteEvidence[0].Evidence
    Equal 0 @($result.ConnectionIds).Count
}
Check 'IPv4 mapped IPv6 socket matches the IPv4 endpoint' {
    $result = Recognize @($mapped)
    Equal $mapped.id ($result.ConnectionIds -join ',')
    Equal 'SocketOwner' $result.RouteEvidence[0].Evidence
}
Check 'Route evidence distinguishes selected group, other group, direct and unknown' {
    $result = Recognize @($ours, $otherGroup, $direct, $unknown)
    Equal 2 $result.ProxyConns
    Equal 1 $result.DirectConns
    Equal 'SelectedGroup,OtherProxy,Direct,Unknown' (($result.RouteEvidence | Select-Object -ExpandProperty Route) -join ',')
    Equal 'DomainSuffix' $result.RouteEvidence[0].Rule
}
Check 'A failed read is distinct from a successful empty snapshot' {
    $snapshot.ConnectionsAvailable = $false
    try { Equal $false (Recognize @()).ConnectionsAvailable }
    finally { $snapshot.ConnectionsAvailable = $true }
    Equal $true (Recognize @()).ConnectionsAvailable
}
Check 'Scoped cleanup closes only owned old connections in the selected group' {
    $recordedDeleteIds = [System.Collections.Generic.List[string]]::new()
    $before = $state.PSObject.Copy()
    $before.Current = 'Old node'
    function Get-LiveNetworkSnapshot { $snapshot }
    function Invoke-Clash($Pipe, $Method, $Path) {
        if ($Method -eq 'GET') { return @{ now = 'New node' } }
        if ($Method -eq 'DELETE') { $recordedDeleteIds.Add(($Path -split '/')[-1]); return $true }
        throw "Unexpected controller operation $Method"
    }
    $snapshot.Conns = @($ours, $theirs, $remote, $otherGroup, $direct, $current, $clashOwned, $unknown, $oldDirectInGroup)
    $null = Set-Route $before 'New node' $false @($app) -VerifiedSelection
    Equal ($ours.id + ',' + $clashOwned.id + ',' + $oldDirectInGroup.id) ($recordedDeleteIds -join ',')
}
Check 'Routes output leaves connection IDs and executable paths out of UI payload' {
    $pathRule = Flow 18 '127.0.0.1' 56001
    $pathRule.rule = 'ProcessPathRegex'
    $pathRule.rulePayload = 'C:\AI\ai.exe'
    $snapshot.Conns = @($ours, $pathRule)
    $routes = Get-AppRoutingReport $state $snapshot @($app)
    Equal $true $routes.ConnectionsAvailable
    Equal 'SelectedGroup' $routes.Apps[0].Connections[0].Route
    Equal $false ([bool]$routes.Apps[0].Connections[0].PSObject.Properties['Id'])
    Equal $false ([bool]$routes.Apps[0].PSObject.Properties['SampleExe'])
    Equal 'example.test' $routes.Apps[0].Connections[0].RulePayload
    Equal $null $routes.Apps[0].Connections[1].RulePayload
}
Write-Host "$script:passed passed, $script:failures failed."
if ($script:failures) { exit 1 }
