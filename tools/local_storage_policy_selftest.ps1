param([string]$ProjectPath=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
Import-Module (Join-Path $PSScriptRoot 'local_storage_policy.psm1') -Force
$cases=[Collections.Generic.List[object]]::new()
function Check([string]$Name,[bool]$Pass) { $cases.Add([pscustomobject]@{case=$Name;pass=$Pass}) }

$resolvedProject=(Resolve-Path -LiteralPath $ProjectPath).Path.TrimEnd('\')
$expectedRoot=Join-Path $resolvedProject '.local-development'
$layout=Get-SpaceSyndicateStorage -ProjectPath $ProjectPath -ExpectedWriteGiB 0.25 -TaskClass Small -ReadOnly
Check 'project_on_C_or_any_local_drive_allowed' ($layout.ProjectPath -ceq $resolvedProject)
Check 'project_relative_default_root' ($layout.Root -ieq $expectedRoot)
Check 'default_source_reported' ($layout.StorageSource -ceq 'project-relative-default')
Check 'no_drive_fallback' ($layout.FallbackToOtherDrive -eq $false)
Check 'temp_under_root' ($layout.Temp.StartsWith($layout.Root + '\',[StringComparison]::OrdinalIgnoreCase))
Check 'profile_under_root' ($layout.Profile.StartsWith($layout.Root + '\',[StringComparison]::OrdinalIgnoreCase))
Check 'evidence_under_root' ($layout.Evidence.StartsWith($layout.Root + '\',[StringComparison]::OrdinalIgnoreCase))
Check 'cache_under_root' ($layout.Cache.StartsWith($layout.Root + '\',[StringComparison]::OrdinalIgnoreCase))
Check 'build_under_root' ($layout.Build.StartsWith($layout.Root + '\',[StringComparison]::OrdinalIgnoreCase))
Check 'actual_minimum_capacity' $layout.Capacity.Ready
Check 'system_reserve_retained' ($layout.Capacity.SystemRequiredFreeBytes -eq 512MB)
Check 'stable_project_identity' ((Get-SpaceSyndicateStorage -ProjectPath $ProjectPath -ExpectedWriteGiB 0.25 -TaskClass Small -ReadOnly).ProjectKey -ceq $layout.ProjectKey)

$alternateRoot=Join-Path $resolvedProject '.local-development-test-root'
$alternate=Get-SpaceSyndicateStorage -ProjectPath $ProjectPath -StorageRoot $alternateRoot -ExpectedWriteGiB 0.25 -TaskClass Small -ReadOnly
Check 'explicit_local_root_allowed' ($alternate.Root -ieq $alternateRoot)
Check 'explicit_source_reported' ($alternate.StorageSource -ceq 'parameter')

foreach($bad in @(
    (Join-Path $resolvedProject 'outside-root'),
    'relative',
    '\\server\share\test',
    'C:\'
)) {
    $rejected=$false
    try { Assert-SpaceSyndicateOutputPath -Path $bad -ApprovedRoot $expectedRoot | Out-Null } catch { $rejected=$true }
    Check ('reject_outside_or_unsafe_'+$bad) $rejected
}
$adsRejected=$false
try { Assert-SpaceSyndicateOutputPath -Path (Join-Path $expectedRoot 'probe:stream') -ApprovedRoot $expectedRoot | Out-Null } catch { $adsRejected=$_.Exception.Message -eq 'STORAGE_ALTERNATE_STREAM_REJECTED' }
Check 'alternate_stream_rejected' $adsRejected

$badProject=$false
try { Get-SpaceSyndicateStorage -ProjectPath (Split-Path -Parent $resolvedProject) -ReadOnly | Out-Null } catch { $badProject=$true }
Check 'reject_non_project' $badProject

$parseErrors=$null; $parseTokens=$null
foreach($file in @('local_storage_policy.psm1','invoke_local_development.ps1','launch_role_godot_mcp.ps1')) {
    [Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot $file),[ref]$parseTokens,[ref]$parseErrors) | Out-Null
    Check ('parse_'+$file) (@($parseErrors).Count -eq 0)
}
$entrySource=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'invoke_local_development.ps1') -Raw
Check 'entry_exposes_import_passthrough' (
    $entrySource.Contains('[switch]$EnsureImported') -and
    $entrySource.Contains('[switch]$RefreshImport') -and
    $entrySource.Contains('$parameters.EnsureImported = $true') -and
    $entrySource.Contains('$parameters.RefreshImport = $true')
)
Check 'entry_uses_short_unique_test_profile' (
    $entrySource.Contains("Join-Path `$layout.Profile (`"g-`" + [guid]::NewGuid().ToString('N').Substring(0,8))") -and
    $entrySource.Contains('STORAGE_TEST_PROFILE_PATH_TOO_LONG')
)
$runnerSource=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'invoke_godot_test.ps1') -Raw
Check 'runner_precreates_isolated_godot_profile' (
    $runnerSource.Contains('Godot\feature_profiles') -and
    $runnerSource.Contains('Failed to precreate isolated Godot profile directory')
)
Check 'runner_records_owned_cleanup_pid' (
    @(($runnerSource -split "\r?\n") | Where-Object {
        $_.Contains('$cleanupProcessIds += [int]$processId')
    }).Count -eq 3
)

$beforeTemp=$env:TEMP; $beforeTmp=$env:TMP
$entryBefore=@{};foreach($n in @('NPM_CONFIG_CACHE','PIP_CACHE_DIR','UV_CACHE_DIR')){$entryBefore[$n]=[Environment]::GetEnvironmentVariable($n,'Process')}
$checkResult=& (Join-Path $PSScriptRoot 'invoke_local_development.ps1') -Action Check -ProjectPath $ProjectPath -ExpectedWriteGiB 0.25 | ConvertFrom-Json
Check 'real_entry_returns_local_root' ($checkResult.Root -ieq $expectedRoot)
Check 'entry_auto_small_selected' ($checkResult.TaskClass -ceq 'Small')
Check 'entry_expected_budget_retained' ($checkResult.ExpectedWriteGiB -eq 0.25)
Check 'process_env_restored' ($env:TEMP -ceq $beforeTemp -and $env:TMP -ceq $beforeTmp)
foreach($n in $entryBefore.Keys){Check ('cache_env_restored_'+$n) ([Environment]::GetEnvironmentVariable($n,'Process') -ceq $entryBefore[$n])}

foreach($badPathParameter in @('EvidenceRoot','IsolatedUserDataRoot')){
    $arguments=@{Action='Check';ProjectPath=$ProjectPath;ExpectedWriteGiB=0.25;TaskClass='Small'}
    $arguments[$badPathParameter]=Join-Path $resolvedProject 'outside-root'
    $rejected=$false
    try {& (Join-Path $PSScriptRoot 'invoke_local_development.ps1') @arguments|Out-Null} catch {$rejected=$true}
    Check ('entry_'+$badPathParameter+'_outside_root_rejected') $rejected
}

$editorRejected=$false
try {& (Join-Path $PSScriptRoot 'invoke_local_development.ps1') -Action Editor -ProjectPath $ProjectPath -ExpectedWriteGiB 0.25 -TaskClass Small|Out-Null} catch {$editorRejected=$_.Exception.Message -eq 'STORAGE_EDITOR_SMALL_TASK_REJECTED'}
Check 'editor_small_tier_rejected_before_launch' $editorRejected

$failed=@($cases|Where-Object{-not $_.pass})
@{status=$(if($failed.Count -eq 0){'PASS'}else{'FAIL'});case_count=$cases.Count;failure_count=$failed.Count;cases=@($cases);engine_launches=0} | ConvertTo-Json -Depth 6
if($failed.Count){exit 1}
