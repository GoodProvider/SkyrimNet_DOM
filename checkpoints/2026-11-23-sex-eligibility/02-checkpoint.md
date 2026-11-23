# Checkpoint 02: DOM action eligibility verified in game

Repo `SkyrimNet_DOM` · branch `dom-slave-state` · baseline `83e3960` (this checkpoint is committed together with the wheel work from `checkpoints/2026-11-19-wheel`)

Logs: no new snapshot. The evidence for the fix is in [logs/2026-11-23-08-59-41/](logs/2026-11-23-08-59-41/MANIFEST.txt) (see [01-checkpoint.md](01-checkpoint.md)).

## Goal

Slave Coralyn (29000D95) should be offered `DOMSLAVE_Sexual_Activities` and the other `DOMSlave_*` actions.

## Results

Verified in game by the user on 2026-11-23 with the rebuilt DLL and YAMLs from checkpoint 01:

| Fix | File | Status |
|-----|------|--------|
| Echo guard decorator returns `"1"` / `"0"` | `SKSE_Source/src/Obedience/ReactedDecorator.cpp` | Verified |
| Echo guard is `comparisonOperator: "<"`, `expectedValue: 1` | `goodprovider.dom/actions/*.yaml` (64) | Verified: DOM actions are eligible again |
| `\` → `\\` in the `dom.wheel.key` description | `config/plugins/SkyrimNet_DOM/manifest.yaml` | Verified: DOM settings load |

## Findings

- Checkpoint 01's inference holds. SkyrimNet compares the decorator's string `"0"` numerically with `< 1`, but a string `"false"` never matches the YAML bool `false`, and it logs no error either way. The quirk is recorded in `KNOWLEDGEBASE.md`.
- The fallback (Papyrus early return on `JustReacted`) was not needed.

## Not yet tested

Nothing beyond the user's verification report. In particular, no logs were captured to confirm the 15 s echo-guard window after a wheel order.

## Next

1. Optional: capture a log after a wheel order to confirm the DOM actions are hidden for about 15 s, then come back.
2. Release prep for the Unreleased block in `CHANGELOG-player.md`. It needs the next SkyrimNet_SexLab release (Shift+`\` and Clean or prepare).
