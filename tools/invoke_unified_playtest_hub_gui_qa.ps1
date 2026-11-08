#requires -Version 7.4
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$EvidenceRoot,
    [Parameter(Mandatory)][string]$ValidationProfilesRoot,
    [Parameter(Mandatory)][ValidateSet('1280x800','1600x960')][string]$WindowSize,
    [string]$ProjectRoot = 'D:\ss-v076-generation9-platform-qualification-7a2e10c7-001',
    [string]$GodotPath,
    [ValidateRange(60,240)][int]$WallSeconds = 120
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$utf8 = [Text.UTF8Encoding]::new($false)
$project = [IO.Path]::GetFullPath($ProjectRoot)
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
$hubTicket = $null
$hubUser = ''
$hubTicketPath = Join-Path $artifacts 'hub-ticket.json'
$reportPath = Join-Path $artifacts 'hub-gui-report.json'
$report = [ordered]@{
    schema='v076.unified_playtest_hub_actual_gui_qa.v1'; status='RUNNING'; window=$WindowSize;
    command_source='actual Launch Local Playtest.cmd'; input='runtime bridge InputEventMouseButton only';
    fixtures_used=$false; gameplay_state_written=$false; progress_seeded=$false; uses_canonical_player_profile=$false;
    validates_whole_gameplay=$false; validates_save_load_operation=$false; performance_measured=$false;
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
# Runtime writes the single response file once. Do not deny its write access
# while polling; partial JSON remains a retryable read, never a replayed input.
function Read-RuntimeJsonShared([string]$Path) {
    $stream=[IO.FileStream]::new($Path,[IO.FileMode]::Open,[IO.FileAccess]::Read,([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
    $reader=$null
    try {
        $reader=[IO.StreamReader]::new($stream,[Text.UTF8Encoding]::new($false),$false)
        return ConvertFrom-Json -InputObject $reader.ReadToEnd() -AsHashtable
    } finally {
        if($null -ne $reader){$reader.Dispose()}else{$stream.Dispose()}
    }
}
function Wait-Json([string]$Path,[scriptblock]$Predicate,[string]$Name,[int]$Seconds=15) {
    $timer=[Diagnostics.Stopwatch]::StartNew()
    while ($timer.Elapsed.TotalSeconds -lt $Seconds) {
        Check-Budget
        if (Test-Path -LiteralPath $Path -PathType Leaf) {
            $value=$null
            try { $value=Read-RuntimeJsonShared $Path } catch { }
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
    $expectedProfile=@{hub='hub-playtest-selector';standard='local-playtest';economic_save='native-save-candidate-playtest';warehouse_practice='local-playtest';combat_feedback='local-playtest'}[$Route]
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
function Observe-Route([hashtable]$HubTicket,[string]$Route,[string]$ButtonName,[int]$RouteIndex) {
    $hubUser=[string]$HubTicket.UserDataRoot
    $hubSurface=Query $hubUser 'Surface' @('_pending_route')
    Assert-QA ($hubSurface.requested_properties._pending_route -eq '') "$Route hub initially ready"
    $hubTree=Query $hubUser $script:hubRowsPath @() -Children
    Assert-QA ($hubTree.tree_truncated -eq $false) "$Route hub controls query complete"
    $button=@(Flatten $hubTree.tree | Where-Object {$_.name -eq $ButtonName})
    Assert-QA ($button.Count -eq 1) "$Route route button discoverable"
    $scrollPath='Surface/SafeMargin/Surface/ContentMargin/Rows/HubRouteScroll'
    $null=Click-Control $hubUser ([string]$button[0].path) $scrollPath -CaptureName ('hub-select-'+$Route+'-'+$WindowSize)
    $ticketPath=Join-Path ([string]$HubTicket.evidence_root) ('route-{0:D4}-{1}.json' -f $RouteIndex,$Route)
    $ticket=Wait-Json $ticketPath {param($v) $v.state -eq 'started' -and [int]$v.process_id -gt 0} "$Route production start ticket"
    Assert-OwnedTicket $ticket $Route
    $script:activeChildTicket = $ticket
    Assert-QA ([double]$ticket.expected_write_gib -eq [double]$HubTicket.expected_write_gib) "$Route inherits exact declared write budget" @{hub=$HubTicket.expected_write_gib;child=$ticket.expected_write_gib}
    Assert-QA ([string]$ticket.renderer -eq [string]$HubTicket.renderer) "$Route inherits renderer exactly" @{hub=$HubTicket.renderer;child=$ticket.renderer}
    $hubKeys=@($HubTicket.execution_flags.Keys | Sort-Object)
    $childKeys=@($ticket.execution_flags.Keys | Sort-Object)
    $flagDifferences=[Collections.Generic.List[string]]::new()
    if ($childKeys.Count -ne 24) { $flagDifferences.Add('Child flag count is not 24.') }
    foreach ($key in $hubKeys) {
        if (-not $ticket.execution_flags.ContainsKey($key) -or [string]$ticket.execution_flags[$key] -ne [string]$HubTicket.execution_flags[$key]) { $flagDifferences.Add([string]$key) }
    }
    foreach ($key in $childKeys) { if (-not $HubTicket.execution_flags.ContainsKey($key)) { $flagDifferences.Add('Unexpected child flag: '+[string]$key) } }
    Assert-QA ($flagDifferences.Count -eq 0) "$Route preserves all 24 process-local execution flags" $flagDifferences.ToArray()
    $user=[string]$ticket.UserDataRoot
    $expected=@{standard='res://scenes/main.tscn';economic_save='res://scenes/candidates/V076NativeEconomicSaveMain.tscn';warehouse_practice='res://scenes/candidates/V076WarehouseFeedbackMain.tscn';combat_feedback='res://scenes/candidates/V076CombatFeedbackMain.tscn'}[$Route]
    Assert-QA ([string]$ticket.entry -eq $expected) "$Route exact scene launch argument" $ticket.entry
    $state=Wait-Json (Join-Path $user 'funplay_mcp_runtime_bridge.json') {param($v) $v.status -ne 'exit' -and $v.current_scene.scene_file_path -eq $expected} "$Route exact current scene"
    # Original Main keeps its canvas_items scale and aspect rules. Verify real
    # Window size separately; a scaled logical viewport is not a wrong size.
    $window=Query $user '/root' @('size','content_scale_size')
    Assert-QA ([int]$window.requested_properties.size.x -eq [int]$WindowSize.Split('x')[0] -and [int]$window.requested_properties.size.y -eq [int]$WindowSize.Split('x')[1]) "$Route physical window exact" $window.requested_properties.size
    $before=@(Known-Persistence $user)
    Assert-QA ($before.Count -eq 0) "$Route fresh profile has no progress/save"
    $overlay=Query $user $script:menuPath
    Assert-QA ($overlay.properties.visible -eq $true) "$Route original main menu visible"
    Capture $user ($Route+'-menu-'+$WindowSize)
    $routeRecord=[ordered]@{route=$Route;ticket=$ticketPath;process_id=$ticket.process_id;profile=$ticket.profile;UserDataRoot=$user;entry=$ticket.entry;physical_window=$window.requested_properties.size;logical_viewport=$state.viewport_size;known_persistence_before=$before;known_persistence_after=@();source_accepted=$null;returned=$false}
    if ($Route -eq 'economic_save') {
        $save=Query $user 'NativeRunSaveCandidate' @('_source','_operation')
        Assert-QA ($save.script_path -eq 'res://scripts/v076/save/v076_native_run_save_candidate_controller.gd') 'Save route retains exact qualified controller'
        Assert-QA ($save.requested_properties._source.accepted -eq $true) 'Save route source fingerprint accepted'
        $routeRecord.source_accepted=$true
        $status=Query $user 'NativeRunSaveCandidate/CanvasLayer/SavePanel/Margin/Rows/SaveStatusLabel'
        Assert-QA ([string]$status.properties.text -match '支持商品经济整局存读') 'Save candidate has readable scope instruction' $status.properties.text
        $footer=Query $user ($script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuContentScroll/MenuContentMargin/MenuContentBox/MenuRunSaveLabel')
        Assert-QA ([string]$footer.properties.text -match '经济候选支持同局存读' -and [string]$footer.properties.text -notmatch 'New Game Only|Continue') 'Candidate footer accurately distinguishes same-match economic Save'
        $header=Query $user ($script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuContentScroll/MenuContentMargin/MenuContentBox/MenuPreviewBox/MainMenuPlanetLobbyPanel/MainMenuPlanetLobbyMargin/MainMenuPlanetLobbyStack/MainMenuPlanetLobbyBody/MainMenuLobbyRightColumn/MainMenuLobbyTableLine')
        $panel=Query $user 'NativeRunSaveCandidate/CanvasLayer/SavePanel'
        $px=[double]$panel.properties.global_position.x;$py=[double]$panel.properties.global_position.y
        $hx=[double]$header.properties.global_position.x;$hy=[double]$header.properties.global_position.y
        $overlap=$px -lt ($hx+[double]$header.properties.size.x) -and ($px+[double]$panel.properties.size.x) -gt $hx -and $py -lt ($hy+[double]$header.properties.size.y) -and ($py+[double]$panel.properties.size.y) -gt $hy
        Assert-QA (-not $overlap) 'Save panel no longer overlaps normal menu heading'
        Assert-QA (($py+[double]$panel.properties.size.y) -le [double]$state.viewport_size.y) 'Save panel stays within logical viewport'
        $load=Query $user 'NativeRunSaveCandidate/CanvasLayer/SavePanel/Margin/Rows/Buttons/LoadCandidateButton' @('disabled')
        Assert-QA ($load.requested_properties.disabled -eq $true) 'Fresh save candidate correctly prevents loading absent save'
    }
    if ($Route -eq 'warehouse_practice') {
        $chapterButton=Menu-Button $user '教学章节'
        $null=Click-Control $user $chapterButton $script:menuScrollPath
        $selectorPath='V076ChapterCoordinator/ChapterLayer/ChapterSelectionPanel'
        $selector=$null
        $wait=[Diagnostics.Stopwatch]::StartNew()
        while ($wait.Elapsed.TotalSeconds -lt 15) {
            $selector=Query $user $selectorPath @('_projection','_buttons_by_id','_variant_buttons_by_id') -Children
            if ($selector.properties.visible -eq $true) { break }
            Start-Sleep -Milliseconds 100
        }
        Assert-QA ($selector.properties.visible -eq $true) 'Warehouse normal tutorial selector reached'
        $projection=$selector.requested_properties._projection
        $chapters=@($projection.chapters)
        Assert-QA ($chapters.Count -eq 5) 'Warehouse selector shows existing five chapters'
        Assert-QA ($chapters[0].unlocked -eq $true -and $chapters[0].completed -eq $false) 'First chapter naturally available and uncompleted'
        Assert-QA ($chapters[1].unlocked -eq $false -and [string]$chapters[1].lock_reason -match '第一章|第1章|一章') 'Second chapter honestly explains first-chapter prerequisite' $chapters[1].lock_reason
        $firstRef=$selector.requested_properties._buttons_by_id[[string]$chapters[0].chapter_id]
        $secondRef=$selector.requested_properties._buttons_by_id[[string]$chapters[1].chapter_id]
        $first=Query $user ([string]$firstRef.path) @('disabled')
        $second=Query $user ([string]$secondRef.path) @('disabled','tooltip_text')
        Assert-QA ($first.requested_properties.disabled -eq $false) 'Reachable first-chapter start enabled'
        Assert-QA ($second.requested_properties.disabled -eq $true) 'Fresh profile second-chapter start stays locked'
        $warehouseRef=$selector.requested_properties._variant_buttons_by_id['warehouse_pressure_v1']
        $warehouseButton=Query $user ([string]$warehouseRef.path) @('disabled','tooltip_text')
        Assert-QA ($warehouseButton.requested_properties.disabled -eq $true -and [string]$warehouseButton.requested_properties.tooltip_text -match '第一章|第1章|一章') 'Warehouse practice honestly remains locked until earned prerequisite'
        Capture $user ('warehouse-first-chapter-'+$WindowSize)
        # Show the actual locked practice card with normal scrolling, without
        # clicking disabled Start or seeding any completion/progress file.
        $null=Click-Control $user ([string]$warehouseRef.path) ($selectorPath+'/SafeMargin/Surface/ContentMargin/Rows/ChapterScroll') -AllowDisabled -NoClick -CaptureName ('warehouse-locked-practice-'+$WindowSize)
        $close=@(Flatten $selector.tree | Where-Object {$_.name -eq 'ChapterCloseButton'})
        Assert-QA ($close.Count -eq 1) 'Tutorial return button discoverable'
        $null=Click-Control $user ([string]$close[0].path)
        $overlay=Query $user $script:menuPath
        Assert-QA ($overlay.properties.visible -eq $true) 'Tutorial returns to original warehouse main menu'
    }

    if ($Route -eq 'combat_feedback') {
        $menuOwner=Query $user 'CommercialMenuLifecycleApplicationFlowController'
        $screenOwner=Query $user 'V075GameScreen'
        Assert-QA ($menuOwner.script_path -eq 'res://scripts/ui/v076/v076_combat_feedback_menu_candidate.gd') 'Combat menu has candidate identity owner'
        Assert-QA ($screenOwner.script_path -eq 'res://scripts/ui/v076/v076_combat_feedback_screen_candidate.gd') 'Combat screen has candidate identity owner'
        $heading=Query $user ($script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuContentScroll/MenuContentMargin/MenuContentBox/MenuPreviewBox/MainMenuPlanetLobbyPanel/MainMenuPlanetLobbyMargin/MainMenuPlanetLobbyStack/MainMenuPlanetLobbyHeader/MainMenuLobbyTitle')
        Assert-QA ([string]$heading.properties.text -eq '太空辛迪加 · 战斗反馈') 'Combat candidate is visibly named'
        $footer=Query $user ($script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuContentScroll/MenuContentMargin/MenuContentBox/MenuRunSaveLabel')
        Assert-QA ([string]$footer.properties.text -match '章节完成进度自动保存' -and [string]$footer.properties.text -match '本局不支持中途存档') 'Combat save scope excludes economic mid-match save'
        $chapterButton=Menu-Button $user '教学章节'
        $null=Click-Control $user $chapterButton $script:menuScrollPath
        $selectorPath='V076ChapterCoordinator/ChapterLayer/ChapterSelectionPanel'
        $selector=$null
        $wait=[Diagnostics.Stopwatch]::StartNew()
        while ($wait.Elapsed.TotalSeconds -lt 15) {
            $selector=Query $user $selectorPath @('_projection','_buttons_by_id') -Children
            if ($selector.properties.visible -eq $true) { break }
            Start-Sleep -Milliseconds 100
        }
        Assert-QA ($selector.properties.visible -eq $true) 'Combat tutorial reached by real menu button'
        $chapters=@($selector.requested_properties._projection.chapters)
        $fourth=@($chapters | Where-Object {$_.chapter_id -eq 'chapter.04.first_military_assault'})
        Assert-QA ($fourth.Count -eq 1 -and $fourth[0].unlocked -eq $false -and $fourth[0].completed -eq $false) 'Fresh Combat fourth chapter honestly locked'
        $ref=$selector.requested_properties._buttons_by_id['chapter.04.first_military_assault']
        $button=Query $user ([string]$ref.path) @('disabled','tooltip_text')
        Assert-QA ($button.requested_properties.disabled -eq $true -and [string]$button.requested_properties.tooltip_text -match '第三章|第3章|三章') 'Fourth chapter requires earned third chapter'
        $null=Click-Control $user ([string]$ref.path) ($selectorPath+'/SafeMargin/Surface/ContentMargin/Rows/ChapterScroll') -AllowDisabled -NoClick -CaptureName ('combat-locked-fourth-'+$WindowSize)
        $close=@(Flatten $selector.tree | Where-Object {$_.name -eq 'ChapterCloseButton'})
        Assert-QA ($close.Count -eq 1) 'Combat tutorial return button visible'
        $null=Click-Control $user ([string]$close[0].path)
        $routeRecord.fresh_fourth_locked=$true
        $routeRecord.candidate_identity_verified=$true
        $routeRecord.save_scope_verified=$true
    }
    $quit=Menu-Button $user '退出游戏'
    $null=Click-Control $user $quit $script:menuScrollPath
    $returned=Wait-Json $ticketPath {param($v) $v.state -eq 'returned'} "$Route returned launch ticket"
    Assert-QA ([int]$returned.exit_code -eq 0) "$Route exited through original menu successfully" $returned.exit_code
    $script:activeChildTicket=$null
    $routeRecord.known_persistence_after=@(Known-Persistence $user)
    Assert-QA ($routeRecord.known_persistence_after.Count -eq 0) "$Route exiting/menu did not write progress or save"
    $wait=[Diagnostics.Stopwatch]::StartNew()
    do {
        $hubSurface=Query $hubUser 'Surface' @('_pending_route')
        if ($hubSurface.requested_properties._pending_route -eq '' -and $hubSurface.properties.visible -eq $true) { break }
        Start-Sleep -Milliseconds 100
    } while ($wait.Elapsed.TotalSeconds -lt 15)
    Assert-QA ($hubSurface.requested_properties._pending_route -eq '' -and $hubSurface.properties.visible -eq $true) "$Route returns to unified selector"
    $status=Query $hubUser 'Surface/SafeMargin/Surface/ContentMargin/Rows/HubStatus'
    $routeRecord.returned=$true
    $routeRecord.return_message=$status.properties.text
    $routeRecord.launch_log=[string]$ticket.log
    if (Test-Path -LiteralPath ([string]$ticket.log) -PathType Leaf) {
        $errorLines=@(Get-Content -LiteralPath ([string]$ticket.log) -Encoding UTF8 | Where-Object {$_ -match 'SCRIPT ERROR|Parse Error|^ERROR:'})
        Assert-QA ($errorLines.Count -eq 0) "$Route engine has no parse/script errors" $errorLines
    }
    $script:routes.Add($routeRecord)
    Capture $hubUser ('hub-return-'+$Route+'-'+$WindowSize)
}

$script:menuPath='V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay'
$script:menuScrollPath=$script:menuPath+'/MenuSurfacePanel/MenuShellMargin/MenuShell/MenuContentScroll'
$script:hubRowsPath='Surface/SafeMargin/Surface/ContentMargin/Rows'
$launcher=$null
try {
    $cmd=Join-Path $project 'Launch Local Playtest.cmd'
    Assert-QA (Test-Path -LiteralPath $cmd -PathType Leaf) 'Actual desktop-target CMD exists'
    foreach ($value in @($cmd,$hubTicketPath,$profiles,$GodotPath)) { if ($value.Contains('"') -or $value.Contains("`n") -or $value.Contains("`r") -or $value.Contains('%')) { throw 'Unsafe command argument rejected.' } }
    $cmdText='call "'+$cmd+'" -Route hub -ReturnTicket "'+$hubTicketPath+'" -WindowMode Hidden -WindowSize '+$WindowSize+' -ValidationProfilesRoot "'+$profiles+'" -ExpectedWriteGiB 0.25 -WaitForExit'
    if ($GodotPath) { $cmdText+=' -GodotPath "'+$GodotPath+'"' }
    $launcher=Start-Process -FilePath $env:ComSpec -WorkingDirectory $project -ArgumentList @('/d','/s','/c',$cmdText) -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $artifacts 'cmd-stdout.txt') -RedirectStandardError (Join-Path $artifacts 'cmd-stderr.txt')
    $script:ownProcesses.Add($launcher.Id)
    $hubTicket=Wait-Json $hubTicketPath {param($v) $v.state -eq 'started' -and [int]$v.process_id -gt 0} 'actual CMD hub launch ticket'
    Assert-OwnedTicket $hubTicket 'hub'
    Assert-QA ($hubTicket.entry -eq 'res://scenes/candidates/V076PlaytestHub.tscn') 'Hub exact composition entry'
    Assert-QA ([double]$hubTicket.expected_write_gib -eq 0.25) 'Hub uses declared small-task write budget' $hubTicket.expected_write_gib
    Assert-QA ($hubTicket.execution_flags -is [hashtable] -and $hubTicket.execution_flags.Count -eq 24) 'Hub publishes exactly 24 guarded process-local execution flags'
    $hubUser=[string]$hubTicket.UserDataRoot
    # Bridge may publish current_scene during Ready, before Hub's own _fit_hub
    # finishes. Wait for that normal layout instead of accepting its first frame.
    $state=Wait-Json (Join-Path $hubUser 'funplay_mcp_runtime_bridge.json') {param($v) $v.status -ne 'exit' -and $v.current_scene.scene_file_path -eq 'res://scenes/candidates/V076PlaytestHub.tscn' -and [int]$v.viewport_size.x -eq [int]$WindowSize.Split('x')[0] -and [int]$v.viewport_size.y -eq [int]$WindowSize.Split('x')[1]} 'hub real scene and own fitted viewport ready'
    Assert-QA ([int]$state.viewport_size.x -eq [int]$WindowSize.Split('x')[0] -and [int]$state.viewport_size.y -eq [int]$WindowSize.Split('x')[1]) 'Hub logical viewport exact' $state.viewport_size
    $hubWindow=Query $hubUser '/root' @('size','content_scale_size')
    Assert-QA ([int]$hubWindow.requested_properties.size.x -eq [int]$WindowSize.Split('x')[0] -and [int]$hubWindow.requested_properties.size.y -eq [int]$WindowSize.Split('x')[1]) 'Hub physical window exact' $hubWindow.requested_properties.size
    $hub=Query $hubUser $script:hubRowsPath @() -Children
    Assert-QA ($hub.tree_truncated -eq $false) 'Hub scene query complete'
    $texts=@(Flatten $hub.tree | Where-Object {$_.type -eq 'Label'} | ForEach-Object {[string]$_.properties.text}) -join "`n"
    Assert-QA ($texts -match '原标准试玩' -and $texts -match '可续档商品经济' -and $texts -match '错峰仓储练习') 'Original player routes visibly distinguished'
    Assert-QA ($texts -match '不支持中途存档' -and $texts -match '第一章通关' -and $texts -match '存档不可跨入口混用') 'Scope and earned unlock limitations clearly displayed'
    Assert-QA ($texts -match '战斗反馈' -and $texts -match '完成前三章' -and $texts -match '不支持中途存档') 'Combat entry and prerequisite/save boundaries are visible'
    Capture $hubUser ('hub-initial-'+$WindowSize)
    Observe-Route $hubTicket 'standard' 'StandardRouteButton' 1
    Observe-Route $hubTicket 'combat_feedback' 'CombatFeedbackRouteButton' 2
    Observe-Route $hubTicket 'economic_save' 'EconomicSaveRouteButton' 3
    Observe-Route $hubTicket 'warehouse_practice' 'WarehouseRouteButton' 4
    $hub=Query $hubUser $script:hubRowsPath @() -Children
    $close=@(Flatten $hub.tree | Where-Object {$_.name -eq 'HubCloseButton'})
    Assert-QA ($close.Count -eq 1) 'Hub exit button discoverable'
    $null=Click-Control $hubUser ([string]$close[0].path)
    $returned=Wait-Json $hubTicketPath {param($v) $v.state -eq 'returned'} 'hub normal exit ticket'
    Assert-QA ([int]$returned.exit_code -eq 0) 'Hub closes normally' $returned.exit_code
    Assert-QA ($launcher.WaitForExit(15000)) 'Actual CMD launcher finishes after hub exit'
    Assert-QA ($launcher.ExitCode -eq 0) 'Actual desktop-target CMD exits successfully' $launcher.ExitCode
    $hubErrors=@(Get-Content -LiteralPath ([string]$hubTicket.log) -Encoding UTF8 | Where-Object {$_ -match '^ERROR:|SCRIPT ERROR|Parse Error'})
    Assert-QA ($hubErrors.Count -eq 0) 'Hub log has no runtime errors including root-window visibility' $hubErrors
    $report.status='PASS'
} catch {
    $report.status='FAIL'
    $report.failure=$_.Exception.Message
    $report.failure_trace=[string]$_.ScriptStackTrace
} finally {
    if ($report.status -ne 'PASS' -and $null -ne $hubTicket -and $hubUser) {
        # Only our fresh validation profiles and correlated production tickets
        # are eligible. Never send OS input or terminate another process.
        $cleanup=[ordered]@{attempted=$true;child_menu_exit=$false;hub_menu_exit=$false;error=''}
        $script:cleanupMode=$true
        $script:cleanupClock=[Diagnostics.Stopwatch]::StartNew()
        try {
            $active=$script:activeChildTicket
            if ($null -eq $active -and (Test-Path -LiteralPath ([string]$hubTicket.evidence_root))) {
                $candidates=@(Get-ChildItem -LiteralPath ([string]$hubTicket.evidence_root) -File -Filter 'route-????-*.json' | Sort-Object Name)
                if ($candidates.Count -gt 0) {
                    $candidate=ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($candidates[-1].FullName,$utf8)) -AsHashtable
                    if ($candidate.state -eq 'started') { $active=$candidate }
                }
            }
            if ($null -ne $active -and $active.state -eq 'started') {
                $activeUser=Assert-SpaceSyndicateOutputPath ([string]$active.UserDataRoot)
                if (-not $activeUser.StartsWith($profiles.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)) { throw 'Cleanup refuses a child outside this fresh validation profile.' }
                $quit=Menu-Button $activeUser '退出游戏'
                $null=Click-Control $activeUser $quit $script:menuScrollPath
                $cleanup.child_menu_exit=$true
            }
            do {
                $surface=Query $hubUser 'Surface' @('_pending_route')
                if ($surface.requested_properties._pending_route -eq '') { break }
                Start-Sleep -Milliseconds 100
            } while ($script:cleanupClock.Elapsed.TotalSeconds -lt 5)
            if ($surface.requested_properties._pending_route -ne '') { throw 'Own child has not yet returned; Hub close remains correctly disabled.' }
            $rows=Query $hubUser $script:hubRowsPath @() -Children
            $close=@(Flatten $rows.tree | Where-Object {$_.name -eq 'HubCloseButton'})
            if ($close.Count -ne 1) { throw 'Normal Hub close control unavailable.' }
            $null=Click-Control $hubUser ([string]$close[0].path)
            $cleanup.hub_menu_exit=$true
        } catch {
            $cleanup.error=$_.Exception.Message
        } finally {
            $cleanup.elapsed_seconds=[Math]::Round($script:cleanupClock.Elapsed.TotalSeconds,3)
            $report.failure_normal_exit_cleanup=$cleanup
            $script:cleanupMode=$false
        }
    }
    $report.elapsed_seconds=[Math]::Round($clock.Elapsed.TotalSeconds,3)
    $report.finished_utc=[DateTime]::UtcNow.ToString('o')
    $report.own_process_ids=$script:ownProcesses.ToArray()
    $report.check_count=$script:checks.Count
    $report.failed_check_count=@($script:checks | Where-Object {-not $_.passed}).Count
    Write-JsonExact $reportPath $report
    Write-Output ('V076_UNIFIED_PLAYTEST_HUB_GUI|status='+$report.status+'|window='+$WindowSize+'|checks='+$script:checks.Count+'|report='+$reportPath)
    if ($report.status -ne 'PASS') { Write-Error ('Preserved failed UI attempt: '+$report.failure) -ErrorAction Continue }
}
if ($report.status -ne 'PASS') { exit 1 }
exit 0
