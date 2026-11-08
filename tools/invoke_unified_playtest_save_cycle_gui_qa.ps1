#requires -Version 7.4
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$EvidenceRoot,
    [Parameter(Mandatory)][string]$ValidationProfilesRoot,
    [Parameter(Mandatory)][ValidateSet('1280x800','1600x960')][string]$WindowSize,
    [string]$ProjectRoot = 'D:\ss-v076-generation9-platform-qualification-7a2e10c7-001',
    [string]$GodotPath,
    [ValidateSet('economic_save','economic_save_gui_successor')][string]$CandidateRoute = 'economic_save',
    [ValidateRange(180,900)][int]$WallSeconds = 600
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$utf8 = [Text.UTF8Encoding]::new($false)
$project = [IO.Path]::GetFullPath($ProjectRoot)
$candidateManifest=@{economic_save='res://data/v076/native_run_candidate_sources_ui_v3.json';economic_save_gui_successor='res://data/v076/native_run_candidate_sources_gui_successor_v1.json'}[$CandidateRoute]
Import-Module (Join-Path $project 'tools\local_storage_policy.psm1') -Force
$storage = Get-SpaceSyndicateStorage -ProjectPath $project -ExpectedWriteGiB 0.25
$out = Assert-SpaceSyndicateOutputPath ([IO.Path]::GetFullPath($EvidenceRoot))
$profiles = Assert-SpaceSyndicateOutputPath ([IO.Path]::GetFullPath($ValidationProfilesRoot))
$validationBase = [IO.Path]::GetFullPath((Join-Path $storage.Profile 'validation')).TrimEnd('\') + '\'
if (-not $profiles.StartsWith($validationBase,[StringComparison]::OrdinalIgnoreCase)) { throw 'QA profile must be a fresh validation descendant.' }
if ((Test-Path -LiteralPath $profiles) -and @(Get-ChildItem -LiteralPath $profiles -Force).Count -gt 0) { throw 'Existing validation profile rejected; preserve prior evidence.' }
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
$script:activeChildTicketPath = ''
$script:activeCandidateGate = $null
$script:observerFailure = ''
$script:cleanupExitOnly = $false
$script:normalExitContext = $null
$script:identityProofs = [Collections.Generic.List[object]]::new()
$script:exitInputControl = $null
$script:writerSaveIdentity = $null
$hubTicket = $null
$hubUser = ''
$hubTicketPath = Join-Path $artifacts 'hub-ticket.json'
$reportPath = Join-Path $artifacts 'save-cycle-gui-report.json'
$report = [ordered]@{
    schema='v076.unified_playtest_save_cycle_actual_gui_qa.v1'; status='RUNNING'; window=$WindowSize; candidate_route=$CandidateRoute; expected_manifest=$candidateManifest; configured_capture_mode='offscreen'; configured_input_mode='normal_event_automation'; human_attestation=$false; window_mode='Hidden';
    command_source='actual Launch Local Playtest.cmd'; input='runtime bridge original normal mouse button / drag / key events only';
    fixtures_used=$false; gameplay_state_written=$false; progress_seeded=$false; uses_canonical_player_profile=$false;
    validates_whole_gameplay=$false; validates_save_load_operation=$true; performance_measured=$false;
    evidence_root=$artifacts; validation_profiles_root=$profiles; started_utc=[DateTime]::UtcNow.ToString('o');
    checks=$script:checks; routes=$script:routes; images=$script:images; failure=''; elapsed_seconds=0.0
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
    $expectedProfile=@{hub='hub-playtest-selector';standard='local-playtest';economic_save='native-save-candidate-playtest';economic_save_gui_successor='native-save-gui-successor-playtest';warehouse_practice='local-playtest'}[$Route]
    Assert-QA ([string]$Ticket.profile_name -eq $expectedProfile -and [IO.Path]::GetFileName([string]$Ticket.profile) -eq $expectedProfile) "$Route preserves its intended profile namespace" $Ticket.profile_name
    Assert-QA ([int]$Ticket.process_id -gt 0) "$Route has real process id"
    $script:ownProcesses.Add([int]$Ticket.process_id)
}
function Bridge([string]$UserDataRoot,[string]$Command,[hashtable]$Arguments=@{},[switch]$NormalQuit) {
    $candidateInput=$Command -eq 'send_input' -and $null -ne $script:activeChildTicket -and [string]$script:activeChildTicket.route -ceq 'economic_save_gui_successor' -and -not (Same-LocalPath $UserDataRoot $hubUser)
    if($Command -eq 'send_input' -and $script:observerFailure -and -not $script:cleanupExitOnly) { throw ('Attempt remains stopped: '+$script:observerFailure) }
    if($candidateInput -and -not $script:cleanupExitOnly) {
        if($null -eq $script:activeCandidateGate -or $script:activeCandidateGate.verified -ne $true) { Stop-Candidate-Attempt 'Candidate input attempted before identity binding.'; throw $script:observerFailure }
        $null=Read-Candidate-Observer $UserDataRoot
    }
    if($Command -eq 'send_input' -and $script:cleanupMode) {
        if(-not $script:cleanupExitOnly -or $null -eq $script:exitInputControl -or -not (Same-LocalPath $UserDataRoot ([string]$script:exitInputControl.user)) -or $Arguments.type -cne 'mouse_button' -or [string]$Arguments.button -cnotin @('left','wheel_up','wheel_down') -or [string]$Arguments.mode -cnotin @('press','release','tap')) { throw 'Cleanup permits only normal pointer input on fixed original exit controls.' }
    }
    if($NormalQuit) {
        if($Command -ne 'send_input' -or $null -eq $script:normalExitContext -or -not (Same-LocalPath $UserDataRoot ([string]$script:normalExitContext.user)) -or $Arguments.type -cne 'mouse_button' -or $Arguments.button -cne 'left' -or $Arguments.mode -cne 'release' -or $null -eq $script:activeChildTicket -or [int]$script:normalExitContext.ticket.process_id -ne [int]$script:activeChildTicket.process_id -or [string]$script:normalExitContext.ticket.run_id -cne [string]$script:activeChildTicket.run_id -or [string]$script:normalExitContext.path -cne $script:activeChildTicketPath -or $null -eq $script:exitInputControl -or $script:exitInputControl.kind -cne 'quit') { throw 'NormalQuit is restricted to the owned original Quit final left release.' }
    }
    try {
        Check-Budget
        $script:commandSequence++
        $id='hub-qa-{0:D4}-{1}' -f $script:commandSequence,[guid]::NewGuid().ToString('N')
        $request=[ordered]@{id=$id;command=$Command;arguments=$Arguments}
        $stem=Join-Path $commands ('{0:D4}-{1}' -f $script:commandSequence,$Command)
        Write-JsonExact ($stem+'-request.json') $request
        Write-JsonExact (Join-Path $UserDataRoot 'funplay_mcp_runtime_command.json') $request
        if($NormalQuit) {
            $ended=Wait-Owned-Natural-Exit $script:normalExitContext 'original Quit final release'
            Write-JsonExact ($stem+'-normal-quit-returned.json') $ended
            return @{normal_quit_confirmed=$true;command_id=$id;process_id=[int]$ended.process_id;exit_code=[int]$ended.exit_code;proof='owned returned ticket and exited PID'}
        }
        $response=Wait-Json (Join-Path $UserDataRoot 'funplay_mcp_runtime_response.json') {param($v) $v.id -eq $id} "$Command correlation $id"
        Write-JsonExact ($stem+'-response.json') $response
        Assert-QA ([string]$response.id -eq $id) "$Command response id exact" $id
        Assert-QA ($response.success -eq $true) "$Command acknowledged" $response['error']
        if($Command -eq 'send_input') {
            Assert-QA ($response.result -is [hashtable] -and $response.result.results -is [array] -and $response.result.results.Count -gt 0) 'Original input bridge returns explicit nonempty event results'
            foreach($eventResult in $response.result.results) {
                Assert-QA ($eventResult -is [hashtable] -and $eventResult.success -eq $true) 'Each original normal input event explicitly succeeded' $eventResult
            }
        }
        if($candidateInput -and -not $script:cleanupExitOnly) { $null=Read-Candidate-Observer $UserDataRoot }
        return $response.result
    } catch {
        if($candidateInput) { Stop-Candidate-Attempt $_.Exception.Message }
        throw
    }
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
function Mouse([string]$UserDataRoot,[string]$Button,[string]$Mode,[double]$X,[double]$Y,[switch]$NormalQuit) {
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
    $null=Bridge $UserDataRoot 'send_input' @{type='mouse_button';button=$Button;mode=$Mode;position=@{x=$physicalX;y=$physicalY}} -NormalQuit:$NormalQuit
}
function Click-Control([string]$UserDataRoot,[string]$Path,[string]$ScrollPath='', [string]$CaptureName='', [switch]$NoClick, [switch]$AllowDisabled, [switch]$NormalQuit) {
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
            Mouse $UserDataRoot 'left' 'release' $x $y -NormalQuit:$NormalQuit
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
function Open-Route([string]$Route,[int]$Index) {
    $surface=Query $hubUser 'Surface' @('_pending_route')
    Assert-QA ($surface.requested_properties._pending_route -eq '') "$Route selector ready"
    $buttons=@{economic_save='EconomicSaveRouteButton';economic_save_gui_successor='EconomicSaveGuiSuccessorRouteButton';standard='StandardRouteButton';warehouse_practice='WarehouseRouteButton'}
    $path=Find-Node $hubUser $script:hubRowsPath $buttons[$Route]
    $null=Click-Control $hubUser $path 'Surface/SafeMargin/Surface/ContentMargin/Rows/HubRouteScroll'
    $ticketPath=Join-Path ([string]$hubTicket.evidence_root) ('route-{0:D4}-{1}.json' -f $Index,$Route)
    $ticket=Wait-Json $ticketPath {param($v)$v.state -eq 'started' -and [int]$v.process_id -gt 0} "$Route start ticket"
    Assert-OwnedTicket $ticket $Route
    Assert-QA ([double]$ticket.expected_write_gib -eq 0.25) "$Route inherits declared guarded .25 GiB budget"
    $script:activeChildTicket=$ticket
    $script:activeChildTicketPath=$ticketPath
    $expected=@{economic_save='res://scenes/candidates/V076NativeEconomicSaveMain.tscn';economic_save_gui_successor='res://scenes/candidates/V076NativeEconomicSaveGuiSuccessorMain.tscn';standard='res://scenes/main.tscn';warehouse_practice='res://scenes/candidates/V076WarehouseFeedbackMain.tscn'}[$Route]
    $null=Wait-Json (Join-Path ([string]$ticket.UserDataRoot) 'funplay_mcp_runtime_bridge.json') {param($v)$v.status -ne 'exit' -and $v.current_scene.scene_file_path -eq $expected} "$Route actual original scene"
    if($Route -ceq 'economic_save_gui_successor') { Bind-Candidate-Identity $ticket $ticketPath $expected $Index }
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
        $null=Click-Exit-Control $user $header 'header'
        $null=Wait-Condition {Query $user $script:menuPath} {param($n)$n.properties.visible -eq $true} 'original menu visible'
    }
    # The active table's genuine Pause Menu has no Root Lobby utilities. Use
    # its existing Back main_menu_requested action before Root Lobby Quit.
    $menuOwner=Query $user 'CommercialMenuLifecycleApplicationFlowController' @('_last_shell_kind')
    if ([string]$menuOwner.requested_properties._last_shell_kind -ne 'root') {
        $null=Click-Exit-Control $user ($script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuNavRow/MenuBackButton') 'back'
        $null=Wait-Condition {Query $user 'CommercialMenuLifecycleApplicationFlowController' @('_last_shell_kind')} {param($n)[string]$n.requested_properties._last_shell_kind -eq 'root'} 'original Root Lobby from pause'
    }
    $quit=Menu-Button $user '退出游戏'
    $script:normalExitContext=$Opened
    try { $null=Click-Exit-Control $user $quit 'quit' -NormalQuit }
    finally { $script:normalExitContext=$null }
    $returned=Wait-Owned-Natural-Exit $Opened ($Name+' original-menu normal exit')
    $script:activeChildTicket=$null
    $script:activeChildTicketPath=''
    $script:activeCandidateGate=$null
    $null=Wait-Condition {Query $hubUser 'Surface' @('_pending_route')} {param($n)$n.requested_properties._pending_route -eq '' -and $n.properties.visible -eq $true} "$Name selector returned"
    $script:routes[-1].returned=$true
    Capture $hubUser ('hub-return-'+$Name+'-'+$WindowSize)
    $log=[string]$Opened.ticket.log
    if(Test-Path -LiteralPath $log){$errors=@(Get-Content -LiteralPath $log -Encoding UTF8|Where-Object{$_ -match 'SCRIPT ERROR|Parse Error|^ERROR:'});Assert-QA ($errors.Count -eq 0) "$Name has zero parse/script diagnostics" $errors}
}
function Candidate-New-Run([string]$User) {
    $button=Menu-Button $User '开始商品经济局'
    $b=Query $User $button @('tooltip_text')
    Assert-QA ([string]$b.requested_properties.tooltip_text -match '支持.*存读' -and [string]$b.requested_properties.tooltip_text -notmatch '暂不支持中途保存|仅支持新局') 'Economic menu accurately describes candidate whole economic Save/Load scope' $b.requested_properties.tooltip_text
    $null=Click-Control $User $button $script:menuScrollPath
    $start=Unique-UI $User 'StartConfiguredButton'
    $null=Wait-Condition {Query $User $start} {param($n)$n.properties.visible -eq $true} 'existing New Game controls'
    Select-Option $User 'StandardEconomicModeOption' 1 '真实商品经济'
    Select-Option $User 'PlayerCountOption' 1 '^4$'
    Select-Option $User 'GeographyComplexityOption' 1 'STANDARD'
    Select-Option $User 'LandOceanProfileOption' 1 'BALANCED'
    Replace-Seed $User '900626764'
    $regions=Query $User (Unique-UI $User 'RegionCountSpinBox') @('value')
    Assert-QA ([int]$regions.requested_properties.value -eq 16) 'Original 16-region value remains unchanged'
    Capture $User ('candidate-config-'+$WindowSize)
    $null=Click-Control $User $start
    $null=Wait-Condition {Screen $User} {param($r)$r._v075_snapshot.phase -eq 'submission'} 'actual configured New Game submission' 30
    $coach='V075GameScreen/V073PlaytestCoachMarks/CoachRoot'
    $c=Query $User $coach
    if($c.properties.visible -eq $true){$skip=Find-Node $User $coach 'CoachSkipAll';$null=Click-Control $User $skip}
    Set-Speed $User 'PauseButton' 0
    $candidateHeader=Query $User 'V075GameScreen/RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/TitleStack/RulesetLabel'
    Assert-QA ([string]$candidateHeader.properties.text -eq 'v0.7.5 · 经济存读：菜单') 'Actual candidate table header accurately describes Save support' $candidateHeader.properties.text
    $activePane=Query $User 'NativeRunSaveCandidate/CanvasLayer/SavePanel'
    Assert-QA ($activePane.properties.visible -eq $false) 'Save pane is hidden on the active table and cannot obscure supply cards'
    $startOverlay=Query $User (Unique-UI $User 'StartOverlay')
    if($startOverlay.properties.visible -eq $true){$null=Click-Control $User (Unique-UI $User 'StartOverlayClose')}
    $null=Wait-Condition {Screen $User} {param($r)$r._v076_publication_controls_pending -ne $true -and $r._v075_snapshot.phase -eq 'submission'} 'normal current Screen projection controls ready' 30
}
function Queue-One-Starter([string]$User,[int]$Ordinal) {
    $r=Screen $User; $s=$r._v075_snapshot
    $hand=@($s.personal_dbg.facts.hand); $legal=@($s.legal_actions)
    # Choose from actual owner hand and public legal-actions, no foreign facts or
    # predicted AI action. BUILD_NEW is an existing zero-asset Starter capability.
    $chosen=$null; $option=$null
    foreach($card in $hand){
        $options=@($legal|Where-Object{$_.card_instance_id -eq $card.instance_id -and (-not $_.ContainsKey('action_domain') -or $_.action_domain -eq 'facility') -and $_.facility_action_mode -eq 'BUILD_NEW'})
        $fee=$s.submission_asset_affordability_by_card[[string]$card.instance_id]
        if($options.Count -gt 0 -and [string]$card.definition_id -match 'starter' -and [int]$card.primary_asset_cost -eq 0 -and ($null -eq $fee -or $fee.accepted -eq $true)){$chosen=$card;$option=$options[0];break}
    }
    Assert-QA ($null -ne $chosen -and $null -ne $option) "Actual legal zero-asset Starter available for action $Ordinal"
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
function Wait-Save-Operation([string]$User,[string]$Wanted) {
    $r=Wait-Condition {Query $User 'NativeRunSaveCandidate' @('_operation','_source')} {param($n)$n.requested_properties._operation.status -in @($Wanted,'failed')} "candidate operation $Wanted" 60
    Assert-QA ($r.requested_properties._operation.status -eq $Wanted) "Original candidate $Wanted completed" $r.requested_properties._operation
    return $r.requested_properties._operation
}
function Wait-Authority-Observer([string]$User,[string]$Wanted,[int]$ProcessId) {
    $reply=Wait-Condition {Read-Candidate-Observer $User} {
        param($node)
        $observed=$node.requested_properties.gui_observer_snapshot
        Assert-QA ($observed -is [hashtable]) 'Scene-owned full authority Observer metadata exists'
        Assert-QA ($observed.schema -eq 'V076OriginalGuiAuthorityObserverV1') 'Full authority Observer schema exact'
        Assert-QA ($observed.ContainsKey('failed_check_count') -and [long]$observed.failed_check_count -eq 0 -and $observed.status -ne 'FAIL') 'Full authority Observer has no failed comparison' $observed
        return $observed.status -eq $Wanted
    } ("full authority Observer "+$Wanted) 60
    $observed=$reply.requested_properties.gui_observer_snapshot
    Assert-QA ([int]$observed.pid -eq $ProcessId) 'Full authority Observer belongs to actual candidate process'
    Assert-QA ([long]$observed.strict_comparison_count -ge 6) 'Full authority Observer completed immediate and five-frame strict comparisons'
    $configuredRoot=Assert-SpaceSyndicateOutputPath ([string]$observed.configured_artifact_root)
    $observedRoot=[IO.Path]::GetFullPath((Assert-SpaceSyndicateOutputPath ([string]$observed.artifact_root))).TrimEnd('\')
    $observedReport=[IO.Path]::GetFullPath((Assert-SpaceSyndicateOutputPath ([string]$observed.report_path)))
    $expectedObserverRoot=[IO.Path]::GetFullPath($observerArtifactRoot).TrimEnd('\')
    Assert-QA ([IO.Path]::GetFullPath($configuredRoot).TrimEnd('\').Equals($expectedObserverRoot,[StringComparison]::OrdinalIgnoreCase)) 'Full authority Observer configured root is this attempt exact isolated E root'
    Assert-QA ($observedRoot.StartsWith($expectedObserverRoot+'\',[StringComparison]::OrdinalIgnoreCase)) 'Full authority artifacts use a unique descendant of this attempt E root'
    Assert-QA ($observedReport.StartsWith($observedRoot+'\',[StringComparison]::OrdinalIgnoreCase) -and (Test-Path -LiteralPath $observedReport -PathType Leaf)) 'Full authority Observer report exists inside its guarded artifact root'
    Assert-QA ([string]$observed.initial_save_file_sha256 -match '^[0-9a-f]{64}$' -and [string]$observed.latest_save_file_sha256 -match '^[0-9a-f]{64}$') 'Full authority Observer reports exact initial and latest Save fingerprints'
    return $observed
}
function Json-Integer([object]$Value) {
    return ($Value -is [int] -or $Value -is [long])
}
function Require-Protocol-Fields([hashtable]$Value,[string[]]$Strings=@(),[string[]]$Integers=@(),[string[]]$Booleans=@(),[string[]]$Arrays=@()) {
    foreach($name in $Strings) { if(-not $Value.ContainsKey($name) -or $Value[$name] -isnot [string]) { throw ('Protocol string field missing or mistyped: '+$name) } }
    foreach($name in $Integers) { if(-not $Value.ContainsKey($name) -or -not (Json-Integer $Value[$name])) { throw ('Protocol integer field missing or mistyped: '+$name) } }
    foreach($name in $Booleans) { if(-not $Value.ContainsKey($name) -or $Value[$name] -isnot [bool]) { throw ('Protocol boolean field missing or mistyped: '+$name) } }
    foreach($name in $Arrays) { if(-not $Value.ContainsKey($name) -or $Value[$name] -isnot [array]) { throw ('Protocol array field missing or mistyped: '+$name) } }
}
function Exact-Utc([object]$Value) {
    if($Value -is [DateTimeOffset]) { return $Value.ToUniversalTime() }
    if($Value -is [datetime]) {
        if($Value.Kind -eq [DateTimeKind]::Unspecified) { throw 'Protocol UTC timestamp has unspecified kind.' }
        return [DateTimeOffset]::new($Value.ToUniversalTime())
    }
    if($Value -isnot [string] -or $Value -cnotmatch '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,7})?(?:Z|[+-]\d{2}:\d{2})$') { throw 'Protocol timestamp lacks an explicit ISO offset.' }
    return [DateTimeOffset]::Parse($Value,[Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None).ToUniversalTime()
}
function Stop-Candidate-Attempt([string]$Reason) {
    if (-not $script:observerFailure) { $script:observerFailure=$Reason }
    $report.observer_failure_latched=$true
    $report.observer_first_failure=$script:observerFailure
}
function Same-LocalPath([string]$Left,[string]$Right) {
    return [IO.Path]::GetFullPath($Left).TrimEnd('\').Equals([IO.Path]::GetFullPath($Right).TrimEnd('\'),[StringComparison]::OrdinalIgnoreCase)
}
function Read-Candidate-Observer([string]$User) {
    try {
        $gate=$script:activeCandidateGate
        if ($null -eq $gate -or -not (Same-LocalPath $User ([string]$gate.ticket.UserDataRoot))) { throw 'Candidate identity gate is missing or belongs to another profile.' }
        if ($script:observerFailure -and -not $script:cleanupExitOnly) { throw $script:observerFailure }
        $reply=Query $User 'GuiAuthorityObserver' @('gui_observer_snapshot')
        if ($reply -isnot [hashtable] -or $reply.found -ne $true -or $reply.requested_properties -isnot [hashtable]) { throw 'Candidate Observer node or requested metadata is missing.' }
        $observed=$reply.requested_properties.gui_observer_snapshot
        if ($observed -isnot [hashtable]) { throw 'Candidate Observer metadata is missing.' }
        Require-Protocol-Fields $observed -Strings @('schema','status','first_failure') -Integers @('failed_check_count','pid') -Booleans @('failure_latched')
        if ($observed.schema -cne 'V076OriginalGuiAuthorityObserverV1') { throw 'Candidate Observer schema is unknown.' }
        if (-not $observed.ContainsKey('failed_check_count') -or $observed.failed_check_count -is [bool] -or [long]$observed.failed_check_count -ne 0 -or $observed.failure_latched -isnot [bool] -or $observed.failure_latched -ne $false -or [string]$observed.first_failure -ne '') { throw 'Candidate Observer has a latched failure.' }
        if ([string]$observed.status -cnotin @('waiting','writer_saved_verified','restored_verified','continued_saved_verified')) { throw ('Candidate Observer status is missing, failed, or unknown: '+[string]$observed.status) }
        $identity=$observed.profile_identity
        if ($identity -isnot [hashtable]) { throw 'Game profile identity is missing.' }
        Require-Protocol-Fields $identity -Strings @('schema','status','actual_userdata_root','executable_path','scene_file_path','save_path','temp_path','previous_prefix','save_virtual_path','temp_virtual_path','previous_virtual_prefix','role','reader_baseline_status','reader_baseline_capture_stage','content_read_counter_scope') -Integers @('pid','entry_ticks_usec','content_reads_before_original_load') -Booleans @('verified','namespace_checked_before_store_read','content_reads_before_original_load_applicable')
        if ($identity.schema -cne 'V076OriginalGuiProfileIdentityV1' -or $identity.status -cne 'verified' -or $identity.verified -ne $true) { throw 'Game profile identity has not been verified.' }
        if ([int]$observed.pid -ne [int]$gate.ticket.process_id -or [int]$identity.pid -ne [int]$gate.ticket.process_id) { throw 'Game and Observer PID do not match the owned ticket.' }
        $actualRoot=Assert-SpaceSyndicateOutputPath ([string]$identity.actual_userdata_root)
        if (-not (Same-LocalPath $actualRoot ([string]$gate.ticket.UserDataRoot)) -or -not (Same-LocalPath ([string]$identity.executable_path) ([string]$gate.process.executable_path)) -or [string]$identity.scene_file_path -cne [string]$gate.scene) { throw 'Game resolved profile, executable, or scene differs from the owned process.' }
        $normalRoot=$actualRoot.Replace('\','/').TrimEnd('/')
        if ([string]$identity.actual_userdata_root -cne $normalRoot -or [string]$identity.save_path -cne ($normalRoot+'/native_run_candidate/run-v1.save') -or [string]$identity.temp_path -cne ($normalRoot+'/native_run_candidate/run-v1.save.pending') -or [string]$identity.previous_prefix -cne ($normalRoot+'/native_run_candidate/run-v1.save.previous-')) { throw 'Game resolved Save namespace is not the exact original namespace.' }
        if ([string]$identity.save_virtual_path -cne 'user://native_run_candidate/run-v1.save' -or [string]$identity.temp_virtual_path -cne 'user://native_run_candidate/run-v1.save.pending' -or [string]$identity.previous_virtual_prefix -cne 'user://native_run_candidate/run-v1.save.previous-') { throw 'Game virtual Save namespace differs from the original Store contract.' }
        if ($identity.namespace_checked_before_store_read -isnot [bool] -or $identity.namespace_checked_before_store_read -ne $true -or $identity.content_reads_before_original_load_applicable -isnot [bool] -or $identity.content_reads_before_original_load_applicable -ne ($gate.role -eq 'reader') -or [string]$identity.content_read_counter_scope -cne 'Observer_only' -or [long]$identity.content_reads_before_original_load -ne 0 -or [long]$identity.entry_ticks_usec -le 0 -or [string]$identity.role -cne [string]$gate.role) { throw 'Game pre-read identity boundary is not established.' }
        $namespace=$identity.namespace_at_entry
        if($namespace -isnot [hashtable]) { throw 'Game entry namespace metadata is missing.' }
        Require-Protocol-Fields $namespace -Integers @('previous_file_count') -Booleans @('directory_exists','listing_accepted','save_exists','temp_exists') -Arrays @('previous_file_names','all_file_names','subdirectory_names','unexpected_entry_names')
        if ($namespace -isnot [hashtable] -or $namespace.listing_accepted -isnot [bool] -or $namespace.listing_accepted -ne $true -or $namespace.directory_exists -isnot [bool] -or $namespace.save_exists -isnot [bool] -or $namespace.temp_exists -isnot [bool] -or $namespace.temp_exists -ne $false -or $namespace.previous_file_names -isnot [array] -or $namespace.previous_file_names.Count -ne 0 -or [long]$namespace.previous_file_count -ne 0 -or $namespace.save_exists -ne ($gate.role -eq 'reader')) { throw 'Game entry namespace is not the expected fresh Writer or original Reader namespace.' }
        if ($namespace.all_file_names -isnot [array] -or $namespace.subdirectory_names -isnot [array] -or $namespace.subdirectory_names.Count -ne 0 -or $namespace.unexpected_entry_names -isnot [array] -or $namespace.unexpected_entry_names.Count -ne 0 -or ($gate.role -eq 'writer' -and $namespace.all_file_names.Count -ne 0) -or ($gate.role -eq 'reader' -and ($namespace.all_file_names.Count -ne 1 -or [string]$namespace.all_file_names[0] -cne 'run-v1.save'))) { throw 'Game entry namespace contains an unexpected file or subdirectory.' }
        $baselineFields=@('reader_baseline_file_sha256','reader_baseline_file_bytes','reader_baseline_tick_observed')
        if ($identity.reader_baseline_status -cne 'captured_after_original_load') {
            foreach($field in $baselineFields) { if($identity.ContainsKey($field)) { throw 'Reader content baseline metadata appeared before original Load.' } }
        }
        if ($gate.role -eq 'writer') {
            if ($identity.reader_baseline_status -cne 'not_reader' -or $identity.reader_baseline_capture_stage -cne 'not_captured') { throw 'Writer unexpectedly reports a Reader baseline.' }
        } elseif ($identity.reader_baseline_status -ceq 'waiting_original_load') {
            if ($identity.reader_baseline_capture_stage -cne 'not_captured' -or $gate.reader_captured) { throw 'Reader baseline regressed or was captured before original Load.' }
        } elseif ($identity.reader_baseline_status -ceq 'captured_after_original_load') {
            if ($identity.reader_baseline_capture_stage -cne 'after_original_Controller_restored_operation') { throw 'Reader baseline was not captured after original Controller Load.' }
            Require-Protocol-Fields $identity -Strings @('reader_baseline_file_sha256') -Integers @('reader_baseline_file_bytes','reader_baseline_tick_observed')
            if($null -eq $gate.writer_save -or $identity.reader_baseline_file_sha256 -cnotmatch '^[0-9a-f]{64}$' -or $identity.reader_baseline_file_sha256 -cne [string]$gate.writer_save.sha256 -or [long]$identity.reader_baseline_file_bytes -le 0 -or [long]$identity.reader_baseline_file_bytes -ne [long]$gate.writer_save.bytes -or [long]$identity.reader_baseline_tick_observed -lt 0 -or [long]$identity.reader_baseline_tick_observed -ne [long]$gate.writer_save.kernel_tick) { throw 'Reader restored-operation baseline differs from the original Writer Save identity.' }
            $gate.reader_captured=$true
        } else { throw 'Reader baseline status is missing or unknown.' }
        $stable=[ordered]@{}
        foreach($name in @($identity.Keys | Sort-Object)) {
            if($name -notin @('reader_baseline_status','reader_baseline_capture_stage','reader_baseline_file_sha256','reader_baseline_file_bytes','reader_baseline_tick_observed')) { $stable[$name]=$identity[$name] }
        }
        if ($null -eq $gate.profile_identity) { $gate.profile_identity=$stable }
        elseif (-not (Equal-JSON $stable $gate.profile_identity)) { throw 'Game immutable entry identity changed during the attempt.' }
        return $reply
    } catch {
        Stop-Candidate-Attempt $_.Exception.Message
        throw
    }
}
function Bind-Candidate-Identity([hashtable]$Ticket,[string]$TicketPath,[string]$Scene,[int]$Index) {
    try {
        if ($script:observerFailure) { throw $script:observerFailure }
        foreach($name in @('run_id','launcher_pid','manifest','updated_utc')) { if(-not $Ticket.ContainsKey($name)) { throw ('Owned ticket lacks '+$name) } }
        $manifestPath=Assert-SpaceSyndicateOutputPath ([string]$Ticket.manifest)
        $ownedEvidence=[IO.Path]::GetFullPath((Assert-SpaceSyndicateOutputPath ([string]$Ticket.evidence_root))).TrimEnd('\')+'\'
        if(-not $manifestPath.StartsWith($ownedEvidence,[StringComparison]::OrdinalIgnoreCase)) { throw 'Launch metadata escaped its owned evidence root.' }
        $manifest=ConvertFrom-Json -InputObject (Read-SharedUTF8 $manifestPath) -AsHashtable
        if([int]$manifest.process_id -ne [int]$Ticket.process_id -or [string]$manifest.route -cne [string]$Ticket.route -or [string]$manifest.entry -cne $Scene.Substring(6) -or -not (Same-LocalPath ([string]$manifest.profile) ([string]$Ticket.profile)) -or -not (Same-LocalPath ([string]$manifest.project) $project)) { throw 'Launch metadata does not bind the owned ticket, scene, profile, and project.' }
        $processes=@(Get-CimInstance -ClassName Win32_Process -Filter ('ProcessId = '+[int]$Ticket.process_id) -ErrorAction Stop)
        if($processes.Count -ne 1) { throw 'Owned Game PID does not identify exactly one live process.' }
        $process=$processes[0]
        $created=[DateTimeOffset]::new(([datetime]$process.CreationDate).ToUniversalTime())
        $started=Exact-Utc $manifest.started_utc
        $published=Exact-Utc $Ticket.updated_utc
        if([int]$process.ParentProcessId -ne [int]$Ticket.launcher_pid -or $created -lt $started -or $created -gt $published -or -not (Same-LocalPath ([string]$process.ExecutablePath) ([string]$manifest.engine))) { throw 'Owned Game parent, creation interval, or executable does not match launch metadata.' }
        if($GodotPath -and -not (Same-LocalPath ([string]$process.ExecutablePath) $GodotPath)) { throw 'Owned Game executable differs from the explicit approved executable.' }
        $role=if($Index -eq 1){'writer'}elseif($Index -eq 2){'reader'}else{throw 'Unknown candidate identity role.'}
        if($role -eq 'reader' -and $null -eq $script:writerSaveIdentity) { throw 'Reader has no original Writer Save identity binding.' }
        $proof=[ordered]@{pid=[int]$Ticket.process_id;parent_pid=[int]$process.ParentProcessId;creation_utc=$created.ToString('o');launch_started_utc=$started.ToString('o');ticket_published_utc=$published.ToString('o');executable_path=[string]$process.ExecutablePath;scene_file_path=$Scene;ticket_path=$TicketPath}
        $script:activeCandidateGate=@{ticket=$Ticket;ticket_path=$TicketPath;scene=$Scene;role=$role;process=$proof;profile_identity=$null;reader_captured=$false;verified=$false;writer_save=$script:writerSaveIdentity}
        $reply=Read-Candidate-Observer ([string]$Ticket.UserDataRoot)
        if($role -eq 'reader' -and $reply.requested_properties.gui_observer_snapshot.profile_identity.reader_baseline_status -cne 'waiting_original_load') { throw 'Reader baseline was read before the wrapper identity gate.' }
        $script:activeCandidateGate.verified=$true
        $proof.profile_identity=$reply.requested_properties.gui_observer_snapshot.profile_identity
        Write-JsonExact (Join-Path $artifacts ('candidate-identity-'+$Index+'.json')) $proof
        $script:identityProofs.Add($proof)
    } catch {
        Stop-Candidate-Attempt $_.Exception.Message
        throw
    }
}
function Wait-Owned-Natural-Exit([hashtable]$Opened,[string]$Name,[int]$Seconds=15) {
    $ended=Wait-Json ([string]$Opened.path) {param($v)$v.state -eq 'returned'} ($Name+' returned ticket') $Seconds
    foreach($name in @('schema','run_id','launcher_pid','process_id','route','profile','UserDataRoot','entry')) {
        if(-not $ended.ContainsKey($name) -or [string]$ended[$name] -cne [string]$Opened.ticket[$name]) { throw ('Normal exit ticket identity changed: '+$name) }
    }
    Assert-QA ($ended.ContainsKey('exit_code') -and $null -ne $ended.exit_code -and (Json-Integer $ended.exit_code) -and [long]$ended.exit_code -eq 0) ($Name+' returned exit code is zero') $ended.exit_code
    Assert-QA (@(Get-CimInstance -ClassName Win32_Process -Filter ('ProcessId = '+[int]$Opened.ticket.process_id) -ErrorAction Stop).Count -eq 0) ($Name+' owned Game PID has exited')
    return $ended
}
function Click-Exit-Control([string]$User,[string]$Path,[ValidateSet('header','back','quit','hub_close')][string]$Kind,[switch]$NormalQuit) {
    $expected=switch($Kind) {
        'header' { 'V075GameScreen/RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/CommercialMenuButton' }
        'back' { $script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuNavRow/MenuBackButton' }
        'quit' { Menu-Button $User '退出游戏' }
        'hub_close' { Find-Node $hubUser $script:hubRowsPath 'HubCloseButton' }
    }
    if($Path -cne $expected -or ($Kind -eq 'hub_close' -and -not (Same-LocalPath $User $hubUser)) -or ($NormalQuit -and $Kind -ne 'quit')) { throw 'Cleanup input is not a fixed original exit control.' }
    $prior=$script:exitInputControl
    $script:exitInputControl=@{user=$User;path=$Path;kind=$Kind}
    try {
        $scroll=if($Kind -eq 'quit'){$script:menuScrollPath}else{''}
        return Click-Control $User $Path $scroll -NormalQuit:$NormalQuit
    } finally { $script:exitInputControl=$prior }
}
$launcher=$null
$previousObserverArtifactRoot=[Environment]::GetEnvironmentVariable('V076_GUI_OBSERVER_ARTIFACT_ROOT','Process')
$observerArtifactRoot=''
$previousHubQaRoute=[Environment]::GetEnvironmentVariable('V076_HUB_QA_ROUTE','Process')
try {
    [Environment]::SetEnvironmentVariable('V076_HUB_QA_ROUTE',$CandidateRoute,'Process')
    if($CandidateRoute -eq 'economic_save_gui_successor'){
        $observerArtifactRoot=Assert-SpaceSyndicateOutputPath (Join-Path $artifacts 'authority')
        [Environment]::SetEnvironmentVariable('V076_GUI_OBSERVER_ARTIFACT_ROOT',$observerArtifactRoot,'Process')
    }
    Phase 'desktop-CMD-hub'
    $cmd=Join-Path $project 'Launch Local Playtest.cmd'
    foreach($value in @($cmd,$hubTicketPath,$profiles,$GodotPath)){if($value.Contains('"') -or $value.Contains("`n") -or $value.Contains("`r") -or $value.Contains('%')){throw 'Unsafe command argument rejected.'}}
    $cmdText='call "'+$cmd+'" -Route hub -ReturnTicket "'+$hubTicketPath+'" -WindowMode Hidden -WindowSize '+$WindowSize+' -ValidationProfilesRoot "'+$profiles+'" -ExpectedWriteGiB 0.25 -WaitForExit'
    if($GodotPath){$cmdText+=' -GodotPath "'+$GodotPath+'"'}
    $launcher=Start-Process -FilePath $env:ComSpec -WorkingDirectory $project -ArgumentList @('/d','/s','/c',$cmdText) -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $artifacts 'cmd-stdout.txt') -RedirectStandardError (Join-Path $artifacts 'cmd-stderr.txt')
    $script:ownProcesses.Add($launcher.Id)
    $hubTicket=Wait-Json $hubTicketPath {param($v)$v.state -eq 'started' -and [int]$v.process_id -gt 0} 'actual desktop CMD Hub start'
    Assert-OwnedTicket $hubTicket 'hub';$hubUser=[string]$hubTicket.UserDataRoot
    $null=Wait-Json (Join-Path $hubUser 'funplay_mcp_runtime_bridge.json') {param($v)$v.status -ne 'exit' -and $v.current_scene.scene_file_path -eq 'res://scenes/candidates/V076PlaytestHub.tscn' -and [int]$v.viewport_size.x -eq [int]$WindowSize.Split('x')[0]} 'Hub actual fitted viewport'
    Capture $hubUser ('hub-initial-'+$WindowSize)
    Phase 'economic-new-run-and-two-Starters'
    $first=Open-Route $CandidateRoute 1
    $user=[string]$first.user
    $source=Query $user 'NativeRunSaveCandidate' @('_source','source_manifest_path')
    Assert-QA ($source.requested_properties._source.accepted -eq $true) 'Fresh economic source manifest accepted'
    Assert-QA ([string]$source.requested_properties.source_manifest_path -eq $candidateManifest) 'Selected candidate UI source fingerprint is independently bound'
    Candidate-New-Run $user
    $play1=Queue-One-Starter $user 1
    $play2=Queue-One-Starter $user 2
    if($CandidateRoute -eq 'economic_save_gui_successor'){
        Phase 'natural-rival-queue-before-original-save'
        Set-Speed $user 'Speed1xButton' 1
        $naturalQueue=Wait-Condition {Read-Candidate-Observer $user} {
            param($node)
            $observed=$node.requested_properties.gui_observer_snapshot
            Assert-QA ($observed -is [hashtable] -and $observed.schema -eq 'V076OriginalGuiAuthorityObserverV1') 'Natural queue readiness uses scene-owned authority Observer'
            Assert-QA ($observed.ContainsKey('failed_check_count') -and [long]$observed.failed_check_count -eq 0 -and $observed.status -ne 'FAIL') 'Natural queue observation has no failed authority check' $observed
            $readiness=$observed.natural_queue_readiness
            return $readiness.phase -eq 'submission' -and $readiness.local_unlocked -eq $true -and [int]$readiness.nonempty_seat_count -ge 2 -and [int]$readiness.action_count -ge 2 -and $readiness.rival_locked_nonempty -eq $true
        } 'natural multi-seat nonempty saved queue' 45
        $report.natural_queue_readiness=$naturalQueue.requested_properties.gui_observer_snapshot.natural_queue_readiness
        Set-Speed $user 'PauseButton' 0
    }
    # V3 keeps Save controls on original menus / idle only, leaving the table's
    # supply rail and legal card targets uncovered. Open the original header
    # menu normally before taking the pre-save boundary; no pause state setter.
    $saveHeader='V075GameScreen/RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/CommercialMenuButton'
    $null=Click-Control $user $saveHeader
    $null=Wait-Condition {Query $user $script:menuPath} {param($n)$n.properties.visible -eq $true} 'original Save menu visible'
    $panel=Query $user 'NativeRunSaveCandidate/CanvasLayer/SavePanel'
    Assert-QA ($panel.properties.visible -eq $true) 'V3 original-menu Save panel is visible while table rail stays unobstructed'
    $beforeSave=Own-Snapshot $user 'before-save'
    Assert-QA ($beforeSave.phase -eq 'submission' -and $beforeSave.own_queue.Count -eq 2 -and $beforeSave.effective_multiplier -eq 0 -and $beforeSave.submission_locked -eq $false) 'Original paused batch contains two legal unlocked actions'
    Phase 'original-save-and-natural-exit'
    $null=Click-Control $user ($script:saveRoot+'/Buttons/SaveCandidateButton')
    $savedOperation=Wait-Save-Operation $user 'saved'
    $saved=Own-Snapshot $user 'saved'
    Assert-QA ($saved.save_paused -eq $true -and $saved.effective_multiplier -eq 0 -and $saved.restore_staging -eq $false -and $saved.restore_poisoned -eq $false) 'Saved normal UI remains paused and unpoisoned'
    Assert-QA ($saved.own_queue.Count -eq 2 -and (Equal-JSON $saved.own_queue $beforeSave.own_queue)) 'Save retains exact own queue identities / order / target / fees'
    $slot=Join-Path $user 'native_run_candidate\run-v1.save'
    Assert-QA (Test-Path -LiteralPath $slot -PathType Leaf) 'Original Store wrote independent actual Save slot'
    $file=Get-Item -LiteralPath $slot; $fileSha=(Get-FileHash -LiteralPath $slot -Algorithm SHA256).Hash
    Assert-QA ($file.Length -gt 0 -and $file.Length -le 8388608 -and $file.Length -eq [long]$savedOperation.bytes -and $fileSha.ToLowerInvariant() -eq [string]$savedOperation.save_file_fingerprint) 'Actual Save file complete bytes / SHA match operation'
    $report.actual_save=@{path=$slot;bytes=$file.Length;sha256=$fileSha;source_fingerprint=$savedOperation.source_fingerprint;bundle_fingerprint=$savedOperation.bundle_fingerprint}
    if(-not (Json-Integer $savedOperation.current_tick) -or [long]$savedOperation.current_tick -lt 0) { throw 'Writer original Save operation has no valid integer kernel tick.' }
    $script:writerSaveIdentity=@{sha256=$fileSha.ToLowerInvariant();bytes=[long]$file.Length;kernel_tick=[long]$savedOperation.current_tick;writer_pid=[int]$first.ticket.process_id}
    if($CandidateRoute -eq 'economic_save_gui_successor'){
        $writerObservation=Wait-Authority-Observer $user 'writer_saved_verified' ([int]$first.ticket.process_id)
        Assert-QA ($writerObservation.source_fingerprint -eq $savedOperation.source_fingerprint) 'Writer full authority evidence uses original Controller exact source fingerprint'
        Assert-QA ($writerObservation.initial_save_file_sha256 -eq $fileSha.ToLowerInvariant() -and $writerObservation.latest_save_file_sha256 -eq $fileSha.ToLowerInvariant()) 'Writer full authority evidence matches actual initial Store bytes'
        $report.authority_observer=@{writer=$writerObservation}
    }
    Capture $user ('candidate-saved-'+$WindowSize)
    Exit-Route $first 'economic-save'
    Assert-QA ((Get-FileHash -LiteralPath $slot -Algorithm SHA256).Hash -eq $fileSha) 'Natural exit preserves saved slot exact bytes'
    Phase 'economic-reentry-original-load'
    $second=Open-Route $CandidateRoute 2
    Assert-QA ($second.user -eq $first.user -and $second.ticket.process_id -ne $first.ticket.process_id) 'Reentry is a fresh original process using same isolated candidate profile'
    Assert-QA ((Get-FileHash -LiteralPath $slot -Algorithm SHA256).Hash -ceq $fileSha) 'Identity-bound Reader original Save bytes equal exited Writer before Load'
    $null=Click-Control $second.user ($script:saveRoot+'/Buttons/LoadCandidateButton')
    $loadedOperation=Wait-Save-Operation $second.user 'restored'
    Assert-QA ((Get-FileHash -LiteralPath $slot -Algorithm SHA256).Hash -ceq $fileSha) 'Original Load preserves identity-bound Writer Save bytes'
    $null=Wait-Condition {Screen $second.user} {param($r)$r._v075_snapshot.phase -eq 'submission' -and $r._v076_publication_controls_pending -ne $true} 'actual restored submission publication' 30
    $loaded=Own-Snapshot $second.user 'restored'
    foreach($key in @('match_id','viewer_id','batch_number','batch_id','phase','kernel_tick','submission_locked','effective_multiplier','save_paused','restore_staging','restore_poisoned')){Assert-QA (Equal-JSON $loaded[$key] $saved[$key]) "Actual restored $key matches saved live boundary" @{saved=$saved[$key];restored=$loaded[$key]}}
    foreach($key in @('own_queue','own_six_color_assets','own_personal_facts')){Assert-QA (Equal-JSON $loaded[$key] $saved[$key]) "Actual restored $key exact own identity and fee state"}
    foreach($key in @('match_id','batch_index','current_tick','source_fingerprint','save_file_fingerprint','bundle_fingerprint','bytes')){Assert-QA (Equal-JSON $loadedOperation[$key] $savedOperation[$key]) "Load operation preserves $key"}
    $menu=Query $second.user $script:menuPath
    $start=Query $second.user (Unique-UI $second.user 'StartOverlay')
    Assert-QA ($menu.properties.visible -eq $false -and $start.properties.visible -eq $false) 'Restore closes only original menu/setup obstruction'
    if($CandidateRoute -eq 'economic_save_gui_successor'){
        $restoredObservation=Wait-Authority-Observer $second.user 'restored_verified' ([int]$second.ticket.process_id)
        Assert-QA ($restoredObservation.source_fingerprint -eq $loadedOperation.source_fingerprint) 'Reader full authority evidence uses original Controller exact source fingerprint'
        Assert-QA ($restoredObservation.initial_save_file_sha256 -eq $fileSha.ToLowerInvariant() -and $restoredObservation.latest_save_file_sha256 -eq $fileSha.ToLowerInvariant()) 'Reader full live authority equals actual original Store bytes before continuation'
        $report.authority_observer.restored=$restoredObservation
    }
    Capture $second.user ('candidate-restored-'+$WindowSize)
    Phase 'normal-lock-and-one-nonempty-batch'
    $oldBatch=[int]$loaded.batch_number; $oldHistory=@($loaded.public_history).Count
    $null=Click-Control $second.user (Unique-UI $second.user 'LockButton')
    $lockedScreen=Wait-Condition {Screen $second.user} {param($r)$r._v075_snapshot.submission_locked -eq $true -or $r._v075_snapshot.phase -ne 'submission'} 'original submission Lock accepted'
    # Human Lock alone still projects pending local card IDs. Only the sealed
    # public-batch rows expose the normal stable anonymous receipt identity.
    $wantedCorrelation=@{}
    foreach($queued in $loaded.own_queue){
        $qid=[string]$queued.action_id
        Assert-QA (-not [string]::IsNullOrWhiteSpace($qid)) 'Saved own queued action has stable action identity'
        $hash=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($qid))).ToLowerInvariant()
        $wantedCorrelation[$qid]='public.card.'+$hash.Substring(0,20)
    }
    $resolutionClock=[Diagnostics.Stopwatch]::StartNew()
    Set-Speed $second.user 'Speed4xButton' 4
    $sealed=Wait-Condition {Screen $second.user} {
        param($r)
        if($r._v075_snapshot.phase -in @('maintenance','settled','failed') -or [int]$r._v075_snapshot.batch_number -gt $oldBatch){return $true}
        $rows=@($r._v075_snapshot.v076_public_action_arrangement.entries|Where-Object{$_.viewer_owned -eq $true -and $_.projection_role -eq 'public_batch_card' -and $_.authority_zone -eq 'public_batch'})
        foreach($cid in $wantedCorrelation.Values){if(@($rows|Where-Object{$_.presentation_correlation_id -eq $cid}).Count -ne 1){return $false}}
        return $rows.Count -ge $wantedCorrelation.Count
    } 'original sealed own public batch identity' 45
    Assert-QA ($sealed._v075_snapshot.phase -eq 'resolving' -and [int]$sealed._v075_snapshot.batch_number -eq $oldBatch) 'Seal identity observed while original batch resolving; already-settled observation is not accepted as pairing' @{phase=$sealed._v075_snapshot.phase;batch=$sealed._v075_snapshot.batch_number}
    # Pause through the original pace control after the actual sealing witness;
    # this samples existing viewer-owned presentation only and adds no game Tick.
    Set-Speed $second.user 'PauseButton' 0
    $pausedSeal=Screen $second.user
    Assert-QA ($pausedSeal._v075_snapshot.phase -eq 'resolving' -and [int]$pausedSeal._v075_snapshot.batch_number -eq $oldBatch) 'Normal Pause retains this original resolving batch for identity sample'
    $ownArrangement=@($pausedSeal._v075_snapshot.v076_public_action_arrangement.entries|Where-Object{$_.viewer_owned -eq $true -and $_.projection_role -eq 'public_batch_card' -and $_.authority_zone -eq 'public_batch'})
    $ownCorrelation=@{}
    foreach($qid in $wantedCorrelation.Keys){
        $cid=[string]$wantedCorrelation[$qid]
        $rows=@($ownArrangement|Where-Object{$_.presentation_correlation_id -eq $cid})
        Assert-QA ($rows.Count -eq 1 -and -not [string]::IsNullOrWhiteSpace([string]$rows[0].source_receipt)) 'One sealed viewer-owned row links saved own action to stable public anonymous id' @{own_action_id=$qid;own_visible_rows=$rows}
        $stableRows=@($sealed._v075_snapshot.v076_public_action_arrangement.entries|Where-Object{$_.viewer_owned -eq $true -and $_.projection_role -eq 'public_batch_card' -and $_.authority_zone -eq 'public_batch' -and $_.presentation_correlation_id -eq $cid})
        Assert-QA ($stableRows.Count -eq 1 -and [string]$stableRows[0].source_receipt -eq [string]$rows[0].source_receipt) 'Real sealed anonymous identity stays stable through normal Pause'
        $ownCorrelation[$qid]=[string]$rows[0].source_receipt
    }
    Write-JsonExact (Join-Path $artifacts 'own-lock-public-correlation.json') @{normal_sealed_rows=$ownArrangement;own_pairing=$ownCorrelation;phase=$pausedSeal._v075_snapshot.phase;batch=$oldBatch;uses_only_viewer_owned_projection=$true}
    Capture $second.user ('candidate-sealed-paused-'+$WindowSize)
    Set-Speed $second.user 'Speed4xButton' 4
    $remainingResolutionSeconds=[int][Math]::Floor(90-$resolutionClock.Elapsed.TotalSeconds)
    Assert-QA ($remainingResolutionSeconds -gt 0) 'Original full batch retains its single fixed 90-second resolution budget'
    $r=Wait-Condition {Screen $second.user} {param($r)$r._v075_snapshot.phase -in @('maintenance','settled','failed') -or [int]$r._v075_snapshot.batch_number -gt $oldBatch} 'original restored nonempty batch complete' $remainingResolutionSeconds
    Assert-QA ($r._v075_snapshot.phase -ne 'failed') 'Restored batch stays on valid original rule path'
    Set-Speed $second.user 'PauseButton' 0
    $after=Own-Snapshot $second.user 'after-one-batch'
    $newHistory=@($after.public_history|Select-Object -Skip $oldHistory)
    Assert-QA ($newHistory.Count -ge $loaded.own_queue.Count) 'Real public ordered settlement produces history after restored nonempty batch'
    $witnesses=@()
    foreach($queued in $loaded.own_queue){
        $qid=[string]$queued.action_id
        Assert-QA (-not [string]::IsNullOrWhiteSpace($qid)) 'Saved own queued action has authoritative action identity'
        $anonymousId=[string]$ownCorrelation[$qid]
        $matches=@($newHistory|Where-Object{$_ -is [hashtable] -and $_.ContainsKey('anonymous_action_id') -and [string]$_.anonymous_action_id -eq $anonymousId})
        Assert-QA ($matches.Count -eq 1 -and $matches[0].accepted -eq $true) "Restored own action $qid resolves exactly once through paired public receipt" $matches
        $witnesses+=@{own_action_id=$qid;anonymous_public_id=$anonymousId;queue=$queued;actual_public_receipt=$matches[0];uses_public_viewer_owned_pairing=$true}
    }
    $effects=@($witnesses|Where-Object{
        $receipt=$_.actual_public_receipt
        return ($receipt -is [hashtable] -and (
            ($receipt.ContainsKey('facility_created') -and $receipt.facility_created -eq $true) -or
            ($receipt.ContainsKey('facility_upgraded') -and $receipt.facility_upgraded -eq $true) -or
            ($receipt.ContainsKey('facility_repaired') -and $receipt.facility_repaired -eq $true)))
    })
    Assert-QA ($effects.Count -gt 0) 'Resumed own nonempty batch commits at least one genuine facility effect'
    $report.actual_settlement=@{saved_batch=$oldBatch;final_phase=$after.phase;new_public_receipts=$newHistory;own_action_receipt_pairing=$witnesses;own_facility_effect_count=$effects.Count;only_one_batch_requested=$true;performance_measured=$false}
    Assert-QA ((Get-FileHash -LiteralPath $slot -Algorithm SHA256).Hash -eq $fileSha) 'Continuing current game does not silently overwrite saved slot'
    if($CandidateRoute -eq 'economic_save_gui_successor'){
        Phase 'continued-boundary-explicit-original-save'
        $null=Click-Control $second.user $saveHeader
        $null=Wait-Condition {Query $second.user $script:menuPath} {param($n)$n.properties.visible -eq $true} 'original continued Save menu visible'
        $continuedPanel=Query $second.user 'NativeRunSaveCandidate/CanvasLayer/SavePanel'
        Assert-QA ($continuedPanel.properties.visible -eq $true) 'Original continued Save panel visible'
        $null=Click-Control $second.user ($script:saveRoot+'/Buttons/SaveCandidateButton')
        $continuedOperation=Wait-Save-Operation $second.user 'saved'
        $continuedObservation=Wait-Authority-Observer $second.user 'continued_saved_verified' ([int]$second.ticket.process_id)
        $continuedFile=Get-Item -LiteralPath $slot
        $continuedSha=(Get-FileHash -LiteralPath $slot -Algorithm SHA256).Hash.ToLowerInvariant()
        Assert-QA ($continuedFile.Length -gt 0 -and $continuedFile.Length -le 8388608 -and $continuedFile.Length -eq [long]$continuedOperation.bytes -and $continuedSha -eq [string]$continuedOperation.save_file_fingerprint) 'Explicit second original GUI Save has complete actual Store bytes'
        Assert-QA ($continuedObservation.source_fingerprint -eq $loadedOperation.source_fingerprint -and $continuedOperation.source_fingerprint -eq $loadedOperation.source_fingerprint) 'Continued full authority evidence retains exact independent source fingerprint'
        Assert-QA ($continuedObservation.initial_save_file_sha256 -eq $fileSha.ToLowerInvariant() -and $continuedObservation.latest_save_file_sha256 -eq $continuedSha -and $continuedObservation.previous_original_preserved -eq $true) 'Explicit continued Save preserves original bytes in normal Store previous slot'
        foreach($flag in @('global_fifo_verified','all_saved_actions_all_seats_once_verified','fee_semantics_verified','rule_time_guard_verified')){
            Assert-QA ($continuedObservation[$flag] -eq $true) ("Continued full authority evidence verifies "+$flag)
        }
        $report.authority_observer.continued=$continuedObservation
        $report.continued_save=@{path=$slot;bytes=$continuedFile.Length;sha256=$continuedSha;source_fingerprint=$continuedOperation.source_fingerprint;bundle_fingerprint=$continuedOperation.bundle_fingerprint;explicit_second_original_gui_save=$true;previous_original_preserved=$true}
    }
    Capture $second.user ('candidate-after-batch-'+$WindowSize)
    Exit-Route $second 'economic-resume'
    if($CandidateRoute -eq 'economic_save_gui_successor'){
        Assert-QA ((Get-FileHash -LiteralPath $slot -Algorithm SHA256).Hash.ToLowerInvariant() -eq $continuedSha) 'Normal resumed process exit preserves explicit continued Save exact bytes'
    }
    Phase 'standard-and-warehouse-title-return-sanity'
    foreach($route in @(@{id='standard';index=3},@{id='warehouse_practice';index=4})){
        $opened=Open-Route ([string]$route.id) ([int]$route.index)
        $title=Query $opened.user ($script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuTitleLabel')
        Assert-QA ([string]$title.properties.text -eq '太空辛迪加｜星球赌桌') "$($route.id) original menu title unchanged" $title.properties.text
        $status=Query $opened.user ($script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuContentScroll/MenuContentMargin/MenuContentBox/MenuRunSaveLabel')
        Assert-QA ([string]$status.properties.text -notmatch '经济候选支持同局存读') "$($route.id) does not claim candidate whole-run Save support" $status.properties.text
        Assert-QA (@(Known-Persistence $opened.user).Count -eq 0) "$($route.id) remains on untouched fresh non-save profile"
        Exit-Route $opened ([string]$route.id)
    }
    Phase 'normal-hub-exit'
    $close=Find-Node $hubUser $script:hubRowsPath 'HubCloseButton'
    $null=Click-Control $hubUser $close
    $returned=Wait-Json $hubTicketPath {param($v)$v.state -eq 'returned'} 'normal Hub exit'
    Assert-QA ([int]$returned.exit_code -eq 0 -and $launcher.WaitForExit(15000) -and $launcher.ExitCode -eq 0) 'Actual desktop CMD and Hub finish normally'
    $hubErrors=@(Get-Content -LiteralPath ([string]$hubTicket.log) -Encoding UTF8|Where-Object{$_ -match 'SCRIPT ERROR|Parse Error|^ERROR:'})
    Assert-QA ($hubErrors.Count -eq 0) 'Hub actual engine log has zero script/parse/errors' $hubErrors
    $report.status='PASS'
} catch {
    $report.status='FAIL';$report.failure=$_.Exception.Message;$report.failure_trace=[string]$_.ScriptStackTrace
} finally {
    [Environment]::SetEnvironmentVariable('V076_HUB_QA_ROUTE',$previousHubQaRoute,'Process')
    if($CandidateRoute -eq 'economic_save_gui_successor'){
        [Environment]::SetEnvironmentVariable('V076_GUI_OBSERVER_ARTIFACT_ROOT',$previousObserverArtifactRoot,'Process')
    }
    if($report.status -ne 'PASS' -and $null -ne $hubTicket -and $hubUser){
        $script:cleanupMode=$true;$script:cleanupExitOnly=$true;$script:cleanupClock=[Diagnostics.Stopwatch]::StartNew()
        $cleanup=@{attempted=$true;child_natural_exit=$false;hub_natural_exit=$false;error=''}
        try{
            if($null -ne $script:activeChildTicket){
                $activeUser=Assert-SpaceSyndicateOutputPath ([string]$script:activeChildTicket.UserDataRoot)
                if(-not $activeUser.StartsWith($profiles.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Cleanup refuses non-owned profile.'}
                if(-not $script:activeChildTicketPath){throw 'Exact owned child return ticket unavailable.'}
                Exit-Route @{user=$activeUser;ticket=$script:activeChildTicket;path=$script:activeChildTicketPath} 'failure-owned-child'
                $cleanup.child_natural_exit=$true
            }
            $surface=Query $hubUser 'Surface' @('_pending_route')
            if($surface.requested_properties._pending_route -eq ''){
                $close=Find-Node $hubUser $script:hubRowsPath 'HubCloseButton'
                $null=Click-Exit-Control $hubUser $close 'hub_close'
                $ended=Wait-Owned-Natural-Exit @{user=$hubUser;ticket=$hubTicket;path=$hubTicketPath} 'failed attempt normal Hub close'
                Assert-QA ($launcher.WaitForExit(1000) -and $launcher.ExitCode -eq 0) 'Failed attempt desktop CMD exits normally'
                $cleanup.hub_natural_exit=$true
            }
        }catch{$cleanup.error=$_.Exception.Message}
        finally {
            # Exit-Route can truthfully quit its child and then fail the unchanged
            # zero-log-error gate. Preserve that failure, independently attempt
            # the normal Hub close rather than leaving our test Hub resident.
            if(-not $cleanup.hub_natural_exit){
                $script:cleanupClock.Restart()
                try {
                    $surface=Query $hubUser 'Surface' @('_pending_route')
                    if($surface.requested_properties._pending_route -eq ''){
                        $close=Find-Node $hubUser $script:hubRowsPath 'HubCloseButton'
                        $null=Click-Exit-Control $hubUser $close 'hub_close'
                        $ended=Wait-Owned-Natural-Exit @{user=$hubUser;ticket=$hubTicket;path=$hubTicketPath} 'failed attempt independent normal Hub close' 8
                        $cleanup.hub_natural_exit=($launcher.WaitForExit(1000) -and $launcher.ExitCode -eq 0)
                    } else {
                        $cleanup.independent_hub_cleanup_error='Own child still active; Hub close correctly remains disabled.'
                    }
                } catch {
                    $cleanup.independent_hub_cleanup_error=$_.Exception.Message
                }
            }
        }
        $report.failure_normal_exit_cleanup=$cleanup;$script:cleanupMode=$false;$script:cleanupExitOnly=$false
    }
    $now=$clock.Elapsed.TotalSeconds;$script:phaseTimings.Add(@{phase=$script:phaseName;elapsed_seconds=[Math]::Round($now-$script:phaseStart,3)})
    $report.phase_timings=$script:phaseTimings.ToArray();$report.phase_budget_seconds=$script:phaseBudget
    $report.elapsed_seconds=[Math]::Round($clock.Elapsed.TotalSeconds,3);$report.finished_utc=[DateTime]::UtcNow.ToString('o')
    $report.game_profile_identity_proofs=$script:identityProofs.ToArray();$report.observer_failure_latched=[bool]$script:observerFailure;$report.observer_first_failure=$script:observerFailure
    $report.own_process_ids=$script:ownProcesses.ToArray();$report.check_count=$script:checks.Count;$report.failed_check_count=@($script:checks|Where-Object{-not $_.passed}).Count
    $report.independent_new_saved_file=$true;$report.old_save_rejection_test_in_this_driver=$false
    $report.whole_old_gameplay_regression_rerun=$false;$report.frontground_os_focus_verified=$false
    $report.own_snapshot_paths=@($script:cycleSnapshots|ForEach-Object{Join-Path $artifacts ('own-'+$_.stage+'.json')})
    Write-JsonExact $reportPath $report
    Write-Output ('V076_UNIFIED_PLAYTEST_SAVE_CYCLE_GUI|status='+$report.status+'|window='+$WindowSize+'|checks='+$script:checks.Count+'|report='+$reportPath)
    if($report.status -ne 'PASS'){Write-Error ('Preserved scoped failed actual GUI attempt: '+$report.failure) -ErrorAction Continue}
}
if($report.status -ne 'PASS'){exit 1}
exit 0
