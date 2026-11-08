# 2026-11-05 source recovery checkpoint — HOLD

This branch preserves the latest locally verified Space Syndicate source
worktree snapshot for cross-device development. It is **not** a release,
runtime-validated baseline, formal adoption, or a green Required/Human/Product
Gate. It does not replace `main`, PR #93, or any existing branch.

The source snapshot manifest SHA-256 is
`500633db35eb18669492f6aba22f6995295103ebd67a4107c274e2a246574ad3`.
All 8,886 selected snapshot files were rehashed against that manifest. The
current original worktree also matches all 8,886 files, with no additional
files in the selected product-root scope. Later unrelated reports, machine
data and external evidence are outside that scope.

The public payload retains 8,885 snapshot files byte-for-byte. One document,
`USER_INTENT_INHERITANCE.md`, is intentionally omitted because it contains
private conversation/message locator information. Its original and the full
private recovery archive remain unchanged locally. The public manifest records
the exact included paths, sizes, SHA-256 and raw Git blob identities. Historical
`FILE_MANIFEST.json` and migration documents remain historical records, not
the current payload inventory.

The parent is the Registry-declared source anchor
`c74093a01092a991562cca0d5ee89c12e364e9cf`; this preserves existing Git history
without asserting historical MCP writes or acceptance for the uncommitted
snapshot delta. Its tree matches the Registry anchor. V073/V074/V075 ancestor
commits and the fixed V076 Gate root are available in the public repository.
That recovery does not close the separate evidence/provenance HOLD.

No source, test, tool, CI, or behavioral configuration bytes were modified for
this transfer. Existing `candidates/` and other historical candidate files stay
in their original paths and are not promoted to production. The separate
11/07 two-method driver patch, focused engine test and synthetic static review
were not applied and are not part of this checkpoint.

## Checks and limitations

- Source names/content were scanned for common credentials, player-save names,
  private machine directories, executable/archive outputs and LFS pointers;
  none were found in the selected source payload. This is a bounded scan, not
  a guarantee against every conceivable secret.
- The maximum source file is 17,032,620 bytes. No engine, export, Git database,
  `.godot`, `.codex-godot`, authentication token or real player profile is
  included in the checkpoint tree.
- A static explicit-resource scan examined 6,792 loads/dependencies and found
  one missing legacy tool dependency:
  `scenes/tools/RoleTablePortraitPreviewCapture.tscn` references absent
  `scenes/tools/RoleTablePortraitPreview.tscn`. No repair was made.
- Godot 4.7 and fresh imports are external dependencies. The source does not
  include a native extension or an external package-manager dependency file.
  Frozen historical evidence on other devices/drives is not included.
- The actual snapshot continuation entry returns HOLD with no selected task.
  This transfer did not execute Godot, compile GDScript, play a scene, measure
  performance, or perform human playtesting. Earlier or synthetic results do
  not become current engine acceptance.
- Existing CI definitions are preserved. This new source-only branch is not
  an approval to open/merge a PR, dispatch a frozen formal attempt, mark Ready,
  tag or cut over production. Any observed CI result must be tied to its exact
  commit and reported separately.

## Continue on another device

Clone the existing repository normally (not a source ZIP) and select this
checkpoint branch. Read `AGENTS.md`, `MIGRATION_README.md`, this notice and the
public manifest before executing anything. Keep all UID/import sidecars.
Perform the documented source/recovery-mode inspection first, install a
verified compatible Godot separately, and configure fresh machine-local storage,
MCP credentials and project identity through supported workflows.

Do not copy old authentication/connection records or weaken identity guards.
An unresolved startup refusal on the current device is not permission to
change paths or fabricate records to evade it. Run the read-only continuation
entry on the real checkout and reconcile its HOLD explicitly before normal
development dispatch. Do not infer playability or release eligibility from
successful Git transfer or manifest verification.
