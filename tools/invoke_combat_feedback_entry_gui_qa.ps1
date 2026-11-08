#requires -Version 7.4
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$EvidenceRoot,
    [Parameter(Mandatory)][string]$ValidationProfilesRoot,
    [Parameter(Mandatory)][ValidateSet('1280x800','1600x960')][string]$WindowSize,
    [string]$ProjectRoot='D:\ss-v076-generation9-platform-qualification-7a2e10c7-001',
    [string]$GodotPath,
    [ValidateRange(60,180)][int]$WallSeconds=120
)
# Actual CMD -> inherited Main root menu -> original normal exit only.
# No combat, save, frame-rate, foreground or visible Normal acceptance claims.
# Root must promote this E proposal through actual MCP before guarded runtime.
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
[Console]::OutputEncoding=[Text.UTF8Encoding]::new($false)
$utf8=[Text.UTF8Encoding]::new($false)
$project=[IO.Path]::GetFullPath($ProjectRoot)
Import-Module (Join-Path $project 'tools\local_storage_policy.psm1') -Force
$storage=Get-SpaceSyndicateStorage -ProjectPath $project -ExpectedWriteGiB 0.25
$out=Assert-SpaceSyndicateOutputPath ([IO.Path]::GetFullPath($EvidenceRoot))
$profiles=Assert-SpaceSyndicateOutputPath ([IO.Path]::GetFullPath($ValidationProfilesRoot))
$validationBase=[IO.Path]::GetFullPath((Join-Path $storage.Profile 'validation')).TrimEnd('\')+'\'
if(-not $profiles.StartsWith($validationBase,[StringComparison]::OrdinalIgnoreCase)){throw 'QA requires a fresh isolated E validation descendant.'}
if((Test-Path -LiteralPath $profiles) -and @(Get-ChildItem -LiteralPath $profiles -Force).Count -gt 0){throw 'Existing validation profile rejected.'}
$artifacts=Join-Path $out 'runtime-gui'
if(Test-Path -LiteralPath $artifacts){throw 'Existing artifacts rejected; use a new run.'}
[IO.Directory]::CreateDirectory($artifacts)|Out-Null
[IO.Directory]::CreateDirectory($profiles)|Out-Null
$commands=Join-Path $artifacts 'commands'
[IO.Directory]::CreateDirectory($commands)|Out-Null
$clock=[Diagnostics.Stopwatch]::StartNew()
$script:commandSequence=0
$script:checks=[Collections.Generic.List[object]]::new()
$script:images=[Collections.Generic.List[object]]::new()
$script:cleanupMode=$false
$script:cleanupClock=$null
$ticket=$null
$user=''
$ticketPath=Join-Path $artifacts 'combat-feedback-ticket.json'
$reportPath=Join-Path $artifacts 'combat-entry-gui-report.json'
$sourceManifest=Join-Path $project 'data\v076\native_run_candidate_sources_ui_v3.json'
$manifestExpected='21D837E97DE70A5E1BA1694DCD2232713BCD21F069A1F666C738281D70319554'
$manifestBefore=(Get-FileHash -LiteralPath $sourceManifest -Algorithm SHA256).Hash
$report=[ordered]@{
    schema='v076.combat_feedback_candidate_actual_cmd_entry_gui_qa.v1'; status='RUNNING'; window=$WindowSize;
    command_source='actual Launch Combat Feedback Playtest.cmd'; route='combat_feedback';
    input='original runtime Input.parse_input_event normal pointer press/release';
    window_mode='Hidden'; renderer='gl_compatibility/opengl3'; fixtures_used=$false; gameplay_state_written=$false;
    progress_seeded=$false; uses_canonical_player_profile=$false; validates_whole_gameplay=$false;
    validates_combat=$false; validates_save_load=$false; performance_measured=$false; foreground_normal_verified=$false;
    title_and_quit_visible=$false; actual_candidate_combat_script_verified=$false; normal_exit_verified=$false;
    expected_write_gib=0.25; evidence_root=$artifacts; validation_profiles_root=$profiles;
    started_utc=[DateTime]::UtcNow.ToString('o'); checks=$script:checks; images=$script:images;
    failure=''; cleanup_failure=''; elapsed_seconds=0.0; own_launcher_pid=$null; own_game_pid=$null;
    source116_manifest_sha256_before=$manifestBefore; source116_manifest_sha256_after=''
}
function Write-JsonExact([string]$Path,[object]$Value) {
    $text = ($Value | ConvertTo-Json -Depth 36) + "`n"
    $bytes = $utf8.GetBytes($text)
    [IO.File]::WriteAllBytes($Path,$bytes)
    $read = [IO.File]::ReadAllBytes($Path)
    if ($read.Length -ne $bytes.Length -or -not [Linq.Enumerable]::SequenceEqual[byte]($read,$bytes)) { throw "JSON readback mismatch: $Path" }
}
function Assert-QA([bool]$Condition,[string]$Name,[object]$Detail=$null) {
    $script:checks.Add([ordered]@{name=$Name; passed=$Condition; detail=$Detail})
    if (-not $Condition) { throw $Name }
}
function Check-Budget {
    if ($script:cleanupMode) {
        if ($script:cleanupClock.Elapsed.TotalSeconds -gt 12) { throw 'Bounded twelve-second normal-exit cleanup budget exceeded.' }
        return
    }
    if ($clock.Elapsed.TotalSeconds -gt $WallSeconds) { throw "Global $WallSeconds second QA budget exceeded." }
}
function Read-SharedUTF8([string]$Path) {
    # The original Godot bridge publishes by FileAccess.WRITE. A polling reader
    # must not hold a FileShare.Read-only handle that transiently denies its next
    # write. Partial/in-flight JSON is retried by Wait-Json with the same id and
    # fixed deadline; this function never writes or replays an input command.
    $stream=$null; $reader=$null
    try {
        $share=[IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete
        $stream=[IO.FileStream]::new($Path,[IO.FileMode]::Open,[IO.FileAccess]::Read,$share)
        $reader=[IO.StreamReader]::new($stream,[Text.UTF8Encoding]::new($false,$true),$false,4096,$false)
        return $reader.ReadToEnd()
    } finally {
        if($null -ne $reader){$reader.Dispose()}
        if($null -ne $stream){$stream.Dispose()}
    }
}
function Wait-Json([string]$Path,[scriptblock]$Predicate,[string]$Name,[int]$Seconds=15) {
    $timer=[Diagnostics.Stopwatch]::StartNew()
    while ($timer.Elapsed.TotalSeconds -lt $Seconds) {
        Check-Budget
        if (Test-Path -LiteralPath $Path -PathType Leaf) {
            $value=$null
            try { $value=ConvertFrom-Json -InputObject (Read-SharedUTF8 $Path) -AsHashtable } catch { }
            if ($null -ne $value -and (& $Predicate $value)) { return $value }
        }
        Start-Sleep -Milliseconds 100
    }
    throw "Timeout waiting for $Name ($Seconds seconds): $Path"
}
function Bridge([string]$UserDataRoot,[string]$Command,[hashtable]$Arguments=@{},[switch]$AllowFailure) {
    Check-Budget
    $script:commandSequence++
    $id='hub-qa-{0:D4}-{1}' -f $script:commandSequence,[guid]::NewGuid().ToString('N')
    $request=[ordered]@{id=$id;command=$Command;arguments=$Arguments}
    $stem=Join-Path $commands ('{0:D4}-{1}' -f $script:commandSequence,$Command)
    Write-JsonExact ($stem+'-request.json') $request
    Write-JsonExact (Join-Path $UserDataRoot 'funplay_mcp_runtime_command.json') $request
    $response=Wait-Json (Join-Path $UserDataRoot 'funplay_mcp_runtime_response.json') {param($v) $v.id -eq $id} "$Command correlation $id"
    Write-JsonExact ($stem+'-response.json') $response
    Assert-QA ([string]$response.id -eq $id) "$Command response id exact" $id
    if (-not $AllowFailure) { Assert-QA ($response.success -eq $true) "$Command acknowledged" $response['error'] }
    if($Command -eq 'send_input') {
        Assert-QA ($response.result -is [hashtable] -and $response.result.results -is [array] -and $response.result.results.Count -gt 0) 'Original input bridge returns explicit nonempty event results'
        foreach($eventResult in $response.result.results) {
            Assert-QA ($eventResult -is [hashtable] -and $eventResult.success -eq $true) 'Each original normal input event explicitly succeeded' $eventResult
        }
    }
    return $response.result
}
function Query([string]$UserDataRoot,[string]$Path,[string[]]$Properties=@(),[switch]$Children) {
    $args=@{node_path=$Path;properties=$Properties;include_children=[bool]$Children;max_depth=8;max_nodes=500}
    return Bridge $UserDataRoot 'query_node' $args
}
function Flatten([hashtable]$Tree) {
    $list=[Collections.Generic.List[object]]::new()
    $queue=[Collections.Generic.Queue[object]]::new()
    $queue.Enqueue($Tree)
    while ($queue.Count -gt 0) {
        $item=$queue.Dequeue()
        $list.Add($item)
        foreach ($child in @($item.children)) { if ($child -is [hashtable]) { $queue.Enqueue($child) } }
    }
    return $list.ToArray()
}
function Mouse([string]$UserDataRoot,[string]$Button,[string]$Mode,[double]$X,[double]$Y) {
    # Query rectangles are logical canvas coordinates. Input.parse_input_event
    # accepts window coordinates and Godot applies its normal canvas transform.
    # Keep original games' scaling untouched; adapt only this QA input event.
    $state=Wait-Json (Join-Path $UserDataRoot 'funplay_mcp_runtime_bridge.json') {param($v) $v.status -ne 'exit' -and [double]$v.viewport_size.x -gt 0 -and [double]$v.viewport_size.y -gt 0} 'mature own input viewport'
    $window=Query $UserDataRoot '/root' @('size')
    $logicalWidth=[double]$state.viewport_size.x
    $logicalHeight=[double]$state.viewport_size.y
    $physicalWidth=[double]$window.requested_properties.size.x
    $physicalHeight=[double]$window.requested_properties.size.y
    if ($physicalWidth -le 0 -or $physicalHeight -le 0) { throw 'Own physical window size is invalid for normal input.' }
    $scaleX=$physicalWidth/$logicalWidth
    $scaleY=$physicalHeight/$logicalHeight
    $physicalX=$X*$scaleX
    $physicalY=$Y*$scaleY
    $witness=[ordered]@{
        source='actual own bridge viewport and read-only root Window.size';
        input_button=$Button; input_mode=$Mode; user_data_root=$UserDataRoot;
        logical_position=@{x=$X;y=$Y}; physical_position=@{x=$physicalX;y=$physicalY};
        logical_viewport=@{x=$logicalWidth;y=$logicalHeight}; physical_window=@{x=$physicalWidth;y=$physicalHeight};
        scale=@{x=$scaleX;y=$scaleY}; for_command_sequence=$script:commandSequence+1;
        preserves_game_content_scale=$true
    }
    Write-JsonExact (Join-Path $commands ('{0:D4}-mouse-coordinate.json' -f ($script:commandSequence+1))) $witness
    $null=Bridge $UserDataRoot 'send_input' @{type='mouse_button';button=$Button;mode=$Mode;position=@{x=$physicalX;y=$physicalY}}
}
function Click-Control([string]$UserDataRoot,[string]$Path,[string]$ScrollPath='', [string]$CaptureName='', [switch]$NoClick, [switch]$AllowDisabled) {
    $screen=Wait-Json (Join-Path $UserDataRoot 'funplay_mcp_runtime_bridge.json') {param($v) $v.status -ne 'exit' -and $null -ne $v.viewport_size} 'live viewport'
    $width=[double]$screen.viewport_size.x; $height=[double]$screen.viewport_size.y
    for ($i=0;$i -lt 24;$i++) {
        $node=Query $UserDataRoot $Path @('disabled','tooltip_text')
        $x=[double]$node.properties.global_position.x+[double]$node.properties.size.x/2.0
        $y=[double]$node.properties.global_position.y+[double]$node.properties.size.y/2.0
        $left=0.0;$top=0.0;$right=$width;$bottom=$height
        if ($ScrollPath) {
            $scroll=Query $UserDataRoot $ScrollPath @('scroll_vertical')
            $left=[Math]::Max(0.0,[double]$scroll.properties.global_position.x)
            $top=[Math]::Max(0.0,[double]$scroll.properties.global_position.y)
            $right=[Math]::Min($width,$left+[double]$scroll.properties.size.x)
            $bottom=[Math]::Min($height,$top+[double]$scroll.properties.size.y)
        }
        if ($x -gt $left+2 -and $x -lt $right-2 -and $y -gt $top+12 -and $y -lt $bottom-12) {
            Assert-QA ([bool]$AllowDisabled -or $node.requested_properties.disabled -eq $false) "Control has expected action state: $Path"
            if ($CaptureName) { Capture $UserDataRoot $CaptureName }
            if ($NoClick) { return $node }
            Mouse $UserDataRoot 'left' 'press' $x $y
            Start-Sleep -Milliseconds 70
            Mouse $UserDataRoot 'left' 'release' $x $y
            return $node
        }
        if (-not $ScrollPath) { throw "Control is outside viewport: $Path ($x,$y)" }
        Mouse $UserDataRoot $(if ($y -gt $bottom-12) {'wheel_down'} else {'wheel_up'}) 'tap' (($left+$right)/2.0) (($top+$bottom)/2.0)
        Start-Sleep -Milliseconds 75
    }
    throw "Normal scrolling did not expose control: $Path"
}
function Capture([string]$UserDataRoot,[string]$Name) {
    $virtual='user://funplay_mcp_runtime_screenshots/'+$Name+'.png'
    $result=Bridge $UserDataRoot 'capture_view' @{save_path=$virtual;return_data_uri=$false}
    $source=Join-Path $UserDataRoot ('funplay_mcp_runtime_screenshots\'+$Name+'.png')
    $dest=Join-Path $artifacts ($Name+'.png')
    Assert-QA ((Test-Path -LiteralPath $source -PathType Leaf) -and $result.captured -eq $true) "Actual viewport PNG: $Name"
    Copy-Item -LiteralPath $source -Destination $dest -ErrorAction Stop
    Assert-QA ((Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash) "PNG copy exact: $Name"
    $script:images.Add(@{name=$Name;path=$dest;size=$result.size;sha256=(Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash})
}

function Menu-Button([string]$UserDataRoot,[string]$Text){
    $tree=Query $UserDataRoot ($script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuContentScroll/MenuContentMargin/MenuContentBox/MenuPreviewBox/MainMenuPlanetLobbyPanel/MainMenuPlanetLobbyMargin/MainMenuPlanetLobbyStack/MainMenuPlanetLobbyBody/MainMenuLobbyRightColumn') @() -Children
    Assert-QA ($tree.tree_truncated -eq $false) 'Original root-menu content query complete'
    $matches=@(Flatten $tree.tree|Where-Object{$_.type -eq 'Button' -and $_.properties.text -eq $Text})
    Assert-QA ($matches.Count -eq 1) "Exactly one original root-menu button: $Text" $matches.Count
    return [string]$matches[0].path
}
function Wait-Condition([scriptblock]$Read,[scriptblock]$Predicate,[string]$Name,[int]$Seconds=15){
    $timer=[Diagnostics.Stopwatch]::StartNew();$last=$null
    while($timer.Elapsed.TotalSeconds -lt $Seconds){
        Check-Budget;$last=& $Read
        if(& $Predicate $last){return $last}
        Start-Sleep -Milliseconds 100
    }
    Write-JsonExact (Join-Path $artifacts ('timeout-'+$Name.Replace(' ','-')+'.json')) @{name=$Name;last=$last;seconds=$Seconds}
    throw "Timeout at original UI boundary '$Name' ($Seconds seconds)."
}
$script:menuPath='V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay'
$script:menuScrollPath=$script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuContentScroll'
function Quit-Owned-Game{
    $menu=Query $user $script:menuPath
    if($menu.properties.visible -ne $true){
        $header='V075GameScreen/RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/CommercialMenuButton'
        $null=Click-Control $user $header
        $null=Wait-Condition {Query $user $script:menuPath} {param($n)$n.properties.visible -eq $true} 'original menu visible'
    }
    $owner=Query $user 'CommercialMenuLifecycleApplicationFlowController' @('_last_shell_kind')
    if([string]$owner.requested_properties._last_shell_kind -ne 'root'){
        $null=Click-Control $user ($script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuNavRow/MenuBackButton')
        $null=Wait-Condition {Query $user 'CommercialMenuLifecycleApplicationFlowController' @('_last_shell_kind')} {param($n)[string]$n.requested_properties._last_shell_kind -eq 'root'} 'original Root Lobby before quit'
    }
    $quit=Menu-Button $user '退出游戏'
    $null=Click-Control $user $quit $script:menuScrollPath
    $returned=Wait-Json $ticketPath {param($v)$v.state -eq 'returned'} 'owned original-menu exit ticket' 15
    Assert-QA ([int]$returned.exit_code -eq 0) 'Own original-menu process returned exit code 0' $returned.exit_code
    Assert-QA ([int]$returned.process_id -eq [int]$ticket.process_id -and [int]$returned.launcher_pid -eq [int]$ticket.launcher_pid -and [string]$returned.route -eq 'combat_feedback') 'Own return-ticket identities preserved'
    $report.return_ticket=$returned
    $report.normal_exit_verified=$true
}
$launcher=$null
try{
    Assert-QA ($manifestBefore -eq $manifestExpected) 'V3 Source116 manifest bytes remain exact before new entry'
    $cmd=Join-Path $project 'Launch Combat Feedback Playtest.cmd'
    Assert-QA (Test-Path -LiteralPath $cmd -PathType Leaf) 'Actual fixed-route combat candidate CMD exists'
    $cmdBytes=[IO.File]::ReadAllBytes($cmd)
    $cmdContent=[Text.UTF8Encoding]::new($false,$true).GetString($cmdBytes)
    Assert-QA ($cmdContent -match 'launch_unified_playtest\.ps1" -Route combat_feedback %\*') 'CMD explicitly fixes combat_feedback route'
    $report.cmd_sha256=(Get-FileHash -LiteralPath $cmd -Algorithm SHA256).Hash
    foreach($value in @($cmd,$ticketPath,$profiles,$GodotPath)){
        if($value.Contains('"') -or $value.Contains([string][char]10) -or $value.Contains([string][char]13) -or $value.Contains('%')){throw 'Unsafe command argument rejected.'}
    }
    $cmdText='call "'+$cmd+'" -ReturnTicket "'+$ticketPath+'" -WindowMode Hidden -WindowSize '+$WindowSize+' -ValidationProfilesRoot "'+$profiles+'" -ExpectedWriteGiB 0.25 -WaitForExit'
    if($GodotPath){$cmdText+=' -GodotPath "'+$GodotPath+'"'}
    $launcher=Start-Process -FilePath $env:ComSpec -WorkingDirectory $project -ArgumentList @('/d','/s','/c',$cmdText) -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $artifacts 'cmd-stdout.txt') -RedirectStandardError (Join-Path $artifacts 'cmd-stderr.txt')
    $report.own_launcher_pid=$launcher.Id
    $ticket=Wait-Json $ticketPath {param($v)$v.state -eq 'started' -and [int]$v.process_id -gt 0} 'actual fixed-route CMD process started' 30
    foreach($field in @('schema','process_id','launcher_pid','profile','profile_name','UserDataRoot','log','entry','route','state','evidence_root','expected_write_gib','renderer','execution_flags','window_mode','window_size')){Assert-QA ($ticket.ContainsKey($field)) "Own ticket contains $field"}
    Assert-QA ($ticket.schema -eq 'v076.unified_playtest_return.v1' -and $ticket.route -eq 'combat_feedback') 'Own fixed-route return-ticket schema and route exact'
    Assert-QA ($ticket.entry -eq 'res://scenes/candidates/V076CombatFeedbackMain.tscn') 'Launcher loads inherited formal Main combat candidate'
    Assert-QA ($ticket.profile_name -eq 'local-playtest' -and [IO.Path]::GetFileName([string]$ticket.profile) -eq 'local-playtest') 'Existing standard local-playtest profile namespace retained'
    Assert-QA ($ticket.renderer -eq 'gl_compatibility/opengl3' -and $ticket.window_mode -eq 'Hidden' -and $ticket.window_size -eq $WindowSize) 'Actual renderer and offscreen Hidden size exact'
    Assert-QA ([double]$ticket.expected_write_gib -eq 0.25) 'Fixed-route CMD uses declared .25 GiB guarded budget'
    foreach($field in @('profile','UserDataRoot')){
        $resolved=Assert-SpaceSyndicateOutputPath ([string]$ticket[$field])
        Assert-QA ($resolved.StartsWith($profiles.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)) "Own $field confined to fresh isolated validation root" $resolved
    }
    $normalFlagFile='E:\SpaceSyndicateData\evidence\ae850e00e6a28132\combat-experience-20261004\launcher-planet-bounded-explicit-off-109\launcher-source-flag-validation.json'
    $normalFlags=(ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($normalFlagFile,[Text.UTF8Encoding]::new($false,$true))) -AsHashtable).normal_flags
    Assert-QA ($normalFlags.Count -eq 24 -and $ticket.execution_flags.Count -eq 24) 'All 24 original normal execution flags retained'
    foreach($name in $normalFlags.Keys){Assert-QA ($ticket.execution_flags.ContainsKey($name) -and [string]$ticket.execution_flags[$name] -eq [string]$normalFlags[$name]) "Normal flag unchanged: $name" $ticket.execution_flags[$name]}
    $report.launch_ticket=$ticket
    $report.own_game_pid=[int]$ticket.process_id
    $user=[string]$ticket.UserDataRoot
    $null=Wait-Json (Join-Path $user 'funplay_mcp_runtime_bridge.json') {param($v)$v.status -ne 'exit' -and $v.current_scene.scene_file_path -eq 'res://scenes/candidates/V076CombatFeedbackMain.tscn' -and [double]$v.viewport_size.x -gt 0} 'actual inherited combat Main scene and bridge' 30
    $window=Query $user '/root' @('size','content_scale_size')
    Assert-QA ([int]$window.requested_properties.size.x -eq [int]$WindowSize.Split('x')[0] -and [int]$window.requested_properties.size.y -eq [int]$WindowSize.Split('x')[1]) 'Actual physical window matches requested test size'
    $menu=Wait-Condition {Query $user $script:menuPath} {param($n)$n.properties.visible -eq $true} 'original root menu visible' 30
    $menuOwner=Query $user 'CommercialMenuLifecycleApplicationFlowController' @('_last_shell_kind')
    Assert-QA ($menuOwner.requested_properties._last_shell_kind -eq 'root') 'Existing root-menu lifecycle retained'
    $menuTitlePath=$script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuContentScroll/MenuContentMargin/MenuContentBox/MenuPreviewBox/MainMenuPlanetLobbyPanel/MainMenuPlanetLobbyMargin/MainMenuPlanetLobbyStack/MainMenuPlanetLobbyHeader/MainMenuLobbyTitle'
    $title=Query $user $menuTitlePath
    Assert-QA ([string]$title.properties.text -ne '' -and $title.properties.visible -eq $true) 'Actual lobby title has readable nonempty text' $title.properties.text
    $viewport=Wait-Json (Join-Path $user 'funplay_mcp_runtime_bridge.json') {param($v)[double]$v.viewport_size.x -gt 0} 'actual title viewport'
    $tp=$title.properties.global_position;$ts=$title.properties.size
    Assert-QA ([double]$tp.x -ge 0 -and [double]$tp.y -ge 0 -and [double]$ts.x -gt 0 -and [double]$ts.y -gt 0 -and [double]$tp.x+[double]$ts.x -le [double]$viewport.viewport_size.x+1 -and [double]$tp.y+[double]$ts.y -le [double]$viewport.viewport_size.y+1) 'Original visible lobby title remains inside logical viewport'
    $report.actual_menu_title=$title
    $quit=Menu-Button $user '退出游戏'
    $quitNode=Click-Control $user $quit $script:menuScrollPath -NoClick
    $report.title_and_quit_visible=$true
    $combatPath='V075GameScreen/RootMargin/Shell/TableArea/V075RightSidebar/V075CombatStackHost/V075CombatOverlay/Margin/Rows/SurfaceHost/CombatSurface'
    $combat=Query $user $combatPath
    Assert-QA ($combat.script_path -eq 'res://scripts/ui/v076/v076_combat_feedback_surface_candidate.gd') 'Actual formal Main combat surface uses isolated feedback script'
    Write-JsonExact (Join-Path $artifacts 'actual-combat-surface.json') $combat
    $report.actual_candidate_combat_script_verified=$true
    Capture $user ('combat-feedback-root-menu-'+$WindowSize)
    Quit-Owned-Game
    $timer=[Diagnostics.Stopwatch]::StartNew()
    while(-not $launcher.HasExited -and $timer.Elapsed.TotalSeconds -lt 10){$launcher.Refresh();Start-Sleep -Milliseconds 100}
    Assert-QA ($launcher.HasExited) 'Actual CMD launcher naturally completed after original game exit'
    Assert-QA ($launcher.ExitCode -eq 0) 'Actual fixed-route CMD exit code 0' $launcher.ExitCode
    $errors=@(Get-Content -LiteralPath ([string]$ticket.log) -Encoding UTF8|Where-Object{$_ -match 'SCRIPT ERROR|Parse Error|^ERROR:'})
    Assert-QA ($errors.Count -eq 0) 'Own candidate engine log has zero script / parse / ERROR diagnostics' $errors
    $report.status='PASS'
}catch{
    $report.status='FAIL';$report.failure=$_.Exception.Message
}finally{
    if($null -ne $ticket -and $user -and -not $report.normal_exit_verified){
        $script:cleanupMode=$true;$script:cleanupClock=[Diagnostics.Stopwatch]::StartNew()
        try{
            $observed=ConvertFrom-Json -InputObject (Read-SharedUTF8 $ticketPath) -AsHashtable
            if($observed.state -eq 'returned'){$report.return_ticket=$observed;$report.normal_exit_verified=[int]$observed.exit_code -eq 0}
            elseif($null -ne (Get-Process -Id ([int]$ticket.process_id) -ErrorAction SilentlyContinue)){Quit-Owned-Game}
        }catch{$report.cleanup_failure=$_.Exception.Message}
    }
    $report.source116_manifest_sha256_after=(Get-FileHash -LiteralPath $sourceManifest -Algorithm SHA256).Hash
    if($report.source116_manifest_sha256_after -ne $manifestBefore){$report.status='FAIL';$report.failure+='; source116 manifest changed'}
    $report.elapsed_seconds=[Math]::Round($clock.Elapsed.TotalSeconds,3)
    $report.command_count=$script:commandSequence
    $report.failed_check_count=@($script:checks|Where-Object{$_.passed -ne $true}).Count
    Write-JsonExact $reportPath $report
    Write-Output ('COMBAT_ENTRY_GUI|status='+$report.status+'|window='+$WindowSize+'|checks='+$script:checks.Count+'|failed='+$report.failed_check_count+'|commands='+$script:commandSequence+'|report='+$reportPath)
    if($report.failure){Write-Output ('COMBAT_ENTRY_GUI_FAILURE|'+$report.failure)}
    if($report.cleanup_failure){Write-Output ('COMBAT_ENTRY_GUI_CLEANUP_FAILURE|'+$report.cleanup_failure)}
}
if($report.status -ne 'PASS'){exit 1}
exit 0
