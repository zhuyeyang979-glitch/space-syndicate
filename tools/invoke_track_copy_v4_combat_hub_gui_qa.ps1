#requires -Version 7.4
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$EvidenceRoot,
    [Parameter(Mandatory)][string]$ValidationProfilesRoot,
    [Parameter(Mandatory)][ValidateSet('1280x800','1600x960')][string]$WindowSize,
    [Parameter(Mandatory)][string]$EarnedManifest,
    [Parameter(Mandatory)][string]$EarnedManifestSHA256,
    [string]$ProjectRoot = 'D:\ss-v076-generation9-platform-qualification-7a2e10c7-001',
    [string]$GodotPath,
    [ValidateRange(180,900)][int]$WallSeconds = 720
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$utf8 = [Text.UTF8Encoding]::new($false)
$project = [IO.Path]::GetFullPath($ProjectRoot)
$script:trackCopyReuse=[Environment]::GetEnvironmentVariable('V076_TRACK_COPY_REUSE','Process')
if ([string]::IsNullOrEmpty($script:trackCopyReuse)) { $script:trackCopyReuse='1' }
if ($script:trackCopyReuse -notin @('0','1')) { throw 'Track Copy V4 reuse must be exactly 0 or 1.' }
Import-Module (Join-Path $project 'tools\local_storage_policy.psm1') -Force
$storage = Get-SpaceSyndicateStorage -ProjectPath $project -ExpectedWriteGiB 0.25
$out = Assert-SpaceSyndicateOutputPath ([IO.Path]::GetFullPath($EvidenceRoot))
$profiles = Assert-SpaceSyndicateOutputPath ([IO.Path]::GetFullPath($ValidationProfilesRoot))
$validationBase = [IO.Path]::GetFullPath((Join-Path $storage.Profile 'validation')).TrimEnd('\') + '\'
if (-not $profiles.StartsWith($validationBase,[StringComparison]::OrdinalIgnoreCase)) { throw 'QA profile must be a fresh validation descendant.' }
if ((Test-Path -LiteralPath $profiles) -and @(Get-ChildItem -LiteralPath $profiles -Force).Count -gt 0) { throw 'Existing validation profile rejected; preserve prior evidence.' }
$script:confirmCounterEnabled=[Environment]::GetEnvironmentVariable('V076_CONFIRM_EXISTING_COUNTERS','Process') -eq '1'
$script:noPixels=[Environment]::GetEnvironmentVariable('V076_AI_PURCHASE_NO_PIXELS','Process') -eq '1'
$script:frameProbeEnabled=[Environment]::GetEnvironmentVariable('V076_AI_PURCHASE_FRAME_PROBE','Process') -eq '1'
$script:frameProbePath=''
if ($script:noPixels -and -not $script:frameProbeEnabled) { throw 'NoPixels requires the actual draw probe to be enabled.' }
if ($script:frameProbeEnabled) {
    $script:frameProbePath=Assert-SpaceSyndicateOutputPath ([Environment]::GetEnvironmentVariable('V076_AI_PURCHASE_FRAME_REPORT','Process'))
    $probeNamespace=[IO.Path]::GetFullPath($storage.Evidence).TrimEnd('\')+'\'
    if (-not $script:frameProbePath.StartsWith($probeNamespace,[StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetExtension($script:frameProbePath) -ne '.json' -or (Test-Path -LiteralPath $script:frameProbePath)) { throw 'Actual draw probe requires a fresh project E evidence JSON file.' }
}
$artifacts = Join-Path $out 'runtime-gui'
if (Test-Path -LiteralPath $artifacts) { throw 'Existing QA artifacts rejected; choose a new run.' }
[IO.Directory]::CreateDirectory($artifacts) | Out-Null
[IO.Directory]::CreateDirectory($profiles) | Out-Null
$commands = Join-Path $artifacts 'commands'
[IO.Directory]::CreateDirectory($commands) | Out-Null
$clock = [Diagnostics.Stopwatch]::StartNew()
$script:commandSequence = 0
$script:checks = [Collections.Generic.List[object]]::new()
$script:routes = [Collections.Generic.List[object]]::new()
$script:images = [Collections.Generic.List[object]]::new()
$script:ownProcesses = [Collections.Generic.List[int]]::new()
$script:cleanupMode = $false
$script:cleanupClock = $null
$script:activeChildTicket = $null
$hubTicket = $null
$hubUser = ''
$hubTicketPath = Join-Path $artifacts 'hub-ticket.json'
$reportPath = Join-Path $artifacts 'combat-hub-c4-gui-report.json'
$report = [ordered]@{
    schema='v076.track_copy_v4.combat_hub_actual_gui_qa.v1'; status='RUNNING'; window=$WindowSize;
    command_source='actual Launch Track Copy V4 Playtest.cmd'; input='runtime bridge original normal mouse button / drag / key events only';
    fixtures_used=$false; gameplay_state_written=$false; progress_seeded=$false; uses_canonical_player_profile=$false;
    validates_whole_gameplay=$false; validates_save_load_operation=$false; performance_measured=$false;
    evidence_root=$artifacts; validation_profiles_root=$profiles; started_utc=[DateTime]::UtcNow.ToString('o');
    checks=$script:checks; routes=$script:routes; images=$script:images; failure=''; elapsed_seconds=0.0; candidate_version='Track Copy V4'; track_copy_reuse=[int]$script:trackCopyReuse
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
        if ($script:cleanupClock.Elapsed.TotalSeconds -gt 5) { throw 'Bounded five-second normal-exit cleanup budget exceeded.' }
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
function Assert-OwnedTicket([hashtable]$Ticket,[string]$Route) {
    foreach ($field in @('schema','process_id','profile','profile_name','UserDataRoot','log','entry','route','state','evidence_root','expected_write_gib','renderer','execution_flags')) {
        Assert-QA ($Ticket.ContainsKey($field)) "$Route ticket contains $field"
    }
    foreach ($field in @('profile','UserDataRoot')) {
        $path=Assert-SpaceSyndicateOutputPath ([string]$Ticket[$field])
        Assert-QA ($path.StartsWith($profiles.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)) "$Route $field confined to fresh validation root" $path
    }
    Assert-QA ([string]$Ticket.route -eq $Route) "$Route launch identity exact"
    Assert-QA ($Ticket.schema -eq 'v076.unified_playtest_return.v1') "$Route return-ticket schema exact"
    $expectedProfile=@{hub='track-copy-v4-hub-playtest-selector';standard='track-copy-v4-local-playtest';economic_save='track-copy-v4-native-save-candidate-playtest';warehouse_practice='track-copy-v4-local-playtest';combat_feedback='track-copy-v4-local-playtest'}[$Route]
    Assert-QA ([string]$Ticket.profile_name -eq $expectedProfile -and [IO.Path]::GetFileName([string]$Ticket.profile) -eq $expectedProfile) "$Route preserves its intended profile namespace" $Ticket.profile_name
    Assert-QA ([int]$Ticket.process_id -gt 0) "$Route has real process id"
    $script:ownProcesses.Add([int]$Ticket.process_id)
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
            if ($node.requested_properties.disabled -is [bool]) {
                Assert-QA ([bool]$AllowDisabled -or $node.requested_properties.disabled -eq $false) "Control has expected action state: $Path"
            } else {
                Assert-QA ($node.type -in @('PanelContainer','Control','TextureRect')) "Original card Control has no BaseButton disabled property: $Path"
            }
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
    if ($script:noPixels) { $script:images.Add(@{name=$Name;capture_disabled=$true;pixel_readback_requested=$false;reason='V076_AI_PURCHASE_NO_PIXELS=1'}); return }
    $virtual='user://funplay_mcp_runtime_screenshots/'+$Name+'.png'
    $result=Bridge $UserDataRoot 'capture_view' @{save_path=$virtual;return_data_uri=$false}
    $source=Join-Path $UserDataRoot ('funplay_mcp_runtime_screenshots\'+$Name+'.png')
    $dest=Join-Path $artifacts ($Name+'.png')
    Assert-QA ((Test-Path -LiteralPath $source -PathType Leaf) -and $result.captured -eq $true) "Actual viewport PNG: $Name"
    Copy-Item -LiteralPath $source -Destination $dest -ErrorAction Stop
    Assert-QA ((Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash) "PNG copy exact: $Name"
    $script:images.Add(@{name=$Name;path=$dest;size=$result.size;sha256=(Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash})
}
function Known-Persistence([string]$UserDataRoot) {
    $rows=[Collections.Generic.List[object]]::new()
    foreach ($relative in @('v076_chapter_progress','native_run_candidate')) {
        $folder=Join-Path $UserDataRoot $relative
        if (Test-Path -LiteralPath $folder -PathType Container) {
            foreach ($file in (Get-ChildItem -LiteralPath $folder -File -Recurse | Sort-Object FullName)) {
                $rows.Add(@{path=$file.FullName.Substring($UserDataRoot.Length).TrimStart('\');bytes=$file.Length;sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash})
            }
        }
    }
    return $rows.ToArray()
}
function Menu-Button([string]$UserDataRoot,[string]$Text) {
    # Bridge depth is capped at eight. Start inside the original lobby column,
    # not at Main or MenuContentBox, so actual dynamically-created buttons fit.
    $tree=Query $UserDataRoot ($script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuContentScroll/MenuContentMargin/MenuContentBox/MenuPreviewBox/MainMenuPlanetLobbyPanel/MainMenuPlanetLobbyMargin/MainMenuPlanetLobbyStack/MainMenuPlanetLobbyBody/MainMenuLobbyRightColumn') @() -Children
    Assert-QA ($tree.tree_truncated -eq $false) 'Main-menu content query complete'
    $matches=@(Flatten $tree.tree | Where-Object { $_.type -eq 'Button' -and $_.properties.text -eq $Text })
    Assert-QA ($matches.Count -eq 1) "Exactly one main-menu button: $Text" $matches.Count
    return [string]$matches[0].path
}
# Scoped successor: original desktop CMD, independent processes, genuine Save/Load.
# Root owns actual MCP promotion and both guarded Hidden runtime runs.
$script:menuPath='V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay'
$script:menuScrollPath=$script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuContentScroll'
$script:hubRowsPath='Surface/SafeMargin/Surface/ContentMargin/Rows'
$script:saveRoot='NativeRunSaveCandidate/CanvasLayer/SavePanel/Margin/Rows'
$script:phaseName='setup'; $script:phaseStart=$clock.Elapsed.TotalSeconds
$script:cycleSnapshots=[Collections.Generic.List[object]]::new()
$script:phaseTimings=[Collections.Generic.List[object]]::new()
$script:phaseBudget=120
function Phase([string]$Name) {
    $now=$clock.Elapsed.TotalSeconds
    $script:phaseTimings.Add(@{phase=$script:phaseName;elapsed_seconds=[Math]::Round($now-$script:phaseStart,3)})
    $script:phaseName=$Name; $script:phaseStart=$now
    Write-Output ('SAVE_CYCLE_PHASE|'+$Name)
}
function Check-Budget {
    if ($script:cleanupMode) {
        if ($script:cleanupClock.Elapsed.TotalSeconds -gt 12) { throw 'Bounded twelve-second normal-exit cleanup budget exceeded.' }
        return
    }
    if ($clock.Elapsed.TotalSeconds -gt $WallSeconds) { throw "Global $WallSeconds second QA budget exceeded." }
    if ($clock.Elapsed.TotalSeconds-$script:phaseStart -gt $script:phaseBudget) { throw "Phase '$script:phaseName' exceeded fixed $($script:phaseBudget) second budget." }
}
function Wait-Condition([scriptblock]$Read,[scriptblock]$Predicate,[string]$Name,[int]$Seconds=15) {
    $timer=[Diagnostics.Stopwatch]::StartNew(); $last=$null
    while ($timer.Elapsed.TotalSeconds -lt $Seconds) {
        Check-Budget; $last=& $Read
        if (& $Predicate $last) { return $last }
        Start-Sleep -Milliseconds 100
    }
    Write-JsonExact (Join-Path $artifacts ('timeout-'+$Name.Replace(' ','-')+'.json')) @{name=$Name;last=$last;seconds=$Seconds}
    throw "Timeout at actual UI boundary '$Name' ($Seconds seconds)."
}
function Find-Node([string]$User,[string]$Scope,[string]$Name) {
    $tree=Query $User $Scope @() -Children
    $matches=@(Flatten $tree.tree | Where-Object {$_.name -eq $Name})
    Assert-QA ($matches.Count -eq 1) "Unique original UI node '$Name' in $Scope" $matches.Count
    return [string]$matches[0].path
}
function Unique-UI([string]$User,[string]$Name) {
    $node=Query $User ('V075GameScreen/%'+$Name)
    Assert-QA ($node.name -eq $Name) "Original scene-owned unique UI '$Name'"
    return [string]$node.path
}
function Key([string]$User,[object]$KeyCode) {
    $null=Bridge $User 'send_input' @{type='key';key=$KeyCode;mode='press'}
    Start-Sleep -Milliseconds 35
    $null=Bridge $User 'send_input' @{type='key';key=$KeyCode;mode='release'}
}
function Select-Option([string]$User,[string]$Name,[int]$Index,[string]$ExpectedText) {
    $path=Unique-UI $User $Name
    $node=Query $User $path @('selected','text')
    $prior=[int]$node.requested_properties.selected
    if ($prior -ne $Index) {
        $null=Click-Control $User $path
        Start-Sleep -Milliseconds 100
        $popup=Query $User $path @() -Children
        $popups=@(Flatten $popup.tree |Where-Object{$_.type -eq 'PopupMenu' -and $_.properties.visible -eq $true})
        Assert-QA ($popups.Count -eq 1) "$Name popup opened via original pointer"
        for($i=0;$i -lt [Math]::Abs($Index-$prior);$i++) {Key $User $(if($Index -gt $prior){'down'}else{'up'})}
        Key $User 'enter'
    }
    $node=Wait-Condition {Query $User $path @('selected','text')} {param($n)[int]$n.requested_properties.selected -eq $Index} "$Name retained option"
    Assert-QA ([string]$node.requested_properties.text -match $ExpectedText) "$Name selected visible text matches declared configuration" $node.requested_properties.text
}
function Replace-Seed([string]$User,[string]$Value) {
    $path=Unique-UI $User 'SeedInput'; $node=Query $User $path @('text')
    if ([string]$node.requested_properties.text -eq $Value) {return}
    $null=Click-Control $User $path -AllowDisabled
    # Bridge's original key event has no Ctrl modifier; normal repeated arrow +
    # backspace avoids setter, Ctrl+A simulation, clipboard and OS key stealing.
    $count=([string]$node.requested_properties.text).Length+2
    for($i=0;$i -lt $count;$i++){Key $User 'right'}
    for($i=0;$i -lt $count;$i++){Key $User 'backspace'}
    foreach($c in $Value.ToCharArray()){Key $User ([string]$c)}
    Key $User 'enter'
    $node=Query $User $path @('text')
    Assert-QA ([string]$node.requested_properties.text -eq $Value) 'Original SeedInput retains normally typed seed' $node.requested_properties.text
}
function Screen([string]$User) {
    $r=Query $User 'V075GameScreen' @('_v075_snapshot','_pacing_state','_pending_confirm_binding','_selected_card_id','_v076_publication_controls_pending')
    Assert-QA ($r.requested_properties._v075_snapshot -is [hashtable]) 'Viewer-authorized Screen projection is present'
    return $r.requested_properties
}
function Set-Speed([string]$User,[string]$Name,[int]$Wanted) {
    $r=Screen $User
    if ([int]$r._pacing_state.effective_multiplier -ne $Wanted) {$null=Click-Control $User (Unique-UI $User $Name)}
    $null=Wait-Condition {Screen $User} {param($r)[int]$r._pacing_state.effective_multiplier -eq $Wanted} "original $Name pace"
    $null=Wait-Condition {Screen $User} {param($r)$r._v076_publication_controls_pending -eq $false} "original $Name publication releases controls" 30
}
function Canonical([object]$Value) {
    if($Value -is [System.Collections.IDictionary]) {
        $r=[ordered]@{}; foreach($k in @($Value.Keys|Sort-Object)){$r[[string]$k]=Canonical $Value[$k]}; return $r
    }
    if($Value -is [array]) {return ,@($Value|ForEach-Object{Canonical $_})}
    return $Value
}
function Equal-JSON([object]$Left,[object]$Right) {
    return ((Canonical $Left|ConvertTo-Json -Depth 60 -Compress) -ceq (Canonical $Right|ConvertTo-Json -Depth 60 -Compress))
}
function Own-Snapshot([string]$User,[string]$Stage) {
    $r=Screen $User; $s=$r._v075_snapshot
    $flow=Query $User 'V075RuntimeComposition' @('_candidate_save_paused','_candidate_restore_staging','_candidate_restore_poisoned')
    $kernel=Query $User 'V075RuntimeComposition/V076DeterministicKernel' @('_current_tick')
    $operation=Query $User 'NativeRunSaveCandidate' @('_operation','_source')
    $view=[ordered]@{
        stage=$Stage; match_id=$s.match_id; viewer_id=$s.viewer_id; batch_number=$s.batch_number;
        batch_id=$s.batch_id; phase=$s.phase; own_queue=@($s.queued_actions);
        own_six_color_assets=$s.six_color_assets; own_personal_facts=$s.personal_dbg.facts;
        submission_locked=$s.submission_locked; kernel_tick=$kernel.requested_properties._current_tick;
        effective_multiplier=$r._pacing_state.effective_multiplier;
        save_paused=$flow.requested_properties._candidate_save_paused;
        restore_staging=$flow.requested_properties._candidate_restore_staging;
        restore_poisoned=$flow.requested_properties._candidate_restore_poisoned;
        operation=$operation.requested_properties._operation;
        source_accepted=$operation.requested_properties._source.accepted;
        public_history=@($s.public_history); public_facility_slots=@($s.map_player_projection.public_facility_slots);
        authority_private_rival_fields_exported=$false
    }
    $script:cycleSnapshots.Add($view)
    Write-JsonExact (Join-Path $artifacts ('own-'+$Stage+'.json')) $view
    return $view
}
function Assert-TrackCopyBootstrap([hashtable]$Ticket) {
    $manifestPath=Join-Path $project 'data/v076/native_run_candidate_sources_track_copy_v4.json'
    Assert-QA (Test-Path -LiteralPath $manifestPath -PathType Leaf) 'Track Copy V4 manifest exists at its exact candidate path'
    $fp=(Get-FileHash -LiteralPath $manifestPath -Algorithm SHA256).Hash.ToLowerInvariant()
    $log=[string]$Ticket.log
    $line=Wait-Condition {if(Test-Path -LiteralPath $log -PathType Leaf){Read-SharedUTF8 $log}else{''}} {param($text)$text -match 'TRACK_COPY_V4_BOOTSTRAP\|status=PASS\|' -and $text -match ('\|source_fingerprint='+[Regex]::Escape($fp)+'\|') -and $text -match ('\|entry='+[Regex]::Escape([string]$Ticket.entry))} 'Actual process bootstrap validates this candidate closure before Main' 15
    if(-not $report.Contains('runtime_source_bindings')){$report.runtime_source_bindings=[Collections.Generic.List[object]]::new()}
    $report.runtime_source_bindings.Add(@{route=$Ticket.route;entry=$Ticket.entry;process_id=$Ticket.process_id;manifest=$manifestPath;manifest_sha256=$fp;bootstrap_log=$log;bootstrap_closure_pass=$true;engine_reads_overlay_res_bytes=$true;disk_original_hashes_are_not_overlay_proof=$true})
}

function Open-Route([string]$Route,[int]$Index) {
    $surface=Query $hubUser 'Surface' @('_pending_route')
    Assert-QA ($surface.requested_properties._pending_route -eq '') "$Route selector ready"
    $buttons=@{economic_save='EconomicSaveRouteButton';standard='StandardRouteButton';warehouse_practice='WarehouseRouteButton';combat_feedback='CombatFeedbackRouteButton'}
    $path=Find-Node $hubUser $script:hubRowsPath $buttons[$Route]
    $null=Click-Control $hubUser $path 'Surface/SafeMargin/Surface/ContentMargin/Rows/HubRouteScroll'
    $ticketPath=Join-Path ([string]$hubTicket.evidence_root) ('route-{0:D4}-{1}.json' -f $Index,$Route)
    $ticket=Wait-Json $ticketPath {param($v)$v.state -eq 'started' -and [int]$v.process_id -gt 0} "$Route start ticket"
    Assert-OwnedTicket $ticket $Route
    Assert-TrackCopyBootstrap $ticket
    Assert-QA ([double]$ticket.expected_write_gib -eq 0.25) "$Route inherits declared guarded .25 GiB budget"
    $script:activeChildTicket=$ticket
    $expected=@{economic_save='res://scenes/candidates/V076NativeEconomicSaveMain.tscn';standard='res://scenes/main.tscn';warehouse_practice='res://scenes/candidates/V076WarehouseFeedbackMain.tscn';combat_feedback='res://scenes/candidates/V076CombatFeedbackMain.tscn'}[$Route]
    $null=Wait-Json (Join-Path ([string]$ticket.UserDataRoot) 'funplay_mcp_runtime_bridge.json') {param($v)$v.status -ne 'exit' -and $v.ContainsKey('current_scene') -and $v.current_scene -is [hashtable] -and $v.current_scene.ContainsKey('scene_file_path') -and $v.current_scene.scene_file_path -eq $expected} "$Route actual original scene"
    $window=Query ([string]$ticket.UserDataRoot) '/root' @('size','content_scale_size')
    Assert-QA ([int]$window.requested_properties.size.x -eq [int]$WindowSize.Split('x')[0] -and [int]$window.requested_properties.size.y -eq [int]$WindowSize.Split('x')[1]) "$Route physical window matches requested size"
    $script:routes.Add(@{route=$Route;index=$Index;ticket=$ticketPath;user_data_root=$ticket.UserDataRoot;process_id=$ticket.process_id;entry=$expected;returned=$false})
    Capture ([string]$ticket.UserDataRoot) ($Route+'-entry-'+$Index+'-'+$WindowSize)
    return @{ticket=$ticket;path=$ticketPath;user=[string]$ticket.UserDataRoot}
}
function Exit-Route([hashtable]$Opened,[string]$Name) {
    $user=[string]$Opened.user
    $menu=Query $user $script:menuPath
    if ($menu.properties.visible -ne $true) {
        $header='V075GameScreen/RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/CommercialMenuButton'
        $null=Click-Control $user $header
        $null=Wait-Condition {Query $user $script:menuPath} {param($n)$n.properties.visible -eq $true} 'original menu visible'
    }
    # The active table's genuine Pause Menu has no Root Lobby utilities. Use
    # its existing Back main_menu_requested action before Root Lobby Quit.
    $menuOwner=Query $user 'CommercialMenuLifecycleApplicationFlowController' @('_last_shell_kind')
    if ([string]$menuOwner.requested_properties._last_shell_kind -ne 'root') {
        $null=Click-Control $user ($script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuNavRow/MenuBackButton')
        $null=Wait-Condition {Query $user 'CommercialMenuLifecycleApplicationFlowController' @('_last_shell_kind')} {param($n)[string]$n.requested_properties._last_shell_kind -eq 'root'} 'original Root Lobby from pause'
    }
    $quit=Menu-Button $user '退出游戏'
    $null=Click-Control $user $quit $script:menuScrollPath
    $returned=Wait-Json ([string]$Opened.path) {param($v)$v.state -eq 'returned'} "$Name natural exit ticket"
    Assert-QA ([int]$returned.exit_code -eq 0) "$Name original-menu normal process exit" $returned.exit_code
    $script:activeChildTicket=$null
    $null=Wait-Condition {Query $hubUser 'Surface' @('_pending_route')} {param($n)$n.requested_properties._pending_route -eq '' -and $n.properties.visible -eq $true} "$Name selector returned"
    $script:routes[-1].returned=$true
    Capture $hubUser ('hub-return-'+$Name+'-'+$WindowSize)
    $log=[string]$Opened.ticket.log
    if(Test-Path -LiteralPath $log){$errors=@(Get-Content -LiteralPath $log -Encoding UTF8|Where-Object{$_ -match 'SCRIPT ERROR|Parse Error|^ERROR:'});Assert-QA ($errors.Count -eq 0) "$Name has zero parse/script diagnostics" $errors}
}
function C4-QueueStarter([string]$User,[int]$Ordinal) {
    $r=Screen $User; $s=$r._v075_snapshot
    $hand=@($s.personal_dbg.facts.hand|Sort-Object @{Expression={if($_.ContainsKey("primary_color") -and $_.primary_color -eq "energy"){0}else{1}}}); $legal=@($s.legal_actions)
    # Choose from actual owner hand and public legal-actions, no foreign facts or
    # predicted AI action. BUILD_NEW is an existing zero-asset Starter capability.
    $chosen=$null; $option=$null
    foreach($card in $hand){
        $options=@($legal|Where-Object{$_.card_instance_id -eq $card.instance_id -and (-not $_.ContainsKey('action_domain') -or $_.action_domain -eq 'facility') -and $_.facility_action_mode -eq 'BUILD_NEW'})
        $fee=$s.submission_asset_affordability_by_card[[string]$card.instance_id]
        if($options.Count -gt 0 -and [string]$card.definition_id -match 'starter' -and [int]$card.primary_asset_cost -eq 0 -and ($null -eq $fee -or $fee.accepted -eq $true)){$chosen=$card;$option=$options[0];break}
    }
    if($null -eq $chosen -or $null -eq $option){return $false}
    $before=@($s.queued_actions).Count; $id=[string]$chosen.instance_id
    $railPath=Unique-UI $User 'HandRail'; $rail=Query $User $railPath @() -Children
    $widgets=@($rail.tree.children)
    $widget=$null
    foreach($w in $widgets){
        if($w -isnot [hashtable]){continue}
        $q=Query $User ([string]$w.path) @('_payload')
        if($q.requested_properties._payload -is [hashtable] -and [string]$q.requested_properties._payload.instance_id -eq $id){$widget=$q;break}
    }
    Assert-QA ($null -ne $widget) "Actual hand CardFace widget matches Starter $id"
    $arrangement=Unique-UI $User 'CentralPublicActionArrangement'
    $a=Query $User $arrangement @('_popout_panel','_popout_expanded','_popout_handle')
    Assert-QA ($a.requested_properties._popout_panel -is [hashtable]) 'Original bounded public arrangement panel is addressable'
    if($a.requested_properties._popout_expanded -ne $true){
        Assert-QA ($a.requested_properties._popout_handle -is [hashtable]) 'Normal collapsed drawer handle is addressable'
        $null=Click-Control $User ([string]$a.requested_properties._popout_handle.path)
        $a=Wait-Condition {Query $User $arrangement @('_popout_panel','_popout_expanded')} {param($n)$n.requested_properties._popout_expanded -eq $true} 'normal public drawer expanded before drag'
    }
    $drop=Query $User ([string]$a.requested_properties._popout_panel.path)
    $sx=[double]$widget.properties.global_position.x+[double]$widget.properties.size.x/2
    $sy=[double]$widget.properties.global_position.y+[double]$widget.properties.size.y/2
    $dx=[double]$drop.properties.global_position.x+[double]$drop.properties.size.x/2
    $dy=[double]$drop.properties.global_position.y+[double]$drop.properties.size.y/2
    # Bridge's established original normal drag event routes Input.parse_input_event;
    # no forced target, signal emission, gameplay method or state setter.
    $state=Wait-Json (Join-Path $User 'funplay_mcp_runtime_bridge.json') {param($v)[double]$v.viewport_size.x -gt 0} 'Starter drag logical viewport'
    $window=Query $User '/root' @('size')
    $scaleX=[double]$window.requested_properties.size.x/[double]$state.viewport_size.x
    $scaleY=[double]$window.requested_properties.size.y/[double]$state.viewport_size.y
    Write-JsonExact (Join-Path $artifacts ('starter-drag-'+$Ordinal+'.json')) @{card_instance_id=$id;normal_route='original runtime mouse_drag event';logical_from=@{x=$sx;y=$sy};logical_to=@{x=$dx;y=$dy};scale=@{x=$scaleX;y=$scaleY};legal_target=$option}
    $null=Bridge $User 'send_input' @{type='mouse_drag';button='left';steps=8;from_position=@{x=$sx*$scaleX;y=$sy*$scaleY};to_position=@{x=$dx*$scaleX;y=$dy*$scaleY}}
    $r=Wait-Condition {Screen $User} {param($r)[string]$r._selected_card_id -eq $id} 'normal Starter selection retained'
    $choicesPath=Unique-UI $User 'RegionPopupTargetChoices';$choices=Query $User $choicesPath @() -Children
    if($choices.properties.visible -eq $true){
        $options=@($r._v075_snapshot.legal_actions|Where-Object{$_.card_instance_id -eq $id -and (-not $_.ContainsKey('action_domain') -or $_.action_domain -eq 'facility')})
        $index=-1;for($i=0;$i -lt $options.Count;$i++){if(Equal-JSON $options[$i] $option){$index=$i;break}}
        $buttons=@($choices.tree.children|Where-Object{$_.type -eq 'Button'})
        Assert-QA ($index -ge 0 -and $buttons.Count -eq $options.Count) 'Original target choice list corresponds to current legal options'
        $null=Click-Control $User ([string]$buttons[$index].path)
    }
    $r=Wait-Condition {Screen $User} {param($r)$r._pending_confirm_binding.Count -gt 0} 'original Starter fixed confirm binding'
    $pending=$r._pending_confirm_binding
    Assert-QA ($pending.card_instance_id -eq $id -and $pending.target_region_id -eq $option.target_region_id -and $pending.facility_action_mode -eq $option.facility_action_mode) 'Actual pending Starter target matches legal bound choice' $pending
    Capture $User ('starter-target-'+$Ordinal+'-'+$WindowSize)
    $null=Click-Control $User (Unique-UI $User 'CurrentActionConfirmButton')
    $r=Wait-Condition {Screen $User} {param($r)@($r._v075_snapshot.queued_actions).Count -eq $before+1} 'actual Starter queue accepted'
    $entries=@($r._v075_snapshot.queued_actions|Where-Object{$_.card_instance_id -eq $id})
    Assert-QA ($entries.Count -eq 1) 'Accepted Starter queue retains one exact hand identity' $entries
    return $entries[0]
}

function C4-Read([string]$User) {
 return (Query $User 'V075GameScreen' @('_v075_snapshot','_combat_projection','_pacing_state','_selected_card_id','_current_action_mode','_pending_confirm_binding','_viewer_player_id','_military_target_choice_bindings','_v076_publication_controls_pending')).requested_properties
}
function C4-Chapter([string]$User) {
 return (Query $User 'V076ChapterCoordinator' @('_active_id','_status','_progress','_save_path','_progress_load_count','_result_window','_result_buttons','_result_gate_count','_result_gate_popup_count','_result_gate_fallback_count')).requested_properties
}
function C4-Definition($Card) {
 if($Card.ContainsKey('definition_id')){return [string]$Card.definition_id}
 return [string]$Card.card_definition_id
}
function C4-Widgets([string]$User,[string]$RailName) {
 $rail=Query $User (Unique-UI $User $RailName) @() -Children
 foreach($child in @($rail.tree.children)){
  $q=Query $User ([string]$child.path) @('_payload')
  if($q.requested_properties._payload -is [hashtable]){@{node=$q;payload=$q.requested_properties._payload}}
 }
}
function C4-Enemy($Read,[string]$Region) {
 foreach($slot in @($Read._v075_snapshot.map_player_projection.public_facility_slots)){
  $owner='';foreach($key in @('owner_public_id','owner_player_id','owner_id')){if($slot.ContainsKey($key) -and [string]$slot[$key]){$owner=[string]$slot[$key];break}}
  if($slot.region_id -eq $Region -and $slot.occupancy -eq 'occupied' -and $owner -and $owner -ne [string]$Read._viewer_player_id){return $true}
 };return $false
}
function C4-SameTarget($Left,$Right) {
 foreach($key in @('card_instance_id','target_region_id','target_slot_id','task_kind')){
  if($Left.ContainsKey($key) -and $Left[$key] -ne $Right[$key]){return $false}
 };return $Left.Count -gt 0
}
function C4-Buy([string]$User) {
 $r=C4-Read $User;$oldIds=@($r._v075_snapshot.personal_dbg.facts.discard|ForEach-Object{[string]$_.instance_id})
 $offers=@(C4-Widgets $User 'TrackRail'|Where-Object{$_.payload.claimable -eq $true -and (C4-Definition $_.payload) -match '^military\..+\.energy\.rank_1$'}|Sort-Object @{Expression={if((C4-Definition $_.payload) -eq 'military.submarine_fleet.energy.rank_1'){0}else{1}}})
 if($offers.Count -eq 0){return $null};$offer=$offers[0];$source=[string]$offer.payload.instance_id;$definition=C4-Definition $offer.payload
 $rail=Unique-UI $User 'TrackRail';$scroll=$rail.Substring(0,$rail.LastIndexOf('/'))
 $null=Click-Control $User ([string]$offer.node.path) $scroll
 $r=C4-Read $User;if($r._current_action_mode -eq 'purchase'){$null=Click-Control $User (Unique-UI $User 'CurrentActionConfirmButton')}
 $r=Wait-Condition {C4-Read $User} {param($v)@($v._v075_snapshot.personal_dbg.facts.discard|Where-Object{[string]$_.instance_id -notin $oldIds -and (C4-Definition $_) -eq $definition}).Count -eq 1} 'real military purchase enters discard' 25
 $owned=@($r._v075_snapshot.personal_dbg.facts.discard|Where-Object{[string]$_.instance_id -notin $oldIds -and (C4-Definition $_) -eq $definition})
 Assert-QA ($owned.Count -eq 1) 'One actual local military purchase identity'
 return @{source_track_instance_id=$source;owned_card_instance_id=[string]$owned[0].instance_id;definition_id=$definition;purchase_batch=[int]$r._v075_snapshot.batch_number}
}
function Read-C4ConfirmCounterObservation([string]$User,[string]$Stage) {
 $hostStart=$clock.Elapsed.TotalSeconds
 $seqStart=$script:commandSequence+1
 $probeStart=(Query $User 'AIPurchaseFrameProbe' @('_confirm_usec','_last_pre','_last_post','_count','_enabled','_intent_id','_native_id','_finished')).requested_properties
 $flow=(Query $User 'V075RuntimeComposition' @('_combat_frame_performance','_v076_boundary_leaf_profile_enabled')).requested_properties
 $screen=(Query $User 'V075GameScreen' @('_v076_projection_section_timings','_v076_ui_process_cpu_profile_enabled','_current_action_started_msec')).requested_properties
 $owner=(Query $User 'V075RuntimeComposition/V075RuntimeOwner' @('_combat_projection_performance','_v076_boundary_leaf_profile_enabled')).requested_properties
 $inputOwner=(Query $User 'V075RuntimeComposition/V076PrivateDirectActionInputOwnerV1' @('_private_completion_stage_performance','_v076_submit_stage_profile_enabled')).requested_properties
 $probeEnd=(Query $User 'AIPurchaseFrameProbe' @('_confirm_usec','_last_pre','_last_post','_count','_enabled','_intent_id','_native_id','_finished')).requested_properties
 $groups=@{flow=$flow._combat_frame_performance;screen=$screen._v076_projection_section_timings;owner=$owner._combat_projection_performance;input=$inputOwner._private_completion_stage_performance}
 foreach($group in $groups.Keys){
  $table=$groups[$group]
  Assert-QA ($table -is [hashtable] -and $table.Count -gt 0 -and $table.Count -le 512) "$Stage $group existing timing table is bounded"
  foreach($key in $table.Keys){
   $row=$table[$key]
   Assert-QA ($row -is [hashtable] -and $row.ContainsKey('count') -and $row.ContainsKey('total_usec') -and [long]$row.count -ge 0 -and [long]$row.total_usec -ge 0) "$Stage $group.$key contains existing primitive timing scalars"
  }
 }
 Assert-QA ($probeStart._enabled -eq $true -and $probeEnd._enabled -eq $true -and [long]$probeEnd._last_post -ge [long]$probeStart._last_post) "$Stage reads enabled existing probe scalar anchors only"
 return @{stage=$Stage;host_elapsed_start_seconds=$hostStart;host_elapsed_end_seconds=$clock.Elapsed.TotalSeconds;first_command_sequence=$seqStart;last_command_sequence=$script:commandSequence;bridge_queries_added=$script:commandSequence-$seqStart+1;probe_start=$probeStart;probe_end=$probeEnd;existing_counters=$groups;screen_action_started_msec=$screen._current_action_started_msec;flags=@{flow_boundary_profile=$flow._v076_boundary_leaf_profile_enabled;owner_boundary_profile=$owner._v076_boundary_leaf_profile_enabled;screen_process_profile=$screen._v076_ui_process_cpu_profile_enabled;input_submit_profile=$inputOwner._v076_submit_stage_profile_enabled};read_only=$true;production_functions_called=0;authority_snapshots_read=0;gpu_timing=$false;atomic_frame_snapshot=$false}
}

function Complete-C4ConfirmCounterObservation([hashtable]$Before,[hashtable]$After) {
 Assert-QA ([long]$Before.probe_end._confirm_usec -eq 0 -and [int]$Before.probe_end._count -eq 0) 'Counter baseline precedes the same military Confirm observed by the original probe'
 Assert-QA ([long]$After.probe_end._confirm_usec -gt 0 -and [int]$After.probe_end._count -gt 0) 'Counter followup includes original probe Confirm and subsequent actual draw frames'
 $changed=@{}
 foreach($group in @('flow','screen','owner','input')){
  $a=$Before.existing_counters[$group];$b=$After.existing_counters[$group]
  foreach($key in $a.Keys){Assert-QA ($b.ContainsKey($key)) "Confirm $group.$key existing counter is retained"}
  foreach($key in $b.Keys){
   $old=if($a.ContainsKey($key)){$a[$key]}else{@{count=0;total_usec=0}}
   $row=$b[$key];$count=[long]$row.count-[long]$old.count;$elapsed=[long]$row.total_usec-[long]$old.total_usec
   Assert-QA ($count -ge 0 -and $elapsed -ge 0) "Confirm $group.$key counter did not reset"
   if($count -gt 0 -or $elapsed -gt 0){$changed[$group+'.'+$key]=@{delta_count=$count;delta_total_usec=$elapsed;before_count=[long]$old.count;after_count=[long]$row.count;last_usec=$row.last_usec;max_usec=$row.max_usec}}
  }
 }
 # Exact first-frame timestamps remain in the original completed frame-probe file; do not query its growing history.
 $confirm=[long]$After.probe_end._confirm_usec
 $row=@{schema='v076.confirm_existing_counter_bracket.v1';scope='six read-only bridge queries before and after original Confirm while ordinary Pause remains selected; observations span multiple frames';before=$Before;after=$After;changed_counters=$changed;confirm_usec=$confirm;screen_action_started_msec=[long]$After.screen_action_started_msec;screen_pre_dispatch_minus_confirm_usec=[long]$After.screen_action_started_msec*1000-$confirm;screen_pre_dispatch_precision_usec=1000;original_frame_probe_path=$script:frameProbePath;same_engine_clock=$true;host_clock_is_separate=$true;added_query_effects_not_excluded=$true;nested_timings_must_not_be_summed=$true;no_exact_confirm_callback_entry_or_return=$true;gpu_timing=$false;production_functions_called=0;authority_writes=0;new_timing_interface_created=$false}
 Write-JsonExact (Join-Path $artifacts 'confirm-existing-counter-observation.json') $row
 $report.confirm_existing_counter_observation=@{path=(Join-Path $artifacts 'confirm-existing-counter-observation.json');sha256=(Get-FileHash -LiteralPath (Join-Path $artifacts 'confirm-existing-counter-observation.json')).Hash;read_only=$true;source_fingerprint_unchanged=$true;not_atomic=$true;not_gpu_timing=$true}
}
function C4-Dispatch([string]$User,$Purchase) {
 $r=C4-Read $User;$id=[string]$Purchase.owned_card_instance_id
 $hand=@($r._v075_snapshot.personal_dbg.facts.hand|Where-Object{$_.instance_id -eq $id})
 if($hand.Count -ne 1 -or [int]$r._v075_snapshot.six_color_assets.own_available_assets.energy -lt 2){return $null}
 $options=@($r._combat_projection.military_task_options|Where-Object{$_.card_instance_id -eq $id -and $_.task_kind -eq 'assault_region' -and $_.enabled -ne $false -and (C4-Enemy $r ([string]$_.target_region_id))})
 if($options.Count -eq 0){return $null}
 $widgets=@(C4-Widgets $User 'HandRail'|Where-Object{$_.payload.instance_id -eq $id});Assert-QA ($widgets.Count -eq 1) 'Owned drawn military has one real hand widget'
 $null=Click-Control $User ([string]$widgets[0].node.path+'/CardFace')
 $r=Wait-Condition {C4-Read $User} {param($v)$v._selected_card_id -eq $id -and $v._current_action_mode -eq 'military' -and @($v._military_target_choice_bindings).Count -gt 0} 'normal military CardFace selection'
 $pick=$null
 foreach($binding in @($r._military_target_choice_bindings)){
  for($i=0;$i -lt @($binding.task_options).Count;$i++){$option=$binding.task_options[$i];if($option.task_kind -eq 'assault_region' -and (C4-Enemy $r ([string]$option.target_region_id))){$pick=@{binding=$binding;index=$i;option=$option};break}}
  if($null -ne $pick){break}
 }
 Assert-QA ($null -ne $pick) 'Real military dropdown offers occupied rival region'
 $cost=$pick.option.asset_cost_by_color;Assert-QA ($cost -is [hashtable] -and [int]$cost.energy -eq 2 -and $pick.option.primary_color -eq 'energy') 'Actual rank-I UI military cost is two energy'
 foreach($color in $cost.Keys){Assert-QA ([int]$r._v075_snapshot.six_color_assets.own_available_assets[$color] -ge [int]$cost[$color]) "Actual own $color pays military cost"}
 $menu=[string]$pick.binding.target_menu.path;$prior=[int](Query $User $menu @('selected')).requested_properties.selected;$null=Click-Control $User $menu;for($i=0;$i -lt [Math]::Abs($pick.index-$prior);$i++){Key $User $(if($pick.index -gt $prior){'down'}else{'up'})};Key $User 'enter';$null=Wait-Condition {Query $User $menu @('selected')} {param($v)[int]$v.requested_properties.selected -eq $pick.index} 'actual dropdown retains normal keyboard target'
 $q=Query $User $menu @('selected');Assert-QA ([int]$q.requested_properties.selected -eq $pick.index) 'Normal dropdown selected current intended target'
 $null=Click-Control $User ([string]$pick.binding.button.path)
 $r=Wait-Condition {C4-Read $User} {param($v)$v._pending_confirm_binding.Count -gt 0} 'normal military target confirmation'
 Assert-QA (C4-SameTarget $pick.option $r._pending_confirm_binding) 'Fixed military binding matches original UI choice'
 Capture $User ('military-before-confirm-'+$WindowSize)
 $counterBefore=$null
 if($script:confirmCounterEnabled){
  Assert-QA ($script:frameProbeEnabled) 'Existing-counter observation requires the already approved frame probe'
  Assert-QA ([int]$r._pacing_state.effective_multiplier -eq 0) 'Military counter bracket begins on the ordinary paused controls'
  $counterBefore=Read-C4ConfirmCounterObservation $User 'before-confirm'
 }
 $null=Click-Control $User (Unique-UI $User 'CurrentActionConfirmButton')
 if($script:frameProbeEnabled){
  # Preserve ordinary Pause and let the first draw occur without follow-up Bridge queries.
  $quietStart=$clock.Elapsed.TotalSeconds;$quietSequence=$script:commandSequence
  Start-Sleep -Milliseconds 500
  Assert-QA ($script:commandSequence -eq $quietSequence) 'No QA Bridge command during the first-Confirm quiet window'
  $report.first_confirm_query_quiet_window=@{normal_pause_preserved=$true;requested_milliseconds=500;host_started_seconds=$quietStart;host_ended_seconds=$clock.Elapsed.TotalSeconds;after_release_command_sequence=$quietSequence;after_quiet_command_sequence=$script:commandSequence;pixel_readback_added=$false;production_timing_probe_added=$false}
 }
 if($script:confirmCounterEnabled){
  $counterAfter=Read-C4ConfirmCounterObservation $User 'after-confirm'
  Complete-C4ConfirmCounterObservation $counterBefore $counterAfter
 }
 return @{card_instance_id=$id;target=$pick.option;actual_cost_by_color=$cost}
}
function Invoke-C4MilitaryDrive([string]$User) {
 $purchase=$null;$dispatch=$null;$drawBatch=-1
 for($iteration=1;$iteration -le 12;$iteration++){
  $r=Wait-Condition {C4-Read $User} {param($v)$v._v075_snapshot.phase -in @('submission','maintenance','settled','failed')} 'actual next submission/maintenance' 90
  Assert-QA ($r._v075_snapshot.phase -notin @('settled','failed')) 'C4 remains a live native world'
  if($r._v075_snapshot.phase -eq 'maintenance'){$finish=Unique-UI $User 'FinishMaintenanceButton';$null=Wait-Condition {Query $User $finish @('disabled')} {param($v)$v.requested_properties.disabled -eq $false} 'native maintenance finishes publication before real continue' 30;Set-Speed $User 'PauseButton' 0;$afterPause=C4-Read $User;if($afterPause._v075_snapshot.phase -eq 'maintenance'){$null=Click-Control $User $finish}else{Assert-QA ($afterPause._v075_snapshot.phase -eq 'submission') 'Native maintenance already advances while normal pause publishes'};$r=Wait-Condition {C4-Read $User} {param($v)$v._v075_snapshot.phase -eq 'submission'} 'normal maintenance and actual DBG draw' 30}
  $null=Wait-Condition {C4-Read $User} {param($v)$v._v076_publication_controls_pending -ne $true} 'current publication releases real controls' 30
  Set-Speed $User 'PauseButton' 0
  if($null -eq $purchase){$purchase=C4-Buy $User}
  if($null -ne $purchase){
   $r=C4-Read $User;$inHand=@($r._v075_snapshot.personal_dbg.facts.hand|Where-Object{$_.instance_id -eq $purchase.owned_card_instance_id})
   if($inHand.Count -eq 1){if($drawBatch -lt 0){$drawBatch=[int]$r._v075_snapshot.batch_number};$dispatch=C4-Dispatch $User $purchase}
  }
  if($null -ne $dispatch){
   Assert-QA ($drawBatch -gt $purchase.purchase_batch) 'Purchased discard returns by a later real draw'
   Set-Speed $User 'Speed4xButton' 4
   $chapter=Wait-Condition {C4-Chapter $User} {param($v)$v._status -eq 'completed' -and $v._progress.completed_by_chapter.ContainsKey('chapter.04.first_military_assault')} 'actual local military chapter completion' 90
   Capture $User ('military-native-goal-'+$WindowSize)
   $completion=$chapter._progress.completed_by_chapter['chapter.04.first_military_assault'];$w=$completion.military_native_witness
   Assert-QA ($w.card_instance_id -eq $purchase.owned_card_instance_id -and [int]$w.execution_count -eq 1 -and [int]$w.withdrawal_intent_count -eq 1 -and $w.asset_consumption.committed -eq $true) 'Goal is this acquired paid local mission executed and withdrawn once'
   return @{purchase=$purchase;hand_visible_batch=$drawBatch;dispatch=$dispatch;completion=$completion;chapter=$chapter;nonempty_batch_iterations=$iteration}
  }
  $queued=0;for($action=1;$action -le 5;$action++){if(-not (C4-QueueStarter $User ($iteration*10+$action))){break};$queued++}
  Assert-QA ($queued -gt 0) 'No empty batch or authority workaround'
  $null=Click-Control $User (Unique-UI $User 'LockButton');Set-Speed $User 'Speed4xButton' 4
  $null=Wait-Condition {C4-Read $User} {param($v)$v._v075_snapshot.phase -in @('maintenance','failed','settled')} 'normal nonempty full batch resolution' 90
 };throw 'C4 exhausted twelve nonempty batches'
}
function C4-ResultChaptersPointer([string]$User) {
 $c=C4-Chapter $User;$w=Query $User ([string]$c._result_window.path) @('visible','position','size');$b=Query $User ([string]$c._result_buttons.chapters.path) @('disabled')
 Assert-QA ($w.requested_properties.visible -eq $true -and $b.requested_properties.disabled -eq $false) 'Original result Chapters button usable'
 $x=[double]$w.requested_properties.position.x+[double]$b.properties.global_position.x+[double]$b.properties.size.x/2
 $y=[double]$w.requested_properties.position.y+[double]$b.properties.global_position.y+[double]$b.properties.size.y/2
 Write-JsonExact (Join-Path $artifacts 'result-chapters-pointer.json') @{normal_route='original mouse press/release with embedded Window offset';window=$w;button=$b;logical_position=@{x=$x;y=$y};business_command_sent=$false}
 Mouse $User 'left' 'press' $x $y;Start-Sleep -Milliseconds 70;Mouse $User 'left' 'release' $x $y
}

function C4-StageProof([string]$User,$Completion) {
 $nativeId=[string]$Completion.military_native_witness.mission_receipt.combat_receipt_id
 Assert-QA (@($Completion.source_receipt_ids).Count -eq 1 -and [string]$Completion.source_receipt_ids[0] -eq $nativeId) 'Completion points to this native military receipt'
 $screen=Query $User 'V075GameScreen' @('_presentation_consumer');$consumer=Query $User ([string]$screen.requested_properties._presentation_consumer.path) @('_receipt_bindings');$bindings=$consumer.requested_properties._receipt_bindings
 $ids=@($bindings.Keys|Where-Object{$bindings[$_].source_receipt_id -eq $nativeId -and $bindings[$_].event_kind -eq 'military_region_assault'})
 Assert-QA ($ids.Count -eq 1) 'One exact presentation receipt joins local mission'
 $id=[string]$ids[0];$surfacePath='V075GameScreen/RootMargin/Shell/TableArea/V075RightSidebar/V075CombatStackHost/V075CombatOverlay/Margin/Rows/SurfaceHost/CombatSurface'
 $surface=Wait-Condition {Query $User $surfacePath @('_combat_observatory_windows','_combat_observatory_finished_ids','_combat_observatory_finish_duplicate_count')} {param($n)$p=$n.requested_properties;$p._combat_observatory_windows.ContainsKey($id) -and $p._combat_observatory_finished_ids.ContainsKey($id) -and $p._combat_observatory_windows[$id].animation_pending -eq $false} 'same military animation naturally finishes' 20
 $p=$surface.requested_properties;$record=$p._combat_observatory_windows[$id]
 Assert-QA ($record.receipt_id -eq $id -and $p._combat_observatory_finished_ids[$id] -eq $record.fingerprint -and [int]$p._combat_observatory_finish_duplicate_count -eq 0 -and $record.evidence.completion_reason -eq 'tween_completed') 'Same receipt has one actual Tween finish'
 $stage=Query $User ([string]$record.attack_stage.path) @('_receipt_id','_event_kind','_payload','_finished','_playing','_phase_samples','_hp_transition')
 Assert-QA ($stage.script_path -eq 'res://scripts/presentation/candidates/v076_combat_zero_damage_stage.gd' -and $stage.requested_properties._event_kind -eq 'military_region_assault' -and (Equal-JSON $stage.requested_properties._payload $record.stage_payload) -and $stage.requested_properties._finished -eq $true -and $stage.requested_properties._playing -eq $false) 'Actual candidate Stage finished this local receipt'
 foreach($field in @('gameplay_mutation_count','rng_draw_delta','authority_sequence_delta','deck_order_mutation_count','card_zone_mutation_count','facility_state_mutation_count')){Assert-QA ($record.evidence.ContainsKey($field) -and [int]$record.evidence[$field] -eq 0) "Presentation zero $field"}
 return @{native_receipt_id=$nativeId;presentation_receipt_id=$id;consumer_binding=$bindings[$id];surface_record=$record;stage_fields=$stage.requested_properties}
}

function Wait-C4FrameProbe([string]$User,[hashtable]$Stage) {
    if (-not $script:frameProbeEnabled) { return }
    $probe=Wait-Json $script:frameProbePath {param($v)$v.status -in @('COMPLETE','INCOMPLETE')} 'same military real draw probe completion' 15
    Assert-QA ($probe.status -eq 'COMPLETE' -and $probe.schema -eq 'v076.ai_purchase_actual_hub_draw_probe.v1') 'Actual draw probe completed its declared scope'
    Assert-QA ([string]$probe.native_receipt_id -eq [string]$Stage.native_receipt_id -and [string]$probe.presentation_receipt_id -eq [string]$Stage.presentation_receipt_id) 'Draw probe joins the same native mission and finished presentation'
    Assert-QA ([string]$probe.finish_evidence.completion_reason -eq 'tween_completed' -and [long]$probe.confirm_usec -gt 0 -and [long]$probe.visual_finish_usec -ge [long]$probe.confirm_usec -and ([long]$probe.ended_usec-[long]$probe.visual_finish_usec) -ge 4000000) 'Probe spans real Confirm release through same Tween finish plus four wall seconds'
    Assert-QA ([int]$probe.pixel_readbacks -eq 0 -and [int]$probe.authority_writes -eq 0 -and [int]$probe.diagnostic_snapshots_per_frame -eq 0 -and [int]$probe.draw_interval_count -gt 0) 'Probe records actual nonempty draw intervals without pixels or authority writes'
    Assert-QA ([int]$probe.window.x -eq [int]$WindowSize.Split('x')[0] -and [int]$probe.window.y -eq [int]$WindowSize.Split('x')[1] -and [string]$probe.main_scene -eq 'res://scenes/candidates/V076CombatFeedbackMain.tscn') 'Probe measures this exact candidate window'
    $summary=[ordered]@{status=$probe.status;scope=$probe.scope;window=$probe.window;intent_id=$probe.intent_id;native_receipt_id=$probe.native_receipt_id;presentation_receipt_id=$probe.presentation_receipt_id;confirm_usec=$probe.confirm_usec;visual_finish_usec=$probe.visual_finish_usec;ended_usec=$probe.ended_usec;draw_interval_count=$probe.draw_interval_count;interval_sum_usec=$probe.interval_sum_usec;max_draw_gap_usec=$probe.max_draw_gap_usec;threshold_counts=$probe.threshold_counts;omitted_draw_rows=$probe.omitted_draw_rows;omitted_long_rows=$probe.omitted_long_rows;pixel_readbacks=$probe.pixel_readbacks;authority_writes=$probe.authority_writes;observer_count=$probe.observer_count;observer_total_usec=$probe.observer_total_usec;observer_max_usec=$probe.observer_max_usec;nested_timings_must_not_be_summed=$probe.nested_timings_must_not_be_summed;os_focus_accepted=$probe.os_focus_accepted}
    $report.performance=@{path=$script:frameProbePath;sha256=(Get-FileHash -LiteralPath $script:frameProbePath -Algorithm SHA256).Hash;summary=$summary;track_copy_reuse_requested=[int]$script:trackCopyReuse;no_pixels=$script:noPixels}
    $report.performance_measured=$true
}

try {
 Phase 'earned-prerequisite-layout-copy'
 $manifestPath=Assert-SpaceSyndicateOutputPath ([IO.Path]::GetFullPath($EarnedManifest))
 Assert-QA ((Get-FileHash $manifestPath).Hash -eq $EarnedManifestSHA256) 'C3 manifest exact requested SHA'
 $earned=Read-SharedUTF8 $manifestPath|ConvertFrom-Json -AsHashtable
 Assert-QA ($earned.status -eq 'PASS' -and $earned.natural_gameplay_automation -eq $true -and [int]$earned.fixture_progress_count -eq 0 -and [int]$earned.direct_gameplay_command_count -eq 0 -and $earned.current_source_binding_start.valid -eq $true -and $earned.current_source_binding_finish.valid -eq $true) 'Current natural C3 passed before earned-copy use'
 $prior=@(
  @{path='E:/SpaceSyndicateData/evidence/ae850e00e6a28132/hci/prereq-c1-ready/manifest.json';sha='E780A043D7A5E07BF6D1CC38A6C97CEF19D5905634954071A1A46C330A27432A'},
  @{path='E:/SpaceSyndicateData/evidence/ae850e00e6a28132/hci/prereq-c2-commodity/manifest.json';sha='98637F79E4AD355BD50F3620E3C8479E49C2A2AE2D27FD580F79131614AA7194'}
 )
 foreach($rec in $prior){Assert-QA ((Get-FileHash $rec.path).Hash -eq $rec.sha) 'Earlier same-run prerequisite SHA exact';$old=Read-SharedUTF8 $rec.path|ConvertFrom-Json -AsHashtable;Assert-QA ($old.status -eq 'PASS') 'Earlier natural prerequisite passed'}
 $summary=$earned.saved_progress_after_goal_summary
 Assert-QA ($summary.validation.valid -eq $true -and [int]$summary.revision -eq 3 -and @($summary.completed_chapter_ids).Count -eq 3) 'Natural source contains only C1-C3'
 $source=Assert-SpaceSyndicateOutputPath ([IO.Path]::GetFullPath([string]$summary.actual_save_path))
 Assert-QA ($source.StartsWith($validationBase,[StringComparison]::OrdinalIgnoreCase) -and (Get-Item $source).Length -le 1MB) 'Bounded earned source is isolated QA storage'
 $sourceSHA=(Get-FileHash $source).Hash;Assert-QA ($sourceSHA -eq $summary.actual_save_sha256) 'Earned bytes match C3 proof'
 $childUser=Join-Path $profiles 'track-copy-v4-local-playtest/roaming/Godot/app_userdata/太空辛迪加'
 $destDir=Assert-SpaceSyndicateOutputPath (Join-Path $childUser 'v076_chapter_progress')
 Assert-QA (-not(Test-Path $destDir)) 'Earned layout destination is fresh'
 [IO.Directory]::CreateDirectory($destDir)|Out-Null;$destination=Join-Path $destDir ([IO.Path]::GetFileName($source));[IO.File]::Copy($source,$destination,$false)
 Assert-QA ([Linq.Enumerable]::SequenceEqual[byte]([IO.File]::ReadAllBytes($source),[IO.File]::ReadAllBytes($destination))) 'QA layout migration copies exact earned bytes, no unlock edits'
 $report.earned_layout_copy=@{manifest=$manifestPath;manifest_sha256=$EarnedManifestSHA256;source=$source;destination=$destination;sha256=$sourceSHA;copied_for_test_layout_only=$true;progress_fields_edited=$false}
 Phase 'actual-desktop-CMD-Hub'
 $cmd=Join-Path $project 'Launch Track Copy V4 Playtest.cmd'
 foreach($v in @($cmd,$hubTicketPath,$profiles,$GodotPath)){if($v.Contains('"') -or $v.Contains([string][char]10) -or $v.Contains([string][char]13) -or $v.Contains('%')){throw 'Unsafe argument'}}
 $cmdText='call "'+$cmd+'" -Route hub -ReturnTicket "'+$hubTicketPath+'" -WindowMode Hidden -WindowSize '+$WindowSize+' -ValidationProfilesRoot "'+$profiles+'" -ExpectedWriteGiB 0.25 -WaitForExit -TrackCopyReuse '+$script:trackCopyReuse
 if($GodotPath){$cmdText+=' -GodotPath "'+$GodotPath+'"'}
 $launcher=Start-Process -FilePath $env:ComSpec -WorkingDirectory $project -ArgumentList @('/d','/s','/c',$cmdText) -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $artifacts 'cmd-stdout.txt') -RedirectStandardError (Join-Path $artifacts 'cmd-stderr.txt')
 $script:ownProcesses.Add($launcher.Id);$hubTicket=Wait-Json $hubTicketPath {param($v)$v.state -eq 'started' -and [int]$v.process_id -gt 0} 'actual CMD Hub starts';Assert-OwnedTicket $hubTicket 'hub';Assert-TrackCopyBootstrap $hubTicket;$hubUser=[string]$hubTicket.UserDataRoot
 $null=Wait-Json (Join-Path $hubUser 'funplay_mcp_runtime_bridge.json') {param($v)$v.ContainsKey('current_scene') -and $v.current_scene -is [hashtable] -and $v.current_scene.ContainsKey('scene_file_path') -and $v.current_scene.scene_file_path -eq 'res://scenes/candidates/V076PlaytestHub.tscn'} 'actual Hub scene';Capture $hubUser ('hub-initial-'+$WindowSize)
 Phase 'actual-Hub-C4-and-battle';$script:phaseBudget=600
 $opened=Open-Route 'combat_feedback' 1;$user=[string]$opened.user
 Assert-QA ([IO.Path]::GetFullPath($user) -eq [IO.Path]::GetFullPath($childUser)) 'Actual child uses migrated profile layout'
 foreach($flag in $earned.current_source_binding_start.actual_execution_flags.Keys){
  $expected=[string]$earned.current_source_binding_start.actual_execution_flags[$flag]
  if($flag -eq 'SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE'){
   $expected=if($env:V076_DIAGNOSTIC_BOUNDARY_PROFILE -eq '1'){'1'}else{'0'}
  }
  Assert-QA ([string]$opened.ticket.execution_flags[$flag] -eq $expected) "Actual child flag $flag exact"
 }
 $heading=Query $user ($script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuContentScroll/MenuContentMargin/MenuContentBox/MenuPreviewBox/MainMenuPlanetLobbyPanel/MainMenuPlanetLobbyMargin/MainMenuPlanetLobbyStack/MainMenuPlanetLobbyHeader/MainMenuLobbyTitle')
 Assert-QA ($heading.properties.text -eq '太空辛迪加 · 战斗反馈') 'Actual candidate title exact'
 $null=Click-Control $user (Menu-Button $user '教学章节') $script:menuScrollPath
 $selectorPath='V076ChapterCoordinator/ChapterLayer/ChapterSelectionPanel';$selectorScroll=$selectorPath+'/SafeMargin/Surface/ContentMargin/Rows/ChapterScroll';$id='chapter.04.first_military_assault'
 $selector=Wait-Condition {Query $user $selectorPath @('_projection','_buttons_by_id')} {param($v)$v.properties.visible -eq $true} 'normal teaching selector'
 $co=C4-Chapter $user
 Assert-QA ([int]$co._progress_load_count -ge 1 -and $co._progress.progress_fingerprint -eq $summary.progress_fingerprint -and [int]$co._progress.revision -eq 3 -and -not $co._progress.completed_by_chapter.ContainsKey($id)) 'Candidate restores genuine same-run prerequisites'
 $row=@($selector.requested_properties._projection.chapters|Where-Object{$_.chapter_id -eq $id});Assert-QA ($row.Count -eq 1 -and $row[0].unlocked -eq $true -and $row[0].completed -eq $false) 'Earned C3 unlocks real fourth button'
 $null=Click-Control $user ([string]$selector.requested_properties._buttons_by_id[$id].path) $selectorScroll
 $null=Wait-Condition {C4-Chapter $user} {param($v)$v._active_id -eq $id -and $v._status -eq 'playing'} 'fourth starts by original button' 30
 $coach='V075GameScreen/V073PlaytestCoachMarks/CoachRoot';$q=Query $user $coach;if($q.found -and $q.properties.visible){$null=Click-Control $user (Find-Node $user $coach 'CoachSkipAll')}
 $null=Wait-Condition {C4-Read $user} {param($v)$v._v075_snapshot.phase -eq 'submission' -and $v._v076_publication_controls_pending -ne $true} 'C4 controls ready' 30;Capture $user ('combat-fourth-start-'+$WindowSize)
 $drive=Invoke-C4MilitaryDrive $user;$stage=C4-StageProof $user $drive.completion;Wait-C4FrameProbe $user $stage
 $co=C4-Chapter $user;Assert-QA ([int]$co._result_gate_count -eq 1 -and [int]$co._result_gate_fallback_count -eq 0) 'Result used natural animation finish gate'
 $null=Wait-Condition {Query $user ([string]$co._result_window.path) @('visible')} {param($v)$v.requested_properties.visible -eq $true} 'chapter result visible' 15
 $co=C4-Chapter $user;Assert-QA ([int]$co._result_gate_popup_count -eq 1) 'Exactly one result popup';Capture $user ('combat-fourth-result-'+$WindowSize)
 $after=$co._progress;$save=[string]$co._save_path;if($save.StartsWith('user://')){$save=Join-Path $user $save.Substring(7)}
 $save=Assert-SpaceSyndicateOutputPath $save;Assert-QA ([IO.Path]::GetFullPath($save).StartsWith([IO.Path]::GetFullPath($user),[StringComparison]::OrdinalIgnoreCase)) 'C4 save stays in own child';$saveSHA=(Get-FileHash $save).Hash
 C4-ResultChaptersPointer $user
 $fresh=Wait-Condition {
  # Only this exact node may be absent during the original Chapters scene replacement.
  $node=Bridge $user 'query_node' @{node_path='V076ChapterCoordinator';properties=@('_active_id','_status','_progress','_progress_load_count');include_children=$false;max_depth=8;max_nodes=500} -AllowFailure
  if($node.found -eq $false){
   Assert-QA ($node.error -eq 'Runtime node not found.' -and $node.node_path -eq 'V076ChapterCoordinator') 'Only the expected Coordinator scene-transition absence is retryable'
   return $null
  }
  Assert-QA ($node.found -eq $true) 'Chapter transition query returns an actual node'
  return $node
 } {param($v)$null -ne $v -and $v.requested_properties._active_id -eq '' -and $v.requested_properties._status -eq 'idle' -and [int]$v.requested_properties._progress_load_count -ge 1} 'result Chapters constructs fresh candidate' 30
 $state=Wait-Json (Join-Path $user 'funplay_mcp_runtime_bridge.json') {param($v)$v.ContainsKey('current_scene') -and $v.current_scene -is [hashtable] -and $v.current_scene.ContainsKey('scene_file_path') -and $v.current_scene.scene_file_path -eq 'res://scenes/candidates/V076CombatFeedbackMain.tscn'} 'normal return still candidate'
 Assert-QA ($fresh.script_path -eq 'res://scripts/v076/chapter/v076_chapter_combat_result_gate_candidate.gd' -and (Equal-JSON $fresh.requested_properties._progress $after) -and (Get-FileHash $save).Hash -eq $saveSHA) 'Fresh candidate reads same saved completion'
 $screen=Query $user 'V075GameScreen' @('_v075_snapshot');$idleProjection=$screen.requested_properties._v075_snapshot;Assert-QA ($screen.script_path -eq 'res://scripts/ui/v076/v076_combat_feedback_screen_candidate.gd' -and $fresh.requested_properties._status -eq 'idle' -and $fresh.requested_properties._active_id -eq '' -and $idleProjection -is [hashtable] -and ($idleProjection.Count -eq 0 -or ($idleProjection.ContainsKey('phase') -and $idleProjection.phase -eq 'idle'))) 'Fresh idle world retains candidate screen'
 $select=Wait-Condition {Query $user $selectorPath @('_projection')} {param($v)$v.properties.visible -eq $true} 'original Chapters selector reopens'
 $row=@($select.requested_properties._projection.chapters|Where-Object{$_.chapter_id -eq $id});Assert-QA ($row.Count -eq 1 -and $row[0].completed -eq $true -and $row[0].unlocked -eq $true) 'Earned fourth visibly survives return'
 Capture $user ('combat-return-chapters-'+$WindowSize);$null=Click-Control $user (Find-Node $user $selectorPath 'ChapterCloseButton')
 $report.c4_actual_Hub_lifecycle=@{drive=$drive;same_receipt_stage=$stage;saved_fourth_path=$save;saved_fourth_sha256=$saveSHA;candidate_return_scene=$state.current_scene.scene_file_path;fresh_progress=$fresh.requested_properties;performance_measured=$false}
 Exit-Route $opened 'combat-fourth';Phase 'normal-Hub-exit';$script:phaseBudget=120
 $null=Click-Control $hubUser (Find-Node $hubUser $script:hubRowsPath 'HubCloseButton');$returned=Wait-Json $hubTicketPath {param($v)$v.state -eq 'returned'} 'Hub normal exit'
 Assert-QA ([int]$returned.exit_code -eq 0 -and $launcher.WaitForExit(15000) -and $launcher.ExitCode -eq 0) 'CMD candidate and Hub normal exit'
 Assert-QA ((Get-FileHash $source).Hash -eq $sourceSHA -and (Get-FileHash $destination).Hash -eq $sourceSHA) 'Earned original and migrated baseline bytes unchanged'
 $report.actual_controls_lifecycle_verified=$true;$report.normal_exit_verified=$true;$report.status='PASS'
} catch {$report.status='FAIL';$report.failure=$_.Exception.Message;$report.failure_trace=[string]$_.ScriptStackTrace}
finally {
 if($report.status -ne 'PASS' -and $null -ne $hubTicket -and $hubUser){
  $script:cleanupMode=$true;$script:cleanupClock=[Diagnostics.Stopwatch]::StartNew();$cleanup=@{attempted=$true;child_exit=$false;hub_exit=$false;error=''}
  try {
   if($null -ne $script:activeChildTicket){
    $u=[string]$script:activeChildTicket.UserDataRoot;$c=C4-Chapter $u
    if($c._result_window -is [hashtable]){$w=Query $u ([string]$c._result_window.path) @('visible');if($w.requested_properties.visible){C4-ResultChaptersPointer $u;$null=Wait-Condition {C4-Chapter $u} {param($v)$v._active_id -eq '' -and $v._status -eq 'idle'} 'failure original Chapters return' 25}}
    $selPath='V076ChapterCoordinator/ChapterLayer/ChapterSelectionPanel';$sel=Query $u $selPath @();if($sel.properties.visible -eq $true){$null=Click-Control $u (Find-Node $u $selPath 'ChapterCloseButton')};$files=@(Get-ChildItem ([string]$hubTicket.evidence_root) -Filter 'route-????-*.json'|Sort-Object Name)
    Exit-Route @{user=$u;ticket=$script:activeChildTicket;path=$files[-1].FullName} 'failed-combat';$cleanup.child_exit=$true
   }
   $surface=Query $hubUser 'Surface' @('_pending_route');if($surface.requested_properties._pending_route -eq ''){$null=Click-Control $hubUser (Find-Node $hubUser $script:hubRowsPath 'HubCloseButton');$cleanup.hub_exit=$true}
  }catch{$cleanup.error=$_.Exception.Message}
  $report.failure_normal_exit_cleanup=$cleanup;$script:cleanupMode=$false
 }
 $report.elapsed_seconds=[Math]::Round($clock.Elapsed.TotalSeconds,3);$report.finished_utc=[DateTime]::UtcNow.ToString('o');$report.own_process_ids=$script:ownProcesses.ToArray()
 $report.check_count=$script:checks.Count;$report.failed_check_count=@($script:checks|Where-Object{-not $_.passed}).Count
 Write-JsonExact $reportPath $report;Write-Output ('V076_TRACK_COPY_V4_COMBAT_HUB_GUI|status='+$report.status+'|window='+$WindowSize+'|report='+$reportPath)
 if($report.status -ne 'PASS'){Write-Error ('Preserved controls failure: '+$report.failure) -ErrorAction Continue}
}
if($report.status -ne 'PASS'){exit 1}
exit 0
