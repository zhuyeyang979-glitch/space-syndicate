[CmdletBinding()]
param(
    [ValidatePattern('^[a-z0-9-]{4,100}$')][string]$RunLabel='army-batch-selfnorm-repair-488',
    [ValidateSet('1')][string]$PrivateSkillFlag='1',
    [ValidateSet('0','1')][string]$DeferTestInputsFlag='1',
    [ValidateSet('0','1')][string]$TerminalClockFlag='1',
    [ValidateSet('0')][string]$FingerprintFlag='0',
    [ValidateSet('0','1')][string]$ModeReadFlag='0',
    [ValidateSet('1')][string]$ArmyCaptureFlag='1',
    [ValidateSet('0','1')][string]$BatchPreviewFlag='0',
    [ValidateSet('0','1')][string]$KernelChainFlag='0',
    [ValidateSet('0','1')][string]$RegistrationReuseFlag='0',
    [ValidateSet('0','1')][string]$DetailPrefilterFlag='0',
    [ValidateSet('0','1')][string]$CompleteValidationFlag='0',
    [ValidateSet('0','1')][string]$PrepareLocalReadsFlag='0',
    [ValidateSet('0','1')][string]$PrepareLocalFullHashFlag='0',
    [ValidateSet('0','1')][string]$BoundedUiRenderFlag='0',
    [switch]$VerifyOnly
)
$ErrorActionPreference='Stop'
$project='D:\ss-v076-generation9-platform-qualification-7a2e10c7-001'
$entry=Join-Path $project 'tools\invoke_local_development.ps1'
$evidenceRoot='E:\SpaceSyndicateData\evidence\ae850e00e6a28132\combat-animation-20260930\'+$RunLabel
$profileRoot='E:\SpaceSyndicateData\profiles\ae850e00e6a28132\validation\'+$RunLabel
$godot='C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7-stable_win64.exe'
$utf8=[Text.UTF8Encoding]::new($false)
function SaveJ([string]$Name,$Value){[IO.File]::WriteAllText((Join-Path $evidenceRoot $Name),($Value|ConvertTo-Json -Depth 16),$utf8)}
if(Test-Path -LiteralPath $evidenceRoot){throw 'NEXT_MAIN_EVIDENCE_ALREADY_EXISTS'}
if(Test-Path -LiteralPath $profileRoot){throw 'NEXT_MAIN_PROFILE_ALREADY_EXISTS'}
$expected=@'
[
  {"sha256": "72C27279DCCA4CFCD0CD86695AF02CAEA5D5A54E0AFA7064F89ED31558541A72", "path": "scripts/v076/simulation/v076_authority_success_validator.gd"},
  {"sha256": "FB76CF5F0700C62AA83FAB084D73F3A2A864FF03BC5C8967F8E655663F327B0F", "path": "scripts/ui/v076/v076_readable_card_detail.gd"},
  {"sha256": "D3F9F9D47AA9DEF1436F44AA88CE1BC644DE0583E2F9DA230B16D454C1038850", "path": "scripts/v075/monster/v075_monster_source_core.gd"},
  {
    "sha256": "500479247800239E79662309736A198456212C547E01F6778FC12D4DCF263668", "path": "scripts/v076/direct_action/v076_v075_production_adapter_v1.gd"
  },
  {
    "sha256": "10F2B41754B8525CFCE992C30A039EA4AF96DE4BA2B6713529C332C238D57006", "path": "tests/v076_terminal_gui_route_readonly_observer.gd"
  },
  {
    "sha256": "A4927E4EAAD0512DB015B0174E2EE282167A2AE0A4FF228F37A030381CE6117B", "path": "scripts/presentation/v076_batch_combat_maintenance_pending.gd"
  },
  {
    "sha256": "222C6675E3F72B7E887081AFA86CA3DB5FAC4BDAA310AAFD398C9E319E3F7C68", "path": "scripts/v076/chapter/v076_military_chapter_objective.gd"
  },
  {
    "sha256": "D1C4B8E87CEA5137E0AEA1DF0307CC700102B90C160340E0166BB03A0370B058", "path": "scripts/v076/chapter/v076_chapter_objective_adapter.gd"
  },
  {
    "sha256": "185B0912B82A71F49A6BA5D1883DAB0F870A8FA8747F15FF8B297A81ECA107A6", "path": "scripts/v076/chapter/v076_military_chapter_witness.gd"
  },
  {
    "sha256": "C9236C66578DD1B8DC821D1ACBDA8CAD81E29C22DB11480AA807E63B1B2CFFFB", "path": "scripts/v076/direct_action/v076_military_withdrawal_identity.gd"
  },
  {
    "sha256": "2939BAFD762E9C1DC343AB66DB2155F7D35220681F468E958B6249D083CC1ED8", "path": "scripts/ui/bottom_countdown_bar.gd"
  },
  {
    "sha256": "0E75163DBBDA40FA61ADC3ED97FE0E8B727F9276FE90FBA946ECAC62291AC2A6", "path": "scripts/ui/v075/v075_combat_player_surface.gd"
  },
  {
    "sha256": "9DD8782661F449553D6EBD7BF556767C0F95CFC6649B8504574967DA6CC33804", "path": "scripts/v076/direct_action/v076_private_direct_action_input_owner_v1.gd"
  },
  {
    "sha256": "26CD08FAD019F723830E0AD3B304F52920BE9F26ED6A2E3309EC82BAABA8E816", "path": "scripts/presentation/v076_facility_damage_plan.gd"
  },
  {
    "sha256": "F421C94D2B0D5A29AF3EEAEFCD1D5AB32A9C231AFBA9C1AE1D74B338F2565881", "path": "scripts/presentation/v076_facility_damage_plan_worker_job.gd"
  },
  {
    "sha256": "BB75F1EEC3D5F5F0AF6F22E916F6EE92D0EBB2489CC7085163A2428730A5E994", "path": "scripts/v075/runtime/v075_public_action_batch_core.gd"
  },
  {
    "sha256": "30A5BF10275113DB848F71ACB9C7407D1A0FC56809A1FAE82C74CD65790A031F", "path": "scripts/v074/facility/v074_facility_runtime_core.gd"
  },
  {
    "sha256": "053299B83B352CB12DF92DCB197E55247F80DB769540D6D06AF73D0E3E69878A", "path": "scripts/v075/combat/v075_facility_combat_damage_bridge.gd"
  },
  {
    "sha256": "8270BDA05E0D518959E14D824910FD9A2665732EF13CCFF61CC829BB4601D285", "path": "scripts/v074/warehouse/v074_warehouse_runtime_policy.gd"
  },
  {
    "sha256": "E0034BAEA043D9458B2EE876977510D470D1ACA5819422E88F5803BE6B89FF96", "path": "scripts/presentation/v074/v074_planet_presentation_adapter_v1.gd"
  },
  {
    "sha256": "2D4EA044CA14BC1D3DE0907F309753856ABCCC38ACBEF5D3EA65EA8EDC18B288", "path": "scripts/presentation/v076_player_snapshot_tail.gd"
  },
  {
    "sha256": "61ABD97CE3303B05D42E829EC549A3684BF073EBBD66DB4A173A4ACC40B9DCF4", "path": "scripts/presentation/v076_public_dbg_monster_arrangement.gd"
  },
  {
    "sha256": "534360DA333751EC0BA69F0DBADF7018E10FC0981C4383EE9C2352616F34AC80", "path": "scripts/ui/planet_map_view.gd"
  },
  {
    "sha256": "30215F9B4A368D173FA353D204C8F98FD534309D13BDEC088997E72E79A3CEB6", "path": "scripts/ui/map/planet_city_marker.gd"
  },
  {
    "sha256": "7D8C7D4E88AC15F014BD09ED1637090B7C20A7AE8F94A6FEA4C1C49EC201772F", "path": "tests/v076_terminal_presentation_observer.gd"
  },
  {
    "sha256": "CD08F4C6F2ECA6F9D0BC8627C105EBFEB8673108FD2765C18311096E273AF04A", "path": "scripts/presentation/v076_parallel_public_resolution_lanes.gd"
  },
  {
    "sha256": "6D75291D2A8386950EB837EC5AA2C5C87875C61551B2736BA351D7789D65688A", "path": "tests/v076_human_chain_observation_helper.gd"
  },
  {
    "sha256": "F193745779D7FEDCCBB18BB880545EFF48985C7CCA8A360D686CD51CE58CBDD9", "path": "scripts/v07_adapters/v07_canonical_data_codec.gd"
  },
  {
    "sha256": "B0AFB6891956C818F3BDDD1491195E5C5CCEB16F722DBC6528B4B7364AA1BFBD", "path": "scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd"
  },
  {
    "sha256": "E3F3C34D025E9111A398EF74CDF45C825781CD5E542557B4FB0155ED04B06EAD", "path": "scripts/v07_semantic/v07_asset_batch_core.gd"
  },
  {
    "sha256": "BCD344BBC47235E461838F57C66B14CC8258DF7F7FC3E8621A799E201E94FE86", "path": "scripts/v07_semantic/v07_track_acquisition_authority_port.gd"
  },
  {
    "sha256": "E7C9BE8F8DE0078E077CC0F04C023E7EE0BEA3AF727ECBB270DF5592020DF9D4", "path": "scripts/ui/v075/v075_public_action_arrangement.gd"
  },
  {
    "sha256": "73FB4E32CE74663CF89B44731D5EE2E10295FB5C9476D22FF931283E0CBCE7AB", "path": "scripts/v073_runtime/v073_sample_runtime_owner.gd"
  },
  {
    "sha256": "69FBBF71B8930B1A12C9E2D8EAA19E35CC6B40EDCA02968E92A6B417CA77E827", "path": "scripts/v076/diagnostics/v076_ai_observation_witness_hashes.gd"
  },
  {
    "sha256": "3B7FA87E7D20C036DE7DA3124182196D9A642AB9FAD14C096E3F885BCBE868BD", "path": "tests/v076_natural_combat_debt_recovery_capture.gd"
  },
  {
    "sha256": "8901CA8D4DE641D934D1DBBB486D56F92B6BE1054BB4B1412B577620FFA36EE8", "path": "tests/v076_natural_combat_publication_ledger_profile.gd"
  },
  {
    "sha256": "306569D9A8B8C7896D7345DE9D5E2812B62F6E5D22081944BB136B70A4E770D6", "path": "tests/v076_natural_combat_projection_sections_profile.gd"
  },
  {
    "sha256": "1DC5AB79A4B6D923C03C0D7F6101CA406D8F3086F6AAB4CE23C4CA78C790F8E1", "path": "scripts/v075_runtime/v075_application_flow.gd"
  },
  {
    "sha256": "4C7B0C612F0681FBB7ABFB2CA79C278B0B17682C12A2897B01EC4C531EDFFC08", "path": "scripts/v075_runtime/v075_runtime_owner.gd"
  },
  {
    "sha256": "BBC7E7673E29D471AC0B6624D6660B8504EBDF589FE947DC33FF4781680FAD3D", "path": "scripts/ui/v075/v075_sample_game_screen.gd"
  },
  {
    "sha256": "4EDF2B638198DCFB642E85F33CE0E5358BCD9A2A30B05DDBC77CACFF4A92E639", "path": "scripts/v076/simulation/v076_deterministic_kernel.gd"
  },
  {
    "sha256": "1537FFD8EF9514FF28A50D32CE80976A5A73A55EF370289041DB7DCAC0A75D7D", "path": "scripts/v07_semantic/v07_unified_card_track_core.gd"
  },
  {
    "sha256": "E347311BCDD6DF32B9686666B396A7526B9376161EE404519A8C8D5FEC9F7785", "path": "scripts/v07_semantic/v07_dbg_deck_core.gd"
  },
  {
    "sha256": "F0AF8FD6648DFAC764D8D90A0ED86D0F96430354C1D0CAFE2FD44B183D2CD19E", "path": "scripts/presentation/v076_native_rollback_pre_read_stager.gd"
  },
  {
    "sha256": "0A06F99A7ED010595865ED7D1C339FE15516586891E60C2C912729A745D92932", "path": "scripts/v075/cards/v075_card_definition_registry.gd"
  },
  {
    "sha256": "E11C35A360997145D54830558BC7280E638B244767C4F4092DA002D493AF9FD3", "path": "scenes/main.tscn"
  },
  {
    "sha256": "5864188BE9236D5EFDE8D123260E972DD1C6B23DDAFB467D077F32F07ED12EF5", "path": "scripts/v075/ai/v075_combat_ai_adapter.gd"
  },
  {
    "sha256": "E1D39C7793AA2C61CD3E8DD3FE984159458C831D75AEAB38A2A001FA5B5E509C", "path": "scripts/v074/warehouse/v074_warehouse_card_catalog.gd"
  },
  {
    "sha256": "B150DD4F3BBADC2395B114E78B52C24D2BAE2147A8F14CB74B8D11E2DC5B56A0", "path": "scripts/v075/runtime/v075_combat_runtime_owner.gd"
  },
  {
    "sha256": "9F96D2D6CCDEE44508709F5117E1988220F31EE5281AB6A5414F6591BE046CFB", "path": "scripts/v074/track/v074_shared_sushi_track_core.gd"
  },
  {
    "sha256": "D28C43D4DBBF629ADD3562A8CFD9FAD2416879AC1F45C23CF32A8A7E7A48FED3", "path": "scripts/presentation/v076_native_actor_acquisition_checkpoint.gd"
  },
  {
    "sha256": "00B4816EB8A82447BDAA9E8DBEBCD9B075412C43C97259926CF547CD29762E44", "path": "scripts/ui/v075/v075_new_game_loading_overlay.gd"
  },
  {
    "sha256": "12EE89BFA00CF13658EF10FE0998E25ADC6969E568F38D055A957266B7DEB0BC", "path": "scripts/v076/chapter/v076_chapter_coordinator.gd"
  },
  {
    "sha256": "94DF3BC9980986675C274CCB5ECE515A71D526253C5ABFE85737E31D113767E3", "path": "scripts/ui/v076/v076_chapter_selection_panel.gd"
  },
  {
    "sha256": "3E09C38C3D079CF9B8DB75E9CD9905FB8CDCE81E6BF572E00FFA1FB061753216", "path": "scripts/ui/v076/v076_warehouse_practice_readonly_overlay.gd"
  },
  {
    "sha256": "865FE1E8D82B59772C522696C869E38172C7079422DD346AACB8356BCFAD0286", "path": "scenes/ui/v076/V076WarehousePracticeReadOnlyOverlay.tscn"
  },
  {
    "sha256": "645F0571E2108199A0587B0093E0338BE4955F901FCC2DDBD667AE26E01CFF25", "path": "scripts/ui/menu_overlay.gd"
  },
  {
    "sha256": "279C922FC6FBBE99EBAB39DE61DCEBC7017FE9409B472AAE66068C3F009F3B95", "path": "scripts/ui/menu_root_lobby.gd"
  },
  {
    "sha256": "71E0E1ADFDD23977BDF65746F2D0A71B142B87754C62B8EA25898930338052BB", "path": "scenes/ui/MenuOverlay.tscn"
  },
  {
    "sha256": "CA0EC8FD1AA0E83E6496075B6219083A77902C9A2236C912D18078D29E192B85", "path": "scripts/ui/v076/v076_monster_target_commitment.gd"
  },
  {
    "sha256": "4216BE2D84457E4D9A48538369EB77CA1D86591D52F31D1CA71C686B9A098CEB", "path": "scripts/ui/v076/v076_monster_confirm_edge_observer.gd"
  },
  {
    "sha256": "71F8249B36709D91249D7262CFA094775A43AF946D67E555D763A2E16A504157", "path": "tests/v076_natural_pending_ack_capture.gd"
  },
  {
    "sha256": "D5F94A8FD05433A89F8534E1FF1B4DE3BA4DF7D168BEC53F3CC51B4C9F2F9967", "path": "tests/v076_natural_kernel_failfast_diagnostic.gd"
  },
  {
    "sha256": "D64CE37DAA3634A97CE6FB3CFB5D4B40182839832D62922C7999441762F9F0B9", "path": "scenes/runtime/V075RuntimeComposition.tscn"
  },
  {
    "sha256": "43BD2F0ABF765FEE1830056CEA8C950DA9ED6EAECC72778840229B6ED8174BE5", "path": "scripts/presentation/v076_combat_attack_stage.gd"
  },
  {
    "sha256": "12A70D31E5C65704393BC211C3AAE2594CAAAC900C441102B1FD0D205637183D", "path": "scripts/presentation/v076_presentation_animation_director.gd"
  }
]
'@|ConvertFrom-Json
$sourceCheck=@(foreach($row in $expected){$hash=(Get-FileHash -LiteralPath (Join-Path $project $row.path) -Algorithm SHA256).Hash;@{path=$row.path;actual=$hash;expected=$row.sha256;matched=$hash -eq $row.sha256}})
if($VerifyOnly){[pscustomobject]@{status='READ_ONLY_SOURCE_PRECHECK_NOT_ENGINE_RUN';expected_source_count=$expected.Count;all_matched=@($sourceCheck|Where-Object {-not $_.matched}).Count -eq 0;mismatches=@($sourceCheck|Where-Object {-not $_.matched});private_skill_flag=$PrivateSkillFlag;movement_plan_flag='1';defer_test_inputs_flag=$DeferTestInputsFlag;terminal_clock_flag=$TerminalClockFlag;include_float_bridge=$false;E_or_D_writes=0;engine_runs=0}|ConvertTo-Json -Depth 5;return}
if(@($sourceCheck|Where-Object {-not $_.matched}).Count){throw ('NEXT_MAIN_SOURCES_NOT_SELECTED: '+(@($sourceCheck|Where-Object {-not $_.matched}|ForEach-Object {$_.path}) -join ', '))}
$before=@($sourceCheck|ForEach-Object {@{path=$_.path;sha256=$_.actual}})
$ownerSha=[string](@($before|Where-Object path -eq 'scripts/v075_runtime/v075_runtime_owner.gd')[0].sha256)
$flowSha=[string](@($before|Where-Object path -eq 'scripts/v075_runtime/v075_application_flow.gd')[0].sha256)
$flags=[ordered]@{
    V076_COMBAT_CAPTURE_ROOT=$evidenceRoot
    V076_COMBAT_NO_FRAME_READBACK='1'
    V076_DRAWN_FRAME_PRIMITIVE_DIAGNOSTIC='1'
    V076_CAPTURE_RESOLVED_ARMY_FIRST=$ArmyCaptureFlag
    V076_NATURAL_DEFER_TEST_INPUT_DURING_EPISODE=$DeferTestInputsFlag
    SPACE_SYNDICATE_EXPERIMENTAL_TERMINAL_CLOCK_IDENTITY=$TerminalClockFlag
    V076_NATURAL_MIDRUN_CHECKPOINTS='1'
    V076_FACILITY_LIFECYCLE_TRACE='0'
    V076_DIAGNOSTIC_MONSTER_CONFIRM_EDGE='1'
    V076_NATIVE_REGISTRATION_REUSE=$RegistrationReuseFlag
    V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER=$DetailPrefilterFlag
    V076_PLANET_STATIC_GEOMETRY_MEMO='0'
    V076_KERNEL_COMPLETE_SUCCESS_VALIDATION=$CompleteValidationFlag
    V076_NATIVE_PREPARE_LOCAL_READS=$PrepareLocalReadsFlag
    V076_NATIVE_PREPARE_LOCAL_FULL_HASH=$PrepareLocalFullHashFlag
    V076_BOUNDED_PUBLIC_RAIL_RENDER=$BoundedUiRenderFlag
    V076_NATIVE_TRACK_FINGERPRINT_SINGLE_DETACH=$FingerprintFlag
    V076_MONSTER_MODE_SAME_CALL_STATE_READ=$ModeReadFlag
    V076_MONSTER_SINGLE_CARD_PREBIND_BATCH=$BatchPreviewFlag
    V076_KERNEL_COMMAND_HASH_CHAIN_REUSE=$KernelChainFlag
    V076_TEST_OWNED_EMBEDDED_VIEW_GUI='1'
    V076_NATURAL_DEFER_VIEW_FAILURE_TO_FINISH='1'
    SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER='1'
    SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING='1'
    SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING='1'
    SPACE_SYNDICATE_EXPERIMENTAL_MONSTER_RECEIPT_DRAIN_PENDING='1'
    SPACE_SYNDICATE_EXPERIMENTAL_MONSTER_FACILITY_PLAN_PENDING='1'
    SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_SKILL_FACILITY_PENDING=$PrivateSkillFlag
    V076_PARALLEL_PUBLIC_LANES_EXPERIMENT='1'
    SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING='1'
    SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE='1'
    V076_NATURAL_FAULT_EXPECTED_OWNER_SHA256=$ownerSha
    V076_NATURAL_FAULT_EXPECTED_FLOW_SHA256=$flowSha
}
$args=@('--rendering-method','gl_compatibility','--rendering-driver','opengl3','--','--terminal-hidden-input=true')
# Managed storage capacity check BEFORE any evidence/profile output materializes.
# All thresholds and .25 GiB estimate remain installed-policy values.
$check=& $entry -Action Check -ProjectPath $project -TaskClass Small -ExpectedWriteGiB 0.25 -TestWindowMode Hidden -EvidenceRoot $evidenceRoot -IsolatedUserDataRoot $profileRoot -GodotPath $godot
New-Item -ItemType Directory -Path $evidenceRoot -Force|Out-Null
SaveJ 'root-managed-check.json' ($check -join [Environment]::NewLine)
SaveJ 'root-source-before.json' $before
SaveJ 'root-source-and-launch.json' @{source_before=$before;count=$before.Count;no_pixels=$true;scenario='8p/16/900626424/1600x960/nativeOpenGL/vsync1';V5_strategy='legal_monster_first_existing_starter_pair_commodity_then_spare_free_starter_for_dbg_capacity';test_arguments=$args;flags=$flags;configuration=@{players=8;regions=16;seed=900626424;map_seed=900626424;window='1600x960';renderer_requested='opengl3';vsync_disable_argument=$false;movement_plan_flag='1';private_skill_flag=$PrivateSkillFlag;defer_test_inputs_flag=$DeferTestInputsFlag;terminal_clock_flag=$TerminalClockFlag;fingerprint_single_detach_flag=$FingerprintFlag;monster_mode_same_call_state_read_flag=$ModeReadFlag;monster_single_card_prebind_batch_flag=$BatchPreviewFlag;kernel_command_hash_chain_reuse_flag=$KernelChainFlag;hidden_root_embedder_mouse_route_not_OS_focus_or_physical_occlusion_acceptance=$true;resolved_army_first_capture_flag=$ArmyCaptureFlag;native_registration_reuse_flag=$RegistrationReuseFlag;card_detail_prefilter_flag=$DetailPrefilterFlag;kernel_complete_success_validation_flag=$CompleteValidationFlag;native_prepare_local_reads_flag=$PrepareLocalReadsFlag;native_prepare_local_full_hash_flag=$PrepareLocalFullHashFlag};scope='real Main V5; resolved Army visible AttackStage; bounded primitive counters outside sampling; no pixels; gameplay rules unchanged';original90s_action_and360s_human_and480s_runner_budgets_preserved=$true;starter_max_same_target_confirm_calls=3;monster_binding='strict complete typed business packet; only forward global Monster revision and derived identity tokens refreshed';diagnostic_monster_confirm_edge='opt-in fixed local scalars at actual official handler';only_pair_switch='Declared paired flags only; exact values retained in flags and configuration; source identity checked before/after and across pair';raw_capture_and_failures_preserved=$true;full_authority_or_resource_injection_added=$false;flow_phase_timers_v3=$true;used_synchronous_fallback_ready_counter_required=$true;matched_same_input_fps_comparison=$false;matched_episode_identity_and_full_effect_requires_comparison_after_both_runs=$true;isolated_profile=$profileRoot;expected_write_gib=0.25;public_release_authorized=$false;personal_Library_delivery_user_authorized=$true;frame_readback=$false;sampled_video_or_component_success_is_not_fluidity_acceptance=$true}
$previous=@{};foreach($name in $flags.Keys){$previous[$name]=[Environment]::GetEnvironmentVariable($name,'Process')}
$runCode=1
try{
    foreach($name in $flags.Keys){[Environment]::SetEnvironmentVariable($name,[string]$flags[$name],'Process')}
    & $entry -Action Test -ProjectPath $project -TestScript 'res://tests/v076_natural_kernel_failfast_diagnostic.gd' -TestWindowMode Hidden -TaskClass Small -ExpectedWriteGiB 0.25 -EvidenceRoot $evidenceRoot -IsolatedUserDataRoot $profileRoot -GodotPath $godot -TimeoutSeconds 480 -ExpectedCompletionMarker 'V076_NATURAL_COMBAT_ANIMATION_CAPTURE|status=PASS' -TestArgument $args | Set-Content -LiteralPath (Join-Path $evidenceRoot 'root-runner-console.json') -Encoding utf8NoBOM
    $runCode=$LASTEXITCODE
}finally{
    foreach($name in $flags.Keys){[Environment]::SetEnvironmentVariable($name,$previous[$name],'Process')}
    $after=@(foreach($row in $before){$hash=(Get-FileHash -LiteralPath (Join-Path $project $row.path) -Algorithm SHA256).Hash;@{path=$row.path;before=$row.sha256;after=$hash;unchanged=$row.sha256 -eq $hash}})
    SaveJ 'root-source-after.json' @{source_after=$after;all_unchanged=@($after|Where-Object {-not $_.unchanged}).Count -eq 0;exit_code=$runCode}
}
if(Test-Path -LiteralPath (Join-Path $evidenceRoot 'root-runner-console.json')){(Get-Content -LiteralPath (Join-Path $evidenceRoot 'root-runner-console.json') -Raw|ConvertFrom-Json)|Select-Object run_id,status,duration_seconds,exit_code,script_error_count,diagnostic_count,marker_found,result_json|ConvertTo-Json}
exit $runCode
