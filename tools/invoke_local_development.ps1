# Current-machine development entry. Existing low-level runners and historical evidence stay unchanged.
[CmdletBinding()]
param(
    [ValidateSet('Check','Test','Python','Editor')][string]$Action = 'Check',
    [string]$ProjectPath = (Split-Path -Parent $PSScriptRoot),
    [string]$StorageRoot = '',
    [ValidateRange(0,4096)][double]$ExpectedWriteGiB = 2,
    [ValidateSet('Auto','Small','Standard','Build','Recording')][string]$TaskClass = 'Auto',
    [string]$TestScript = '',
    [ValidateSet('Headless','Hidden')][string]$TestWindowMode = 'Headless',
    [string]$EvidenceRoot = '',
    [string]$IsolatedUserDataRoot = '',
    [string]$PythonPath = $env:SPACE_SYNDICATE_PYTHON,
    [ValidateSet('Resume','Continuity139','Continuation50','Development173','Contract13','BaselineSuccessor','ViewsJson')][string]$Gate = 'Resume',
    [string[]]$TestArgument = @(),
    [string]$ExpectedCompletionMarker = '',
    [string]$GodotPath = $env:V075_GODOT_PATH,
    [ValidateRange(1,86400)][int]$TimeoutSeconds = 600,
    [switch]$EnsureImported,
    [switch]$RefreshImport,
    [ValidateRange(1,86400)][int]$ImportTimeoutSeconds = 600,
    [ValidateRange(1,65535)][int]$Port = 23207,
    [switch]$NoForce,
    [switch]$ReadOnlyGateJson
)
$ErrorActionPreference = 'Stop'
if ($ReadOnlyGateJson -and ($Action -ne 'Python' -or $Gate -ne 'Resume')) {
    throw 'STORAGE_READONLY_GATE_JSON_REQUIRES_PYTHON_RESUME'
}
Import-Module (Join-Path $PSScriptRoot 'local_storage_policy.psm1') -Force
# Auto lowers only explicitly budgeted, small Check/Test/Python runs on the guarded local layout.
$resolvedTaskClass = $TaskClass
if ($TaskClass -eq 'Auto') {
    $resolvedTaskClass = if ($Action -in @('Check','Test','Python') -and $ExpectedWriteGiB -gt 0 -and $ExpectedWriteGiB -le 0.25) { 'Small' } else { 'Standard' }
}
if ($Action -eq 'Editor' -and $resolvedTaskClass -eq 'Small') { throw 'STORAGE_EDITOR_SMALL_TASK_REJECTED' }
$layout = Get-SpaceSyndicateStorage -ProjectPath $ProjectPath -StorageRoot $StorageRoot -ExpectedWriteGiB $ExpectedWriteGiB -TaskClass $resolvedTaskClass -ReadOnly:($Action -eq 'Check')
$testEvidence = if ($EvidenceRoot) { Assert-SpaceSyndicateOutputPath -Path $EvidenceRoot -ApprovedRoot $layout.Root } else { Join-Path $layout.Evidence 'godot-tests' }
$testProfile = if ($IsolatedUserDataRoot) {
    Assert-SpaceSyndicateOutputPath -Path $IsolatedUserDataRoot -ApprovedRoot $layout.Root
} elseif ($Action -eq 'Test') {
    Join-Path $layout.Profile ("g-" + [guid]::NewGuid().ToString('N').Substring(0,8))
} else {
    ''
}
if ($Action -eq 'Test' -and $testProfile) {
    $deepestEditorProfilePath = Join-Path $testProfile 'appdata-roaming\Godot\feature_profiles'
    if ($deepestEditorProfilePath.Length -ge 240) {
        throw "STORAGE_TEST_PROFILE_PATH_TOO_LONG:$($deepestEditorProfilePath.Length):$deepestEditorProfilePath"
    }
}
foreach ($path in @($testEvidence,$testProfile)) {
    if ($path) {
        Assert-SpaceSyndicateOutputPath -Path $path -ApprovedRoot $layout.Root | Out-Null
        if ((Test-Path -LiteralPath $path) -and -not (Test-Path -LiteralPath $path -PathType Container)) { throw 'STORAGE_TEST_DESTINATION_NOT_DIRECTORY' }
    }
}
$layout | Add-Member -NotePropertyName TestEvidence -NotePropertyValue $testEvidence
$layout | Add-Member -NotePropertyName TestIsolatedUserDataRoot -NotePropertyValue $testProfile
$layout | Add-Member -NotePropertyName TestWindowMode -NotePropertyValue $TestWindowMode
$oldTemp = $env:TEMP
$oldTmp = $env:TMP
$cacheNames=@('NPM_CONFIG_CACHE','PIP_CACHE_DIR','UV_CACHE_DIR')
$oldCache=@{}; foreach($name in $cacheNames){$oldCache[$name]=[Environment]::GetEnvironmentVariable($name,'Process')}
try {
    $env:TEMP = $layout.Temp
    $env:TMP = $layout.Temp
    $env:NPM_CONFIG_CACHE=Join-Path $layout.Cache 'npm'
    $env:PIP_CACHE_DIR=Join-Path $layout.Cache 'pip'
    $env:UV_CACHE_DIR=Join-Path $layout.Cache 'uv'
    switch ($Action) {
        'Check' { $layout | ConvertTo-Json -Depth 4; break }
        'Editor' {
            & (Join-Path $PSScriptRoot 'launch_role_godot_mcp.ps1') -Role Supervisor -Port $Port -Worktree $layout.ProjectPath -GodotPath $GodotPath -ToolProfile full -StorageRoot $StorageRoot -NoForce:$NoForce
            break
        }
        'Test' {
            if ($TestScript -notmatch '^res://[^\r\n]+\.gd$') { throw 'STORAGE_TEST_SCRIPT_REQUIRED' }
            $parameters = @{ProjectPath=$layout.ProjectPath;TestScript=$TestScript;LogRoot=$testEvidence;IsolatedUserDataRoot=$testProfile;TimeoutSeconds=$TimeoutSeconds;TestArgument=$TestArgument;TestWindowMode=$TestWindowMode;NoForce=$NoForce}
            if ($EnsureImported) { $parameters.EnsureImported = $true }
            if ($RefreshImport) { $parameters.RefreshImport = $true }
            if ($EnsureImported -or $RefreshImport) { $parameters.ImportTimeoutSeconds = $ImportTimeoutSeconds }
            if (-not [string]::IsNullOrWhiteSpace($GodotPath)) { $parameters.GodotPath=$GodotPath }
            if (-not [string]::IsNullOrWhiteSpace($ExpectedCompletionMarker)) { $parameters.ExpectedCompletionMarker=$ExpectedCompletionMarker }
            & (Join-Path $PSScriptRoot 'invoke_godot_test.ps1') @parameters
            exit $LASTEXITCODE
        }
        'Python' {
            if ([string]::IsNullOrWhiteSpace($PythonPath)) {
                $pythonCommand = Get-Command python -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
                if ($null -eq $pythonCommand) { throw 'STORAGE_PYTHON_EXECUTABLE_REQUIRED_USE_PythonPath' }
                $PythonPath = $pythonCommand.Source
            }
            $PythonPath = (Resolve-Path -LiteralPath $PythonPath -ErrorAction Stop).Path
            if (-not (Test-Path -LiteralPath $PythonPath -PathType Leaf)) { throw 'STORAGE_PYTHON_EXECUTABLE_REQUIRED' }
            $targets = @{
                Resume = @('tools/product_continuity/version_continuity_gate.py','--resume')
                Continuity139 = @('tools/product_continuity/version_continuity_selftest.py')
                Continuation50 = @('tools/product_continuity/current_work_continuation_selftest.py')
                Development173 = @('tools/product_continuity/current_work_development_lane_selftest.py')
                Contract13 = @('tools/product_continuity/version_continuity_selftest.py','--main13-contract-only')
                BaselineSuccessor = @('tools/product_continuity/current_work_baseline_successor_selftest.py','--main13-contract-only')
                ViewsJson = @('docs/product/generate_product_continuity_views.py','--json')
            }
            if ($ReadOnlyGateJson) {
                $targets.Resume = @('tools/product_continuity/version_continuity_gate.py','--json')
            }
            Push-Location -LiteralPath $layout.ProjectPath
            try { & $PythonPath -B -X utf8 @($targets[$Gate]); $code=$LASTEXITCODE } finally { Pop-Location }
            exit $code
        }
    }
} finally { $env:TEMP=$oldTemp; $env:TMP=$oldTmp; foreach($name in $cacheNames){if($null -eq $oldCache[$name]){[Environment]::SetEnvironmentVariable($name,[NullString]::Value,'Process')}else{[Environment]::SetEnvironmentVariable($name,$oldCache[$name],'Process')}} }
