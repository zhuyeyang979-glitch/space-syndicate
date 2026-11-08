[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('WithWarehouse','WithoutWarehouse')][string]$Route,
    [Parameter(Mandatory)][ValidatePattern('^[a-z0-9][a-z0-9-]{2,70}$')][string]$AttemptId,
    [Parameter(Mandatory)][string]$GodotPath,
    [Parameter(Mandatory)][ValidatePattern('^[A-Fa-f0-9]{64}$')][string]$ExpectedDriverSha256,
    [ValidateSet('1600x960','1280x800')][string]$Window = '1600x960'
)
$ErrorActionPreference = 'Stop'
$project = 'D:\ss-v076-generation9-platform-qualification-7a2e10c7-001'
$storage = 'E:\SpaceSyndicateData'
$projectKey = 'ae850e00e6a28132'
$wrapper = Join-Path $project 'tools\invoke_local_development.ps1'
$driver = Join-Path $project 'tests\v076_natural_warehouse_pressure_preset_capture.gd'
$inventoryPath = Join-Path $PSScriptRoot 'launch_source_inventory.json'
$inventory = Get-Content -LiteralPath $inventoryPath -Encoding utf8 -Raw | ConvertFrom-Json
$profileRoot = Join-Path $storage "profiles\$projectKey\validation\$AttemptId"
$evidenceRoot = Join-Path $storage "evidence\$projectKey\combat-animation-20260930\$AttemptId"
$logRoot = Join-Path $storage "evidence\$projectKey\godot-tests\$AttemptId"
$pwsh = (Get-Command pwsh -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$GodotPath = (Resolve-Path -LiteralPath $GodotPath -ErrorAction Stop).Path
if (-not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) { throw 'GodotPath must identify the actual executable.' }

function Assert-EPath([string]$Path) {
    $full = [IO.Path]::GetFullPath($Path)
    if (-not $full.StartsWith(($storage.TrimEnd('\') + '\'), [StringComparison]::OrdinalIgnoreCase)) { throw "Outside E storage: $Path" }
    $parent = $full
    while ($parent) {
        if (Test-Path -LiteralPath $parent) {
            if ((Get-Item -LiteralPath $parent -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Reparse point: $parent" }
        }
        $next = Split-Path -Parent $parent
        if ($next -eq $parent) { break }
        $parent = $next
    }
    return $full
}
foreach ($path in @($profileRoot,$evidenceRoot,$logRoot)) {
    Assert-EPath $path | Out-Null
    if (Test-Path -LiteralPath $path) { throw "Fresh destination required; existing path preserved: $path" }
}
$driverSha = (Get-FileHash -LiteralPath $driver -Algorithm SHA256).Hash
if ($driverSha -ne $ExpectedDriverSha256.ToUpperInvariant()) { throw 'Driver differs from Root approved MCP readback hash.' }
foreach ($record in @($inventory.evidence_files)) {
    if ((Get-FileHash -LiteralPath $record.path -Algorithm SHA256).Hash -ne $record.sha256) { throw "Source evidence changed: $($record.path)" }
}
if (@($inventory.selected_save_files).Count -ne 2) { throw 'Exactly the two approved first chapter saves are required.' }
foreach ($record in @($inventory.selected_save_files)) {
    if ($record.sha256 -ne '3B4AB01FE258EADD1DCC3F04D6EE37F571B8C20894279550E2892559AEB75D0F' -or $record.expected_revision -ne 1) { throw 'Only the approved actual first chapter completion is allowed.' }
    Assert-EPath $record.source | Out-Null
    Assert-EPath $record.original_source | Out-Null
    foreach ($source in @($record.source,$record.original_source)) {
        if ((Get-Item -LiteralPath $source).Length -ne 1888 -or (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -ne $record.sha256) { throw "Approved source byte mismatch: $source" }
    }
}

# Check is a separate child: the Test wrapper calls exit. Nothing is copied before Check passes.
& $pwsh -NoProfile -File $wrapper -Action Check -ProjectPath $project -ExpectedWriteGiB 0.25 -TaskClass Small
if ($LASTEXITCODE -ne 0) { throw "Managed storage Check failed: $LASTEXITCODE" }
New-Item -ItemType Directory -Path $evidenceRoot -ErrorAction Stop | Out-Null
$copyProof = @()
foreach ($record in @($inventory.selected_save_files)) {
    $destination = Assert-EPath (Join-Path $profileRoot $record.relative_profile_path)
    $destinationParent = Split-Path -Parent $destination
    New-Item -ItemType Directory -Path $destinationParent -Force -ErrorAction Stop | Out-Null
    if (Test-Path -LiteralPath $destination) { throw "Refusing to overwrite: $destination" }
    Copy-Item -LiteralPath $record.source -Destination $destination -ErrorAction Stop
    $destinationSha = (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash
    if ((Get-Item -LiteralPath $destination).Length -ne 1888 -or $destinationSha -ne $record.sha256) { throw 'Copied first chapter completion is not byte-identical.' }
    if ([Convert]::ToBase64String([IO.File]::ReadAllBytes($record.source)) -cne [Convert]::ToBase64String([IO.File]::ReadAllBytes($destination))) { throw 'Complete copied save byte readback mismatch.' }
    $copyProof += [ordered]@{source=$record.source;original_source=$record.original_source;destination=$destination;bytes=1888;sha256=$destinationSha;complete_byte_match=$true;edited=$false;original_real_run='natural-first-chapter-004-1600'}
}
$copyProof | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $evidenceRoot 'real-progress-prerequisite.json') -Encoding utf8
$choice = if ($Route -eq 'WithWarehouse') { 'true' } else { 'false' }
$config = [ordered]@{
    ProjectPath=$project;StorageRoot=$storage;ExpectedWriteGiB=0.25;TaskClass='Small';Action='Test';
    TestScript='res://tests/v076_natural_warehouse_pressure_preset_capture.gd';TestWindowMode='Hidden';
    EvidenceRoot=$logRoot;IsolatedUserDataRoot=$profileRoot;GodotPath=$GodotPath;TimeoutSeconds=600;
    ExpectedCompletionMarker='V076_NATURAL_WAREHOUSE_PRESSURE|status=PASS';
    TestArgument=@("--pressure-warehouse=$choice","--loop-window=$Window",'--loop-wall-seconds=600','--loop-phase-seconds=90','--loop-small-stills=false')
}
$configPath = Join-Path $evidenceRoot 'managed-launch-parameters.json'
$config | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $configPath -Encoding utf8
$boundSource = [ordered]@{schema='V076WarehousePressureManagedSourceBindingV1';route=$Route;actual_driver_sha256=$driverSha;wrapper_sha256=(Get-FileHash -LiteralPath $wrapper).Hash;source_inventory_sha256=(Get-FileHash -LiteralPath $inventoryPath).Hash;configuration=$config;capture_root=$evidenceRoot;copied_first_completion=$copyProof;gameplay_evidence=$false}
$boundSource | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $evidenceRoot 'managed-source-binding.json') -Encoding utf8
$literalConfig = $configPath.Replace("'", "''")
$literalWrapper = $wrapper.Replace("'", "''")
$command = "`$launch = Get-Content -LiteralPath '$literalConfig' -Encoding utf8 -Raw | ConvertFrom-Json -AsHashtable; & '$literalWrapper' @launch"
$encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
$oldCaptureRoot = [Environment]::GetEnvironmentVariable('V076_CHAPTER_CAPTURE_ROOT','Process')
try {
    [Environment]::SetEnvironmentVariable('V076_CHAPTER_CAPTURE_ROOT',$evidenceRoot.Replace('\','/'),'Process')
    & $pwsh -NoProfile -EncodedCommand $encoded
    $testCode = $LASTEXITCODE
} finally {
    [Environment]::SetEnvironmentVariable('V076_CHAPTER_CAPTURE_ROOT',$oldCaptureRoot,'Process')
}
$manifestPath = Join-Path $evidenceRoot 'manifest.json'
if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "No actual driver report. Test exit: $testCode; logs: $logRoot" }
$report = Get-Content -LiteralPath $manifestPath -Encoding utf8 -Raw | ConvertFrom-Json
$expectedChoice = $Route -eq 'WithWarehouse'
$validReport = $report.schema -eq 'V076NaturalWarehousePressurePresetCaptureV1' -and $report.status -eq 'PASS' -and $report.warehouse_choice -eq $expectedChoice -and $report.actual_progress_preserved -eq $true -and $report.fixture_cards -eq 0 -and $report.fixture_assets -eq 0 -and $report.runtime_authority_writes -eq 0 -and $report.direct_gameplay_commands -eq 0 -and $report.os_input_count -eq 0 -and @($report.actual_free_claims).Count -eq 5 -and @($report.actual_install_queues).Count -eq 5 -and @($report.failures).Count -eq 0
foreach ($copy in $copyProof) {
    if ((Get-FileHash -LiteralPath $copy.destination).Hash -ne $copy.sha256) { throw 'Practice modified copied first chapter completion bytes.' }
    if ((Get-FileHash -LiteralPath $copy.source).Hash -ne $copy.sha256) { throw 'Original approved source changed during run.' }
}
[ordered]@{test_exit_code=$testCode;actual_report_status=$report.status;verified_single_route=($testCode -eq 0 -and $validReport);report=$manifestPath;logs=$logRoot;comparison_pending=$true;fixture_unlock=$false} | ConvertTo-Json -Depth 5
if ($testCode -ne 0 -or -not $validReport) { throw 'Actual route failed its managed run or report postconditions; raw evidence is retained.' }
