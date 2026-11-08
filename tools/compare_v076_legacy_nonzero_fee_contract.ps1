#requires -Version 7.4
[CmdletBinding(DefaultParameterSetName='FourArm')]
param(
    [Parameter(Mandatory)][string]$SuccessOffRoot,
    [Parameter(Mandatory)][string]$SuccessOnRoot,
    [Parameter(Mandatory,ParameterSetName='FourArm')][string]$ContentionOffRoot,
    [Parameter(Mandatory,ParameterSetName='FourArm')][string]$ContentionOnRoot,
    [Parameter(Mandatory)][string]$ExpectedSourceBindingsJson,
    [Parameter(Mandatory)][ValidatePattern('\A[0-9a-f]{64}\z')][string]$ExpectedSourceBindingsSha256,
    [Parameter(Mandatory,ParameterSetName='SuccessPair')][switch]$SuccessPair
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script:TotalReadBytes = 0L
$MaxArtifactBytes = 268435456L
$MaxPairBytes = 1082130432L
$MaxJsonBytes = 8388608L
$MaxEvents = 1000000
$EvidenceBase = 'E:\SpaceSyndicateData\evidence\ae850e00e6a28132'
$CaseBase = 'E:\SpaceSyndicateData\evidence\ae850e00e6a28132\formal-entry-successor-execution-20261018-001\legacy-nonzero-fee-qa-static-20261018-001\actual-run-001'
$Utf8 = [Text.UTF8Encoding]::new($false, $true)
$Colors = @('life','energy','industry','technology','commerce','shipping')
$ClockFields = @('owner_clock_msec','kernel_tick','kernel_elapsed_remainder_us','owner_last_committed_tick')
$Pieces = @('original_finish','original_macro','owner_prepare','base_prepare','base_actor','base_finish','owner_finish')
$EventFiles = @('complete-ordered-events.bin','native-ordered-events.bin','transport-events.bin')
$FixedFiles = $EventFiles + @('commands-intents.bin','input-tape.bin','macro-boundaries.bin')
$Limitations = @('GDP_RULE_UNDECIDED_BEHAVIOR_UNCHANGED','NATURAL_REACHABILITY_NOT_GUARANTEED',
    'FAULT_NEGATIVE_NOT_RUN','PERFORMANCE_NOT_MEASURED','FORMAL_HOLD',
    'MIRROR_ARITHMETIC_NOT_INDEPENDENT_VARIANT_DECODING')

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

function Need-SourceMap($Map, [string]$Candidate, [string]$Label) {
    Need ($Map -is [Collections.IDictionary] -and $Map.psbase.Count -ge 1 -and $Map.psbase.Count -le 128) ($Label + ': bounded source map')
    $names = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($path in $Map.psbase.Keys) {
        Need ($path -is [string] -and $path.StartsWith('res://', [StringComparison]::Ordinal) -and
              -not $path.Contains('..') -and -not [regex]::IsMatch($path, '[\x00-\x20\\]') -and $names.Add($path)) ($Label + ': exact resource path')
        Need-Closed $Map[$path] @('bytes','sha256') ($Label + ': source record')
        Need-Integer $Map[$path].bytes 1 $MaxArtifactBytes ($Label + ': source bytes')
        Need-Sha $Map[$path].sha256 ($Label + ': source SHA')
    }
    Need ($Candidate -is [string] -and $names.Contains($Candidate)) ($Label + ': actual candidate self included')
}
function Need-ColorMap($Map, [string]$Label) {
    Need-Closed $Map $Colors $Label
    $sum = 0L
    foreach ($color in $Colors) {
        Need-Integer $Map[$color] 0 6 ($Label + ': actual bounded integer ' + $color)
        $sum += [long]$Map[$color]
    }
    Need ($sum -le 36) ($Label + ': six-color sum bound')
    return $sum
}
function Need-Id($Value, [string]$Label) {
    Need ($Value -is [string] -and $Value.Length -gt 0 -and $Value.Length -le 1024 -and
          -not [regex]::IsMatch($Value, '[\x00-\x1f\x7f]')) ($Label + ': exact nonempty ID')
}
function Need-FileName($Name, [string]$Label) {
    Need ($Name -is [string] -and ($FixedFiles -ccontains $Name -or
          [regex]::IsMatch($Name, '\A(?:checkpoint|authority|receipt)-[0-9]{4}\.bin\z'))) ($Label + ': closed immediate artifact basename')
}
function Need-FileReference($Name, $Files, [string]$Label) {
    Need-FileName $Name $Label
    Need ($Files.Contains($Name)) ($Label + ': referenced file must be catalogued')
}
function Need-SourceWitness($Witness, [bool]$Empty, [string]$Label) {
    if ($Empty) {
        Need-Closed $Witness @() ($Label + ': inactive or fresh initial witness')
        return
    }
    Need-Closed $Witness @('bytes_read','file_read_calls','guard_count','guard_max_usec','guard_total_usec') ($Label + ': source witness')
    foreach ($field in @('bytes_read','file_read_calls','guard_count')) {
        Need-Integer $Witness[$field] 1 ([long]::MaxValue) ($Label + ': source witness ' + $field)
    }
    foreach ($field in @('guard_max_usec','guard_total_usec')) {
        Need-Integer $Witness[$field] 0 ([long]::MaxValue) ($Label + ': source witness ' + $field)
    }
    Need ($Witness.bytes_read -ge $Witness.file_read_calls) ($Label + ': nonempty source samples')
    Need ($Witness.guard_max_usec -le $Witness.guard_total_usec -and
          [bigint]$Witness.guard_total_usec -le ([bigint]$Witness.guard_count * [bigint]$Witness.guard_max_usec)) ($Label + ': source guard timing consistency')
}
function Need-Metric($Map, [string]$Mode, [bool]$InitialBefore, [string]$Label) {
    Need ($Mode -cin @('OFF','ON')) ($Label + ': exact metric mode')
    Need-Closed $Map ($Pieces + @('source_witness')) $Label
    $inactive = $Mode -ceq 'OFF' -or $InitialBefore
    foreach ($piece in $Pieces) {
        Need-Closed $Map[$piece] @('count','total_usec','max_usec') ($Label + ': piece ' + $piece)
        foreach ($name in @('count','total_usec','max_usec')) {
            Need-Integer $Map[$piece][$name] 0 ([long]::MaxValue) ($Label + ': piece integer ' + $name)
            if ($inactive) { Need ($Map[$piece][$name] -eq 0) ($Label + ': fresh or OFF piece remains zero ' + $piece + '/' + $name) }
        }
        Need ($Map[$piece].max_usec -le $Map[$piece].total_usec) ($Label + ': actual timing consistency')
    }
    Need-SourceWitness $Map.source_witness $inactive $Label
}
function Need-Checkpoint($Checkpoint, $PlayerIds, $Files, [string]$Label) {
    Need-Closed $Checkpoint @('id','kind','raw_path','authority_path','clock','players') $Label
    Need-Id $Checkpoint.id ($Label + ': ID')
    Need ($Checkpoint.kind -cin @('quiet_authority','resolution_observation','accepted_lock_observation')) ($Label + ': supported observation kind')
    Need-FileReference $Checkpoint.raw_path $Files ($Label + ': original raw observation')
    Need ([regex]::IsMatch($Checkpoint.raw_path, '\Acheckpoint-[0-9]{4}\.bin\z')) ($Label + ': raw checkpoint filename')
    Need ($Checkpoint.authority_path -is [string]) ($Label + ': explicit authority reference')
    if ($Checkpoint.kind -ceq 'quiet_authority') {
        Need-FileReference $Checkpoint.authority_path $Files ($Label + ': full quiet authority')
        Need ([regex]::IsMatch($Checkpoint.authority_path, '\Aauthority-[0-9]{4}\.bin\z')) ($Label + ': full authority filename')
    } else { Need ($Checkpoint.authority_path -ceq '') ($Label + ': no Kernel capture inside callback/lock observation') }
    Need-Clock $Checkpoint.clock ($Label + ': full original clock')
    Need-Closed $Checkpoint.players $PlayerIds ($Label + ': all real seats')
    foreach ($actor in $PlayerIds) {
        $player = $Checkpoint.players[$actor]
        Need-Closed $player @('assets','reserved_totals','reservations') ($Label + ': actual player fields')
        $null = Need-ColorMap $player.assets ($Label + ': actual held assets ' + $actor)
        $null = Need-ColorMap $player.reserved_totals ($Label + ': actual reserved totals ' + $actor)
        Need ($player.reservations -is [Collections.IDictionary] -and $player.reservations.psbase.Count -le 1024) ($Label + ': actual reservation map')
        $totals = @{}; foreach ($color in $Colors) { $totals[$color] = 0L }
        foreach ($action in $player.reservations.psbase.Keys) {
            Need-Id $action ($Label + ': actual reserved action ID')
            $null = Need-ColorMap $player.reservations[$action] ($Label + ': actual reservation ' + $action)
            foreach ($color in $Colors) { $totals[$color] += [long]$player.reservations[$action][$color] }
        }
        foreach ($color in $Colors) {
            Need ($totals[$color] -eq [long]$player.reserved_totals[$color]) ($Label + ': all reservations independently sum to actual totals ' + $color)
        }
    }
}
function Need-ActionResult($Action, [string]$Label) {
    Need-Closed $Action.result @('outcome_id','reason_code','asset_refund_applied','action_slot_refunded','normal_card_destination') ($Label + ': actual asset result')
    Need-Closed $Action.public_result @('outcome_id','reason_code','asset_reservation_released',
        'normal_card_destination','action_slot_refunded','facility_created','facility_upgraded',
        'facility_repaired','facility_action_mode','target_slot_id') ($Label + ': actual public result')
    Need-Boolean $Action.result.action_slot_refunded $false ($Label + ': original action slot consumed')
    Need-Boolean $Action.public_result.action_slot_refunded $false ($Label + ': original public action slot consumed')
    foreach ($name in @('outcome_id','reason_code','normal_card_destination')) {
        Need ($Action.result[$name] -is [string] -and $Action.public_result[$name] -is [string]) ($Label + ': original result strings')
    }
    foreach ($name in @('facility_created','facility_upgraded','facility_repaired','asset_reservation_released')) {
        Need ($Action.public_result[$name] -is [bool]) ($Label + ': original public BOOL ' + $name)
    }
    Need ($Action.public_result.facility_action_mode -ceq 'BUILD_NEW' -and
          $Action.public_result.normal_card_destination -ceq 'discard' -and
          $Action.public_result.target_slot_id -ceq $Action.target_slot_id) ($Label + ': original target binding')
    if ($Action.expected -ceq 'refund') {
        Need ($Action.result.outcome_id -ceq 'invalid_target_fizzle_full_asset_refund' -and
              $Action.result.reason_code -ceq 'facility_target_invalid_slot_occupied' -and
              $Action.result.normal_card_destination -ceq 'discard' -and
              $Action.public_result.outcome_id -ceq 'facility_action_fizzled') ($Label + ': actual BUILD contention refund result')
        Need-Boolean $Action.result.asset_refund_applied $true ($Label + ': actual full refund flag')
        Need-Boolean $Action.public_result.asset_reservation_released $true ($Label + ': actual public reservation release')
        Need ($Action.public_result.facility_action_mode -ceq 'BUILD_NEW' -and
              -not $Action.public_result.facility_created -and -not $Action.public_result.facility_upgraded -and
              -not $Action.public_result.facility_repaired) ($Label + ': loser creates no facility and retains BUILD mode')
    } else {
        Need ($Action.result.outcome_id -ceq 'success' -and $Action.result.reason_code -ceq 'action_resolved_success' -and
              $Action.result.normal_card_destination -ceq 'not_attested' -and
              $Action.public_result.outcome_id -ceq 'facility_action_resolved') ($Label + ': actual successful consume result')
        Need-Boolean $Action.result.asset_refund_applied $false ($Label + ': actual consume is not refund')
    }
}
function Verify-Action($Action, $Checkpoints, $CheckpointOrdinals, $PlayerIds, $Files, [string]$Label) {
    Need-Closed $Action @('actor_id','action_id','card_instance_id','target_slot_id','expected','asset_cost','primary_color',
        'lock_checkpoint','resolution_before','resolution_after','receipt_path','reservation','observed',
        'result','public_result','lock_accepted','card_definition_id','card_level','card_zone_counts') $Label
    foreach ($key in @('actor_id','action_id','card_instance_id','target_slot_id','lock_checkpoint','resolution_before','resolution_after')) { Need-Id $Action[$key] ($Label + ': ' + $key) }
    Need ($PlayerIds -ccontains $Action.actor_id -and $Action.expected -cin @('consume','refund','zero_build')) ($Label + ': actual actor and supported branch')
    Need-Id $Action.card_definition_id ($Label + ': actual original card definition')
    Need-Integer $Action.card_level 1 1 ($Label + ': actual original level-one card')
    Need-Closed $Action.card_zone_counts @('hand','committed_escrow','discard') ($Label + ': original DBG card-zone instance counts')
    Need-Integer $Action.card_zone_counts.hand 0 0 ($Label + ': original card left hand')
    Need-Integer $Action.card_zone_counts.committed_escrow 0 0 ($Label + ': original card left committed escrow')
    Need-Integer $Action.card_zone_counts.discard 1 1 ($Label + ': original card discarded exactly once')
    Need ($Colors -ccontains $Action.primary_color) ($Label + ': authored primary color')
    Need-Integer $Action.asset_cost 0 6 ($Label + ': authored primary fee')
    Need-Boolean $Action.observed $true ($Label + ': actual resolution observed')
    Need-Boolean $Action.lock_accepted $true ($Label + ': original actual submission lock accepted')
    Need-FileReference $Action.receipt_path $Files ($Label + ': complete original receipt bytes')
    Need ([regex]::IsMatch($Action.receipt_path, '\Areceipt-[0-9]{4}\.bin\z')) ($Label + ': receipt filename')
    foreach ($id in @($Action.lock_checkpoint,$Action.resolution_before,$Action.resolution_after)) {
        Need ($Checkpoints.Contains($id)) ($Label + ': checkpoint reference must resolve')
    }
    $locked = $Checkpoints[$Action.lock_checkpoint]
    $before = $Checkpoints[$Action.resolution_before]
    $after = $Checkpoints[$Action.resolution_after]
    Need ($locked.kind -ceq 'accepted_lock_observation' -and $after.kind -ceq 'resolution_observation') ($Label + ': actual lock and commit observations')
    Need ($CheckpointOrdinals[$Action.lock_checkpoint] -le $CheckpointOrdinals[$Action.resolution_before] -and
          $CheckpointOrdinals[$Action.resolution_before] -lt $CheckpointOrdinals[$Action.resolution_after]) ($Label + ': actual lock-before-commit chronology')
    $actor = [string]$Action.actor_id; $actionId = [string]$Action.action_id
    $rSum = Need-ColorMap $Action.reservation ($Label + ': actual locked reservation')
    Need ($locked.players[$actor].reservations.Contains($actionId) -and
          $before.players[$actor].reservations.Contains($actionId) -and
          -not $after.players[$actor].reservations.Contains($actionId)) ($Label + ': actual reservation exists before and is erased once')
    Need (Equal-Value $locked.players[$actor].reservations[$actionId] $Action.reservation) ($Label + ': exact locked action reservation')
    Need (Equal-Value $before.players[$actor].reservations[$actionId] $Action.reservation) ($Label + ': same actual reservation immediately before commit')
    if ($Action.expected -ceq 'zero_build') {
        Need ($Action.asset_cost -eq 0 -and $rSum -eq 0) ($Label + ': zero setup is only a control')
    } else {
        Need ($Action.asset_cost -eq 1 -and $rSum -gt 0 -and $rSum -eq $Action.asset_cost) ($Label + ': positive fee must remain positive after accepted lock')
    }
    foreach ($color in $Colors) {
        $expectedR = if ($color -ceq $Action.primary_color) { [long]$Action.asset_cost } else { 0L }
        Need ([long]$Action.reservation[$color] -eq $expectedR) ($Label + ': actual one-color authored fee ' + $color)
    }
    Need-ActionResult $Action $Label
    foreach ($seat in $PlayerIds) {
        $pre = $before.players[$seat]; $post = $after.players[$seat]
        foreach ($color in $Colors) {
            $actualAssetDelta = [long]$pre.assets[$color] - [long]$post.assets[$color]
            $actualReservedDelta = [long]$pre.reserved_totals[$color] - [long]$post.reserved_totals[$color]
            $r = if ($seat -ceq $actor) { [long]$Action.reservation[$color] } else { 0L }
            $expectedAssetDelta = if ($Action.expected -ceq 'consume') { $r } else { 0L }
            Need ($actualAssetDelta -eq $expectedAssetDelta) ($Label + ': independent actual held-asset delta ' + $seat + '/' + $color)
            Need ($actualReservedDelta -eq $r) ($Label + ': independent actual reservation release delta ' + $seat + '/' + $color)
        }
        foreach ($reservationId in $pre.reservations.psbase.Keys) {
            if ($seat -ceq $actor -and $reservationId -ceq $actionId) { continue }
            Need ($post.reservations.Contains($reservationId) -and
                  (Equal-Value $pre.reservations[$reservationId] $post.reservations[$reservationId])) ($Label + ': all other actual reservations unchanged')
        }
        $expectedRemaining = $pre.reservations.psbase.Count - $(if ($seat -ceq $actor) { 1 } else { 0 })
        Need ($post.reservations.psbase.Count -eq $expectedRemaining) ($Label + ': no new or replayed reservation')
    }
    return [pscustomobject]@{action_id=$actionId;actor_id=$actor;branch=$Action.expected;cost=$rSum;target_slot_id=$Action.target_slot_id;
        card_instance_id=$Action.card_instance_id;card_definition_id=$Action.card_definition_id;
        card_level=$Action.card_level;card_zone_counts=$Action.card_zone_counts;facility_created=$Action.public_result.facility_created;
        lock_checkpoint=$Action.lock_checkpoint;before=$Action.resolution_before;after=$Action.resolution_after;
        basis='PINNED_SOURCE_SAME_COPY_JSON_MIRROR_NOT_INDEPENDENT_VARIANT_DECODING'}
}

function Verify-Streams($Streams, $Files, $Bytes, [string]$Mode, [string]$Label) {
    Need-Closed $Streams @('complete','native','transport','transport_rows') $Label
    Need ($Streams.complete -ceq 'complete-ordered-events.bin' -and
          $Streams.native -ceq 'native-ordered-events.bin' -and
          $Streams.transport -ceq 'transport-events.bin') ($Label + ': original whole stream basenames')
    foreach ($name in $EventFiles) { Need-FileReference $name $Files $Label }
    Need-Array $Streams.transport_rows ($Label + ': actual transport rows')
    $complete = Read-EventEnvelope $Bytes[$Streams.complete] ($Label + ': complete')
    $native = Read-EventEnvelope $Bytes[$Streams.native] ($Label + ': native')
    $transport = Read-EventEnvelope $Bytes[$Streams.transport] ($Label + ': transport')
    Need ($complete.Count -eq $native.Count + $transport.Count -and
          $Streams.transport_rows.Count -eq $transport.Count -and $native.Count -gt 0) ($Label + ': every complete/native/transport event retained')
    Need ($(if ($Mode -ceq 'OFF') { $transport.Count -eq 0 } else { $transport.Count -gt 0 })) ($Label + ': actual mode-specific transport')
    $byGlobalIndex = @{}; $previousGlobal = -1L
    for ($ordinal = 0; $ordinal -lt $transport.Count; $ordinal++) {
        $row = $Streams.transport_rows[$ordinal]
        Need-Closed $row @('index','globalindex','raw_inner_sha256','bytes','flags','clock') ($Label + ': transport row')
        Need-Integer $row.index $ordinal $ordinal ($Label + ': original transport ordinal')
        Need-Integer $row.globalindex 0 ($complete.Count - 1) ($Label + ': original complete-stream index')
        Need ($row.globalindex -gt $previousGlobal) ($Label + ': actual transport complete order')
        $previousGlobal = [long]$row.globalindex
        Need-Sha $row.raw_inner_sha256 ($Label + ': transport SHA')
        Need-Integer $row.bytes 1 $MaxArtifactBytes ($Label + ': transport raw size')
        Need ($row.bytes -eq $transport.Items[$ordinal].Length -and
              $row.raw_inner_sha256 -ceq (Hash-Bytes $transport.Items[$ordinal])) ($Label + ': entire opaque transport event binding')
        Need-Transport $row.flags ($Label + ': actual transport flags')
        Need-Clock $row.clock ($Label + ': actual full transport clock')
        $byGlobalIndex[[long]$row.globalindex] = $ordinal
    }
    $nativeIndex = 0; $transportIndex = 0
    for ($global = 0; $global -lt $complete.Count; $global++) {
        if ($byGlobalIndex.ContainsKey([long]$global)) {
            Need ($byGlobalIndex[[long]$global] -eq $transportIndex -and
                  (Equal-Bytes $complete.Items[$global] $transport.Items[$transportIndex])) ($Label + ': complete transport order/full bytes')
            $transportIndex++
        } else {
            Need ($nativeIndex -lt $native.Count -and
                  (Equal-Bytes $complete.Items[$global] $native.Items[$nativeIndex])) ($Label + ': complete native order/full bytes without filtering')
            $nativeIndex++
        }
    }
    Need ($nativeIndex -eq $native.Count -and $transportIndex -eq $transport.Count) ($Label + ': all streams completely consumed')
    return [pscustomobject]@{Complete=$complete;Native=$native;Transport=$transport}
}
function Verify-Macro($Macro, $Files, $PlayerIds, [string]$Mode, [string]$Label) {
    Need-Closed $Macro @('artifact','rows') $Label
    Need ($Macro.artifact -ceq 'macro-boundaries.bin') ($Label + ': complete raw macro diagnostics retained')
    Need-FileReference $Macro.artifact $Files $Label
    Need-Array $Macro.rows ($Label + ': actual macro rows')
    Need ($Macro.rows.Count -ge 1 -and $Macro.rows.Count -le 12) ($Label + ': bounded natural reachability attempts with real macro execution')
    $previousAfter = -1L
    $previousMetricsAfter = $null
    $rowIndex = 0
    foreach ($row in $Macro.rows) {
        Need-Closed $row @('batch_before','batch_after','clock','admitted','completed',
            'expected_enabled','metrics_before','metrics_after','frames') ($Label + ': row')
        Need-Integer $row.batch_before 0 ([int]::MaxValue) ($Label + ': original batch before')
        Need-Integer $row.batch_after 1 ([int]::MaxValue) ($Label + ': original batch after')
        Need ($row.batch_after -eq [long]$row.batch_before + 1 -and $row.batch_before -ge $previousAfter) ($Label + ': one natural next batch without replay')
        $previousAfter = [long]$row.batch_after
        Need-Clock $row.clock ($Label + ': all original macro clock fields')
        Need-Boolean $row.expected_enabled ($Mode -ceq 'ON') ($Label + ': explicit requested branch')
        Need-Boolean $row.admitted ($Mode -ceq 'ON') ($Label + ': actual admitted branch')
        Need-Boolean $row.completed $true ($Label + ': actual macro completion')
        Need-Integer $row.frames 0 1000000 ($Label + ': original bounded frame count')
        Need-Metric $row.metrics_before $Mode ($rowIndex -eq 0) ($Label + ': metrics before')
        Need-Metric $row.metrics_after $Mode $false ($Label + ': metrics after')
        if ($rowIndex -gt 0) {
            Need (Equal-Value $row.metrics_before $previousMetricsAfter) ($Label + ': cumulative metrics before exactly continue prior after')
        }
        foreach ($piece in $Pieces) {
            $expectedDelta = if ($Mode -ceq 'OFF') { 0L } elseif ($piece -ceq 'base_actor') { [long]$PlayerIds.Count } else { 1L }
            Need ([long]$row.metrics_after[$piece].count - [long]$row.metrics_before[$piece].count -eq $expectedDelta) ($Label + ': original exactly-once piece delta ' + $piece)
            Need ($row.metrics_after[$piece].total_usec -ge $row.metrics_before[$piece].total_usec -and
                  $row.metrics_after[$piece].max_usec -ge $row.metrics_before[$piece].max_usec) ($Label + ': complete timing metrics remain diagnostic')
        }
        if ($Mode -ceq 'ON') {
            foreach ($field in @('bytes_read','file_read_calls','guard_count','guard_max_usec','guard_total_usec')) {
                $beforeValue = if ($rowIndex -eq 0) { 0L } else { [long]$row.metrics_before.source_witness[$field] }
                $afterValue = [long]$row.metrics_after.source_witness[$field]
                if ($field -cin @('bytes_read','file_read_calls','guard_count')) {
                    Need ($afterValue -gt $beforeValue) ($Label + ': completed boundary increases source witness ' + $field)
                } else {
                    Need ($afterValue -ge $beforeValue) ($Label + ': cumulative source witness timing ' + $field)
                }
            }
        }
        $previousMetricsAfter = $row.metrics_after
        $rowIndex++
    }
}
function Need-FeeResult($Result, $Catalogue, [string]$Label) {
    Need-Closed $Result @('checks','comparison','failures','formal_status','limitations','runtime_fault','status','stop_reason') $Label
    $expectedStrings = @{
        status='PASS_LOCAL_SAMPLE_ONLY'
        stop_reason=''
        formal_status='HOLD'
        comparison='PENDING_INDEPENDENT_COMPARER'
    }
    foreach ($field in $expectedStrings.Keys) {
        Need ($Result[$field] -is [string] -and $Result[$field] -ceq $expectedStrings[$field]) ($Label + ': exact string ' + $field)
    }
    Need (Equal-Value $Result.status $Catalogue.status) ($Label + ': same-arm catalogue status')
    Need-Boolean $Result.runtime_fault $false ($Label + ': no runtime fault')
    Need-Array $Result.failures ($Label + ': failures')
    Need ($Result.failures.Count -eq 0 -and (Equal-Value $Result.failures $Catalogue.failures)) ($Label + ': same-arm empty failures')
    Need-Array $Result.limitations ($Label + ': limitations')
    Need ((Equal-Value $Result.limitations $Limitations) -and (Equal-Value $Result.limitations $Catalogue.limitations)) ($Label + ': same-arm approved limitations')
    Need-Integer $Result.checks 1 ([int]::MaxValue) ($Label + ': checks')
    Need ([long]$Result.checks -eq ([long]$Catalogue.checks_passed + 2L)) ($Label + ': same-arm catalogue write adds exactly two checks')
}
function Load-FeeRun([string]$Root, [string]$CaseId, [string]$Mode, $Expected) {
    $label = $CaseId + '/' + $Mode
    $rootPath = (Guard-Existing $Root $true).TrimEnd('\')
    $expectedRoot = Join-Path (Join-Path $CaseBase $CaseId) $Mode.ToLowerInvariant()
    Need ($rootPath -ceq $expectedRoot) ($label + ': exact fresh approved E run root')
    $catalogueName = 'FEE-RAW-CATALOGUE.json'
    $catalogueRaw = Read-ByteFile (Join-Path $rootPath $catalogueName)
    $c = Read-StrictJson $catalogueRaw ($label + ': catalogue')
    Need-Closed $c @('schema','candidate_path','mode','case_id','status','checks_passed','failures',
        'player_ids','colors','clock_field_order','source_bindings','closure','files','strict_artifacts',
        'checkpoints','actions','streams','macro_boundaries','limitations') ($label + ': catalogue')
    Need ($c.schema -ceq 'V076LegacyNonzeroFeeRawCatalogueV1' -and $c.mode -ceq $Mode -and
          $c.case_id -ceq $CaseId -and $c.candidate_path -ceq $Expected.candidate_path) ($label + ': actual source/case/mode')
    Need ($c.status -ceq 'PASS_LOCAL_SAMPLE_ONLY') ($label + ': incomplete/unreachable/failed sample cannot prove fee coverage')
    Need-Integer $c.checks_passed 1 ([int]::MaxValue) ($label + ': actual GD passed check count')
    Need-Array $c.failures ($label + ': failures')
    Need ($c.failures.Count -eq 0) ($label + ': no producer failures')
    Need ($c.closure -ceq 'SOURCE_PINS_ONLY_NOT_FULL_RUNTIME_CLOSURE' -and $c.closure -ceq $Expected.closure) ($label + ': source pins are not full runtime closure')
    Need-SourceMap $c.source_bindings $c.candidate_path ($label + ': actual selected source bindings')
    Need (Equal-Value $c.source_bindings $Expected.source_bindings) ($label + ': exact source paths/byte counts/SHA from independent expected readback')
    Need (Equal-Value $c.colors $Colors) ($label + ': all six original asset colors')
    Need (Equal-Value $c.clock_field_order $ClockFields) ($label + ': all four original clock fields')
    Need (Equal-Value $c.limitations $Limitations) ($label + ': preserve all bounded/legacy qualification limitations')
    Need-Array $c.player_ids ($label + ': actual seats')
    Need ($c.player_ids.Count -eq 8) ($label + ': actual eight-seat production composition')
    $ids = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($id in $c.player_ids) { Need-Id $id ($label + ': actor'); Need ($ids.Add($id)) ($label + ': unique actual actors') }
    Need-Array $c.files ($label + ': files')
    Need ($c.files.Count -ge $FixedFiles.Count -and $c.files.Count -le 10000) ($label + ': bounded full artifact catalogue')
    $files = @{}; $bytes = @{}
    $fileNames = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $fileSummaries = [Collections.Generic.List[object]]::new()
    foreach ($record in $c.files) {
        Need-Closed $record @('path','bytes','sha256','kind') ($label + ': file record')
        Need-FileName $record.path ($label + ': basename')
        Need ($fileNames.Add($record.path)) ($label + ': unique exact basename')
        Need-Integer $record.bytes 1 $MaxArtifactBytes ($label + ': original file size')
        Need-Sha $record.sha256 ($label + ': original file SHA')
        Need ($record.kind -is [string] -and $record.kind.Length -ge 1 -and $record.kind.Length -le 64) ($label + ': explicit source artifact kind')
        $raw = Read-ByteFile (Join-Path $rootPath $record.path)
        Need ($raw.Length -eq $record.bytes -and (Hash-Bytes $raw) -ceq $record.sha256) ($label + ': complete file binding ' + $record.path)
        $files[$record.path] = $record; $bytes[$record.path] = $raw
        $fileSummaries.Add([ordered]@{path=$record.path;bytes=$raw.Length;sha256=$record.sha256;kind=$record.kind})
    }
    foreach ($name in $FixedFiles) { Need ($fileNames.Contains($name)) ($label + ': fixed original artifact retained ' + $name) }
    $actualNames = @([IO.Directory]::EnumerateFiles($rootPath) | ForEach-Object { [IO.Path]::GetFileName($_) })
    Need ($actualNames.Count -eq $fileNames.Count + 2 -and $actualNames -ccontains $catalogueName -and
          $actualNames -ccontains 'RESULT.json') ($label + ': exact catalogue/full files/RESULT namespace')
    foreach ($name in $actualNames) { Need ($name -ceq $catalogueName -or $name -ceq 'RESULT.json' -or $fileNames.Contains($name)) ($label + ': no dropped extra artifact') }
    Need (@([IO.Directory]::EnumerateDirectories($rootPath)).Count -eq 0) ($label + ': no subdirectories in sealed run root')
    Need-Array $c.strict_artifacts ($label + ': strict artifacts')
    $strictSet = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($name in $c.strict_artifacts) {
        Need-FileReference $name $files ($label + ': strict file')
        Need ($strictSet.Add($name)) ($label + ': no duplicate strict artifact')
    }
    $inferredStrict = [Collections.Generic.List[string]]::new()
    foreach ($name in $fileNames) {
        if ($name -cin @('input-tape.bin','commands-intents.bin','native-ordered-events.bin') -or
            [regex]::IsMatch($name, '\A(?:checkpoint|authority|receipt)-[0-9]{4}\.bin\z')) {
            $inferredStrict.Add($name)
            Need ($strictSet.Contains($name)) ($label + ': cannot omit any whole authority/checkpoint/receipt/time/input/native artifact')
        } else { Need (-not $strictSet.Contains($name)) ($label + ': diagnostic/transport whole streams are retained without false cross-mode equality') }
    }
    Need ($strictSet.Count -eq $inferredStrict.Count) ($label + ': independently derived exact strict artifact set')
    $checkpointMap = @{}; $checkpointOrdinals = @{}
    Need-Array $c.checkpoints ($label + ': checkpoints')
    Need ($c.checkpoints.Count -ge 3 -and $c.checkpoints.Count -le 10000) ($label + ': actual checkpoint evidence')
    for ($ordinal = 0; $ordinal -lt $c.checkpoints.Count; $ordinal++) {
        $checkpoint = $c.checkpoints[$ordinal]
        Need-Checkpoint $checkpoint $c.player_ids $files ($label + ': checkpoint ' + $ordinal)
        Need (-not $checkpointMap.Contains($checkpoint.id)) ($label + ': unique checkpoint ID')
        $checkpointMap[$checkpoint.id] = $checkpoint; $checkpointOrdinals[$checkpoint.id] = $ordinal
    }
    Need-Array $c.actions ($label + ': original actions')
    Need ($c.actions.Count -ge 1 -and $c.actions.Count -le 1000) ($label + ': bounded observed actions')
    $actionIds = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $actionResults = [Collections.Generic.List[object]]::new()
    foreach ($action in $c.actions) {
        $verified = Verify-Action $action $checkpointMap $checkpointOrdinals $c.player_ids $files ($label + ': original action')
        Need ($actionIds.Add($action.action_id)) ($label + ': same action never counted twice')
        $actionResults.Add($verified)
    }
    $paid = @($actionResults | Where-Object { $_.branch -ceq 'consume' })
    $refunded = @($actionResults | Where-Object { $_.branch -ceq 'refund' })
    $controls = @($actionResults | Where-Object { $_.branch -ceq 'zero_build' })
    if ($CaseId -ceq 'contention') {
        Need ($refunded.Count -eq 1 -and $controls.Count -eq 1 -and $paid.Count -eq 0 -and $c.actions.Count -eq 2) ($label + ': exactly actual zero-cost A and positive B refund')
        $winnerCandidates = @($actionResults | Where-Object { $_.branch -cin @('consume','zero_build') -and $_.facility_created -eq $true })
        foreach ($refund in $refunded) {
            $winners = @($winnerCandidates | Where-Object { $_.action_id -cne $refund.action_id -and
                $_.actor_id -ceq $refund.actor_id -and $_.card_instance_id -cne $refund.card_instance_id -and
                $_.target_slot_id -ceq $refund.target_slot_id -and
                $checkpointOrdinals[$_.after] -lt $checkpointOrdinals[$refund.after] })
            Need ($winners.Count -ge 1) ($label + ': actual earlier distinct A BUILD creates the same slot before positive B refund')
        }
    } else {
        Need ($paid.Count -eq 1 -and $refunded.Count -eq 0 -and $controls.Count -eq 0 -and $c.actions.Count -eq 1) ($label + ': exactly one standalone positive consume with no refund')
    }
    $streams = Verify-Streams $c.streams $files $bytes $Mode ($label + ': complete event evidence')
    Verify-Macro $c.macro_boundaries $files $c.player_ids $Mode ($label + ': original macro evidence')
    $resultRaw = Read-ByteFile (Join-Path $rootPath 'RESULT.json')
    $result = Read-StrictJson $resultRaw ($label + ': original RESULT')
    Need-FeeResult $result $c ($label + ': original RESULT')
    return [pscustomobject]@{Root=$rootPath;Catalogue=$c;CatalogueSha256=(Hash-Bytes $catalogueRaw);
        ResultSha256=(Hash-Bytes $resultRaw);Files=$files;FileSummaries=$fileSummaries;Bytes=$bytes;Strict=$inferredStrict;
        Streams=$streams;ActionArithmetic=$actionResults;PaidCount=$paid.Count;RefundCount=$refunded.Count;ZeroControlCount=$controls.Count}
}

function Get-FeeComparisonContract([string]$ParameterSet, [bool]$SuccessPairSelected) {
    Need ($ParameterSet -cin @('FourArm','SuccessPair')) 'exact comparison parameter set'
    if ($ParameterSet -ceq 'SuccessPair') {
        Need $SuccessPairSelected 'SuccessPair switch must be explicitly true'
        return [pscustomobject]@{
            SuccessOnly=$true
            PairCount=1
            CaseBase='E:\SpaceSyndicateData\evidence\ae850e00e6a28132\fee-success-slot-candidate-20261020-001\actual-run-001'
            Schema='V076LegacyNonzeroFeeSuccessPairOfflineRawCompareV1'
            Scope='LEGACY_NONZERO_FEE_SUCCESS_ONLY_OFF_ON_RAW_SAMPLE_ONLY'
            PassStatus='PASS_BOUNDED_LEGACY_FEE_SUCCESS_OFF_ON_RAW_EQUALITY'
        }
    }
    Need (-not $SuccessPairSelected) 'FourArm cannot select SuccessPair'
    return [pscustomobject]@{
        SuccessOnly=$false
        PairCount=2
        CaseBase='E:\SpaceSyndicateData\evidence\ae850e00e6a28132\formal-entry-successor-execution-20261018-001\legacy-nonzero-fee-qa-static-20261018-001\actual-run-001'
        Schema='V076LegacyNonzeroFeeOfflineRawCompareV1'
        Scope='LEGACY_NONZERO_FEE_CONSUME_BUILD_REFUND_OFF_ON_RAW_SAMPLE_ONLY'
        PassStatus='PASS_BOUNDED_LEGACY_FEE_OFF_ON_RAW_EQUALITY'
    }
}
function Need-FeeReportContract($Report, $Contract) {
    Need ($Report -is [Collections.IDictionary]) 'comparison report object'
    Need ($Contract.SuccessOnly -is [bool]) 'contract exact success-only flag'
    foreach ($binding in @(
        @('schema','Schema'), @('scope','Scope'), @('status','PassStatus')
    )) {
        Need ($Report[$binding[0]] -is [string] -and
              $Report[$binding[0]] -ceq $Contract.($binding[1])) ('report exact contract ' + $binding[0])
    }
    Need-Boolean $Report.formal_qualification_claimed $false 'report cannot claim formal qualification'
    Need-Array $Report.cases 'report cases'
    $expectedCount = if ($Contract.SuccessOnly) { 1 } else { 2 }
    Need-Integer $Contract.PairCount $expectedCount $expectedCount 'contract exact selected pair count'
    Need ($Report.cases.Count -eq $Contract.PairCount) 'report complete selected case count'
    $caseIds = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($case in $Report.cases) {
        Need ($case -is [Collections.IDictionary] -and $case.case_id -is [string] -and
              $caseIds.Add($case.case_id)) 'report unique exact case identity'
        Need ($case.status -is [string] -and $case.status -ceq 'PASS_BOUNDED_RAW_AND_MIRROR_ARITHMETIC') 'report selected case passed'
    }
    Need ($caseIds.Contains('success')) 'report success case required'
    if ($Contract.SuccessOnly) {
        Need ($caseIds.Count -eq 1) 'success-only report cannot include or claim contention'
        Need ($Report.Contains('refund_status') -and $Report.refund_status -is [string] -and
              $Report.refund_status -ceq 'NOT_RUN_UNPROVED') 'success-only refund remains not run and unproved'
    } else {
        Need ($caseIds.Count -eq 2 -and $caseIds.Contains('contention')) 'FourArm requires success and contention'
        Need (-not $Report.Contains('refund_status')) 'FourArm retains original report fields'
    }
}
$passStatus = 'PASS_BOUNDED_LEGACY_FEE_OFF_ON_RAW_EQUALITY'
$report = [ordered]@{
    schema='V076LegacyNonzeroFeeOfflineRawCompareV1'
    status='FAIL'
    scope='LEGACY_NONZERO_FEE_CONSUME_BUILD_REFUND_OFF_ON_RAW_SAMPLE_ONLY'
    engine_started=$false
    project_written=$false
    run_artifacts_written=$false
    variant_payload_decoded=$false
    mirror_arithmetic_basis='PINNED_SOURCE_SAME_COPY_JSON_MIRRORS_NOT_INDEPENDENT_VARIANT_DECODING'
    runtime_completion_marker_checked=$false
    native_engine_log_zero_checked=$false
    host_result_success_checked=$false
    full_runtime_closure_claimed=$false
    gdp_rule_authority_changed=$false
    formal_qualification_claimed=$false
    cases=@()
    mismatch=$null
    failure=''
}
try {
    $contract = Get-FeeComparisonContract $PSCmdlet.ParameterSetName ([bool]$SuccessPair.IsPresent)
    $CaseBase = $contract.CaseBase
    $passStatus = $contract.PassStatus
    $report.schema = $contract.Schema
    $report.scope = $contract.Scope
    if ($contract.SuccessOnly) { $report.refund_status = 'NOT_RUN_UNPROVED' }
    $expectedRaw = Read-ByteFile (Guard-Existing $ExpectedSourceBindingsJson $false)
    Need ((Hash-Bytes $expectedRaw) -ceq $ExpectedSourceBindingsSha256) 'independent expected source binding JSON SHA'
    $expected = Read-StrictJson $expectedRaw 'expected actual source bindings'
    Need-Closed $expected @('schema','candidate_path','source_bindings','closure') 'expected actual source bindings'
    Need ($expected.schema -ceq 'V076LegacyNonzeroFeeExpectedSourceBindingsV1' -and
          $expected.closure -ceq 'SOURCE_PINS_ONLY_NOT_FULL_RUNTIME_CLOSURE') 'expected source binding closed scope'
    Need ($expected.candidate_path -ceq 'res://tests/v076_legacy_nonzero_fee_contract_test.gd') 'exact legacy fee QA candidate'
    Need-SourceMap $expected.source_bindings $expected.candidate_path 'independent expected actual post-MCP source map'
    $pairs = @(
        [pscustomobject]@{CaseId='success';Off=$SuccessOffRoot;On=$SuccessOnRoot}
    )
    if (-not $contract.SuccessOnly) {
        $pairs += [pscustomobject]@{CaseId='contention';Off=$ContentionOffRoot;On=$ContentionOnRoot}
    }
    $allRoots = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $caseReports = [Collections.Generic.List[object]]::new()
    foreach ($pair in $pairs) {
        $off = Load-FeeRun $pair.Off $pair.CaseId 'OFF' $expected
        $on = Load-FeeRun $pair.On $pair.CaseId 'ON' $expected
        Need ($allRoots.Add($off.Root) -and $allRoots.Add($on.Root)) 'four distinct actual E evidence roots'
        Need (Equal-Value $off.Catalogue.player_ids $on.Catalogue.player_ids) ($pair.CaseId + ': identical actual seats/order')
        Need ($off.Strict.Count -eq $on.Strict.Count) ($pair.CaseId + ': complete strict artifact count')
        $offNames = $off.Strict.ToArray(); $onNames = $on.Strict.ToArray()
        [Array]::Sort($offNames, [StringComparer]::Ordinal)
        [Array]::Sort($onNames, [StringComparer]::Ordinal)
        Need (Equal-Value $offNames $onNames) ($pair.CaseId + ': exact independently derived strict artifact set')
        $strictSummary = [Collections.Generic.List[object]]::new()
        foreach ($name in $offNames) {
            if (-not (Equal-Bytes $off.Bytes[$name] $on.Bytes[$name])) {
                $report.mismatch = [ordered]@{case_id=$pair.CaseId;artifact=$name;kind='COMPLETE_ORIGINAL_FILE_BYTES';
                    first_byte_offset=(First-ByteDifference $off.Bytes[$name] $on.Bytes[$name]);
                    off_bytes=$off.Bytes[$name].Length;on_bytes=$on.Bytes[$name].Length;
                    off_sha256=(Hash-Bytes $off.Bytes[$name]);on_sha256=(Hash-Bytes $on.Bytes[$name])}
                Need $false ($pair.CaseId + ': strict raw bytes differ, including original type encoding/time: ' + $name)
            }
            $strictSummary.Add([ordered]@{artifact=$name;bytes=$off.Bytes[$name].Length;sha256=(Hash-Bytes $off.Bytes[$name]);whole_bytes_equal=$true})
        }
        Need (Equal-Value $off.Catalogue.checkpoints $on.Catalogue.checkpoints) ($pair.CaseId + ': entire same-copy checkpoint mirrors/full clocks/IDs match')
        Need (Equal-Value $off.Catalogue.actions $on.Catalogue.actions) ($pair.CaseId + ': entire original action/result/receipt bindings match')
        Need ($off.Catalogue.macro_boundaries.rows.Count -eq $on.Catalogue.macro_boundaries.rows.Count) ($pair.CaseId + ': natural macro boundary count')
        for ($i = 0; $i -lt $off.Catalogue.macro_boundaries.rows.Count; $i++) {
            $leftRow = $off.Catalogue.macro_boundaries.rows[$i]; $rightRow = $on.Catalogue.macro_boundaries.rows[$i]
            Need ($leftRow.batch_before -eq $rightRow.batch_before -and $leftRow.batch_after -eq $rightRow.batch_after -and
                  (Equal-Value $leftRow.clock $rightRow.clock)) ($pair.CaseId + ': actual whole original macro clock/batch retained and equal')
        }
        $leftNative = $off.Streams.Native.Items; $rightNative = $on.Streams.Native.Items
        Need ($leftNative.Count -eq $rightNative.Count) ($pair.CaseId + ': every native event count')
        for ($index = 0; $index -lt $leftNative.Count; $index++) {
            if (-not (Equal-Bytes $leftNative[$index] $rightNative[$index])) {
                $report.mismatch = [ordered]@{case_id=$pair.CaseId;artifact='native-ordered-events.bin';kind='COMPLETE_OPAQUE_INNER_EVENT';
                    event_index=$index;first_byte_offset=(First-ByteDifference $leftNative[$index] $rightNative[$index]);
                    off_sha256=(Hash-Bytes $leftNative[$index]);on_sha256=(Hash-Bytes $rightNative[$index])}
                Need $false ($pair.CaseId + ': entire original native event differs at ordinal ' + $index)
            }
        }
        $caseReports.Add([ordered]@{case_id=$pair.CaseId;status='PASS_BOUNDED_RAW_AND_MIRROR_ARITHMETIC';
            strict_artifacts=$strictSummary.ToArray();native_event_count=$leftNative.Count;
            positive_consume_counts=[ordered]@{OFF=$off.PaidCount;ON=$on.PaidCount};
            positive_refund_counts=[ordered]@{OFF=$off.RefundCount;ON=$on.RefundCount};
            zero_setup_control_counts=[ordered]@{OFF=$off.ZeroControlCount;ON=$on.ZeroControlCount};
            action_arithmetic=[ordered]@{OFF=$off.ActionArithmetic.ToArray();ON=$on.ActionArithmetic.ToArray()};
            complete_transport_counts=[ordered]@{OFF=$off.Streams.Transport.Count;ON=$on.Streams.Transport.Count};
            catalogue_sha256=[ordered]@{OFF=$off.CatalogueSha256;ON=$on.CatalogueSha256};
            result_sha256=[ordered]@{OFF=$off.ResultSha256;ON=$on.ResultSha256};
            all_preserved_artifact_bindings=[ordered]@{OFF=$off.FileSummaries.ToArray();ON=$on.FileSummaries.ToArray()}})
    }
    $report.status=$passStatus
    $report.cases=$caseReports.ToArray()
    $report.expected_source_bindings_sha256=$ExpectedSourceBindingsSha256
    $report.limitations=$Limitations
    $report.complete_files_retained_without_cross_mode_equal_claim=@('complete-ordered-events.bin','transport-events.bin','macro-boundaries.bin','RESULT.json')
    $report.external_runtime_gates_required=@('fresh original GD final PASS completion marker and native exit zero',
        'complete native engine log zero errors without filtering','actual guarded host success with complete capture',
        'actual complete MCP byte readback source map and its provenance, not preparation hash reuse')
    Need-FeeReportContract $report $contract
} catch {
    $report.status='FAIL'
    $report.failure=$_.Exception.Message
}
$report | ConvertTo-Json -Depth 64
if ($report.status -cne $passStatus) { exit 1 }
exit 0
