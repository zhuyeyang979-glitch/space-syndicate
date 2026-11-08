#requires -Version 7.4
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$OffRoot,
    [Parameter(Mandatory)][string]$OnRoot,
    [Parameter(Mandatory)][string]$ExpectedSourceBindingsJson,
    [Parameter(Mandatory)][ValidatePattern('\A[0-9a-f]{64}\z')][string]$ExpectedSourceBindingsSha256
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script:TotalReadBytes = 0L
$MaxArtifactBytes = 268435456L
$MaxPairBytes = 545259520L
$MaxJsonBytes = 8388608L
$MaxEvents = 1000000
$EvidenceBase = 'E:\SpaceSyndicateData\evidence\ae850e00e6a28132'
$CaseBase = 'E:\SpaceSyndicateData\evidence\ae850e00e6a28132\formal-entry-successor-execution-20261018-001\fee-flow-closure-static-preparation-20261018-001\actual-run-003'
$Utf8 = [Text.UTF8Encoding]::new($false, $true)
$EventNames = @('complete-ordered-events.bin', 'native-ordered-events.bin', 'transport-events.bin')
$StrictNames = @('authority-pre.bin', 'authority-post.bin', 'input-tape.bin', 'commands-setup.bin',
    'clock-pre.bin', 'clock-post.bin', 'finish-intent.bin')
$SourcePaths = @(
    'res://scripts/v075_runtime/v075_runtime_owner.gd',
    'res://scripts/v075_runtime/v075_application_flow.gd',
    'res://scripts/presentation/v076_manual_macro_boundary_continuation.gd',
    'res://scripts/presentation/v076_batch_combat_maintenance_pending.gd',
    'res://scenes/runtime/V075RuntimeComposition.tscn',
    'res://tests/fixtures/v076_screen_steps_native_authority_capture.gd',
    'res://scripts/v073_runtime/v073_sample_runtime_owner.gd',
    'res://scripts/v076/simulation/v076_deterministic_kernel.gd',
    'res://scenes/tools/V076ManualMacroFlowPublicationBench.tscn',
    'res://tests/v076_manual_macro_flow_publication_contract_test.gd')
$Channels = @('projection_changed','receipt_ready','owner_private_receipt_ready',
    'deck_lifecycle_presentation_receipt_ready','track_presentation_receipt_ready',
    'public_resolution_ready','final_settlement_presented','runtime_fault_presented',
    'pacing_state_changed','playtest_observation_ready','combat_presentation_cue_ready')

function Need([bool]$Condition, [string]$Label) {
    if (-not $Condition) { throw [IO.InvalidDataException]::new($Label) }
}
function Hash-Bytes([byte[]]$Bytes) {
    return [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($Bytes)).ToLowerInvariant()
}
function Equal-Bytes([byte[]]$Left, [byte[]]$Right) {
    return [Linq.Enumerable]::SequenceEqual[byte]($Left, $Right)
}
function First-ByteDifference([byte[]]$Left, [byte[]]$Right) {
    for ($i = 0; $i -lt [Math]::Min($Left.Length, $Right.Length); $i++) {
        if ($Left[$i] -ne $Right[$i]) { return $i }
    }
    if ($Left.Length -ne $Right.Length) { return [Math]::Min($Left.Length, $Right.Length) }
    return -1
}
function Need-Closed($Value, [string[]]$Keys, [string]$Label) {
    Need ($Value -is [Collections.IDictionary]) ($Label + ': object required')
    Need ($Value.psbase.Count -eq $Keys.Count) ($Label + ': closed key count')
    $actualKeys = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($actual in $Value.psbase.Keys) { Need ($actual -is [string] -and $actualKeys.Add($actual)) ($Label + ': unique string key') }
    foreach ($key in $Keys) { Need ($actualKeys.Contains($key)) ($Label + ': missing exact key ' + $key) }
}
function Need-Integer($Value, [long]$Minimum, [long]$Maximum, [string]$Label) {
    Need (($Value -is [int] -or $Value -is [long]) -and $Value -ge $Minimum -and $Value -le $Maximum) ($Label + ': exact integer bounds')
}
function Need-Sha($Value, [string]$Label) {
    Need ($Value -is [string] -and [regex]::IsMatch($Value, '\A[0-9a-f]{64}\z')) ($Label + ': lowercase SHA256')
}
function Need-Array($Value, [string]$Label) {
    Need ($Value -is [array]) ($Label + ': JSON array required')
}
function Need-Boolean($Value, [bool]$Expected, [string]$Label) {
    Need ($Value -is [bool] -and $Value -eq $Expected) ($Label + ': exact boolean required')
}
function Assert-NoReparse([string]$Absolute) {
    $cursor = $Absolute
    while (-not [string]::IsNullOrEmpty($cursor)) {
        $attributes = [IO.File]::GetAttributes($cursor)
        Need (($attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0) ('reparse ancestor rejected: ' + $cursor)
        $parent = [IO.Directory]::GetParent($cursor)
        if ($null -eq $parent) { break }
        $cursor = $parent.FullName
    }
}
function Guard-Existing([string]$Path, [bool]$Directory) {
    Need ($IsWindows -and [IO.Path]::IsPathFullyQualified($Path)) 'Windows absolute E evidence path required'
    $full = [IO.Path]::GetFullPath($Path)
    Need ($full.StartsWith($EvidenceBase + '\', [StringComparison]::OrdinalIgnoreCase)) 'path outside exact project E evidence base'
    Assert-NoReparse $full
    Need ($(if ($Directory) { [IO.Directory]::Exists($full) } else { [IO.File]::Exists($full) })) 'evidence path kind mismatch'
    return $full
}
function Read-ByteFile([string]$Path) {
    $full = Guard-Existing $Path $false
    $stream = [IO.File]::Open($full, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
    try {
        $size = $stream.Length
        Need ($size -ge 0 -and $size -le $MaxArtifactBytes) 'artifact byte bound'
        Need ($script:TotalReadBytes + $size -le $MaxPairBytes) 'pair evidence byte budget'
        $bytes = [byte[]]::new([int]$size)
        $stream.ReadExactly($bytes, 0, $bytes.Length)
        Need ($stream.ReadByte() -eq -1 -and $stream.Length -eq $size) 'complete immutable file read'
        $script:TotalReadBytes += $size
    } finally { $stream.Dispose() }
    Assert-NoReparse $full
    return ,$bytes
}
function Inspect-JsonElement([Text.Json.JsonElement]$Element) {
    if ($Element.ValueKind -eq [Text.Json.JsonValueKind]::Object) {
        $names = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($property in $Element.EnumerateObject()) {
            Need ($names.Add($property.Name)) ('duplicate JSON key: ' + $property.Name)
            Inspect-JsonElement $property.Value
        }
    } elseif ($Element.ValueKind -eq [Text.Json.JsonValueKind]::Array) {
        foreach ($item in $Element.EnumerateArray()) { Inspect-JsonElement $item }
    }
}
function Read-StrictJson([byte[]]$Bytes, [string]$Label) {
    Need ($Bytes.Length -gt 0 -and $Bytes.Length -le $MaxJsonBytes) ($Label + ': JSON size')
    $text = $Utf8.GetString($Bytes)
    Need (Equal-Bytes $Bytes $Utf8.GetBytes($text)) ($Label + ': UTF8 roundtrip')
    $options = [Text.Json.JsonDocumentOptions]::new()
    $options.AllowTrailingCommas = $false
    $options.CommentHandling = [Text.Json.JsonCommentHandling]::Disallow
    $options.MaxDepth = 64
    $document = [Text.Json.JsonDocument]::Parse($text, $options)
    try {
        Need ($document.RootElement.ValueKind -eq [Text.Json.JsonValueKind]::Object) ($Label + ': root object required')
        Inspect-JsonElement $document.RootElement
    } finally { $document.Dispose() }
    return ConvertFrom-Json -InputObject $text -AsHashtable -Depth 64
}
function Read-U32([byte[]]$Bytes, [ref]$Offset, [string]$Label) {
    Need ($Offset.Value -ge 0 -and $Offset.Value -le $Bytes.Length - 4) ($Label + ': truncated uint32')
    $value = [BitConverter]::ToUInt32($Bytes, [int]$Offset.Value)
    $Offset.Value += 4
    return $value
}
function Read-EventEnvelope([byte[]]$Bytes, [string]$Label) {
    Need ([BitConverter]::IsLittleEndian) 'little endian host required'
    Need ($Bytes.Length -ge 8 -and $Bytes.Length % 4 -eq 0) ($Label + ': outer size/alignment')
    $offset = 0
    $header = Read-U32 $Bytes ([ref]$offset) $Label
    Need ($header -eq 28) ($Label + ': exact untyped Array header 28 required; typed/unknown rejected')
    $count = Read-U32 $Bytes ([ref]$offset) $Label
    Need ($count -lt 2147483648L -and $count -le $MaxEvents -and $count -le [Math]::Floor(($Bytes.Length - 8) / 8)) ($Label + ': count/shared-bit/bounds')
    $items = [Collections.Generic.List[byte[]]]::new()
    for ($index = 0; $index -lt $count; $index++) {
        $header = Read-U32 $Bytes ([ref]$offset) $Label
        Need ($header -eq 29) ($Label + ': exact PackedByteArray header 29 required at ' + $index)
        $size = Read-U32 $Bytes ([ref]$offset) $Label
        Need ($size -lt 2147483648L) ($Label + ': signed payload size')
        $padding = (4 - ($size % 4)) % 4
        Need ($size + $padding -le $Bytes.Length - $offset) ($Label + ': payload/padding bounds')
        $inner = [byte[]]::new([int]$size)
        [Array]::Copy($Bytes, $offset, $inner, 0, [int]$size)
        $offset += [int]$size
        for ($pad = 0; $pad -lt $padding; $pad++) {
            Need ($Bytes[$offset + $pad] -eq 0) ($Label + ': canonical zero padding')
        }
        $offset += [int]$padding
        $items.Add($inner)
    }
    Need ($offset -eq $Bytes.Length) ($Label + ': trailing bytes rejected')
    return [pscustomobject]@{ Items = $items; Count = [int]$count }
}


function Equal-Value($Left, $Right) {
    if ($null -eq $Left -or $null -eq $Right) { return $null -eq $Left -and $null -eq $Right }
    if ($Left -is [Collections.IDictionary] -or $Right -is [Collections.IDictionary]) {
        if ($Left -isnot [Collections.IDictionary] -or $Right -isnot [Collections.IDictionary] -or $Left.psbase.Count -ne $Right.psbase.Count) { return $false }
        $rightKeys = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($key in $Right.psbase.Keys) { $null = $rightKeys.Add([string]$key) }
        foreach ($key in $Left.psbase.Keys) {
            if (-not $rightKeys.Contains([string]$key) -or -not (Equal-Value $Left[$key] $Right[$key])) { return $false }
        }
        return $true
    }
    if ($Left -is [array] -or $Right -is [array]) {
        if ($Left -isnot [array] -or $Right -isnot [array] -or $Left.Count -ne $Right.Count) { return $false }
        for ($i = 0; $i -lt $Left.Count; $i++) { if (-not (Equal-Value $Left[$i] $Right[$i])) { return $false } }
        return $true
    }
    return $Left.GetType() -eq $Right.GetType() -and [object]::Equals($Left, $Right)
}
function Need-Clock($Clock, [string]$Label) {
    Need-Array $Clock $Label
    Need ($Clock.Count -eq 4) ($Label + ': all four original clock values required')
    foreach ($value in $Clock) { Need-Integer $value ([long]::MinValue) ([long]::MaxValue) $Label }
}
function Need-ArtifactReference($Record, $Files, [string]$Root, [string]$Label) {
    Need-Closed $Record @('path','sha256','bytes') $Label
    Need-Sha $Record.sha256 $Label
    Need-Integer $Record.bytes 1 $MaxArtifactBytes $Label
    $path = Guard-Existing ([string]$Record.path) $false
    Need ([IO.Path]::GetDirectoryName($path) -ceq $Root) ($Label + ': immediate case-root file required')
    $name = [IO.Path]::GetFileName($path)
    Need ($Files.Contains($name)) ($Label + ': file not in closed catalogue')
    Need ($Record.sha256 -ceq $Files[$name].sha256 -and $Record.bytes -eq $Files[$name].bytes) ($Label + ': exact catalogue file binding')
    return $name
}
function Need-Witness($Witness, $Catalogue, [string]$Role, [string]$Actor, [string]$Label) {
    Need-Closed $Witness @('role','actor_id','prefix_valid','initialized_actor_ids','source_stack','phase','batch','clock') $Label
    Need ($Witness.role -ceq $Role -and $Witness.actor_id -ceq $Actor) ($Label + ': actual role and actor witness')
    Need-Boolean $Witness.prefix_valid $true ($Label + ': actual initialized-prefix gate')
    Need-Array $Witness.initialized_actor_ids ($Label + ': initialized actors')
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($id in $Witness.initialized_actor_ids) {
        Need ($id -is [string] -and $Catalogue.player_ids -ccontains $id -and $seen.Add($id)) ($Label + ': real unique initialized actor IDs')
    }
    Need-Array $Witness.source_stack ($Label + ': source stack')
    Need ($Witness.source_stack.Count -gt 0) ($Label + ': actual source stack required')
    foreach ($frame in $Witness.source_stack) {
        Need-Closed $frame @('source','function','line') ($Label + ': stack frame')
        Need ($frame.source -is [string] -and $frame.source.StartsWith('res://', [StringComparison]::Ordinal) -and
              $frame.function -is [string] -and $frame.function.Length -gt 0) ($Label + ': scoped actual script frame')
        Need-Integer $frame.line 0 ([int]::MaxValue) ($Label + ': stack line')
    }
    Need ($Role -cin @('base_actor','base_finish','owner_finish')) ($Label + ': original supported producer role')
    Need ($Witness.phase -ceq 'submission') ($Label + ': original submission phase')
    Need ($Witness.initialized_actor_ids.Count -gt 0 -and $Witness.initialized_actor_ids.Count -le 4) ($Label + ': actual nonempty bounded initialized prefix')
    for ($i = 0; $i -lt $Witness.initialized_actor_ids.Count; $i++) {
        Need ($Witness.initialized_actor_ids[$i] -ceq $Catalogue.player_ids[$i]) ($Label + ': exact actual player-order prefix')
    }
    $source = 'res://scripts/v073_runtime/v073_sample_runtime_owner.gd'
    $function = '_v076_begin_batch_base_actor'
    if ($Role -ceq 'base_actor') {
        Need ($Catalogue.ai_actor_ids -ccontains $Actor -and $Actor -ceq $Witness.initialized_actor_ids[-1]) ($Label + ': actual AI actor is initialized prefix tail')
    } else {
        Need ($Actor -ceq '' -and $Witness.initialized_actor_ids.Count -eq 4) ($Label + ': full four-seat finish prefix')
        if ($Role -ceq 'base_finish') { $function = '_v076_begin_batch_base_finish' }
        else { $source = 'res://scripts/v075_runtime/v075_runtime_owner.gd'; $function = '_v076_begin_batch_owner_finish' }
    }
    $matchingFrames = @($Witness.source_stack | Where-Object { $_.source -ceq $source -and $_.function -ceq $function })
    Need ($matchingFrames.Count -gt 0) ($Label + ': actual original producer source/function in stack')
    Need-Integer $Witness.batch 0 ([int]::MaxValue) ($Label + ': original batch')
    Need-Clock $Witness.clock ($Label + ': clock')
}
function Need-Transport($Transport, [string]$Label) {
    Need-Closed $Transport @('buffered','pending','authority_committed','accepted') $Label
    foreach ($name in @('buffered','pending','authority_committed','accepted')) {
        $flag = $Transport[$name]
        Need-Closed $flag @('present','type','value') ($Label + ': ' + $name)
        if ($name -ceq 'accepted') {
            Need-Boolean $flag.present $false ($Label + ': accepted key must be absent')
            Need ($flag.type -is [long] -or $flag.type -is [int]) ($Label + ': absent accepted type')
            Need ($flag.type -eq 0 -and $null -eq $flag.value) ($Label + ': absent accepted retains NIL/null')
        } else {
            Need-Boolean $flag.present $true ($Label + ': ' + $name + ' present')
            Need-Integer $flag.type 1 1 ($Label + ': Godot BOOL type')
            Need-Boolean $flag.value ($name -cne 'authority_committed') ($Label + ': ' + $name + ' value')
        }
    }
}
function Need-Row($Row, [int]$Index, [string]$Class, [int]$Ordinal, [byte[]]$Raw, [string]$Label) {
    Need-Closed $Row @('index','stream_index','channel','dto_type','raw_inner_sha256','raw_inner_bytes','classification','transport','current_stage','clock','projection_index') $Label
    Need-Integer $Row.index 0 $MaxEvents ($Label + ': complete index')
    Need-Integer $Row.stream_index 0 $MaxEvents ($Label + ': stream index')
    Need ($Row.index -eq $Index -and $Row.stream_index -eq $Ordinal -and $Row.classification -ceq $Class) ($Label + ': exact ordered classification binding')
    Need ($Row.channel -is [string] -and $Channels -ccontains $Row.channel) ($Label + ': original channel')
    Need-Integer $Row.dto_type 27 27 ($Label + ': original Dictionary DTO type')
    Need-Sha $Row.raw_inner_sha256 $Label
    Need-Integer $Row.raw_inner_bytes 0 $MaxArtifactBytes $Label
    Need ($Row.raw_inner_bytes -eq $Raw.Length -and $Row.raw_inner_sha256 -ceq (Hash-Bytes $Raw)) ($Label + ': complete opaque inner bytes')
    Need ($Row.current_stage -is [string]) ($Label + ': actual recorded stage')
    Need-Clock $Row.clock ($Label + ': actual clock')
    Need-Integer $Row.projection_index -1 4 ($Label + ': projection index')
    if ($Class -ceq 'transport') {
        Need ($Row.channel -ceq 'receipt_ready' -and $Row.projection_index -eq -1) ($Label + ': original receipt-only transport classification')
        Need-Transport $Row.transport ($Label + ': transport flags')
    } else {
        Need-Closed $Row.transport @() ($Label + ': native has no transport descriptor')
        Need (($Row.channel -ceq 'projection_changed') -eq ($Row.projection_index -ge 0)) ($Label + ': projection index/channel relation')
        Need ($Row.channel -cne 'runtime_fault_presented') ($Label + ': runtime fault fails normal equivalence case')
    }
}
function Load-Run([string]$Path, [string]$Mode, $Expected) {
    $caseRoot = (Guard-Existing $Path $true).TrimEnd('\')
    Need ($caseRoot -ceq (Join-Path $CaseBase $Mode.ToLowerInvariant())) ($Mode + ': exact new-phase actual case root')
    $cataloguePath = Join-Path $caseRoot 'FLOW-PUBLICATION-CATALOGUE.json'
    $catalogueRaw = Read-ByteFile $cataloguePath
    $c = Read-StrictJson $catalogueRaw ($Mode + ' catalogue')
    Need-Closed $c @('schema','candidate_path','mode','player_count','player_ids','local_player_id',
        'local_automated','ai_actor_ids','source_bindings','source_closure_status','checks_passed','failures',
        'files','events','native_events','transport_events','projections','producer_records',
        'expected_projection_roles','clock_field_order','transport_contract','scope',
        'admission','fee_probe_status','fault_negative_status') ($Mode + ' catalogue')
    Need ($c.schema -ceq 'V076FlowPublicationRawCatalogueV1' -and $c.mode -ceq $Mode) ($Mode + ': schema/mode')
    Need ($c.candidate_path -ceq 'res://tests/v076_manual_macro_flow_publication_contract_test.gd') ($Mode + ': exact v2 candidate path')
    Need ($c.scope -ceq 'PRODUCTION_WIRING_FOUR_SEAT_LAST_LOCAL_MAINTENANCE_RAW_SAMPLE_ONLY') ($Mode + ': bounded scope')
    Need ($c.source_closure_status -ceq 'SELECTED_SOURCE_PINS_NOT_FULL_DEPENDENCY_CLOSURE') ($Mode + ': no full-closure promotion')
    Need (Equal-Value $c.source_bindings $Expected.source_bindings) ($Mode + ': all actual source pin keys/values match independent expected binding')
    Need ($c.source_bindings.Contains($c.candidate_path)) ($Mode + ': candidate itself source-pinned')
    Need-Boolean $c.checks_passed $true ($Mode + ': real QA gates')
    Need-Array $c.failures ($Mode + ': failures')
    Need ($c.failures.Count -eq 0) ($Mode + ': no actual QA failures')
    Need-Integer $c.player_count 4 4 ($Mode + ': actual four seats')
    Need-Boolean $c.local_automated $false ($Mode + ': local player not automated')
    Need-Array $c.player_ids ($Mode + ': player IDs')
    Need ($c.player_ids.Count -eq 4) ($Mode + ': four complete IDs')
    $ids = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($id in $c.player_ids) { Need ($id -is [string] -and $id.Length -gt 0 -and $ids.Add($id)) ($Mode + ': unique real player IDs') }
    Need ($c.local_player_id -is [string] -and $ids.Contains($c.local_player_id)) ($Mode + ': local ID is actual seat')
    $ai = @($c.player_ids | Where-Object { $_ -cne $c.local_player_id })
    Need (Equal-Value $c.ai_actor_ids $ai) ($Mode + ': exactly the other three actual AI seats')
    Need ($c.transport_contract -ceq 'V076BufferedApplicationInputV1_NO_ACCEPTED_NO_AUTHORITY_COMMIT') ($Mode + ': transport contract')
    Need ($c.fee_probe_status -ceq 'INCOMPLETE_NONZERO_PREREQUISITE_NOT_ESTABLISHED') ($Mode + ': nonzero fee still incomplete')
    Need ($c.fault_negative_status -ceq 'NOT_RUN_ORIGINAL_HELPER_SCRIPT_IDENTITY_SEAM') ($Mode + ': original fault negative still not run')
    Need (Equal-Value $c.clock_field_order @('owner_clock_msec','kernel_tick','kernel_elapsed_remainder_us','owner_last_committed_tick')) ($Mode + ': full original clock field order')
    Need-Closed $c.admission @('enabled_admitted','metrics') ($Mode + ': admission')
    Need-Boolean $c.admission.enabled_admitted ($Mode -ceq 'ON') ($Mode + ': actual opt-in admission')
    $pieces = @('original_finish','original_macro','owner_prepare','base_prepare','base_actor','base_finish','owner_finish')
    Need-Closed $c.admission.metrics ($pieces + @('source_witness')) ($Mode + ': actual piece and source-witness metrics')
    foreach ($piece in $pieces) {
        Need-Closed $c.admission.metrics[$piece] @('count','total_usec','max_usec') ($Mode + ': exact actual piece metric')
        Need-Integer $c.admission.metrics[$piece].total_usec 0 ([long]::MaxValue) ($Mode + ': actual piece total usec')
        Need-Integer $c.admission.metrics[$piece].max_usec 0 ([long]::MaxValue) ($Mode + ': actual piece max usec')
        Need ($c.admission.metrics[$piece].max_usec -le $c.admission.metrics[$piece].total_usec) ($Mode + ': piece timing consistency')
        if ($Mode -ceq 'OFF') {
            Need ($c.admission.metrics[$piece].total_usec -eq 0 -and $c.admission.metrics[$piece].max_usec -eq 0) ($Mode + ': inactive metrics remain zero')
        }
        $expectedCount = if ($Mode -ceq 'OFF') { 0 } elseif ($piece -ceq 'base_actor') { 4 } else { 1 }
        Need-Integer $c.admission.metrics[$piece].count $expectedCount $expectedCount ($Mode + ': exact piece count ' + $piece)
    }
    $witness = $c.admission.metrics.source_witness
    if ($Mode -ceq 'OFF') {
        Need-Closed $witness @() ($Mode + ': inactive source witness')
    } else {
        Need-Closed $witness @('bytes_read','file_read_calls','guard_count','guard_max_usec','guard_total_usec') ($Mode + ': active source witness')
        foreach ($field in @('bytes_read','file_read_calls','guard_count')) {
            Need-Integer $witness[$field] 1 ([long]::MaxValue) ($Mode + ': source witness ' + $field)
        }
        foreach ($field in @('guard_max_usec','guard_total_usec')) {
            Need-Integer $witness[$field] 0 ([long]::MaxValue) ($Mode + ': source witness ' + $field)
        }
        Need ($witness.bytes_read -ge $witness.file_read_calls) ($Mode + ': nonempty source file samples')
        Need ($witness.guard_max_usec -le $witness.guard_total_usec -and [bigint]$witness.guard_total_usec -le ([bigint]$witness.guard_count * [bigint]$witness.guard_max_usec)) ($Mode + ': source guard timing consistency')
    }
    Need ($c.files -is [Collections.IDictionary]) ($Mode + ': file catalogue')
    $fixed = @('authority-pre.bin','authority-post.bin','input-tape.bin','commands-setup.bin',
        'finish-intent.bin','finish-return.bin','complete-ordered-events.bin','native-ordered-events.bin',
        'transport-events.bin','stage-steps.bin','native-producer-identity-proofs.bin','clock-pre.bin',
        'clock-post.bin','projection-payload-000.bin','projection-payload-001.bin','projection-payload-002.bin',
        'projection-payload-003.bin','projection-payload-004.bin','event-contexts.bin','fee-preconditions.bin','RESULT.json')
    foreach ($name in $fixed) { Need ($c.files.Contains($name)) ($Mode + ': required full artifact ' + $name) }
    $fileBytes = @{}
    $fileSummaries = [Collections.Generic.List[object]]::new()
    foreach ($name in $c.files.psbase.Keys) {
        Need ($name -is [string] -and ($fixed -ccontains $name -or $name -cmatch '^producer-snapshot-[0-9]{3}\.bin$')) ($Mode + ': unsupported artifact name rejected')
        $record = $c.files[$name]
        Need-Closed $record @('path','sha256','bytes','event_count') ($Mode + ': file ' + $name)
        Need-Sha $record.sha256 ($Mode + ': file ' + $name)
        Need-Integer $record.bytes 1 $MaxArtifactBytes ($Mode + ': file ' + $name)
        Need-Integer $record.event_count 0 $MaxEvents ($Mode + ': file ' + $name)
        $expectedPath = Join-Path $caseRoot $name
        Need ($record.path -is [string] -and [IO.Path]::GetFullPath($record.path) -ceq $expectedPath) ($Mode + ': exact immediate file path')
        $bytes = Read-ByteFile $expectedPath
        Need ($bytes.Length -eq $record.bytes -and (Hash-Bytes $bytes) -ceq $record.sha256) ($Mode + ': whole file SHA/length ' + $name)
        if ($EventNames -cnotcontains $name) { Need ($record.event_count -eq 0) ($Mode + ': non-event count must be zero') }
        $fileBytes[$name] = $bytes
        $fileSummaries.Add([ordered]@{name=$name;bytes=$bytes.Length;sha256=$record.sha256})
    }
    $actualNames = @([IO.Directory]::EnumerateFiles($caseRoot) | ForEach-Object { [IO.Path]::GetFileName($_) })
    Need ($actualNames.Count -eq $c.files.psbase.Count + 1 -and $actualNames -ccontains 'FLOW-PUBLICATION-CATALOGUE.json') ($Mode + ': no uncatalogued case-root files')
    foreach ($name in $actualNames) { Need ($name -ceq 'FLOW-PUBLICATION-CATALOGUE.json' -or $c.files.Contains($name)) ($Mode + ': file namespace closes') }
    Need (@([IO.Directory]::EnumerateDirectories($caseRoot)).Count -eq 0) ($Mode + ': unexpected case-root subdirectory rejected')
    $envelopes = @{}
    foreach ($name in $EventNames) {
        $envelopes[$name] = Read-EventEnvelope $fileBytes[$name] ($Mode + ' ' + $name)
        Need ($envelopes[$name].Count -eq $c.files[$name].event_count) ($Mode + ': actual event count matches file catalogue')
    }
    foreach ($name in @('events','native_events','transport_events','projections','producer_records','expected_projection_roles')) { Need-Array $c[$name] ($Mode + ': ' + $name) }
    $complete = $envelopes['complete-ordered-events.bin'].Items
    $native = $envelopes['native-ordered-events.bin'].Items
    $transport = $envelopes['transport-events.bin'].Items
    Need ($c.events.Count -eq $complete.Count -and $c.native_events.Count -eq $native.Count -and $c.transport_events.Count -eq $transport.Count) ($Mode + ': all three ordered streams catalogued')
    Need ($complete.Count -eq $native.Count + $transport.Count) ($Mode + ': complete stream partitions without dropping events')
    Need ($native.Count -gt 0) ($Mode + ': nonempty native trace')
    Need ($(if ($Mode -ceq 'OFF') { $transport.Count -eq 0 } else { $transport.Count -gt 0 })) ($Mode + ': real mode-specific transport')
    $nativeIndex = 0; $transportIndex = 0; $projectionCount = 0
    $referenceClock = $null
    for ($index = 0; $index -lt $complete.Count; $index++) {
        $row = $c.events[$index]
        Need ($row -is [Collections.IDictionary] -and $row.Contains('classification')) ($Mode + ': complete row classification')
        $classification = [string]$row.classification
        Need ($classification -cin @('native','transport')) ($Mode + ': unsupported classification rejected')
        $ordinal = if ($classification -ceq 'native') { $nativeIndex } else { $transportIndex }
        Need-Row $row $index $classification $ordinal $complete[$index] ($Mode + ': complete row ' + $index)
        if ($null -eq $referenceClock) { $referenceClock = $row.clock }
        Need (Equal-Value $row.clock $referenceClock) ($Mode + ': original full clock remains fixed for every emitted event')
        if ($classification -ceq 'native') {
            Need ($nativeIndex -lt $native.Count -and (Equal-Bytes $complete[$index] $native[$nativeIndex]) -and
                  (Equal-Value $row $c.native_events[$nativeIndex])) ($Mode + ': native full bytes/order/catalogue bind complete stream')
            if ($row.channel -ceq 'projection_changed') { Need ($row.projection_index -eq $projectionCount) ($Mode + ': actual projection sequence'); $projectionCount++ }
            $nativeIndex++
        } else {
            Need ($transportIndex -lt $transport.Count -and (Equal-Bytes $complete[$index] $transport[$transportIndex]) -and
                  (Equal-Value $row $c.transport_events[$transportIndex])) ($Mode + ': transport full bytes/order/catalogue bind complete stream')
            $transportIndex++
        }
    }
    Need ($nativeIndex -eq $native.Count -and $transportIndex -eq $transport.Count -and $projectionCount -eq 5) ($Mode + ': complete native/transport and five publications')
    Need ($c.projections.Count -eq 5 -and $c.expected_projection_roles.Count -eq 5) ($Mode + ': full five projection payloads')
    $expectedRoles = @(
        @{role='base_actor';actor_id=$ai[0]}, @{role='base_actor';actor_id=$ai[1]},
        @{role='base_actor';actor_id=$ai[2]}, @{role='base_finish';actor_id=''}, @{role='owner_finish';actor_id=''}
    )
    Need (Equal-Value $c.expected_projection_roles $expectedRoles) ($Mode + ': real three AI plus base/owner finish roles')
    for ($index = 0; $index -lt 5; $index++) {
        $projection = $c.projections[$index]
        Need-Closed $projection @('event_index','projection_index','artifact','dto_type','role','actor_id','capture_sequence','producer_witness') ($Mode + ': projection')
        Need-Integer $projection.event_index 0 ($complete.Count - 1) ($Mode + ': projection complete index')
        Need-Integer $projection.projection_index $index $index ($Mode + ': projection ordinal')
        Need-Integer $projection.dto_type 27 27 ($Mode + ': complete DTO type')
        Need-Integer $projection.capture_sequence 0 ([int]::MaxValue) ($Mode + ': actual capture sequence')
        $row = $c.events[$projection.event_index]
        Need ($row.channel -ceq 'projection_changed' -and $row.projection_index -eq $index) ($Mode + ': projection payload event binding')
        Need ($projection.role -ceq $expectedRoles[$index].role -and $projection.actor_id -ceq $expectedRoles[$index].actor_id) ($Mode + ': actual expected role and actor')
        Need-Witness $projection.producer_witness $c $projection.role $projection.actor_id ($Mode + ': producer witness')
        Need (Equal-Value $projection.producer_witness.clock $row.clock) ($Mode + ': producer and publication actual full clock')
        $name = Need-ArtifactReference $projection.artifact $c.files $caseRoot ($Mode + ': projection payload')
        Need ($name -ceq ('projection-payload-{0:D3}.bin' -f $index)) ($Mode + ': exact projection payload filename')
    }
    $producerNames = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $producerSequences = [Collections.Generic.HashSet[long]]::new()
    foreach ($record in $c.producer_records) {
        Need-Closed $record @('capture_sequence','witness','artifact') ($Mode + ': producer record')
        Need-Integer $record.capture_sequence 1 ([int]::MaxValue) ($Mode + ': producer sequence')
        Need ($producerSequences.Add([long]$record.capture_sequence)) ($Mode + ': unique actual producer sequence')
        Need-Witness $record.witness $c ([string]$record.witness.role) ([string]$record.witness.actor_id) ($Mode + ': original producer record witness')
        Need (Equal-Value $record.witness.clock $referenceClock) ($Mode + ': producer fixed full clock')
        $name = Need-ArtifactReference $record.artifact $c.files $caseRoot ($Mode + ': original producer snapshot')
        Need ($name -cmatch '^producer-snapshot-[0-9]{3}\.bin$' -and $producerNames.Add($name)) ($Mode + ': unique real producer artifact')
    }
    foreach ($name in $c.files.psbase.Keys) {
        if ($name -cmatch '^producer-snapshot-[0-9]{3}\.bin$') { Need ($producerNames.Contains($name)) ($Mode + ': no unbound producer snapshot') }
    }
    foreach ($projection in $c.projections) {
        if ($projection.capture_sequence -gt 0) {
            $matches = @($c.producer_records | Where-Object { $_.capture_sequence -eq $projection.capture_sequence })
            Need ($matches.Count -eq 1 -and (Equal-Value $matches[0].witness $projection.producer_witness)) ($Mode + ': actual producer FIFO witness binding')
        } else { Need ($Mode -ceq 'OFF') ($Mode + ': ON publication must bind original producer capture') }
    }
    $result = Read-StrictJson $fileBytes['RESULT.json'] ($Mode + ': bound RESULT')
    Need-Closed $result @('evidence_class','checks','failures','enabled','injection','runtime_phase',
        'kernel_tick','flow_publication','manual_status','source_sha','extra','catalogue') ($Mode + ': RESULT')
    Need ($result.evidence_class -ceq 'production_wiring_component' -and
          $result.catalogue -ceq 'FLOW-PUBLICATION-CATALOGUE.json' -and
          $result.injection -ceq '' -and $result.enabled -ceq $(if ($Mode -ceq 'ON') { '1' } else { '0' })) ($Mode + ': original RESULT identity')
    Need-Integer $result.checks 1 ([int]::MaxValue) ($Mode + ': real RESULT check count')
    Need-Array $result.failures ($Mode + ': RESULT failures')
    Need ($result.failures.Count -eq 0 -and (Equal-Value $result.source_sha $Expected.source_bindings)) ($Mode + ': RESULT failure/source agreement')
    Need ($result.runtime_phase -ceq 'submission') ($Mode + ': real completed RESULT phase')
    Need-Integer $result.kernel_tick ([long]::MinValue) ([long]::MaxValue) ($Mode + ': RESULT kernel tick')
    Need ($result.kernel_tick -eq $referenceClock[1]) ($Mode + ': RESULT exact recorded kernel tick')
    Need ($result.extra -is [Collections.IDictionary] -and
          $result.extra.flow_case_status -ceq 'PASS_LOCAL_SAMPLE_ONLY' -and
          $result.extra.off_on_comparison -ceq 'PENDING_INDEPENDENT_RAW_COMPARER' -and
          (Equal-Value $result.extra.clock $referenceClock) -and
          (Equal-Value $result.extra.metrics $c.admission.metrics)) ($Mode + ': successful bounded RESULT agrees with catalogue')
    Need-Boolean $result.extra.maintenance_finish_submitted $true ($Mode + ': original finish submitted')
    foreach ($flag in @('performance_measured','human_green','production_green')) {
        Need-Boolean $result.extra[$flag] $false ($Mode + ': no unsupported RESULT promotion')
    }
    Need (Equal-Bytes $fileBytes['clock-pre.bin'] $fileBytes['clock-post.bin']) ($Mode + ': full raw pre/post clock unchanged')
    return [pscustomobject]@{Root=$caseRoot;Catalogue=$c;CatalogueSha256=(Hash-Bytes $catalogueRaw);Bytes=$fileBytes;Envelopes=$envelopes;ReferenceClock=$referenceClock;Files=$fileSummaries}
}

$report = [ordered]@{
    schema = 'V076FlowPublicationOfflineRawCompareV1'
    status = 'FAIL'
    scope = 'BOUNDED_FLOW5_RAW_EQUIVALENCE_ONLY'
    runtime_engine_started = $false
    runtime_completion_marker_checked = $false
    native_engine_log_zero_checked = $false
    host_result_success_checked = $false
    project_written = $false
    run_artifacts_written = $false
    source_full_dependency_closure_claimed = $false
    nonzero_fee_qualification_claimed = $false
    fault_negative_qualification_claimed = $false
    passed = @()
    mismatch = $null
    failure = ''
}
try {
    $expectedPath = Guard-Existing $ExpectedSourceBindingsJson $false
    $expectedRaw = Read-ByteFile $expectedPath
    Need ((Hash-Bytes $expectedRaw) -ceq $ExpectedSourceBindingsSha256) 'independent expected binding file SHA mismatch'
    $expected = Read-StrictJson $expectedRaw 'expected source binding'
    Need-Closed $expected @('schema','source_bindings','source_closure_status','scope') 'expected source binding'
    Need ($expected.schema -ceq 'V076FlowPublicationExpectedSourceBindingsV1' -and
          $expected.source_closure_status -ceq 'SELECTED_SOURCE_PINS_NOT_FULL_DEPENDENCY_CLOSURE' -and
          $expected.scope -ceq 'PRODUCTION_WIRING_FOUR_SEAT_LAST_LOCAL_MAINTENANCE_RAW_SAMPLE_ONLY') 'expected binding closed contract'
    Need-Closed $expected.source_bindings $SourcePaths 'actual post-MCP exact ten selected source bindings required'
    foreach ($path in $expected.source_bindings.psbase.Keys) {
        Need ($path -is [string] -and $path.StartsWith('res://', [StringComparison]::Ordinal) -and -not $path.Contains('..')) 'expected source path'
        Need-Sha $expected.source_bindings[$path] 'expected actual source SHA'
    }
    $off = Load-Run $OffRoot 'OFF' $expected
    $on = Load-Run $OnRoot 'ON' $expected
    Need ($off.Root -cne $on.Root) 'distinct actual OFF/ON evidence roots required'
    Need ($off.Catalogue.candidate_path -ceq $on.Catalogue.candidate_path -and
          (Equal-Value $off.Catalogue.player_ids $on.Catalogue.player_ids) -and
          $off.Catalogue.local_player_id -ceq $on.Catalogue.local_player_id) 'same source candidate and actual player setup'
    $compared = [Collections.Generic.List[object]]::new()
    foreach ($name in $StrictNames + (0..4 | ForEach-Object { 'projection-payload-{0:D3}.bin' -f $_ })) {
        $equal = Equal-Bytes $off.Bytes[$name] $on.Bytes[$name]
        if (-not $equal) {
            $report.mismatch = [ordered]@{artifact=$name;kind='WHOLE_FILE_BYTES';first_byte_offset=(First-ByteDifference $off.Bytes[$name] $on.Bytes[$name]);off_bytes=$off.Bytes[$name].Length;on_bytes=$on.Bytes[$name].Length;off_sha256=(Hash-Bytes $off.Bytes[$name]);on_sha256=(Hash-Bytes $on.Bytes[$name])}
        }
        Need $equal ('OFF/ON complete raw bytes differ: ' + $name)
        $compared.Add([ordered]@{artifact=$name;bytes=$off.Bytes[$name].Length;sha256=(Hash-Bytes $off.Bytes[$name]);whole_file_equal=$true})
    }
    $left = $off.Envelopes['native-ordered-events.bin'].Items
    $right = $on.Envelopes['native-ordered-events.bin'].Items
    Need ($left.Count -eq $right.Count) 'OFF/ON complete native event count differs'
    for ($index = 0; $index -lt $left.Count; $index++) {
        if (-not (Equal-Bytes $left[$index] $right[$index])) {
            $report.mismatch = [ordered]@{artifact='native-ordered-events.bin';kind='OPAQUE_COMPLETE_INNER_EVENT';event_index=$index;first_byte_offset=(First-ByteDifference $left[$index] $right[$index]);off_sha256=(Hash-Bytes $left[$index]);on_sha256=(Hash-Bytes $right[$index])}
            Need $false ('OFF/ON complete native event differs at ordinal ' + $index)
        }
        Need ($off.Catalogue.native_events[$index].channel -ceq $on.Catalogue.native_events[$index].channel -and
              (Equal-Value $off.Catalogue.native_events[$index].clock $on.Catalogue.native_events[$index].clock)) ('OFF/ON bound native channel/full clock differs at ordinal ' + $index)
    }
    Need (Equal-Bytes $off.Bytes['native-ordered-events.bin'] $on.Bytes['native-ordered-events.bin']) 'whole canonical native envelope differs'
    Need (Equal-Value $off.ReferenceClock $on.ReferenceClock) 'OFF/ON this-run actual complete clock values differ'
    $report.status = 'PASS_BOUNDED_FLOW5_RAW_EQUIVALENCE'
    $report.passed = @('all whole authority/input/setup/finish-intent/clock bytes',
        'all five complete original projection DTO bytes',
        'complete native event count/order/opaque bytes with no inner filtering',
        'complete stream partitions bind every raw native/transport event',
        'ON exact buffered/pending BOOL true, authority_committed BOOL false, accepted key absent',
        'actual four seats/local-nonauto/three AI plus basefinish/ownerfinish witnesses',
        'actual selected ten source pins match independent expected post-MCP binding')
    $report.strict_artifacts = $compared.ToArray()
    $report.native_event_count = $left.Count
    $report.native_envelope_sha256 = Hash-Bytes $off.Bytes['native-ordered-events.bin']
    $report.transport_counts = [ordered]@{OFF=$off.Envelopes['transport-events.bin'].Count;ON=$on.Envelopes['transport-events.bin'].Count}
    $report.catalogue_sha256 = [ordered]@{OFF=$off.CatalogueSha256;ON=$on.CatalogueSha256}
    $report.expected_source_bindings_sha256 = $ExpectedSourceBindingsSha256
    $report.all_artifact_bindings = [ordered]@{OFF=$off.Files.ToArray();ON=$on.Files.ToArray()}
    $report.full_preserved_but_not_cross_mode_equal_claim = @('complete stream with mode-specific transport','finish-return.bin','stage-steps.bin','native-producer-identity-proofs.bin','event-contexts.bin','fee-preconditions.bin','producer-snapshot-*.bin','RESULT.json')
    $report.fee_probe_status = 'INCOMPLETE_NONZERO_PREREQUISITE_NOT_ESTABLISHED'
    $report.fault_negative_status = 'NOT_RUN_ORIGINAL_HELPER_SCRIPT_IDENTITY_SEAM'
    $report.stage_clock_scope = 'raw stage-steps preserved and SHA-bound; actual GD per-stage clock gates required, no inner Variant decoder'
    $report.external_runtime_gates_required = @('fresh actual final V076_MANUAL_MACRO_QA PASS marker and exit zero',
        'complete native engine log zero errors without filtering', 'actual guarded host result success and full capture')
    $report.provenance_limit = 'Selected source byte pins only; comparer does not manufacture historical MCP write provenance or full dependency closure.'
} catch {
    $report.status = 'FAIL'
    $report.failure = $_.Exception.Message
}
$report | ConvertTo-Json -Depth 64
if ($report.status -cne 'PASS_BOUNDED_FLOW5_RAW_EQUIVALENCE') { exit 1 }
exit 0
