# 03 — DOM slave primary: stages follow DOM (impossible → 1..N−2, possible → N−1, melt → final)

Repo: SkyrimNet_DOM (`dom-slave-state`, baseline `c8aed0e`) + sibling SkyrimNet_SexLab (`main`, baseline `21c42c2d`, uncommitted edits from 02 + this session)
Logs: none new. This was a design change, and the last snapshot is [logs/2026-11-28-19-09-14/](logs/2026-11-28-19-09-14/).

## Goal

z-plan.md:31: when a DOM slave is the stage primary, the stages should follow DOM's state instead of the generic N−1 enjoyment bands. The user's rule:
- While orgasm is impossible, the stages advance by the level's fraction across stages 1..N−2.
- Enter N−1 when orgasm is possible.
- Go to the final stage on the orgasm.

## Decisions

- "Impossible" means `domChance == 0`, where `domChance` is the full DOM roll chance from `SetDomMeter`. "Possible" means `domChance > 0`, the HUD's "orgasm possible" bands.
- The impossible range is level 0 → 50 (`kDomAroused`, where `Handler_DOM.DomLevel` reads aroused), spread over stages 1..N−2. With 5 stages: above 16.7 → 2, above 33.3 → 3.
- `StageHoldCap` returns 0 for a DOM primary in every scene, so no cap pushes the stage past what DOM allows.
- The existing follow mechanics are kept: one forward step per 4 s, a back move after 3 s (so the stage returns to N−2 if the chance falls back to 0), `stageFloor`, and the resend.

## Passive arousal growth (checked, no tuning change)

- **Passive rate:** `PassiveRate` = `baseRate` (fixed per animation, from the stage timers) × role × jitter × mods × bonus × speed. It never reads the stage, so it is unchanged.
- **Stage spike:** `SetStage` adds +5 `domProgress` on a stage's first entry only (`spikedThrough`). The total stays at most 3 spikes in a 5-stage scene. The first two now come earlier: at level 16.7 / 33.3, instead of 25 / 50. Stage 4's spike comes when the chance first goes above 0, instead of at level 75. The feedback is negligible: one spike ≈ `IncreaseArousal(1)` ≈ +0.24 level.
- **No cap:** NPC-only DOM scenes run longer, at the same rate, until possible or the melt, so they accrue more total growth.

## Changes (uncommitted, SkyrimNet_SexLab)

- `SKSE_Source/src/OrgasmEngine.cpp`:
  - new `kDomAroused = 50.0f`;
  - `StageFollowPrimary` gets a DOM band branch, and the `stage follows` log now carries `dom=` and `chance=`;
  - `StageHoldCap` returns 0 when `PrimaryOf(sc)` is a DOM slave.
- `docs/developers/orgasm-engine.md`: the DOM **Stages** bullet is rewritten, the Stage from enjoyment paragraph points to it, and the `StageHoldCap` bullet gets a DOM note.
- `CHANGELOG.md`: "Stages follow DOM" under DOM slaves.
- Built with `cmake --build --preset build-release` (OK, 19:46) and copied to `SKSE/Plugins/SkyrimNet_SexLab.dll`. **Note:** the working tree also has another session's uncommitted `SKSE_Source/src/BondageCatalog.cpp` change (plug listing), so this DLL includes it.
- The 02 changes are still uncommitted and untested: Handler_DOM `SetSceneExpected` / `PlayedBase` fallback, the Interface stub, the Scene `Engine_SetSkills` call, and their .pex files.

## Not yet tested

- Everything from this session and from 02.
- **Risk:** an NPC-only scene with a DOM primary that never reaches possible, or never melts, now holds with no cap. Watch for scenes that never end. If that happens, give back a long cap at N−1 only.

## Next

1. Deploy the SexLab DLL and .pex files. Load the save and start a 5-stage scene where Coralyn is the only actor expected to orgasm, starting unaroused.
2. In SkyrimNet_SexLab.log, check that `stage follows … dom=true chance=0.000` stays within 1..3 and follows the level. When `dom meter … chance` goes above 0, check `-> 4/5` and that the stage holds there. Check that a natural melt goes to the final stage.
3. From 02: `SetSceneExpected Coralyn True` and `StepRoll Coralyn base:` in an APFisting-style (non-V/A/O) scene.
4. Regression: a non-DOM primary keeps the N−1 bands (`dom=false`), and a cuddle with no primary still advances on its timer.
5. Snapshot the logs into `logs/<timestamp>/`. If everything passes, commit SexLab (OrgasmEngine.cpp, DLL, the 02 Papyrus files, docs, CHANGELOG; keep BondageCatalog for its own commit) and DOM (KB, checkpoints 02–03).
