# 04 — DOM primary: N−1 starts two passive arousals before DOM arousal 100

Repo: SkyrimNet_DOM (`dom-slave-state`, baseline `c8aed0e`) + sibling SkyrimNet_SexLab (`main`, baseline `21c42c2d`, uncommitted edits from 02, 03 and this session)
Logs: [logs/2026-11-28-20-15-14/](logs/2026-11-28-20-15-14/) (the 19:48–19:52 test of the 03 DLL)

## Goal

z-plan.md:31: with a DOM slave as the stage primary, the stages run 1..N−2 while orgasm is impossible, then N−1 when it is possible, then the final stage on the orgasm. In the 03 test the scene never reached N−1 ("it didn't make it to the orgasm is possible stage").

## Findings ([SkyrimNet_SexLab.log](logs/2026-11-28-20-15-14/SkyrimNet_SexLab.log))

- **L831:** level 16.7 → stage 1 → 2. Stage 3 needed level 33.3, because 03 used `kDomAroused = 50`.
- **L1131–1133:** a passive step (`steps=1 … mini=0`) takes DOM arousal from 96.36 to 97.61, about +1.25 per passive arousal.
- **L1151–1154:** DOM arousal 101.2, level 25.3, "impossible, can become aroused".
- **L1174–1175:** in `StepRoll`, `IsArousedAfterSex` makes her aroused (`aroused_for:89`). The level jumps from 25.3 to **99.0** and the chance to **0.963**.
- **L1176:** `band=4`, but the stage only moves `2 -> 3/5` (one step per 4 s).
- **L1195–1203:** the melt comes 2.5 s later (`external orgasm source=Dom`), and `Engine_AdvanceToFinal` moves 3 → 5. N−1 never plays.

### Causes

1. **Wrong scale.** `DomLevel` (Handler_DOM.psc:534) is arousal × 0.24 below DOM arousal 100, which tops out at 25. Once she is aroused it jumps to 50+. The 25–49 band only fills while arousal goes past 100, so level 33 is effectively never reached.
2. **The engine waited for chance > 0.** Becoming aroused and the melt roll happen in the same `StepRoll` call (`IsArousedAfterSex`, then `IsOrgasmingAfterArousal`), so the stage cannot move first.

## Decisions

- **The user chose "enter N−1 earlier":** two passive arousals before DOM arousal 100. The rolls are untouched, and no Papyrus changes are needed. A roll hold was considered and rejected.
- The impossible stages use level 0..25 (`kDomCanArouse`).
- The move into N−1 is a single move; the one-step-per-4 s rule is skipped for it.

## Changes (uncommitted, SkyrimNet_SexLab)

- `SKSE_Source/src/OrgasmEngine.cpp`:
  - `kDomAroused` is replaced by `kDomCanArouse = 25`, `kDomArousalCanArouse = 100` and `kDomLeadSteps = 2`.
  - `ActorState` gets `domPassiveGain`, `domArousalBeforeSync` and `domPassiveSteps`. They are armed at the dom-sync push when the sync is purely passive (steps > 0, no mini-game delta, not the prepay sync). `SetDomStep` measures the gain per step and logs `dom passive gain … per step`.
  - `StageFollowPrimary`: the DOM band is `last` when `domChance > 0 || domArousal >= 100 − 2 × gain`. Until a gain is measured, `gain` falls back to `kDomStep × (arousal_scale + arousal_scale_player if player)`, which is 4 in player scenes and 2 in NPC-only scenes. A DOM primary's target `last` skips `kStageStepMinSecs`. The `stage follows` log now carries `arousal=` and `lead=`.
- `docs/developers/orgasm-engine.md`: the DOM **Stages** bullet and the Stage from enjoyment paragraph are updated.
- `CHANGELOG.md`: the "Stages follow DOM" entry is amended.
- Built with `cmake --build --preset build-release` (OK at 20:16) and copied to `SKSE/Plugins/SkyrimNet_SexLab.dll`. This DLL still includes the other session's uncommitted `BondageCatalog.cpp` change.

On the 19:52 trace, this gives stage 2 at level 8.3, stage 3 at 16.7 (19:51:24), and 3 → 4 at about 19:52:17 (arousal 97.6 against a lead of ~97.5). That is about 8 s on N−1 before the melt.

## Not yet tested

- Everything from this session and from 03. The 02 Papyrus changes are also still untested and uncommitted.
- **Risk:** in a mini-game-heavy player scene there may never be a pure passive sync, so the gain stays at the fallback of 4 and the lead is 92. N−1 then starts a little early, which is harmless.
- **Risk:** a stale `SetDomStep` from an earlier sync landing after a push would give a wrong gain. It only counts if the gain comes out positive, and the next pure passive sync overwrites it.

## Next

1. Deploy the SexLab DLL (and the 02 .pex files). Run the same 5-stage scene: Coralyn, unaroused, the only expected orgasm.
2. In SkyrimNet_SexLab.log:
   - `stage follows … dom=true` goes 1 → 2 at about level 8.3 and → 3 at about 16.7;
   - `dom passive gain` appears;
   - `stage follows … chance=0.000 arousal=≥lead … 3 -> 4/5` appears before the `StepRoll … aroused_for:>0` line;
   - then `StageStart stage:4/5`, the melt, and `Engine_AdvanceToFinal 4/5` → 5.
3. From 02: `SetSceneExpected Coralyn True` and `StepRoll Coralyn base:` in a non-V/A/O scene.
4. Regression: a non-DOM primary shows `dom=false` with the N−1 bands, and a cuddle still runs on its timer.
5. Snapshot the logs into `logs/<timestamp>/`. If everything passes, commit SexLab (OrgasmEngine.cpp, DLL, the 02 Papyrus files, docs, CHANGELOG; BondageCatalog separately) and DOM (KB, checkpoints 02–04).
