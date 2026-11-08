extends RefCounted

# Captured048 immutable native intake; only the eight locked public targets.
# Integer JSON values are emitted as GDScript integer literals, not parsed at runtime.
const EVIDENCE_SHA256 := "597D0A12E74AD62C2B40DF532D8E15F24114DE00A2F9F14EEC203D3DC7BFC9B0"
const SUBMISSION_ID := "v076.production.military.intent.v075.sample.000063"
const ORIGINAL_OUTCOME := "fizzled"
const ORIGINAL_REASON := "facility_damage_intent_build_failed"
const LOCK := {
  "action_slot_id": "combat.military.assault_region.ad590a06e908",
  "asset_reservation_id": "reservation.private.direct.action.v076.production.military.intent.v075.sample.000063",
  "bound_action_created": false,
  "card_definition_id": "unit.military.submarine_fleet.rank_1",
  "card_instance_id": "dbg.player.local.000013",
  "card_rank": 1,
  "committed_escrow_revision": 4,
  "contract_id": "LockedMilitaryMissionV1",
  "lock_fingerprint": "be185ec394270c30a0c9200c53dbac80676e1f107b7d0fce96daaef1ff472713",
  "locked_facility_targets": [
    {
      "expected_generation": 2,
      "expected_owner_player_id": "player.ai.1",
      "facility_type": "market",
      "industry_id": "technology",
      "target_facility_id": "facility.030be74230c9c8f6ed1d3465"
    },
    {
      "expected_generation": 1,
      "expected_owner_player_id": "player.ai.3",
      "facility_type": "factory",
      "industry_id": "energy",
      "target_facility_id": "facility.2ab9611dfd2c58e17e50edcf"
    },
    {
      "expected_generation": 1,
      "expected_owner_player_id": "player.ai.1",
      "facility_type": "factory",
      "industry_id": "technology",
      "target_facility_id": "facility.36d83eaf1d159474f32bbb7a"
    },
    {
      "expected_generation": 1,
      "expected_owner_player_id": "player.ai.2",
      "facility_type": "market",
      "industry_id": "industry",
      "target_facility_id": "facility.5ae14b4468ad8f533eafb250"
    },
    {
      "expected_generation": 1,
      "expected_owner_player_id": "player.ai.3",
      "facility_type": "factory",
      "industry_id": "life",
      "target_facility_id": "facility.a73b1572ab3badb443efa980"
    },
    {
      "expected_generation": 1,
      "expected_owner_player_id": "player.ai.2",
      "facility_type": "market",
      "industry_id": "energy",
      "target_facility_id": "facility.aaec455c5b24f7583a2b4588"
    },
    {
      "expected_generation": 1,
      "expected_owner_player_id": "player.ai.3",
      "facility_type": "market",
      "industry_id": "shipping",
      "target_facility_id": "facility.e82c30efe46f52a869d271c4"
    },
    {
      "expected_generation": 1,
      "expected_owner_player_id": "player.ai.1",
      "facility_type": "factory",
      "industry_id": "commerce",
      "target_facility_id": "facility.fb37acf5582b8c7f8128ae38"
    }
  ],
  "mission_id": "mission.v076.production.military.intent.v075.sample.000063",
  "mission_state": "locked",
  "monster_damage": 0,
  "owner_player_id": "player.local",
  "persistent_source_created": false,
  "public_target_region_id": "",
  "region_strike_damage_budget": 5,
  "request_id": "v076.production.military.intent.v075.sample.000063",
  "ruleset_id": "v0.7.5",
  "schema_version": 1,
  "source_effect_id": "effect.v076.production.military.intent.v075.sample.000063",
  "target_monster_owner_player_id": "",
  "target_monster_revision": -1,
  "target_monster_source_instance_id": "",
  "target_region_id": "region.000",
  "target_region_revision": 1,
  "target_reselection_allowed": false,
  "target_source_generation": 0,
  "task_kind": "assault_region"
}

const PUBLIC_TARGETS := [
  {
    "facility_id": "facility.fb37acf5582b8c7f8128ae38",
    "facility_generation": 1,
    "owner_player_id": "player.ai.1",
    "region_id": "region.000",
    "facility_type": "factory",
    "industry_id": "commerce",
    "status": "active"
  },
  {
    "facility_id": "facility.2ab9611dfd2c58e17e50edcf",
    "facility_generation": 1,
    "owner_player_id": "player.ai.3",
    "region_id": "region.000",
    "facility_type": "factory",
    "industry_id": "energy",
    "status": "active"
  },
  {
    "facility_id": "facility.a73b1572ab3badb443efa980",
    "facility_generation": 1,
    "owner_player_id": "player.ai.3",
    "region_id": "region.000",
    "facility_type": "factory",
    "industry_id": "life",
    "status": "active"
  },
  {
    "facility_id": "facility.36d83eaf1d159474f32bbb7a",
    "facility_generation": 1,
    "owner_player_id": "player.ai.1",
    "region_id": "region.000",
    "facility_type": "factory",
    "industry_id": "technology",
    "status": "active"
  },
  {
    "facility_id": "facility.aaec455c5b24f7583a2b4588",
    "facility_generation": 1,
    "owner_player_id": "player.ai.2",
    "region_id": "region.000",
    "facility_type": "market",
    "industry_id": "energy",
    "status": "active"
  },
  {
    "facility_id": "facility.5ae14b4468ad8f533eafb250",
    "facility_generation": 1,
    "owner_player_id": "player.ai.2",
    "region_id": "region.000",
    "facility_type": "market",
    "industry_id": "industry",
    "status": "active"
  },
  {
    "facility_id": "facility.e82c30efe46f52a869d271c4",
    "facility_generation": 1,
    "owner_player_id": "player.ai.3",
    "region_id": "region.000",
    "facility_type": "market",
    "industry_id": "shipping",
    "status": "active"
  },
  {
    "facility_id": "facility.030be74230c9c8f6ed1d3465",
    "facility_generation": 2,
    "owner_player_id": "player.ai.1",
    "region_id": "region.000",
    "facility_type": "market",
    "industry_id": "technology",
    "status": "active"
  }
]
