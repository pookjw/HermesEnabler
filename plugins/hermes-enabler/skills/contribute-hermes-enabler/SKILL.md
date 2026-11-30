---
name: contribute-hermes-enabler
description: "Contribute changes to HermesEnabler 2: project layout, research notes, offsets/plists, tests, IPA script, and safe contribution practices."
---

# Contribute to HermesEnabler

Use this skill when editing the codebase, adding watchOS support, adjusting MobileGestalt handling, or documenting research. License: MIT (Copyright Jinwoo Kim). The project incorporates code from [Gester](https://github.com/sasobhabha/Gester) — keep that credit.

## Where code lives

| Path | Role |
| --- | --- |
| `HermesEnabler2/` | watchOS app (Swift UI, `BQCore` ObjC core, entitlements, `MGOffsets.plist`, `MGDefaults.plist`, localization) |
| `HermesCompanion/` | iPhone host / companion for packaging and connectivity |
| `HermesEnabler2.xcodeproj/` | Xcode project |
| `scripts/create_ipa.sh` | Unsigned IPA builder (macOS + Xcode) |
| `tests/` | C recovery validation tests and Python layout tests |
| `Research/` | Investigation notes (not Apple docs); see `Research/README.md` |
| `obsolete/` | Legacy tree — prefer current `HermesEnabler2` paths |

## Research before changing behavior

Read [`Research/README.md`](../../../../Research/README.md) and the relevant sub-note:

- MobileGestalt cache layout / offsets
- Recovery and backups
- OTA research workflow
- Watch face availability
- HealthKit probe (separate read-only research app)

Evidence labels in those notes (“code”, “static analysis”, “runtime observation”) matter: do not treat a matching cache UUID or a successful build as proof a feature works on a physical Watch.

## Practical contribution rules

1. Match existing patterns in `HermesEnabler2/` (Swift views + `BQCore` / plists) rather than introducing unrelated frameworks.
2. When adding build-specific offsets or defaults, update `MGOffsets.plist` / `MGDefaults.plist` carefully and document evidence in Research notes if the change is investigative.
3. Keep `scripts/create_ipa.sh` able to produce an IPA with an embedded `Watch/*.app` and no embedded provisioning profile.
4. Run or extend tests under `tests/` when touching recovery validation or Ultra layout logic (`BQRecoveryValidationTests.c`, `test_ultra_layouts.py`).
5. Never commit device MobileGestalt backups, serials, region codes tied to a real device, or OTA blobs. OTA files and generated analysis reports are intentionally not in the repo.
6. Update the root README (and localized READMEs when appropriate) if install steps, supported watchOS versions, or cautions change.
7. Use at-your-own-risk tone already present in the project; do not claim Apple endorsement.

## Agent checklist

- Point contributors at `Research/` before speculative MobileGestalt edits.
- Prefer minimal diffs; do not revive `obsolete/` unless the task is explicitly about legacy code.
- After code changes that affect packaging, verify the create_ipa / Xcode paths still embed the Watch app.
