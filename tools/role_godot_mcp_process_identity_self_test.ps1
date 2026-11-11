param([string]$RecoveryFixtureRoot = "", [string]$StorageRoot = "")

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

$modulePath = Join-Path $PSScriptRoot "role_godot_mcp_process_identity.psm1"
Import-Module -Name $modulePath -Force -ErrorAction Stop

$checks = 0
$failures = [Collections.Generic.List[string]]::new()

function Assert-IdentityContract {
    param(
        [Parameter(Mandatory = $true)][bool]$Condition,
        [Parameter(Mandatory = $true)][string]$Message
    )
    $script:checks += 1
    if (-not $Condition) {
        $script:failures.Add($Message)
    }
}

function Assert-IdentityContractThrows {
    param(
        [Parameter(Mandatory = $true)][scriptblock]$Action,
        [Parameter(Mandatory = $true)][string]$Message
    )
    $script:checks += 1
    try {
        & $Action
        $script:failures.Add($Message)
    } catch {
        # Expected fail-closed path.
    }
}

$canonical = "2026-08-09T01:02:03.1234567Z"
$expectedUtc = [DateTime]::ParseExact(
    $canonical,
    "o",
    [Globalization.CultureInfo]::InvariantCulture,
    [Globalization.DateTimeStyles]::RoundtripKind
).ToUniversalTime()
$jsonToken = ('{"process_start_time_utc":"' + $canonical + '"}' |
    ConvertFrom-Json).process_start_time_utc

Assert-IdentityContract `
    -Condition ($jsonToken -is [DateTime]) `
    -Message "ConvertFrom-Json must exercise the DateTime materialization regression."
$jsonUtc = ConvertTo-RoleGodotProcessStartUtc -Token $jsonToken
Assert-IdentityContract `
    -Condition ($jsonUtc.Kind -eq [DateTimeKind]::Utc -and $jsonUtc.Ticks -eq $expectedUtc.Ticks) `
    -Message "JSON-materialized DateTime must preserve UTC ticks."

$dateTimeUtc = ConvertTo-RoleGodotProcessStartUtc -Token $expectedUtc
Assert-IdentityContract `
    -Condition ($dateTimeUtc.Ticks -eq $expectedUtc.Ticks) `
    -Message "UTC DateTime must preserve exact ticks."

$offsetToken = [DateTimeOffset]::ParseExact(
    "2026-08-09T10:02:03.1234567+09:00",
    "o",
    [Globalization.CultureInfo]::InvariantCulture,
    [Globalization.DateTimeStyles]::None
)
$offsetUtc = ConvertTo-RoleGodotProcessStartUtc -Token $offsetToken
Assert-IdentityContract `
    -Condition ($offsetUtc.Ticks -eq $expectedUtc.Ticks) `
    -Message "DateTimeOffset must normalize to the same UTC instant."

$stringUtc = ConvertTo-RoleGodotProcessStartUtc -Token $canonical
Assert-IdentityContract `
    -Condition ($stringUtc.Ticks -eq $expectedUtc.Ticks) `
    -Message "Canonical Z string must preserve exact UTC ticks."
$offsetStringUtc = ConvertTo-RoleGodotProcessStartUtc `
    -Token "2026-08-09T10:02:03.1234567+09:00"
Assert-IdentityContract `
    -Condition ($offsetStringUtc.Ticks -eq $expectedUtc.Ticks) `
    -Message "Canonical offset string must normalize to the same UTC instant."

Assert-IdentityContract `
    -Condition (Test-RoleGodotProcessStartIdentity `
        -ExpectedToken $jsonToken `
        -ActualStartTime $expectedUtc) `
    -Message "Exact creation-time identity must pass."
Assert-IdentityContract `
    -Condition (-not (Test-RoleGodotProcessStartIdentity `
        -ExpectedToken $jsonToken `
        -ActualStartTime $expectedUtc.AddTicks(1))) `
    -Message "One-tick PID-reuse mismatch must fail."

Assert-IdentityContractThrows `
    -Action { ConvertTo-RoleGodotProcessStartUtc -Token $null } `
    -Message "Null creation-time token must fail closed."
Assert-IdentityContractThrows `
    -Action { ConvertTo-RoleGodotProcessStartUtc -Token "   " } `
    -Message "Blank creation-time token must fail closed."
Assert-IdentityContractThrows `
    -Action { ConvertTo-RoleGodotProcessStartUtc -Token "not-a-time" } `
    -Message "Invalid creation-time token must fail closed."
Assert-IdentityContractThrows `
    -Action { ConvertTo-RoleGodotProcessStartUtc -Token "2026-08-09T01:02:03.1234567" } `
    -Message "Timezone-free creation-time string must fail closed."
Assert-IdentityContractThrows `
    -Action { ConvertTo-RoleGodotProcessStartUtc -Token ([pscustomobject]@{ value = $canonical }) } `
    -Message "Object-shaped creation-time token must fail closed."
Assert-IdentityContractThrows `
    -Action { ConvertTo-RoleGodotProcessStartUtc -Token ([DateTime]::SpecifyKind($expectedUtc, [DateTimeKind]::Unspecified)) } `
    -Message "Unspecified DateTime must fail closed."

foreach ($scriptName in @("invoke_role_godot_mcp.ps1", "stop_role_godot_mcp.ps1")) {
    $source = Get-Content -LiteralPath (Join-Path $PSScriptRoot $scriptName) -Raw
    Assert-IdentityContract `
        -Condition ($source.Contains("role_godot_mcp_process_identity.psm1") -and
            $source.Contains("Test-RoleGodotProcessStartIdentity")) `
        -Message "$scriptName must use the shared process-start identity helper."
}


# Load only the launcher's private pure/archival helpers; never dot-source its entry point.
$launcherPath = Join-Path $PSScriptRoot "launch_role_godot_mcp.ps1"
$parseTokens = $null
$parseErrors = $null
$launcherAst = [Management.Automation.Language.Parser]::ParseFile($launcherPath, [ref]$parseTokens, [ref]$parseErrors)
Assert-IdentityContract -Condition ($parseErrors.Count -eq 0) -Message "Launcher must parse before recovery helpers are tested."
foreach ($helperName in @("Get-RoleStartupDisposition", "Test-RoleMetadataBinding", "Assert-RoleMetadataPathChain", "Get-RoleMetadataHashes", "Archive-RoleIdentityRecords")) {
    $matches = @($launcherAst.FindAll({ param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -ceq $helperName }, $true))
    Assert-IdentityContract -Condition ($matches.Count -eq 1) -Message "Recovery helper must have one definition: $helperName"
    if ($matches.Count -eq 1) { . ([scriptblock]::Create($matches[0].Extent.Text)) }
}
$cases = @(
    @{ Label="fresh"; Present=$false; Valid=$false; State="absent"; Complete=$true; Owned=0; Port=0; Changed=$false; Expected="Fresh" },
    @{ Label="exited record"; Present=$true; Valid=$true; State="absent"; Complete=$true; Owned=0; Port=0; Changed=$false; Expected="ArchiveStaleMetadata" },
    @{ Label="foreign PID record"; Present=$true; Valid=$true; State="foreign"; Complete=$true; Owned=0; Port=0; Changed=$false; Expected="ArchiveStaleMetadata" },
    @{ Label="live project"; Present=$true; Valid=$true; State="unknown"; Complete=$true; Owned=1; Port=0; Changed=$false; Expected="RejectLiveRoleOrPort" },
    @{ Label="occupied port"; Present=$true; Valid=$true; State="foreign"; Complete=$true; Owned=0; Port=1; Changed=$false; Expected="RejectLiveRoleOrPort" },
    @{ Label="unreadable Godot"; Present=$true; Valid=$true; State="unknown"; Complete=$true; Owned=0; Port=0; Changed=$false; Expected="RejectUncertain" },
    @{ Label="incomplete scan"; Present=$true; Valid=$true; State="foreign"; Complete=$false; Owned=0; Port=0; Changed=$false; Expected="RejectUncertain" },
    @{ Label="partial metadata"; Present=$true; Valid=$false; State="absent"; Complete=$true; Owned=0; Port=0; Changed=$false; Expected="RejectUncertain" },
    @{ Label="concurrent observation"; Present=$true; Valid=$true; State="foreign"; Complete=$true; Owned=0; Port=0; Changed=$true; Expected="RejectUncertain" },
    @{ Label="contradictory fresh state"; Present=$false; Valid=$false; State="foreign"; Complete=$true; Owned=0; Port=0; Changed=$false; Expected="RejectUncertain" },
    @{ Label="invalid count"; Present=$true; Valid=$true; State="foreign"; Complete=$true; Owned=-1; Port=0; Changed=$false; Expected="RejectUncertain" }
)
foreach ($case in $cases) {
    $actual = Get-RoleStartupDisposition -MetadataPresent $case.Present -MetadataValid $case.Valid -StoredPidState $case.State -OwnershipScanComplete $case.Complete -OwnedProcessCount $case.Owned -ListenerCount $case.Port -ObservationChanged $case.Changed
    Assert-IdentityContract -Condition ($actual -ceq $case.Expected) -Message ("Startup classification: " + $case.Label)
}
$binding = [pscustomobject]@{ pid=4532; endpoint_owner_pid=4532; worktree="D:\fixture"; role="Supervisor"; port=23207; godot_path="D:\fixture\Godot.exe"; endpoint="http://127.0.0.1:23207/"; process_start_time_utc=$canonical }
$bindingArgs = @{Root="D:\fixture";ExpectedRole="Supervisor";ExpectedPort=23207;ExpectedExe="D:\fixture\Godot.exe";PidText="4532";EndpointText="http://127.0.0.1:23207/"}
Assert-IdentityContract -Condition (Test-RoleMetadataBinding -Record $binding @bindingArgs) -Message "Complete matching record is eligible for classification, never a process authorization."
foreach ($field in @("worktree", "role", "port", "godot_path", "endpoint_owner_pid", "process_start_time_utc")) {
    $copy = $binding | Select-Object *
    $copy.$field = if ($field -in @("port", "endpoint_owner_pid")) { -1 } else { "invalid" }
    Assert-IdentityContract -Condition (-not (Test-RoleMetadataBinding -Record $copy @bindingArgs)) -Message "Malformed record fails closed: $field"
}
$archiveAst = @($launcherAst.FindAll({ param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -ceq "Archive-RoleIdentityRecords" }, $true))[0]
Assert-IdentityContract -Condition ($archiveAst.Extent.Text -notmatch "Stop-Process|CloseMainWindow|Start-Process|auth.token|funplay_mcp_settings") -Message "Metadata archival has no process, token or safety-setting operations."

$identityWrites = @($launcherAst.FindAll({
    param($node)
    $node -is [Management.Automation.Language.InvokeMemberExpressionAst] -and
        $node.Member -is [Management.Automation.Language.StringConstantExpressionAst] -and
        $node.Member.Value -ceq "WriteAllText" -and
        $node.Arguments[0] -is [Management.Automation.Language.VariableExpressionAst] -and
        $node.Arguments[0].VariablePath.UserPath -cin @("endpointPath", "pidPath", "connectionPath")
}, $true) | Sort-Object { $_.Extent.StartOffset })
$readyRecord = @($launcherAst.FindAll({
    param($node)
    $node -is [Management.Automation.Language.AssignmentStatementAst] -and
        $node.Left -is [Management.Automation.Language.VariableExpressionAst] -and
        $node.Left.VariablePath.UserPath -ceq "connection"
}, $true))
Assert-IdentityContract -Condition (
    $identityWrites.Count -eq 3 -and $readyRecord.Count -eq 1 -and
    $identityWrites[0].Extent.StartOffset -gt $readyRecord[0].Extent.EndOffset -and
    $identityWrites[0].Arguments[0].VariablePath.UserPath -ceq "endpointPath" -and
    $identityWrites[1].Arguments[0].VariablePath.UserPath -ceq "pidPath" -and
    $identityWrites[2].Arguments[0].VariablePath.UserPath -ceq "connectionPath"
) -Message "Publish role identity records only after building the verified connection."

if ($RecoveryFixtureRoot) {
    Import-Module (Join-Path $PSScriptRoot "local_storage_policy.psm1") -Force
    $storage = Get-SpaceSyndicateStorage -ProjectPath (Split-Path -Parent $PSScriptRoot) -StorageRoot $StorageRoot -ReadOnly
    $fixtureRoot = Assert-SpaceSyndicateOutputPath -Path $RecoveryFixtureRoot -ApprovedRoot $storage.Root
    Assert-RoleMetadataPathChain $fixtureRoot
    if (Test-Path -LiteralPath $fixtureRoot) { throw "Recovery fixture root must be fresh." }

    $busyRoot = Join-Path $fixtureRoot "busy-stop"
    [IO.Directory]::CreateDirectory($busyRoot) | Out-Null
    $roleOperation = Enter-RoleGodotWorkspaceOperation -ResolvedWorktree $busyRoot
    try {
        $stopScript = Join-Path $PSScriptRoot "stop_role_godot_mcp.ps1"
        $stopOutput = & (Join-Path $PSHOME "pwsh.exe") -NoProfile -File $stopScript -Worktree $busyRoot 2>&1
        $stopExit = $LASTEXITCODE
        Assert-IdentityContract -Condition (
            $stopExit -eq 1 -and
            ($stopOutput -join " ").Contains("Another role operation is already active for this worktree.")
        ) -Message "A concurrent stop must refuse while startup holds the worktree lock."
        Assert-IdentityContract -Condition (
            -not (Test-Path -LiteralPath (Join-Path $busyRoot ".codex-godot"))
        ) -Message "A refused stop must leave the worktree metadata untouched."
    } finally {
        $roleOperation.ReleaseMutex()
        $roleOperation.Dispose()
    }

    $partialRoot = Join-Path $fixtureRoot "partial-stop"
    $partialMetadata = Join-Path $partialRoot ".codex-godot"
    [IO.Directory]::CreateDirectory($partialMetadata) | Out-Null
    $partialEndpoint = Join-Path $partialMetadata "endpoint.txt"
    [IO.File]::WriteAllText($partialEndpoint, "http://127.0.0.1:23207/")
    $partialHash = (Get-FileHash -LiteralPath $partialEndpoint).Hash
    $stopOutput = & (Join-Path $PSHOME "pwsh.exe") -NoProfile -File $stopScript -Worktree $partialRoot 2>&1
    $stopExit = $LASTEXITCODE
    Assert-IdentityContract -Condition (
        $stopExit -eq 1 -and ($stopOutput -join " ").Contains("Role identity records are incomplete.")
    ) -Message "A stop with incomplete identity records must refuse."
    Assert-IdentityContract -Condition (
        (Test-Path -LiteralPath $partialEndpoint) -and (Get-FileHash -LiteralPath $partialEndpoint).Hash -ceq $partialHash
    ) -Message "A refused stop must preserve incomplete identity records."

    foreach ($caseName in @("success", "changed", "refused")) {
        $caseRoot = Join-Path $fixtureRoot $caseName
        $metadataRoot = Join-Path $caseRoot "records"
        $archiveRoot = Join-Path $caseRoot "archive"
        [IO.Directory]::CreateDirectory($metadataRoot) | Out-Null
        foreach ($name in @("godot.pid", "connection.json", "endpoint.txt")) {
            [IO.File]::WriteAllText((Join-Path $metadataRoot $name), "synthetic.$caseName.$name", [Text.UTF8Encoding]::new($false))
        }
        $syntheticToken = Join-Path $metadataRoot "auth.token"
        [IO.File]::WriteAllText($syntheticToken, "synthetic-non-secret-token", [Text.UTF8Encoding]::new($false))
        $tokenHash = (Get-FileHash -LiteralPath $syntheticToken).Hash
        $expectedHashes = Get-RoleMetadataHashes -MetadataDirectory $metadataRoot
        if ($caseName -eq "success") {
            $result = Archive-RoleIdentityRecords -MetadataDirectory $metadataRoot -ArchiveDirectory $archiveRoot -ExpectedHashes $expectedHashes -BeforeMove {}
            Assert-IdentityContract -Condition ($result -ceq $archiveRoot) -Message "Eligible stale records archive without invoking a process."
            foreach ($name in $expectedHashes.Keys) {
                Assert-IdentityContract -Condition ((Get-FileHash -LiteralPath (Join-Path $archiveRoot $name)).Hash -ceq $expectedHashes[$name] -and -not (Test-Path -LiteralPath (Join-Path $metadataRoot $name))) -Message "Original bytes moved and retained: $name"
            }
        } elseif ($caseName -eq "changed") {
            $callback = { [IO.File]::WriteAllText((Join-Path $metadataRoot "godot.pid"), "concurrent-fixture-change") }
            Assert-IdentityContractThrows -Action { Archive-RoleIdentityRecords -MetadataDirectory $metadataRoot -ArchiveDirectory $archiveRoot -ExpectedHashes $expectedHashes -BeforeMove $callback } -Message "Concurrent file change stops before archival."
            Assert-IdentityContract -Condition (-not (Test-Path -LiteralPath $archiveRoot)) -Message "Concurrent change creates no archive directory."
            Assert-IdentityContract -Condition (@(Get-ChildItem -LiteralPath $metadataRoot -File).Count -eq 4) -Message "Concurrent change moves no records."
        } else {
            $callback = { throw "Synthetic ownership query failed." }
            Assert-IdentityContractThrows -Action { Archive-RoleIdentityRecords -MetadataDirectory $metadataRoot -ArchiveDirectory $archiveRoot -ExpectedHashes $expectedHashes -BeforeMove $callback } -Message "Ownership query failure stops recovery."
            Assert-IdentityContract -Condition (-not (Test-Path -LiteralPath $archiveRoot)) -Message "Rejected recovery has no archive side effect."
            foreach ($name in $expectedHashes.Keys) {
                Assert-IdentityContract -Condition ((Get-FileHash -LiteralPath (Join-Path $metadataRoot $name)).Hash -ceq $expectedHashes[$name]) -Message "Rejected recovery retains exact source bytes: $name"
            }
        }
        Assert-IdentityContract -Condition ((Get-FileHash -LiteralPath $syntheticToken).Hash -ceq $tokenHash) -Message "Token bytes unchanged in fixture: $caseName"
    }
}

if ($failures.Count -ne 0) {
    foreach ($failure in $failures) {
        Write-Error $failure
    }
    Write-Output (
        "ROLE_GODOT_MCP_PROCESS_IDENTITY_SELF_TEST|checks={0}|failures={1}|status=FAIL" -f
        $checks,
        $failures.Count
    )
    exit 1
}

Write-Output (
    "ROLE_GODOT_MCP_PROCESS_IDENTITY_SELF_TEST|checks={0}|failures=0|status=PASS" -f
    $checks
)
