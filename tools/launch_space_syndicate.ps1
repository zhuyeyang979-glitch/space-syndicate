$ErrorActionPreference = "Continue"

$projectRoot = Split-Path -Parent $PSScriptRoot
$workspaceRoot = Split-Path -Parent $projectRoot
$godotCandidates = @()

function Get-PlayerStorageLayout {
  $configuredRoot = if ($env:SPACE_SYNDICATE_STORAGE_ROOT) {
    $env:SPACE_SYNDICATE_STORAGE_ROOT
  } else {
    "C:\SSDev"
  }
  Import-Module (Join-Path $PSScriptRoot "local_storage_policy.psm1") -Force -ErrorAction Stop
  $approvedRoot = Assert-SpaceSyndicateOutputPath -Path $configuredRoot -ApprovedRoot $configuredRoot
  $playerRoot = Assert-SpaceSyndicateOutputPath -Path (Join-Path $approvedRoot "player") -ApprovedRoot $approvedRoot
  $roamingPath = Assert-SpaceSyndicateOutputPath -Path (Join-Path $playerRoot "r") -ApprovedRoot $approvedRoot
  $localPath = Assert-SpaceSyndicateOutputPath -Path (Join-Path $playerRoot "l") -ApprovedRoot $approvedRoot
  $tempPath = Assert-SpaceSyndicateOutputPath -Path (Join-Path $playerRoot "t") -ApprovedRoot $approvedRoot
  foreach ($path in @($approvedRoot, $playerRoot, $roamingPath, $localPath, $tempPath)) {
    if ((Test-Path -LiteralPath $path) -and -not (Test-Path -LiteralPath $path -PathType Container)) {
      throw "Player storage destination is not a directory: $path"
    }
    [IO.Directory]::CreateDirectory($path) | Out-Null
    Assert-SpaceSyndicateOutputPath -Path $path -ApprovedRoot $approvedRoot | Out-Null
  }
  $observedMaxShaderCacheSuffixLength = 197
  $projectedMaxPathLength = $roamingPath.Length + $observedMaxShaderCacheSuffixLength
  if ($projectedMaxPathLength -ge 240) {
    throw "PLAYER_PROFILE_PATH_TOO_LONG:${projectedMaxPathLength}:$roamingPath"
  }
  $driveName = [IO.Path]::GetPathRoot($approvedRoot).Substring(0, 1)
  $drive = Get-PSDrive -Name $driveName -PSProvider FileSystem -ErrorAction Stop
  if ($null -eq $drive.Free -or [long]$drive.Free -lt 512MB) {
    throw "PLAYER_STORAGE_CAPACITY_LOW:$approvedRoot"
  }
  return [pscustomobject]@{
    Root = $approvedRoot
    Source = $(if ($env:SPACE_SYNDICATE_STORAGE_ROOT) { "environment" } else { "default-c-short-root" })
    Roaming = $roamingPath
    Local = $localPath
    Temp = $tempPath
    ProjectedMaxPathLength = $projectedMaxPathLength
  }
}

$logRoot = Join-Path $env:LOCALAPPDATA "SpaceSyndicate"
$logPath = Join-Path $logRoot "launcher.log"
function Write-LaunchLog {
  param([string]$Message)
  try {
    New-Item -ItemType Directory -Force -Path $logRoot | Out-Null
    Add-Content -Path $logPath -Value ("[{0}] {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Message)
  } catch {
    # Launching the game should never fail just because diagnostics cannot be written.
  }
}

$latestGodot = $env:GODOT_LATEST_EXE
if ($latestGodot) { $godotCandidates += $latestGodot }

$envGodot = $env:GODOT_EXE
if ($envGodot) { $godotCandidates += $envGodot }

$cmd = Get-Command godot -ErrorAction SilentlyContinue
if ($cmd) { $godotCandidates += $cmd.Source }

$cmd4 = Get-Command godot4 -ErrorAction SilentlyContinue
if ($cmd4) { $godotCandidates += $cmd4.Source }

$legacy47Override = $env:GODOT_47_EXE
if ($legacy47Override) { $godotCandidates += $legacy47Override }

$godotSearchRoots = @(
  "$workspaceRoot\tools\godot-latest",
  "$workspaceRoot\tools\godot-4.7",
  "$workspaceRoot\tools",
  "$projectRoot\tools\godot-latest",
  "$projectRoot\tools\godot-4.7",
  "$projectRoot\tools",
  "$env:LOCALAPPDATA\Programs\Godot",
  "$env:LOCALAPPDATA\Microsoft\WinGet\Packages",
  "E:\New project\tools\godot-latest",
  "E:\New project\tools\godot-4.7",
  "E:\New project\tools"
)

foreach ($root in $godotSearchRoots) {
  if (-not (Test-Path -LiteralPath $root)) { continue }
  $godotCandidates += Get-ChildItem -LiteralPath $root -Filter "Godot_v*_console.exe" -File -Recurse |
    Select-Object -ExpandProperty FullName
  $godotCandidates += Get-ChildItem -LiteralPath $root -Filter "Godot_v*_win64.exe" -File -Recurse |
    Where-Object { $_.Name -notmatch "_console\.exe$" } |
    Select-Object -ExpandProperty FullName
}

function Get-GodotVersion {
  param([string]$Path)
  try {
    $version = & $Path --version 2>$null
    return [string]$version
  } catch {
    return ""
  }
}

function Test-LatestGodotCandidate {
  param([string]$Path)
  $leaf = Split-Path -Leaf $Path
  if ($leaf -match "^Godot_v(?<major>\d+)\.(?<minor>\d+).+\.exe$") {
    $major = [int]$Matches.major
    $minor = [int]$Matches.minor
    if ($major -gt 4 -or ($major -eq 4 -and $minor -ge 7)) {
      return $true
    }
  }
  $version = (Get-GodotVersion $Path).Trim()
  if ($version -match "^(?<major>\d+)\.(?<minor>\d+)\.") {
    $major = [int]$Matches.major
    $minor = [int]$Matches.minor
    if ($major -gt 4 -or ($major -eq 4 -and $minor -ge 7)) {
      return $true
    }
  }
  return $false
}

function Get-GodotDisplayVersion {
  param([string]$Path)
  $version = (Get-GodotVersion $Path).Trim()
  if ($version) {
    return $version
  }
  $leaf = Split-Path -Leaf $Path
  if ($leaf -match "^Godot_v(?<version>\d+\.\d+[^_]*)") {
    return $Matches.version
  }
  return "latest"
}

function Sort-GodotCandidates {
  param([array]$Candidates)
  return $Candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique | Sort-Object -Descending {
    $leaf = Split-Path -Leaf $_
    if ($leaf -match "^Godot_v(?<major>\d+)\.(?<minor>\d+)") {
      return ([int]$Matches.major * 1000) + [int]$Matches.minor
    }
    $version = (Get-GodotVersion $_).Trim()
    if ($version -match "^(?<major>\d+)\.(?<minor>\d+)\.") {
      return ([int]$Matches.major * 1000) + [int]$Matches.minor
    }
    return 0
  }, {
    $leaf = Split-Path -Leaf $_
    if ($leaf -match "_console\.exe$") {
      return 2
    }
    if ($leaf -match "\.cmd$") {
      return 1
    }
    return 0
  }
}

$godot = $null
foreach ($candidate in (Sort-GodotCandidates $godotCandidates)) {
  if (Test-LatestGodotCandidate $candidate) {
    $godot = $candidate
    break
  }
}

if ($godot) {
  $godotVersion = Get-GodotDisplayVersion $godot
  if (-not $env:SPACE_SYNDICATE_BUILD_SHA) {
    try {
      $candidateBuildSha = (& git -C $projectRoot rev-parse HEAD 2>$null).Trim()
      if ($candidateBuildSha -match '^[0-9a-fA-F]{40}$') {
        $env:SPACE_SYNDICATE_BUILD_SHA = $candidateBuildSha.ToLowerInvariant()
      }
    } catch {
      # The game remains launchable outside a Git worktree; telemetry marks it unknown-local.
    }
  }
  $buildLabel = if ($env:SPACE_SYNDICATE_BUILD_SHA) {
    $env:SPACE_SYNDICATE_BUILD_SHA
  } else {
    "unknown-local"
  }
  $playerStorage = Get-PlayerStorageLayout
  Write-LaunchLog "Launching project '$projectRoot' at build '$buildLabel' with Godot $godotVersion '$godot'."
  Write-LaunchLog "Player cache root '$($playerStorage.Root)' ($($playerStorage.Source)); roaming '$($playerStorage.Roaming)'; projected max path $($playerStorage.ProjectedMaxPathLength)."
  $playerEnvironment = [ordered]@{
    APPDATA = $playerStorage.Roaming
    LOCALAPPDATA = $playerStorage.Local
    TEMP = $playerStorage.Temp
    TMP = $playerStorage.Temp
  }
  $previousEnvironment = @{}
  foreach ($name in $playerEnvironment.Keys) {
    $previousEnvironment[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
  }
  try {
    foreach ($name in $playerEnvironment.Keys) {
      [Environment]::SetEnvironmentVariable($name, $playerEnvironment[$name], 'Process')
    }
    Push-Location $projectRoot
    try {
      & $godot --path $projectRoot
    } finally {
      Pop-Location
    }
  } finally {
    foreach ($name in $playerEnvironment.Keys) {
      [Environment]::SetEnvironmentVariable($name, $previousEnvironment[$name], 'Process')
    }
  }
} else {
  Write-LaunchLog "Godot 4.7+ executable was not found. Opened project folder instead: '$projectRoot'."
  Start-Process -FilePath explorer.exe -ArgumentList $projectRoot
  Add-Type -AssemblyName PresentationFramework
  [System.Windows.MessageBox]::Show("Godot 4.7 or newer was not found on this PC. The project folder has been opened instead.`n`nInstall the latest stable Godot or set GODOT_LATEST_EXE, then use this shortcut again.", "太空辛迪加")
}
