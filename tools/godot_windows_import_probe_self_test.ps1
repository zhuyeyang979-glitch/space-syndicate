param([Parameter(Mandatory = $true)][string]$HelperPath)
$ErrorActionPreference = 'Stop'
. $HelperPath
function Assert-Probe([bool]$Condition, [string]$Reason) { if (-not $Condition) { throw $Reason } }
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('ss-probes-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory("$tmp/assets")
[void][IO.Directory]::CreateDirectory("$tmp/.godot/imported")
$src = 'assets/sample.svg'
$leaf = 'sample.svg-1234567890abcdef1234567890abcdef.ctex'
$artifact = "$tmp/.godot/imported/$leaf"
$metadata = "$tmp/$src.import"
function Read-TestProbe { Get-GodotWindowsImportProbeAudit -ProjectPath $tmp -ProbeSources @($src) }
function Write-TestRemap([string]$Output, [string]$Key = 'path') {
    [IO.File]::WriteAllText($metadata, "[remap]" + [Environment]::NewLine + $Key + '="' + $Output + '"' + [Environment]::NewLine)
}
try {
    Assert-Probe ((Read-TestProbe).status -eq 'not_applicable') 'no source fallback'
    [IO.File]::WriteAllText("$tmp/$src", '<svg xmlns="http://www.w3.org/2000/svg"/>')
    Assert-Probe (-not (Read-TestProbe).valid) 'missing sidecar must fail'
    Write-TestRemap "res://.godot/imported/$leaf"
    Assert-Probe (-not (Read-TestProbe).valid) 'missing output must fail'
    [IO.File]::WriteAllBytes($artifact, [byte[]]::new(32))
    Assert-Probe (-not (Read-TestProbe).valid) 'wrong texture magic must fail'
    [IO.File]::WriteAllBytes($artifact, [byte[]]@(0x47,0x53,0x54,0x32))
    Assert-Probe (-not (Read-TestProbe).valid) 'truncated texture must fail'
    $fakeHeader = [byte[]]::new(32)
    [Array]::Copy([byte[]]@(0x47,0x53,0x54,0x32), $fakeHeader, 4)
    [IO.File]::WriteAllBytes($artifact, $fakeHeader)
    Assert-Probe ((Read-TestProbe).status -eq 'ready') 'canonical output valid'
    Write-TestRemap "res://.godot/imported/$leaf" 'path.astc'
    Assert-Probe (-not (Read-TestProbe).valid) 'unsupported feature output must fail'
    foreach ($bad in @("res://.godot/imported/../$leaf", "res://.godot/imported-backup/$leaf",
        "res://.godot/imported/$($leaf):ads", "C:/$leaf")) {
        Write-TestRemap $bad
        Assert-Probe (-not (Read-TestProbe).valid) 'unsafe remap must fail'
    }
    Write-TestRemap "res://.godot/imported/$leaf"
    [IO.File]::Delete($artifact)
    [void][IO.Directory]::CreateDirectory($artifact)
    Assert-Probe (-not (Read-TestProbe).valid) 'directory cannot stand in for texture'
    # Optional admin-free Junction fixture belongs in the native-scope self-test
    # or use a mocked reparse attribute; do not create links into real data.
    'GODOT_WINDOWS_IMPORT_PROBE_SELF_TEST|PASS'
} finally {
    # Only these owned fixture entries; no recursive delete / junction following.
    if ([IO.Directory]::Exists($artifact)) { [IO.Directory]::Delete($artifact) }
    if ([IO.File]::Exists($artifact)) { [IO.File]::Delete($artifact) }
    [IO.File]::Delete($metadata)
    [IO.File]::Delete("$tmp/$src")
    foreach ($path in @("$tmp/.godot/imported", "$tmp/.godot", "$tmp/assets", $tmp)) {
        [IO.Directory]::Delete($path)
    }
}
