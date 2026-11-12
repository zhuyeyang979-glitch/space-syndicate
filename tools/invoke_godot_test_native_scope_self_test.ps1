[CmdletBinding()]
param(
    [string]$RunnerPath = (Join-Path $PSScriptRoot "invoke_godot_test.ps1")
)

$ErrorActionPreference = "Stop"
$runner = (Resolve-Path -LiteralPath $RunnerPath).Path
$project = Split-Path -Parent (Split-Path -Parent $runner)
$tokens = $null
$parseErrors = $null
$ast = [Management.Automation.Language.Parser]::ParseFile($runner, [ref]$tokens, [ref]$parseErrors)
if (@($parseErrors).Count -ne 0) { throw "Runner has PowerShell parse errors." }

foreach ($name in @("Get-NoForceRuntimeObservation", "New-V076IdentityRejectSnapshot")) {
    $definitions = @($ast.FindAll({
        param($node)
        $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name
    }, $true))
    if ($definitions.Count -ne 1) { throw "Expected one runner helper: $name" }
    . ([scriptblock]::Create($definitions[0].Extent.Text))
}

# Only CIM rows are simulated. The retained Process, handle, and exit are native.
$script:scopeReleaseOnQuery = $null
function Get-CimInstance {
    [CmdletBinding()]
    param([string]$ClassName, [string[]]$Property)
    if ($ClassName -cne "Win32_Process") { throw "Unexpected process query: $ClassName" }
    if ($null -ne $script:scopeReleaseOnQuery) {
        [void]$script:scopeReleaseOnQuery.Set()
        $script:scopeReleaseOnQuery = $null
    }
    $script:scopeRows
}

function Test-Observation {
    param(
        [string]$Name,
        [string]$Expected,
        [object[]]$Rows,
        [int]$ExpectedRemaining = 0
    )
    $script:scopeRows = $Rows
    $script:V076IdentityDiagnosticAttempted = $false
    $detail = ""
    try {
        $sample = Get-NoForceRuntimeObservation @observationArguments
        $actual = if ($sample.query_confirmed) { "confirmed" } else { "deferred" }
        if (@($sample.processes).Count -ne $ExpectedRemaining) {
            $detail = "Unexpected descendant count: $(@($sample.processes).Count)"
        }
    } catch {
        $detail = $_.Exception.Message
        $actual = if ($detail -match "ownership remains unresolved|scope remains unresolved|no longer denotes the retained launch") {
            "rejected"
        } else {
            "unexpected_error"
        }
    }
    $results.Add([ordered]@{
        case = $Name
        expected = $Expected
        actual = $actual
        passed = $actual -ceq $Expected -and ($actual -eq "rejected" -or $detail -eq "")
        detail = $detail
    })
}

$results = [Collections.Generic.List[object]]::new()
$executable = (Get-Process -Id $PID).Path
$eventId = [Guid]::NewGuid().ToString("N")
$readyName = "SpaceSyndicateScopeReady-$eventId"
$releaseName = "SpaceSyndicateScopeRelease-$eventId"
$ready = [Threading.EventWaitHandle]::new($false, [Threading.EventResetMode]::ManualReset, $readyName)
$release = [Threading.EventWaitHandle]::new($false, [Threading.EventResetMode]::ManualReset, $releaseName)
$fixtureScript = @"
[void][Threading.EventWaitHandle]::OpenExisting('$readyName').Set()
if (-not [Threading.EventWaitHandle]::OpenExisting('$releaseName').WaitOne(15000)) { exit 2 }
[Threading.Thread]::Sleep(100)
"@
$encodedFixture = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($fixtureScript))
$native = Start-Process -FilePath $executable -ArgumentList @(
    "-NoLogo", "-NoProfile", "-NonInteractive", "-EncodedCommand", $encodedFixture
) -WindowStyle Hidden -PassThru
try {
    if (-not $ready.WaitOne(15000)) { throw "Native fixture did not reach its release event." }
    $rootId = $native.Id
    $start = $native.StartTime
    $rootIdentity = [ordered]@{
        process_id = $rootId
        native_handle = $native.Handle.ToInt64()
        native_start_utc = $start.ToUniversalTime().ToString("o")
        project_path = $project
        executable_path = $executable
        parent_process_id = $PID
    }
    $tracked = @{}
    $observationArguments = @{
        RootProcessId = $rootId
        ResolvedProjectPath = $project
        ResolvedGodotPath = $executable
        TrackedProcesses = $tracked
        RootProcess = $native
        RootIdentity = $rootIdentity
    }
    $rootRow = [ordered]@{
        Name = "Godot_scope_fixture.exe"
        ProcessId = $rootId
        ParentProcessId = $PID
        ExecutablePath = $executable
        CreationDate = $start
    }
    $missingPath = [pscustomobject]$rootRow
    $missingPath.ExecutablePath = $null
    Test-Observation "bind a fully identified live root" "confirmed" @([pscustomobject]$rootRow)
    Test-Observation "live root with absent executable" "rejected" @($missingPath)
    $script:scopeReleaseOnQuery = $release
    Test-Observation "bound root exits while the incomplete query is being checked" "deferred" @($missingPath)
    if (-not $native.WaitForExit(15000) -or $native.ExitCode -ne 0) {
        throw "Native fixture did not exit cooperatively."
    }

    Test-Observation "exited bound root awaiting fresh CIM" "deferred" @($missingPath)
    Test-Observation "repeated incomplete query still cannot release scope" "deferred" @($missingPath)
    $child = [pscustomobject]@{
        Name = "scope_fixture_child.exe"
        ProcessId = $rootId + 1
        ParentProcessId = $rootId
        ExecutablePath = $executable
        CreationDate = $start.AddTicks(1)
    }
    Test-Observation "readable descendant remains tracked during deferral" "deferred" @($missingPath, $child) 1
    $child.ExecutablePath = $null
    Test-Observation "missing descendant executable remains a hard failure" "rejected" @($missingPath, $child)

    $foreign = [pscustomobject]@{
        Name = "Godot_foreign_fixture.exe"
        ProcessId = $rootId + 2
        ParentProcessId = 0
        ExecutablePath = $null
        CreationDate = $start
    }
    Test-Observation "unowned Godot remains a hard failure" "rejected" @($missingPath, $foreign)
    $missingPath.CreationDate = $start.AddTicks(1)
    Test-Observation "same PID with different generation" "rejected" @($missingPath)
    $missingPath.CreationDate = $start
    $missingPath.ParentProcessId = $PID + 1
    Test-Observation "same PID with different parent" "rejected" @($missingPath)
    $missingPath.ParentProcessId = $PID
    $missingPath.ExecutablePath = " "
    Test-Observation "blank but non-null executable" "rejected" @($missingPath)
    $missingPath.ExecutablePath = Join-Path (Split-Path -Parent $executable) "different.exe"
    Test-Observation "different non-null executable" "rejected" @($missingPath)
    $missingPath.ExecutablePath = $null
    Test-Observation "later complete empty query" "confirmed" @()
    $tracked.Remove($rootId)
    Test-Observation "exited PID without a prior bound row" "rejected" @($missingPath)
} finally {
    [void]$release.Set()
    try {
        if (-not $native.WaitForExit(15000)) { throw "Native fixture remains active." }
    } finally {
        $native.Dispose()
        $ready.Dispose()
        $release.Dispose()
    }
}

$failed = @($results | Where-Object { -not $_.passed })
[ordered]@{
    status = if ($failed.Count -eq 0) { "PASS" } else { "FAIL" }
    runner = $runner
    runner_sha256 = (Get-FileHash -LiteralPath $runner -Algorithm SHA256).Hash.ToLowerInvariant()
    native_fixture_exit = "confirmed"
    cim_rows = "simulated"
    checks = $results.Count
    failures = $failed
    cases = $results
} | ConvertTo-Json -Depth 6
exit [int]($failed.Count -ne 0)
