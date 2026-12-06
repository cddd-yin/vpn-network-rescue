param([string]$ScriptPath = (Join-Path $PSScriptRoot '..\AI-Recover.ps1'))

$ErrorActionPreference = 'Stop'
$tokens = $null
$parseErrors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($ScriptPath, [ref]$tokens, [ref]$parseErrors)
if ($parseErrors.Count) { throw ($parseErrors -join [Environment]::NewLine) }

# Load the production functions without launching WPF or contacting Clash.
foreach ($statement in $ast.EndBlock.Statements) {
    if ($statement -is [System.Management.Automation.Language.FunctionDefinitionAst]) {
        . ([scriptblock]::Create($statement.Extent.Text))
    }
}

Add-Type -AssemblyName System.Net.Http
$handlerCode = @'
using System.Net;
using System.Net.Http;
using System.Net.Sockets;
using System.Text;
using System.Threading;
using System.Threading.Tasks;

public sealed class RescueTestHandler : HttpMessageHandler
{
    private readonly int status;
    private readonly string body;
    public RescueTestHandler(int status, string body) { this.status = status; this.body = body; }
    protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage req, CancellationToken cancel)
    {
        return Task.FromResult(new HttpResponseMessage((HttpStatusCode)status) {
            Content = new StringContent(body, Encoding.UTF8, "application/json")
        });
    }
}
public sealed class RescueConnectProxy : System.IDisposable
{
    private readonly TcpListener listener = new TcpListener(IPAddress.Loopback, 0);
    public int Port { get { return ((IPEndPoint)listener.LocalEndpoint).Port; } }
    public RescueConnectProxy()
    {
        listener.Start();
        Task.Run(() =>
        {
            try
            {
                using (var client = listener.AcceptTcpClient())
                using (var network = client.GetStream())
                {
                    network.ReadTimeout = 3000;
                    var window = 0;
                    for (var i = 0; i < 8192; i++)
                    {
                        int next = network.ReadByte();
                        if (next < 0) return;
                        window = (window << 8) | next;
                        if (window == 0x0d0a0d0a) break;
                    }
                    var data = Encoding.ASCII.GetBytes(
                        "HTTP/1.1 407 Proxy Authentication Required\r\n" +
                        "Proxy-Authenticate: Basic realm=\"test\"\r\nContent-Length: 0\r\nConnection: close\r\n\r\n");
                    network.Write(data, 0, data.Length);
                }
            }
            catch (System.IO.IOException) { }
            catch (SocketException) { }
            catch (System.ObjectDisposedException) { }
        });
    }
    public void Dispose() { listener.Stop(); }
}
'@
if ($PSVersionTable.PSEdition -eq 'Desktop') {
    Add-Type -ReferencedAssemblies 'System.Net.Http.dll' -TypeDefinition $handlerCode
} else {
    Add-Type -TypeDefinition $handlerCode
}

$script:failures = @()
$script:passed = 0
function Check([string]$Name, [scriptblock]$Test) {
    try { & $Test; $script:passed++; Write-Host "PASS $Name" }
    catch { $script:failures += "$Name - $($_.Exception.Message)"; Write-Host "FAIL $($script:failures[-1])" }
}
function Equal($Expected, $Actual) {
    if ($Actual -cne $Expected) { throw "Expected [$Expected], got [$Actual]" }
}
function Probe([int]$HttpStatus, [string]$Body = '', [string]$Url = 'https://daily-cloudcode-pa.googleapis.com/v1internal:loadCodeAssist') {
    $client = [Net.Http.HttpClient]::new([RescueTestHandler]::new($HttpStatus, $Body))
    try { Test-SingleEndpoint $client 'antigravity' 'Antigravity' 'POST' $Url '{}' }
    finally { $client.Dispose() }
}

$locationBody = '{"error":{"code":400,"message":"User location is not supported for the API use.","status":"FAILED_PRECONDITION"}}'
Check 'Ordinary HTTP 400 remains an HTTP error' { Equal 'HttpError' (Probe 400 '{"error":{"message":"Malformed request"}}').Result }
Check 'Google structured location error is identified' { Equal 'RegionBlocked' (Probe 400 $locationBody).Result }
Check 'An unrelated hostname cannot mimic the location error' {
    Equal 'HttpError' (Probe 400 $locationBody 'https://daily-cloudcode-pa.googleapis.com.example.org/').Result
}
Check 'Google structured 403 reason is recognized' {
    Equal 'RegionBlocked' (Probe 403 '{"error":{"details":[{"reason":"UNSUPPORTED_LOCATION"}]}}').Result
}
Check 'An oversized response remains an ordinary HTTP error' {
    Equal 'HttpError' (Probe 400 (' ' * 9000 + $locationBody)).Result
}
Check 'HTTP 401 reports reachable with authentication required' { Equal 'AuthenticationRequired' (Probe 401).Result }
Check 'HTTP 429 reports rate limiting' { Equal 'RateLimited' (Probe 429).Result }
Check 'HTTP 503 reports service failure' { Equal 'ServiceUnavailable' (Probe 503).Result }
Check 'HTTP 407 reports a proxy issue' { Equal 'ProxyUnavailable' (Probe 407).Result }
Check 'A real HTTPS CONNECT 407 is classified as a proxy issue' {
    $proxy = [RescueConnectProxy]::new()
    $handler = [Net.Http.HttpClientHandler]::new()
    $handler.Proxy = [Net.WebProxy]::new("http://127.0.0.1:$($proxy.Port)")
    $client = [Net.Http.HttpClient]::new($handler)
    $client.Timeout = [TimeSpan]::FromSeconds(4)
    try {
        $probe = Test-SingleEndpoint $client 'sample' 'Sample' 'GET' 'https://example.invalid/'
        Equal 'ProxyUnavailable' $probe.Result
        Equal 407 $probe.HttpStatus
    }
    finally { $client.Dispose(); $proxy.Dispose() }
}
Check 'HTTP 451 reports region restriction' { Equal 'RegionBlocked' (Probe 451).Result }
Check 'HTTP 204 reports reachability' { Equal 'HttpResponse' (Probe 204).Result }
Check 'Read-only app loading does not create a missing config' {
    $script:appWrites = 0
    function Save-ManagedApps { $script:appWrites++ }
    $appsFile = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString())
    Equal 2 @(Load-ManagedApps -ReadOnly).Count
    Equal 0 $script:appWrites
}
Check 'Group speed test requires the expected HTTP success code' {
    $script:delayPath = ''
    function Invoke-Clash($Pipe, $Method, $Path) {
        if ($Path -like '/proxies/*') { return @{ type = 'Selector' } }
        $script:delayPath = $Path
        return @{ candidate = 2 }
    }
    function Get-RouteState($Group, $DelayMap) { $DelayMap }
    $delays = Invoke-GroupSpeedtest @{ Pipe = 'mock'; Group = 'test group' }
    Equal 2 $delays.candidate
    Equal $true ($script:delayPath -like '/group/test%20group/delay?*&expected=204')
}
Check 'Group speed test skips an automatic group after config reload' {
    $script:delayCalled = $false
    function Invoke-Clash($Pipe, $Method, $Path) {
        if ($Path -like '/proxies/*') { return @{ type = 'URLTest' } }
        $script:delayCalled = $true
    }
    function Get-RouteState {}
    $failure = $null
    try { $null = Invoke-GroupSpeedtest @{ Pipe = 'mock'; Group = 'test group' } } catch { $failure = $_ }
    Equal $true ($null -ne $failure)
    Equal $false $script:delayCalled
}
Check 'Repair preview does not send custom methods or a modified built-in request' {
    $observed = [System.Collections.Generic.List[string]]::new()
    function Test-SingleEndpoint($Client, $AppId, $Name, $Method, $Url, $JsonBody) {
        $observed.Add($AppId)
        [PSCustomObject]@{
            AppId=$AppId; Name=$Name; Url=$Url; Result='HttpResponse'; HttpStatus=204; ElapsedMs=10
            Badge='Test'; Summary='Test response'
        }
    }
    $state = [PSCustomObject]@{ Mode='rule'; Group='test'; Current='sample'; Port=7897; SysProxyEnabled=$true; TunEnabled=$false }
    $settings = @(
        @{ Id='custom'; Name='Custom'; ProbeMethod='POST'; ProbeUrl='https://test.example/'; ProbeBody='{}' }
        @{ Id='changed'; Name='Changed'; ProbeMethod='POST'; ProbeUrl='https://daily-cloudcode-pa.googleapis.com/v1internal:loadCodeAssist'; ProbeBody='{"extra":true}' }
        @{ Id='built-in'; Name='Built-in'; ProbeMethod='POST'; ProbeUrl='https://daily-cloudcode-pa.googleapis.com/v1internal:loadCodeAssist'; ProbeBody='{}' }
        @{ Id='get'; Name='Get'; ProbeMethod='GET'; ProbeUrl='https://test.example/'; ProbeBody='' }
    )
    $diagnosis = Get-ConnectionDiagnostic $state $settings -PreviewOnly
    Equal 'built-in,get' ($observed -join ',')
    Equal 'PartialProbe' $diagnosis.Status
    Equal $false $diagnosis.AllOk
    Equal 2 @($diagnosis.Results | Where-Object Result -EQ 'SkippedMethod').Count
}
Check 'No probe is never a successful diagnosis' {
    $state = [PSCustomObject]@{ Mode = 'rule'; Group = 'test'; Current = 'original'; Port = 7897; SysProxyEnabled = $true; TunEnabled = $false }
    $diag = Get-ConnectionDiagnostic $state @()
    Equal $false $diag.AllOk
    Equal $false $diag.NeedsRouteRepair
}

$script:route = [PSCustomObject]@{
    Group = 'test group'; Current = 'original'; Pipe = 'mock'; Mode = 'rule'; Port = 7897; SysProxyEnabled = $true; TunEnabled = $false
    Items = @(
        [PSCustomObject]@{ Name = 'original'; DelayMs = 100; SortDelay = 100; ReconnectOnly = $false }
        [PSCustomObject]@{ Name = 'candidate'; DelayMs = 20; SortDelay = 20; ReconnectOnly = $false }
    )
}
$apps = @([PSCustomObject]@{ Id = 'sample' })

function Reset-RouteMock {
    $script:active = 'original'
    $script:writes = @()
    $script:diagnosedRoute = ''
    $script:behavior = 'ok'
    $script:diagnosis = [PSCustomObject]@{
        AllOk = $true; NeedsRouteRepair = $false; Status = 'EndpointReachable'; MaxElapsedMs = 2500; Message = 'HTTP 401'
    }
    $script:dnsFlushes = 0
    $script:deleted = 0
}
function Get-RouteState { $script:route }
function Invoke-GroupSpeedtest { $script:route }
function ipconfig.exe { $script:dnsFlushes++ }
function Invoke-Clash($Pipe, $Method, $Path, $Body) {
    if ($Method -eq 'GET' -and $Path -eq '/connections') {
        if ($script:behavior -eq 'external-on-cleanup') {
            $script:active = 'other'
            return @{ connections = @(@{
                id = '11111111-2222-3333-4444-555555555555'
                chains = @('test group', 'other')
            }) }
        }
        return @{ connections = @() }
    }
    if ($Method -eq 'DELETE' -and $Path -like '/connections/*') { $script:deleted++; return $true }
    if ($Method -eq 'GET' -and $Path -like '/proxies/*') { return @{ now = $script:active } }
    if ($Method -eq 'PUT' -and $Path -like '/proxies/*') {
        $script:active = ($Body | ConvertFrom-Json).name
        $script:writes += $script:active
        if ($script:behavior -eq 'put-timeout' -and $script:active -eq 'candidate') { throw 'Setter timed out after applying' }
        return
    }
    throw "Unexpected fake API request: $Method $Path"
}
function Get-ConnectionDiagnostic($State, $AppsToTest, $ExtraUrl, [switch]$IncludeTrace) {
    $script:diagnosedRoute = $State.Current
    if ($script:behavior -eq 'probe-error') { throw 'Probe interrupted' }
    if ($script:behavior -eq 'external-change') { $script:active = 'other'; throw 'Probe interrupted' }
    return $script:diagnosis
}

Check 'Candidate is verified, diagnosed by its own name and selected once' {
    Reset-RouteMock
    $result = Invoke-AutoSelectBest $script:route $apps
    Equal 'candidate' $result.Selected
    Equal 'candidate' $script:diagnosedRoute
    Equal 'candidate' ($script:writes -join ',')
}
Check 'Diagnostic exception restores the initial route' {
    Reset-RouteMock
    $script:behavior = 'probe-error'
    $failure = $null
    try { $null = Invoke-AutoSelectBest $script:route $apps } catch { $failure = $_ }
    Equal $true ($null -ne $failure)
    Equal 'original' $script:active
    Equal 'candidate,original' ($script:writes -join ',')
}
Check 'Timed-out PUT that reached the controller is rolled back' {
    Reset-RouteMock
    $script:behavior = 'put-timeout'
    $failure = $null
    try { $null = Invoke-AutoSelectBest $script:route $apps } catch { $failure = $_ }
    Equal $true ($null -ne $failure)
    Equal 'original' $script:active
}
Check 'External route change is respected during rollback' {
    Reset-RouteMock
    $script:behavior = 'external-change'
    $failure = $null
    try { $null = Invoke-AutoSelectBest $script:route $apps } catch { $failure = $_ }
    Equal $true ($null -ne $failure)
    Equal 'other' $script:active
    Equal 'candidate' ($script:writes -join ',')
}
Check 'An external change during the connection snapshot skips cleanup' {
    Reset-RouteMock
    $script:behavior = 'external-on-cleanup'
    $failure = $null
    try { $null = Invoke-AutoSelectBest $script:route $apps } catch { $failure = $_ }
    Equal $true ($null -ne $failure)
    Equal 'other' $script:active
    Equal 0 $script:deleted
}
Check 'Slow anonymous HTTP 401 alone does not trigger a route change' {
    Reset-RouteMock
    $repair = Invoke-SmartQuickFix '' $apps
    Equal 'RefreshedCurrent' $repair.Action
    Equal 0 $script:writes.Count
}
Check 'Service outage is reported without changing routes or flushing DNS' {
    Reset-RouteMock
    $script:diagnosis = [PSCustomObject]@{
        AllOk = $false; NeedsRouteRepair = $false; Status = 'ServiceIssue'; MaxElapsedMs = 100; Message = 'HTTP 503'
    }
    $repair = Invoke-SmartQuickFix '' $apps
    Equal 'DiagnosticsOnly' $repair.Action
    Equal 0 $script:writes.Count
    Equal 0 $script:dnsFlushes
}
Check 'No eligible routes after a successful PUT restores the starting route' {
    Reset-RouteMock
    $script:diagnosis.AllOk = $false
    $failure = $null
    try { $null = Invoke-AutoSelectBest $script:route $apps } catch { $failure = $_ }
    Equal $true ($null -ne $failure)
    Equal 'original' $script:active
}

Check 'Repair preview for anonymous HTTP 401 leaves the proxy, DNS and node untouched' {
    Reset-RouteMock
    function Enable-WindowsSystemProxy { throw 'Preview changed the system proxy' }
    $plan = Get-QuickFixPreview '' $apps $false
    Equal 'RefreshCurrent' $plan.Action
    Equal 'OwnedAppsInGroup' $plan.ConnectionScope
    Equal $true $plan.FlushDns
    Equal $false $plan.EnableSystemProxy
    Equal 0 $script:writes.Count
    Equal 0 $script:dnsFlushes
}
Check 'A service error needs no DNS or connection work while proxy enablement is visible' {
    Reset-RouteMock
    $unswitched = $script:route.PSObject.Copy()
    $unswitched.SysProxyEnabled = $false
    $diagnostic = @{Status='ServiceIssue'; AllOk=$false; NeedsRouteRepair=$false}
    $plan = Get-QuickFixPlan $unswitched $diagnostic $true
    Equal 'DiagnosticsOnly' $plan.Action
    Equal 'None' $plan.ConnectionScope
    Equal $true $plan.EnableSystemProxy
    Equal $false $plan.FlushDns
}
Check 'Route failure and slow successful endpoint can enter candidate testing' {
    Reset-RouteMock
    $routeFailure = @{Status='RouteIssue'; AllOk=$false; NeedsRouteRepair=$true}
    $slow = @{Status='Reachable'; AllOk=$true; NeedsRouteRepair=$false; MaxElapsedMs=1101}
    foreach ($diagnostic in @($routeFailure, $slow)) {
        $plan = Get-QuickFixPlan $script:route $diagnostic $true
        Equal 'TestCandidates' $plan.Action
        Equal 'Group' $plan.ConnectionScope
        Equal $true $plan.FlushDns
    }
}
Check 'An invalid port or unavailable current item remains diagnostic only' {
    Reset-RouteMock
    $broken = $script:route.PSObject.Copy()
    $broken.Port = 0
    $broken.SysProxyEnabled = $false
    $incomplete = @{Status='InvalidProxyPort'; AllOk=$false; NeedsRouteRepair=$false}
    $plan = Get-QuickFixPlan $broken $incomplete $true
    Equal 'DiagnosticsOnly' $plan.Action
    Equal $false $plan.EnableSystemProxy
    $missing = $script:route.PSObject.Copy()
    $missing.Items = @()
    Equal 'DiagnosticsOnly' (Get-QuickFixPlan $missing $script:diagnosis $true).Action
}
Write-Host "$script:passed passed, $($script:failures.Count) failed."
if ($script:failures.Count) { exit 1 }
