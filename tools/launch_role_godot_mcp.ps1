param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("Supervisor", "A", "B", "C")]
    [string]$Role,

    [Parameter(Mandatory = $true)]
    [ValidateRange(1, 65535)]
    [int]$Port,

    [string]$Worktree = (Get-Location).Path,

    [string]$GodotPath = $env:V075_GODOT_PATH,

    [ValidateSet("compatibility", "forward_plus")]
    [string]$Renderer = "compatibility",

    [ValidateSet("core", "full")]
    [string]$ToolProfile = "core",

    [ValidateRange(640, 7680)]
    [int]$ResolutionWidth = 1600,

    [ValidateRange(480, 4320)]
    [int]$ResolutionHeight = 960,

    [int]$StartupTimeoutSeconds = 90,

    [string]$StorageRoot = "E:\SpaceSyndicateData",

    [switch]$NoForce
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($GodotPath)) {
    throw "GodotPath is required (or set V075_GODOT_PATH)."
}

$root = (Resolve-Path -LiteralPath $Worktree).Path.TrimEnd("\")
if (-not (Test-Path -LiteralPath (Join-Path $root "project.godot"))) {
    throw "Not a Godot worktree: $root"
}
if (-not (Test-Path -LiteralPath (Join-Path $root "addons\funplay_mcp\plugin.cfg"))) {
    throw "Funplay MCP addon is missing from: $root"
}
if (-not (Test-Path -LiteralPath $GodotPath)) {
    throw "Godot executable is missing: $GodotPath"
}
$resolvedGodotPath = (Resolve-Path -LiteralPath $GodotPath).Path

$startupLockName = "Local\SpaceSyndicateMcpStartup-" + [Convert]::ToHexString(
    [Security.Cryptography.SHA256]::HashData([Text.UTF8Encoding]::new($false).GetBytes($root.ToUpperInvariant()))).Substring(0, 24)
$startupMutex = [Threading.Mutex]::new($false, $startupLockName)
$startupLockHeld = $false
try {
    try { $startupLockHeld = $startupMutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $startupLockHeld = $true }
    if (-not $startupLockHeld) { throw "Another startup/recovery is already active for this worktree." }

$roleSlug = $Role.ToLowerInvariant()
Import-Module (Join-Path $PSScriptRoot "local_storage_policy.psm1") -Force
Import-Module (Join-Path $PSScriptRoot "role_godot_mcp_process_identity.psm1") -Force
$storage = Get-SpaceSyndicateStorage -ProjectPath $root -StorageRoot $StorageRoot -ReadOnly
# Only small connection/token metadata stays beside the existing worktree.
$localRoot = Join-Path $root ".codex-godot"
$roamingRoot = Join-Path $storage.Profile "appdata-roaming"
$localAppDataRoot = Join-Path $storage.Profile "appdata-local"
$logRoot = Join-Path $storage.Evidence "editor"
$tokenPath = Join-Path $localRoot "auth.token"
$endpointPath = Join-Path $localRoot "endpoint.txt"
$connectionPath = Join-Path $localRoot "connection.json"
$pidPath = Join-Path $localRoot "godot.pid"

function Get-PortListeners {
    param([Parameter(Mandatory = $true)][int]$LocalPort)
    return @(
        Get-NetTCPConnection -State Listen -ErrorAction Stop |
            Where-Object { [int]$_.LocalPort -eq $LocalPort }
    )
}

function Get-RoleProcessRows {
    # Name classifies Godot candidates when ExecutablePath is unavailable.
    # These rows are conflicts, not proof of worktree ownership.
    $rows = @(Get-CimInstance -ClassName Win32_Process -Property ProcessId,ParentProcessId,Name,ExecutablePath,CreationDate -ErrorAction Stop)
    $conflicts = @()
    foreach ($row in $rows) {
        $name = [string]$row.Name
        $exe = [string]$row.ExecutablePath
        if ([string]::IsNullOrWhiteSpace($name) -and [string]::IsNullOrWhiteSpace($exe)) {
            throw "Process classification observation is incomplete."
        }
        $isGodot = ($name -like "Godot*" -or $exe -ieq $resolvedGodotPath -or
            (-not [string]::IsNullOrWhiteSpace($exe) -and [IO.Path]::GetFileName($exe) -like "Godot*"))
        if (-not $isGodot) { continue }
        if ($null -eq $row.ProcessId -or [long]$row.ProcessId -le 0 -or
            $null -eq $row.ParentProcessId -or $null -eq $row.CreationDate -or
            [string]::IsNullOrWhiteSpace($exe)) {
            throw "Godot conflict observation is incomplete."
        }
        $null = ConvertTo-RoleGodotProcessStartUtc -Token $row.CreationDate
        $conflicts += $row
    }
    return $conflicts
}

function Get-RoleStartupDisposition {
    param([bool]$MetadataPresent, [bool]$MetadataValid, [string]$StoredPidState,
        [bool]$OwnershipScanComplete, [int]$OwnedProcessCount, [int]$ListenerCount,
        [bool]$ObservationChanged = $false)
    if (-not $OwnershipScanComplete -or $ObservationChanged -or
        $OwnedProcessCount -lt 0 -or $ListenerCount -lt 0) { return "RejectUncertain" }
    if ($OwnedProcessCount -gt 0 -or $ListenerCount -gt 0) { return "RejectLiveRoleOrPort" }
    if (-not $MetadataPresent) {
        return $(if (-not $MetadataValid -and $StoredPidState -ceq "absent") { "Fresh" } else { "RejectUncertain" })
    }
    if (-not $MetadataValid) { return "RejectUncertain" }
    if ($StoredPidState -cin @("absent", "foreign")) { return "ArchiveStaleMetadata" }
    return "RejectUncertain"
}

function Test-RoleMetadataBinding {
    param($Record, [string]$Root, [string]$ExpectedRole, [int]$ExpectedPort,
        [string]$ExpectedExe, [string]$PidText, [string]$EndpointText)
    try {
        if ($null -eq $Record -or $PidText -notmatch "^[1-9][0-9]*$" -or
            [int]$Record.pid -ne [int]$PidText -or
            [int]$Record.endpoint_owner_pid -ne [int]$Record.pid -or
            [string]$Record.worktree -ine $Root -or [string]$Record.role -cne $ExpectedRole -or
            [int]$Record.port -ne $ExpectedPort -or [string]$Record.godot_path -ine $ExpectedExe -or
            [string]$Record.endpoint -cne "http://127.0.0.1:$ExpectedPort/" -or
            $EndpointText -cne [string]$Record.endpoint) { return $false }
        $null = ConvertTo-RoleGodotProcessStartUtc -Token $Record.process_start_time_utc
        return $true
    } catch { return $false }
}

function Get-StoredRolePidObservation {
    param([int]$RecordedPid)
    $rows = @(Get-CimInstance -ClassName Win32_Process -Filter "ProcessId = $RecordedPid" -Property ProcessId,ParentProcessId,ExecutablePath,CreationDate -ErrorAction Stop)
    if ($rows.Count -eq 0) { return @{ State = "absent"; Signature = "absent" } }
    if ($rows.Count -ne 1) { throw "Stored PID observation is incomplete." }
    $row = $rows[0]
    if ($null -eq $row.ProcessId -or [long]$row.ProcessId -ne $RecordedPid -or
        $null -eq $row.ParentProcessId -or $null -eq $row.CreationDate -or
        [string]::IsNullOrWhiteSpace([string]$row.ExecutablePath)) {
        throw "Stored PID observation is incomplete."
    }
    $creationUtc = (ConvertTo-RoleGodotProcessStartUtc -Token $row.CreationDate).ToString("o")
    $state = if ([string]$row.ExecutablePath -ine $resolvedGodotPath) { "foreign" } else { "unknown" }
    $signatureText = @([string]$row.ProcessId, [string]$row.ParentProcessId,
        $creationUtc, [string]$row.ExecutablePath) -join "|"
    $signature = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.UTF8Encoding]::new($false).GetBytes($signatureText)))
    return @{ State = $state; Signature = $signature }
}

function Assert-LaunchedRoleProcessIdentity {
    param(
        [Parameter(Mandatory = $true)][Diagnostics.Process]$OwnedProcess,
        [Parameter(Mandatory = $true)][IntPtr]$ExpectedHandle,
        [Parameter(Mandatory = $true)][string]$ExpectedStartTimeUtc,
        [Parameter(Mandatory = $true)][int]$ExpectedParentPid,
        [AllowNull()][string]$ExpectedCimCreationUtc
    )
    if ($ExpectedHandle -eq [IntPtr]::Zero -or [string]::IsNullOrWhiteSpace($ExpectedStartTimeUtc)) {
        throw "Retained launch identity was not established."
    }
    $OwnedProcess.Refresh()
    if ($OwnedProcess.HasExited -or $OwnedProcess.Handle -ne $ExpectedHandle -or
        $OwnedProcess.StartTime.ToUniversalTime().ToString("o") -cne $ExpectedStartTimeUtc -or
        [string]$OwnedProcess.Path -ine $resolvedGodotPath) {
        throw "Retained launch identity changed."
    }
    $rows = @(Get-CimInstance -ClassName Win32_Process -Filter "ProcessId = $($OwnedProcess.Id)" -Property ProcessId,ParentProcessId,ExecutablePath,CreationDate -ErrorAction Stop)
    if ($rows.Count -ne 1) { throw "Launched PID observation is incomplete." }
    $row = $rows[0]
    if ($null -eq $row.ProcessId -or [long]$row.ProcessId -ne $OwnedProcess.Id -or
        $null -eq $row.ParentProcessId -or [long]$row.ParentProcessId -ne $ExpectedParentPid -or
        [string]$row.ExecutablePath -ine $resolvedGodotPath -or $null -eq $row.CreationDate) {
        throw "Launched PID observation does not match the retained launch."
    }
    $creationUtc = (ConvertTo-RoleGodotProcessStartUtc -Token $row.CreationDate).ToString("o")
    if (-not [string]::IsNullOrWhiteSpace($ExpectedCimCreationUtc) -and
        $creationUtc -cne $ExpectedCimCreationUtc) {
        throw "Launched PID CIM creation generation changed."
    }
    $OwnedProcess.Refresh()
    if ($OwnedProcess.HasExited -or $OwnedProcess.Handle -ne $ExpectedHandle -or
        $OwnedProcess.StartTime.ToUniversalTime().ToString("o") -cne $ExpectedStartTimeUtc -or
        [string]$OwnedProcess.Path -ine $resolvedGodotPath) {
        throw "Retained launch identity changed during observation."
    }
    return $creationUtc
}

function Assert-RoleMetadataPathChain {
    param([string]$Path)
    $cursor = [IO.Path]::GetFullPath($Path)
    while ($cursor) {
        if (Test-Path -LiteralPath $cursor) {
            $item = Get-Item -LiteralPath $cursor -Force -ErrorAction Stop
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "Role metadata path contains a reparse point."
            }
        }
        $parent = [IO.Directory]::GetParent($cursor)
        $cursor = if ($parent) { $parent.FullName } else { "" }
    }
}

function Get-RoleMetadataHashes {
    param([string]$MetadataDirectory)
    $hashes = @{}
    foreach ($name in @("godot.pid", "connection.json", "endpoint.txt")) {
        $path = Join-Path $MetadataDirectory $name
        Assert-RoleMetadataPathChain $path
        $hashes[$name] = (Get-FileHash -LiteralPath $path -Algorithm SHA256 -ErrorAction Stop).Hash
    }
    return $hashes
}

function Archive-RoleIdentityRecords {
    param([string]$MetadataDirectory, [string]$ArchiveDirectory,
        [hashtable]$ExpectedHashes, [scriptblock]$BeforeMove)
    $names = @("godot.pid", "connection.json", "endpoint.txt")
    if ($ExpectedHashes.Count -ne 3 -or @($names | Where-Object { -not $ExpectedHashes.ContainsKey($_) }).Count -ne 0) {
        throw "Recovery may archive only the three role identity records."
    }
    $ArchiveDirectory = Assert-SpaceSyndicateOutputPath -Path $ArchiveDirectory -ApprovedRoot $storage.Root
    Assert-RoleMetadataPathChain $MetadataDirectory
    Assert-RoleMetadataPathChain $ArchiveDirectory
    if (Test-Path -LiteralPath $ArchiveDirectory) { throw "Recovery archive already exists." }
    $null = & $BeforeMove
    $original = @{}
    foreach ($name in $names) {
        $source = Join-Path $MetadataDirectory $name
        Assert-RoleMetadataPathChain $source
        if ((Get-FileHash -LiteralPath $source -Algorithm SHA256 -ErrorAction Stop).Hash -cne $ExpectedHashes[$name]) {
            throw "Role metadata changed before archive."
        }
        $original[$name] = [IO.File]::ReadAllBytes($source)
    }
    [IO.Directory]::CreateDirectory($ArchiveDirectory) | Out-Null
    Assert-RoleMetadataPathChain $ArchiveDirectory
    foreach ($name in $names) {
        $null = & $BeforeMove
        $source = Join-Path $MetadataDirectory $name
        $target = Join-Path $ArchiveDirectory $name
        if ((Get-FileHash -LiteralPath $source -Algorithm SHA256 -ErrorAction Stop).Hash -cne $ExpectedHashes[$name] -or
            (Test-Path -LiteralPath $target)) { throw "Role metadata changed during archive." }
        Move-Item -LiteralPath $source -Destination $target -ErrorAction Stop
        if ([Convert]::ToHexString([IO.File]::ReadAllBytes($target)) -cne
            [Convert]::ToHexString($original[$name])) { throw "Archived metadata bytes differ." }
    }
    return $ArchiveDirectory
}


$metadataNames = @("godot.pid", "connection.json", "endpoint.txt")
$metadataCount = @($metadataNames | Where-Object { Test-Path -LiteralPath (Join-Path $localRoot $_) }).Count
$metadataPresent = $metadataCount -gt 0
$metadataValid = $false
$pidObservation = @{ State = "absent"; Signature = "absent" }
$metadataHashes = @{}
if ($metadataCount -eq 3) {
    $metadataHashes = Get-RoleMetadataHashes -MetadataDirectory $localRoot
    try {
        $previousConnection = Get-Content -LiteralPath $connectionPath -Raw -ErrorAction Stop | ConvertFrom-Json
        $previousPidText = [IO.File]::ReadAllText($pidPath).Trim()
        $previousEndpointText = [IO.File]::ReadAllText($endpointPath).Trim()
        $metadataValid = Test-RoleMetadataBinding -Record $previousConnection -Root $root -ExpectedRole $Role -ExpectedPort $Port -ExpectedExe $resolvedGodotPath -PidText $previousPidText -EndpointText $previousEndpointText
        if ($metadataValid) { $pidObservation = Get-StoredRolePidObservation -RecordedPid ([int]$previousConnection.pid) }
    } catch { $metadataValid = $false }
}
$existingRoleProcesses = @(Get-RoleProcessRows)
$existingListeners = @(Get-PortListeners -LocalPort $Port)
$disposition = Get-RoleStartupDisposition -MetadataPresent $metadataPresent -MetadataValid $metadataValid -StoredPidState $pidObservation.State -OwnershipScanComplete $true -OwnedProcessCount $existingRoleProcesses.Count -ListenerCount $existingListeners.Count
if ($disposition -notin @("Fresh", "ArchiveStaleMetadata")) {
    throw "Role startup refused: $disposition. Existing processes and identity records were not changed."
}
if ($disposition -eq "ArchiveStaleMetadata") {
    $archiveRoot = Join-Path $storage.Evidence ("editor\stale-role-" + [DateTime]::UtcNow.ToString("yyyyMMddTHHmmssfffZ") + "-" + [Guid]::NewGuid().ToString("N"))
    $beforeMove = {
        if (@(Get-RoleProcessRows).Count -ne 0 -or @(Get-PortListeners -LocalPort $Port).Count -ne 0) {
            throw "Role process or endpoint changed during recovery."
        }
        $currentObservation = Get-StoredRolePidObservation -RecordedPid ([int]$previousConnection.pid)
        if ($currentObservation.State -cne $pidObservation.State -or $currentObservation.Signature -cne $pidObservation.Signature) {
            throw "Stored PID observation changed during recovery."
        }
    }
    $archive = Archive-RoleIdentityRecords -MetadataDirectory $localRoot -ArchiveDirectory $archiveRoot -ExpectedHashes $metadataHashes -BeforeMove $beforeMove
    Write-Verbose "Original stale identity records retained at $archive"
}
# All rejection paths above are read-only. Existing token/settings are reached only after preflight.
$storage = Get-SpaceSyndicateStorage -ProjectPath $root -StorageRoot $StorageRoot

foreach ($directory in @($localRoot, $roamingRoot, $localAppDataRoot, $logRoot)) {
    [System.IO.Directory]::CreateDirectory($directory) | Out-Null
}

if (Test-Path -LiteralPath $tokenPath) {
    $token = [System.IO.File]::ReadAllText($tokenPath).Trim()
} else {
    $tokenBytes = New-Object byte[] 32
    [System.Security.Cryptography.RandomNumberGenerator]::Fill($tokenBytes)
    $token = [System.Convert]::ToHexString($tokenBytes).ToLowerInvariant()
    [System.IO.File]::WriteAllText($tokenPath, $token, [System.Text.UTF8Encoding]::new($false))
}
if ($token -notmatch "^[0-9a-f]{64}$") {
    throw "Invalid local Funplay MCP token at: $tokenPath"
}

$settingsText = @"
[server]

enabled=true
port=$Port
auth_token="$token"
tool_profile="$ToolProfile"
debug_logging_enabled=false
execute_code_safety_checks_enabled=true

[tools]

disabled=Array[String]([])
"@

$settingsDirectory = Join-Path $roamingRoot "Godot\app_userdata\太空辛迪加"
[System.IO.Directory]::CreateDirectory($settingsDirectory) | Out-Null
[System.IO.File]::WriteAllText(
    (Join-Path $settingsDirectory "funplay_mcp_settings.cfg"),
    $settingsText,
    [System.Text.UTF8Encoding]::new($false)
)

$endpoint = "http://127.0.0.1:$Port/"
[System.IO.File]::WriteAllText($endpointPath, $endpoint, [System.Text.UTF8Encoding]::new($false))
$logPath = Join-Path $logRoot ("godot_{0}.log" -f (Get-Date -Format "yyyyMMdd_HHmmss"))
$arguments = @(
    "--editor",
    "--path", ('"' + $root + '"'),
    "--log-file", ('"' + $logPath + '"'),
    "--resolution", ("{0}x{1}" -f $ResolutionWidth, $ResolutionHeight),
    "--position", "40,40"
)
if ($Renderer -eq "compatibility") {
    $arguments += @("--rendering-method", "gl_compatibility", "--rendering-driver", "opengl3_angle")
} else {
    $arguments += @("--rendering-method", "forward_plus", "--rendering-driver", "vulkan")
}
$argumentString = $arguments -join " "
$environment = @{
    "APPDATA" = $roamingRoot
    "LOCALAPPDATA" = $localAppDataRoot
    "TEMP" = $storage.Temp
    "TMP" = $storage.Temp
    "NPM_CONFIG_CACHE" = Join-Path $storage.Cache "npm"
    "PIP_CACHE_DIR" = Join-Path $storage.Cache "pip"
    "UV_CACHE_DIR" = Join-Path $storage.Cache "uv"
}

$startProcessParameters = @{
    FilePath = $resolvedGodotPath
    ArgumentList = $argumentString
    Environment = $environment
    PassThru = $true
    WindowStyle = "Hidden"
}
$process = $null
$processHandle = [IntPtr]::Zero
$processStartTimeUtc = $null
$processCimCreationUtc = $null
$launchParentPid = $PID
try {
    if (@(Get-RoleProcessRows).Count -ne 0 -or @(Get-PortListeners -LocalPort $Port).Count -ne 0) {
        throw "Godot conflict or endpoint changed before launch."
    }
    $process = Start-Process @startProcessParameters
    $processHandle = $process.Handle
    $processStartTimeUtc = $process.StartTime.ToUniversalTime().ToString("o")
    $processCimCreationUtc = Assert-LaunchedRoleProcessIdentity -OwnedProcess $process -ExpectedHandle $processHandle -ExpectedStartTimeUtc $processStartTimeUtc -ExpectedParentPid $launchParentPid -ExpectedCimCreationUtc $null
    [System.IO.File]::WriteAllText($pidPath, [string]$process.Id, [System.Text.UTF8Encoding]::new($false))

    $headers = @{ "X-Funplay-MCP-Token" = $token; "MCP-Protocol-Version" = "2025-11-25" }
    $deadline = (Get-Date).AddSeconds($StartupTimeoutSeconds)
    $projectInfo = $null
    while ((Get-Date) -lt $deadline -and -not $process.HasExited) {
        Start-Sleep -Milliseconds 500
        $null = Assert-LaunchedRoleProcessIdentity -OwnedProcess $process -ExpectedHandle $processHandle -ExpectedStartTimeUtc $processStartTimeUtc -ExpectedParentPid $launchParentPid -ExpectedCimCreationUtc $processCimCreationUtc
        try {
            $roleListeners = @(Get-PortListeners -LocalPort $Port)
            if (
                $roleListeners.Count -ne 1 -or
                [int]$roleListeners[0].OwningProcess -ne $process.Id
            ) {
                throw "Role endpoint is not exclusively owned by the launched PID."
            }
            $body = @{
                jsonrpc = "2.0"
                id = 1
                method = "tools/call"
                params = @{ name = "get_project_info"; arguments = @{} }
            } | ConvertTo-Json -Depth 10 -Compress
            $requestParameters = @{
                Uri = $endpoint
                Method = "Post"
                Headers = $headers
                ContentType = "application/json"
                Body = $body
                TimeoutSec = 5
            }
            $response = Invoke-RestMethod @requestParameters
            if ($null -ne $response.error -or [bool]$response.result.isError) {
                throw "get_project_info returned an MCP error."
            }
            $projectInfo = $response.result.content[0].text | ConvertFrom-Json
            break
        } catch {
            $projectInfo = $null
        }
    }

    if ($process.HasExited) {
        throw "Godot exited during startup with code $($process.ExitCode). See: $logPath"
    }
    if ($projectInfo -eq $null) {
        throw "Funplay MCP did not become ready at $endpoint. Godot PID: $($process.Id); log: $logPath"
    }

    if ([string]$projectInfo.tool_profile -cne $ToolProfile) {
        throw "Funplay MCP tool profile mismatch: requested $ToolProfile, reported $($projectInfo.tool_profile)."
    }

    $reportedRoot = ([string]$projectInfo.project_root).Replace("/", "\").TrimEnd("\")
    if (-not $reportedRoot.Equals($root, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Endpoint $endpoint belongs to the wrong project: $reportedRoot"
    }
    $readyGodotProcesses = @(Get-RoleProcessRows)
    if ($readyGodotProcesses.Count -ne 1 -or [int]$readyGodotProcesses[0].ProcessId -ne $process.Id) {
        throw "Ready launch has an unknown Godot conflict."
    }
    $readyListeners = @(Get-PortListeners -LocalPort $Port)
    if ($readyListeners.Count -ne 1) {
        throw "Ready MCP endpoint does not have exactly one listener."
    }
    $endpointOwnerPid = [int]$readyListeners[0].OwningProcess
    if ($endpointOwnerPid -ne $process.Id) {
        throw "Ready MCP endpoint is not owned by the launched Godot PID."
    }
    $null = Assert-LaunchedRoleProcessIdentity -OwnedProcess $process -ExpectedHandle $processHandle -ExpectedStartTimeUtc $processStartTimeUtc -ExpectedParentPid $launchParentPid -ExpectedCimCreationUtc $processCimCreationUtc

    $connection = [ordered]@{
    role = $Role
    endpoint = $endpoint
    port = $Port
    pid = $process.Id
    worktree = $root
    godot_path = $resolvedGodotPath
    process_start_time_utc = $processStartTimeUtc
    endpoint_owner_pid = $endpointOwnerPid
    token_path = $tokenPath
    log_path = $logPath
    godot_version = [string]$projectInfo.godot_version.string
    tool_profile = [string]$projectInfo.tool_profile
    renderer = $Renderer
    resolution = ("{0}x{1}" -f $ResolutionWidth, $ResolutionHeight)
    }
    [System.IO.File]::WriteAllText(
        $connectionPath,
        ($connection | ConvertTo-Json -Depth 5),
        [System.Text.UTF8Encoding]::new($false)
    )

    $connection | ConvertTo-Json -Depth 5
} catch {
    $launchError = $_
    $cleanupFailures = [Collections.Generic.List[string]]::new()
    if ($null -ne $process) {
        $currentProcess = $process
        try {
            $currentProcess.Refresh()
            if (-not $currentProcess.HasExited) {
                $null = Assert-LaunchedRoleProcessIdentity -OwnedProcess $currentProcess -ExpectedHandle $processHandle -ExpectedStartTimeUtc $processStartTimeUtc -ExpectedParentPid $launchParentPid -ExpectedCimCreationUtc $processCimCreationUtc
                [void]$currentProcess.CloseMainWindow()
                if (-not $currentProcess.WaitForExit(5000)) {
                    if ($NoForce) {
                        $cleanupFailures.Add("NO_FORCE_STARTUP_HOLD: normal close did not confirm native exit; owned PID $($currentProcess.Id), endpoint $endpoint. Ownership is not released.")
                    } else {
                        $null = Assert-LaunchedRoleProcessIdentity -OwnedProcess $currentProcess -ExpectedHandle $processHandle -ExpectedStartTimeUtc $processStartTimeUtc -ExpectedParentPid $launchParentPid -ExpectedCimCreationUtc $processCimCreationUtc
                        Stop-Process -InputObject $currentProcess -Force -ErrorAction Stop
                        if (-not $currentProcess.WaitForExit(5000)) {
                            $cleanupFailures.Add("Launched Godot PID did not exit after scoped force-stop.")
                        }
                    }
                }
            }
        } catch {
            $cleanupFailures.Add("Scoped launch cleanup failed: $($_.Exception.Message)")
        }
    }
    try {
        $remainingRoleProcesses = @(Get-RoleProcessRows)
        $remainingListeners = @(Get-PortListeners -LocalPort $Port)
        if ($remainingRoleProcesses.Count -ne 0) {
            $cleanupFailures.Add("Role process count after failed launch is $($remainingRoleProcesses.Count).")
        }
        if ($remainingListeners.Count -ne 0) {
            $cleanupFailures.Add("Endpoint count after failed launch is $($remainingListeners.Count).")
        }
    } catch {
        $cleanupFailures.Add("Failed to verify launch cleanup: $($_.Exception.Message)")
    }
    if ($cleanupFailures.Count -eq 0) {
        Remove-Item -LiteralPath $pidPath -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $endpointPath -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $connectionPath -Force -ErrorAction SilentlyContinue
        throw $launchError
    }
    if ($NoForce) {
        $heldPid = if ($null -ne $process) { $process.Id } else { $null }
        throw "NO_FORCE_STARTUP_HOLD: launch failed ($($launchError.Exception.Message)); owned PID $heldPid; endpoint $endpoint; ownership is not released or attested: $($cleanupFailures -join ' ')"
    }
    throw "Launch failed ($($launchError.Exception.Message)); cleanup was not attested: $($cleanupFailures -join ' ')"
}

} finally {
    if ($startupLockHeld) { $startupMutex.ReleaseMutex() }
    $startupMutex.Dispose()
}
