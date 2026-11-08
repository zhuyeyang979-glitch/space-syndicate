Set-StrictMode -Version Latest

function ConvertTo-SpaceSyndicateLocalPath {
    param([Parameter(Mandatory)][string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path) -or -not [IO.Path]::IsPathFullyQualified($Path)) {
        throw 'STORAGE_ABSOLUTE_PATH_REQUIRED'
    }
    $full = [IO.Path]::GetFullPath($Path)
    $root = [IO.Path]::GetPathRoot($full)
    if ($root -notmatch '^[A-Za-z]:\\$') { throw 'STORAGE_LOCAL_DRIVE_REQUIRED' }
    if ($full.Length -gt 2 -and $full.Substring(2).Contains(':')) {
        throw 'STORAGE_ALTERNATE_STREAM_REJECTED'
    }
    if ($full -ine $root) { $full = $full.TrimEnd('\') }
    return $full
}

function Assert-SpaceSyndicateNoReparsePoint {
    param([Parameter(Mandatory)][string]$Path)
    $cursor = ConvertTo-SpaceSyndicateLocalPath $Path
    while (-not [string]::IsNullOrWhiteSpace($cursor)) {
        if (Test-Path -LiteralPath $cursor) {
            $item = Get-Item -LiteralPath $cursor -Force -ErrorAction Stop
            if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw 'STORAGE_REPARSE_POINT_REJECTED'
            }
            if (-not $item.PSIsContainer -and $cursor -ine $Path) {
                throw 'STORAGE_ANCESTOR_NOT_DIRECTORY'
            }
        }
        $parent = [IO.Path]::GetDirectoryName($cursor)
        if ([string]::IsNullOrWhiteSpace($parent) -or $parent -eq $cursor) { break }
        $cursor = $parent
    }
}

function Assert-SpaceSyndicateOutputPath {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$ApprovedRoot
    )
    $approved = ConvertTo-SpaceSyndicateLocalPath $ApprovedRoot
    if ($approved -ieq [IO.Path]::GetPathRoot($approved)) { throw 'STORAGE_DRIVE_ROOT_REJECTED' }
    $full = ConvertTo-SpaceSyndicateLocalPath $Path
    if ($full -ine $approved -and -not $full.StartsWith($approved + '\', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'STORAGE_OUTSIDE_APPROVED_ROOT'
    }
    Assert-SpaceSyndicateNoReparsePoint $approved
    Assert-SpaceSyndicateNoReparsePoint $full
    return $full
}

function Get-SpaceSyndicateFreeBytes {
    param([Parameter(Mandatory)][string]$Path)
    $full = ConvertTo-SpaceSyndicateLocalPath $Path
    $driveName = [IO.Path]::GetPathRoot($full).Substring(0,1)
    $drive = Get-PSDrive -Name $driveName -PSProvider FileSystem -ErrorAction Stop
    if ($null -eq $drive.Free) { throw 'STORAGE_FREE_SPACE_UNAVAILABLE' }
    return [long]$drive.Free
}

function Get-SpaceSyndicateStorage {
    param(
        [Parameter(Mandatory)][string]$ProjectPath,
        [string]$StorageRoot = '',
        [ValidateRange(0,4096)][double]$ExpectedWriteGiB = 2,
        [ValidateSet('Small','Standard','Build','Recording')][string]$TaskClass = 'Standard',
        [switch]$ReadOnly
    )
    if ([double]::IsNaN($ExpectedWriteGiB) -or [double]::IsInfinity($ExpectedWriteGiB)) {
        throw 'STORAGE_WRITE_BUDGET_INVALID'
    }

    $project = (Resolve-Path -LiteralPath $ProjectPath -ErrorAction Stop).Path
    $project = ConvertTo-SpaceSyndicateLocalPath $project
    Assert-SpaceSyndicateNoReparsePoint $project
    if (-not (Test-Path -LiteralPath (Join-Path $project 'project.godot') -PathType Leaf)) {
        throw 'STORAGE_PROJECT_NOT_GODOT'
    }

    $storageSource = 'parameter'
    $configuredRoot = $StorageRoot
    if ([string]::IsNullOrWhiteSpace($configuredRoot)) {
        if (-not [string]::IsNullOrWhiteSpace($env:SPACE_SYNDICATE_STORAGE_ROOT)) {
            $configuredRoot = $env:SPACE_SYNDICATE_STORAGE_ROOT
            $storageSource = 'environment'
        } else {
            $configuredRoot = Join-Path $project '.local-development'
            $storageSource = 'project-relative-default'
        }
    }
    $approved = ConvertTo-SpaceSyndicateLocalPath $configuredRoot
    if ($approved -ieq [IO.Path]::GetPathRoot($approved)) { throw 'STORAGE_DRIVE_ROOT_REJECTED' }
    Assert-SpaceSyndicateNoReparsePoint $approved

    $reserveByClass = @{
        Small = [long](1GB)
        Standard = [long](2GB)
        Build = [long](4GB)
        Recording = [long](8GB)
    }
    $expectedBytes = [long][Math]::Ceiling($ExpectedWriteGiB * 1GB)
    $targetRequired = [long]($expectedBytes + $reserveByClass[$TaskClass])
    $targetFree = Get-SpaceSyndicateFreeBytes $approved
    if ($targetFree -lt $targetRequired) { throw 'STORAGE_TARGET_CAPACITY_LOW' }

    $systemRequired = [long](512MB)
    $systemFree = Get-SpaceSyndicateFreeBytes 'C:\'
    if ($systemFree -lt $systemRequired) { throw 'STORAGE_SYSTEM_DRIVE_RESERVE_LOW' }

    $bytes = [Text.Encoding]::UTF8.GetBytes($project.ToLowerInvariant())
    $projectKey = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes)).ToLowerInvariant().Substring(0,16)
    $layout = [ordered]@{
        Root = $approved
        StorageSource = $storageSource
        ProjectPath = $project
        ProjectKey = $projectKey
        Evidence = Join-Path $approved ('evidence\' + $projectKey)
        Temp = Join-Path $approved ('temp\' + $projectKey)
        Profile = Join-Path $approved ('profiles\' + $projectKey)
        Build = Join-Path $approved ('builds\' + $projectKey)
        Cache = Join-Path $approved 'caches'
        Capacity = [pscustomobject]@{
            Ready = $true
            TargetDrive = [IO.Path]::GetPathRoot($approved).Substring(0,1).ToUpperInvariant()
            TargetFreeBytes = $targetFree
            TargetRequiredFreeBytes = $targetRequired
            SystemDrive = 'C'
            SystemFreeBytes = $systemFree
            SystemRequiredFreeBytes = $systemRequired
        }
        ExpectedWriteGiB = $ExpectedWriteGiB
        TaskClass = $TaskClass
        FallbackToOtherDrive = $false
        FallbackToC = $false
    }

    foreach ($key in @('Root','Evidence','Temp','Profile','Build','Cache')) {
        $path = Assert-SpaceSyndicateOutputPath -Path $layout[$key] -ApprovedRoot $approved
        if (Test-Path -LiteralPath $path) {
            if (-not (Test-Path -LiteralPath $path -PathType Container)) {
                throw 'STORAGE_DESTINATION_NOT_DIRECTORY'
            }
        } elseif (-not $ReadOnly) {
            [IO.Directory]::CreateDirectory($path) | Out-Null
        }
        Assert-SpaceSyndicateOutputPath -Path $path -ApprovedRoot $approved | Out-Null
    }

    foreach ($path in @((Join-Path $layout.Cache 'npm'),(Join-Path $layout.Cache 'pip'),(Join-Path $layout.Cache 'uv'))) {
        $checked = Assert-SpaceSyndicateOutputPath -Path $path -ApprovedRoot $approved
        if (Test-Path -LiteralPath $checked) {
            if (-not (Test-Path -LiteralPath $checked -PathType Container)) {
                throw 'STORAGE_CACHE_NOT_DIRECTORY'
            }
        } elseif (-not $ReadOnly) {
            [IO.Directory]::CreateDirectory($checked) | Out-Null
        }
    }

    if ($ReadOnly) { return [pscustomobject]$layout }

    $probe = Join-Path $layout.Temp ('write-probe-' + [guid]::NewGuid().ToString('N'))
    $handle = [IO.FileStream]::new($probe,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None,1,[IO.FileOptions]::DeleteOnClose)
    try { $handle.WriteByte(0); $handle.Flush($true) } finally { $handle.Dispose() }
    $cacheProbe = Join-Path $layout.Cache ('write-probe-' + [guid]::NewGuid().ToString('N'))
    $cacheHandle = [IO.FileStream]::new($cacheProbe,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None,1,[IO.FileOptions]::DeleteOnClose)
    try { $cacheHandle.WriteByte(0); $cacheHandle.Flush($true) } finally { $cacheHandle.Dispose() }
    return [pscustomobject]$layout
}

Export-ModuleMember -Function Assert-SpaceSyndicateOutputPath, Get-SpaceSyndicateStorage
