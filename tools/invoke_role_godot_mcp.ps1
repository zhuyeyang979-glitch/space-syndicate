param(
    [Parameter(Mandatory = $true)]
    [string]$ToolName,

    [string]$ArgumentsJson = "{}",

    [string]$Worktree = (Get-Location).Path,

    [int]$TimeoutSeconds = 60,

    [string]$OutputImage = "",

    [switch]$PassThroughToolErrors,

    [string]$RawResponsePath = ""
)

$ErrorActionPreference = "Stop"

$processIdentityModule = Join-Path `
    $PSScriptRoot `
    "role_godot_mcp_process_identity.psm1"
Import-Module -Name $processIdentityModule -Force -ErrorAction Stop

$root = (Resolve-Path -LiteralPath $Worktree).Path.TrimEnd("\")
$localRoot = Join-Path $root ".codex-godot"
$connectionPath = Join-Path $localRoot "connection.json"
$tokenPath = Join-Path $localRoot "auth.token"

function Assert-RolePublicProjectIdentity {
    param([Parameter(Mandatory = $true)]$Response)
    if (
        $null -ne $Response.error -or $null -eq $Response.result -or
        $Response.result.isError -isnot [bool] -or $Response.result.isError
    ) {
        throw "Role-local MCP public project identity request failed."
    }
    $content = @($Response.result.content)
    if ($content.Count -ne 1 -or $content[0].type -cne "text") {
        throw "Role-local MCP public project identity content is invalid."
    }
    try {
        $publicInfo = [string]$content[0].text | ConvertFrom-Json -AsHashtable
    } catch {
        throw "Role-local MCP public project identity is not JSON."
    }
    if (
        $publicInfo -isnot [System.Collections.IDictionary] -or
        $publicInfo.project_root -isnot [string] -or
        -not [IO.Path]::IsPathFullyQualified($publicInfo.project_root) -or
        -not $publicInfo.project_root.Replace("/", "\").TrimEnd("\").Equals(
            $root, [StringComparison]::OrdinalIgnoreCase
        )
    ) {
        throw "Role-local MCP public project root does not match this worktree."
    }
}

function Assert-RoleRetainedNativeGeneration {
    $roleProcess.Refresh()
    if (
        $roleProcess.HasExited -or $roleProcess.Id -ne $rolePid -or
        $roleProcess.Handle.ToInt64() -ne $roleHandle -or
        $roleProcess.StartTime.ToUniversalTime().Ticks -ne $roleStartTicks -or
        -not ([string]$roleProcess.Path).Equals(
            $expectedGodotPath, [StringComparison]::OrdinalIgnoreCase
        )
    ) {
        throw "Role-local Godot retained process generation changed."
    }
}

function Assert-RoleProcessAndEndpointIdentity {
    Assert-RoleRetainedNativeGeneration
    $currentRows = @(
        Get-CimInstance Win32_Process -Filter "ProcessId = $rolePid" -Property ProcessId,ParentProcessId,ExecutablePath,CreationDate -ErrorAction Stop |
            Select-Object ProcessId,ParentProcessId,ExecutablePath,CreationDate
    )
    if (
        $currentRows.Count -ne 1 -or
        [int]$currentRows[0].ProcessId -ne $rolePid -or
        $null -eq $currentRows[0].ParentProcessId -or
        [int]$currentRows[0].ParentProcessId -ne $roleCimParentPid -or
        $currentRows[0].CreationDate -isnot [datetime] -or
        $currentRows[0].CreationDate.ToUniversalTime().Ticks -ne $roleCimCreationTicks -or
        -not ([string]$currentRows[0].ExecutablePath).Equals(
            $expectedGodotPath, [StringComparison]::OrdinalIgnoreCase
        )
    ) {
        throw "Role-local Godot projected process generation changed."
    }
    $currentListeners = @(
        Get-NetTCPConnection -State Listen -ErrorAction Stop |
            Where-Object { [int]$_.LocalPort -eq $port }
    )
    if (
        $currentListeners.Count -ne 1 -or
        [int]$currentListeners[0].OwningProcess -ne $rolePid -or
        [int]$connection.endpoint_owner_pid -ne $rolePid
    ) {
        throw "Role-local MCP endpoint process ownership changed."
    }
    Assert-RoleRetainedNativeGeneration
}

function Assert-RoleMcpWireEvidenceDestination {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return }
    $rawPath = [IO.Path]::GetFullPath($Path)
    Assert-RolePathChainHasNoReparsePoint `
        -Path $rawPath `
        -Label "Raw MCP wire evidence"
    $rootPrefix = $root.TrimEnd("\", "/") + [IO.Path]::DirectorySeparatorChar
    if ($rawPath.Equals($root, [StringComparison]::OrdinalIgnoreCase) `
        -or $rawPath.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Raw MCP wire evidence must stay outside the role worktree."
    }
    if (Test-Path -LiteralPath $rawPath) {
        throw "Refusing to overwrite raw MCP wire evidence: $rawPath"
    }
}

function Write-RoleMcpWireEvidence {
    param([string]$Path, [byte[]]$Bytes)
    if (-not [string]::IsNullOrWhiteSpace($Path)) {
        Assert-RoleMcpWireEvidenceDestination -Path $Path
        $rawPath = [IO.Path]::GetFullPath($Path)
        [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($rawPath)) | Out-Null
        Assert-RolePathChainHasNoReparsePoint `
            -Path ([IO.Path]::GetDirectoryName($rawPath)) `
            -Label "Raw MCP wire evidence parent"
        $temporaryRawPath = "$rawPath.$([guid]::NewGuid().ToString('N')).tmp"
        try {
            [IO.File]::WriteAllBytes($temporaryRawPath, $Bytes)
            [IO.File]::Move($temporaryRawPath, $rawPath, $false)
        } finally {
            if (Test-Path -LiteralPath $temporaryRawPath) {
                Remove-Item -LiteralPath $temporaryRawPath -Force
            }
        }
    }
}

function Assert-RolePathChainHasNoReparsePoint {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Label
    )
    $fullPath = [IO.Path]::GetFullPath($Path)
    foreach ($segment in $fullPath.Split(
        @("\", "/"),
        [StringSplitOptions]::RemoveEmptyEntries
    )) {
        if ($segment -match '~[0-9]+') {
            throw "$Label must not use an 8.3 path alias: $fullPath"
        }
    }
    $cursor = $fullPath.TrimEnd("\", "/")
    while (-not [string]::IsNullOrWhiteSpace($cursor)) {
        if (Test-Path -LiteralPath $cursor) {
            $item = Get-Item -LiteralPath $cursor -Force
            if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 `
                -or -not [string]::IsNullOrWhiteSpace([string]$item.LinkType) `
                -or $null -ne $item.Target) {
                throw "$Label path chain contains a reparse point: $($item.FullName)"
            }
        }
        $parent = [IO.Path]::GetDirectoryName($cursor)
        if ([string]::IsNullOrWhiteSpace($parent) `
            -or $parent.Equals(
                $cursor,
                [StringComparison]::OrdinalIgnoreCase
            )) {
            break
        }
        $cursor = $parent.TrimEnd("\", "/")
    }
}

Assert-RolePathChainHasNoReparsePoint -Path $root -Label "Role worktree"

if (-not (Test-Path -LiteralPath $connectionPath)) {
    throw "Missing role-local MCP connection metadata: $connectionPath"
}
if (-not (Test-Path -LiteralPath $tokenPath)) {
    throw "Missing role-local MCP token: $tokenPath"
}

$connection = Get-Content -Raw -LiteralPath $connectionPath | ConvertFrom-Json
$reportedWorktree = ([string]$connection.worktree).TrimEnd("\")
if (-not $reportedWorktree.Equals($root, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Role-local MCP metadata belongs to another worktree: $reportedWorktree"
}
$rolePid = [int]$connection.pid
$roleProcess = Get-Process -Id $rolePid -ErrorAction SilentlyContinue
if ($null -eq $roleProcess -or $roleProcess.HasExited) {
    throw "Role-local Godot process is not running: PID $($connection.pid)"
}
$roleHandle = $roleProcess.Handle.ToInt64()
$roleStartTicks = $roleProcess.StartTime.ToUniversalTime().Ticks
try {
    $startIdentityMatches = Test-RoleGodotProcessStartIdentity `
        -ExpectedToken $connection.process_start_time_utc `
        -ActualStartTime $roleProcess.StartTime
} catch {
    throw "Role-local Godot process creation-time token is invalid."
}
if (-not $startIdentityMatches) {
    throw "Role-local Godot PID was reused by another process."
}
$expectedGodotPath = (Resolve-Path -LiteralPath ([string]$connection.godot_path)).Path
if (-not ([string]$roleProcess.Path).Equals(
    $expectedGodotPath,
    [StringComparison]::OrdinalIgnoreCase
)) {
    throw "Role-local Godot executable identity does not match the stored role."
}
$processRows = @(
    Get-CimInstance Win32_Process -Filter "ProcessId = $rolePid" -Property ProcessId,ParentProcessId,ExecutablePath,CreationDate -ErrorAction Stop |
        Select-Object ProcessId,ParentProcessId,ExecutablePath,CreationDate
)
if (
    $roleHandle -eq 0 -or $processRows.Count -ne 1 -or
    [int]$processRows[0].ProcessId -ne $rolePid -or
    $null -eq $processRows[0].ParentProcessId -or
    $processRows[0].CreationDate -isnot [datetime] -or
    -not ([string]$processRows[0].ExecutablePath).Equals(
        $expectedGodotPath, [StringComparison]::OrdinalIgnoreCase
    )
) {
    throw "Role-local Godot projected process identity could not be verified."
}
$roleCimParentPid = [int]$processRows[0].ParentProcessId
$roleCimCreationTicks = $processRows[0].CreationDate.ToUniversalTime().Ticks
$port = [int]$connection.port
$endpointUri = [Uri]([string]$connection.endpoint)
if (
    $endpointUri.Scheme -cne "http" -or
    $endpointUri.Host -notin @("127.0.0.1", "localhost") -or
    $endpointUri.Port -ne $port
) {
    throw "Role-local MCP endpoint metadata is not the expected local role endpoint."
}
$listeners = @(
    Get-NetTCPConnection -State Listen -ErrorAction Stop |
        Where-Object { [int]$_.LocalPort -eq $port }
)
if (
    $listeners.Count -ne 1 -or
    [int]$listeners[0].OwningProcess -ne $rolePid -or
    [int]$connection.endpoint_owner_pid -ne $rolePid
) {
    throw "Role-local MCP endpoint is not exclusively owned by the stored Godot process."
}
$token = [System.IO.File]::ReadAllText($tokenPath).Trim()
$arguments = $ArgumentsJson | ConvertFrom-Json -AsHashtable
$headers = @{
    "X-Funplay-MCP-Token" = $token
    "MCP-Protocol-Version" = "2025-11-25"
}
Assert-RoleMcpWireEvidenceDestination -Path $RawResponsePath
if ($ToolName -cne "get_project_info" -and -not [string]::IsNullOrWhiteSpace($RawResponsePath)) {
    Assert-RoleMcpWireEvidenceDestination -Path "$RawResponsePath.identity.json"
}
Assert-RoleProcessAndEndpointIdentity
if ($ToolName -cne "get_project_info") {
    $identityBody = @{
        jsonrpc = "2.0"
        id = 0
        method = "tools/call"
        params = @{ name = "get_project_info"; arguments = @{} }
    } | ConvertTo-Json -Depth 10 -Compress
    $identityHttp = Invoke-WebRequest -Uri ([string]$connection.endpoint) -Method Post -Headers $headers -ContentType "application/json" -Body $identityBody -TimeoutSec $TimeoutSeconds -SkipHttpErrorCheck
    $identityBytes = if ($null -ne $identityHttp.RawContentStream) {
        $identityHttp.RawContentStream.ToArray()
    } else {
        [Text.UTF8Encoding]::new($false).GetBytes([string]$identityHttp.Content)
    }
    if (-not [string]::IsNullOrWhiteSpace($RawResponsePath)) {
        Write-RoleMcpWireEvidence -Path "$RawResponsePath.identity.json" -Bytes $identityBytes
    }
    if ([int]$identityHttp.StatusCode -lt 200 -or [int]$identityHttp.StatusCode -ge 300) {
        throw "Role-local MCP public project identity returned HTTP $([int]$identityHttp.StatusCode)."
    }
    try {
        $identityResponse = [Text.UTF8Encoding]::new($false, $true).GetString($identityBytes) | ConvertFrom-Json
    } catch {
        throw "Role-local MCP public project identity returned invalid UTF-8 JSON."
    }
    Assert-RolePublicProjectIdentity -Response $identityResponse
    Assert-RoleProcessAndEndpointIdentity
}
$body = @{
    jsonrpc = "2.0"
    id = 1
    method = "tools/call"
    params = @{
        name = $ToolName
        arguments = $arguments
    }
} | ConvertTo-Json -Depth 30 -Compress -EscapeHandling EscapeNonAscii

$httpResponse = Invoke-WebRequest `
    -Uri ([string]$connection.endpoint) `
    -Method Post `
    -Headers $headers `
    -ContentType "application/json" `
    -Body $body `
    -TimeoutSec $TimeoutSeconds `
    -SkipHttpErrorCheck

$rawResponseBytes = if ($null -ne $httpResponse.RawContentStream) {
    $httpResponse.RawContentStream.ToArray()
} else {
    [Text.UTF8Encoding]::new($false).GetBytes([string]$httpResponse.Content)
}
Write-RoleMcpWireEvidence -Path $RawResponsePath -Bytes $rawResponseBytes
$rawResponseText = [Text.UTF8Encoding]::new($false, $true).GetString(
    $rawResponseBytes
)

try {
    $response = $rawResponseText | ConvertFrom-Json
} catch {
    throw "MCP endpoint returned non-JSON content (HTTP $([int]$httpResponse.StatusCode))."
}
if ([int]$httpResponse.StatusCode -lt 200 -or [int]$httpResponse.StatusCode -ge 300) {
    $toolFailure = "MCP endpoint returned HTTP $([int]$httpResponse.StatusCode)."
} else {
    $toolFailure = $null
}

if ($response.error -ne $null) {
    $toolFailure = $response.error | ConvertTo-Json -Depth 10 -Compress
} elseif ($null -eq $response.result) {
    $toolFailure = "Tool $ToolName returned no JSON-RPC result."
} elseif ($null -eq $response.result.PSObject.Properties["isError"] `
    -or $response.result.isError -isnot [bool]) {
    $toolFailure = "Tool $ToolName returned an invalid isError field."
} elseif ($response.result.isError) {
    $toolError = @($response.result.content | ForEach-Object {
        if ($_.type -eq "text") { [string]$_.text }
    }) -join "`n"
    $toolFailure = "Tool $ToolName returned isError=true: $toolError"
}
if ($null -ne $toolFailure) {
    if ($PassThroughToolErrors) {
        Write-Output $rawResponseText
        exit 65
    }
    throw $toolFailure
}

if ($ToolName -ceq "get_project_info") {
    Assert-RolePublicProjectIdentity -Response $response
}
Assert-RoleProcessAndEndpointIdentity

if ($OutputImage -ne "") {
    $imageContent = $response.result.content | Where-Object { $_.type -eq "image" } | Select-Object -First 1
    if ($null -eq $imageContent) {
        throw "Tool $ToolName returned no image content."
    }
    $imagePath = [System.IO.Path]::GetFullPath((Join-Path $root $OutputImage))
    Assert-RolePathChainHasNoReparsePoint `
        -Path $imagePath `
        -Label "MCP image output"
    $rootPrefix = $root.TrimEnd("\", "/") + [IO.Path]::DirectorySeparatorChar
    if (-not $imagePath.StartsWith(
        $rootPrefix,
        [System.StringComparison]::OrdinalIgnoreCase
    )) {
        throw "Image output must stay inside the role worktree: $imagePath"
    }
    [System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($imagePath)) | Out-Null
    [System.IO.File]::WriteAllBytes($imagePath, [System.Convert]::FromBase64String([string]$imageContent.data))
}

Write-Output $rawResponseText
