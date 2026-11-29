# 05 — DOM primary stages verified in game; committed

Repo: SkyrimNet_DOM (`dom-slave-state`, baseline `c8aed0e`) + sibling SkyrimNet_SexLab (`main`, baseline `21c42c2d`)
Logs: [logs/2026-11-29-08-45-57/](logs/2026-11-29-08-45-57/) (the 08:31–08:36 test of the 04 DLL and the 02 .pex files)

## Goal

z-plan.md:31: with a DOM slave as the stage primary, the stages run 1..N−2 while orgasm is impossible, N−1 when it is about to become possible, then the final stage on the orgasm. **Done and verified.**

## Results ([SkyrimNet_SexLab.log](logs/2026-11-29-08-45-57/SkyrimNet_SexLab.log))

Coralyn, B_B_LFing5 (fingering, 5 stages), unaroused at start, player scene.

- **L502:** `dom=true … arousal=33.7 lead=92.0 … 1 -> 2/5`. The lead is the fallback (4 per step) before any gain was measured.
- **L543:** `dom passive gain 0x29000d95 -> 1.26 per step`, so the lead becomes 97.5.
- **L947 / L963:** arousal 68.9, `2 -> 3/5`; StageStart 3/5.
- **L1302:** `chance=0.000 arousal=97.6 lead=97.5 band=4: 3 -> 4/5`; **L1325** `StageStart stage:4/5` (08:35:13.8).
- **L1355:** `StepRoll … aroused_for:80` (08:35:17.6) comes after N−1 started. ✔
- **L1358 / L1363 / L1384:** `external orgasm source=Dom count=1` → `Engine_AdvanceToFinal stage:4/5` → `StageStart stage:5/5`. ✔
- **02 checks:** `SetSceneExpected Coralyn TRUE` (L382 and on each animation change), and `StepRoll Coralyn base:0.453751` in a non-V/A/O scene (L1355). ✔

### Minor observations (no action taken)

- N−1 lasted about 4 s, not the ~8 s predicted in 04: mini-game shares pushed arousal past the passive rate.
- L1344 logs `3 -> 4/5` again before `SetStage` caught up (L1346). The intent is repeated, and that is harmless.
- L1444 measures `dom passive gain -> 0.02` after the melt reset arousal. This is the stale-gain risk from 04. While she is aroused the lead doesn't matter. If an aroused-then-calmed slave re-enters the impossible range, the lead would be ~100, so N−1 would come late.
- L1455: a second Dom melt (`count=2`) on the final stage, about 12 s after the first.

## Commits

SkyrimNet_SexLab (`main`):
- `a0d45c1b` Play the second-to-last stage before a DOM slave melts (OrgasmEngine.cpp, 02 Papyrus + .pex, DLL, orgasm-engine.md, CHANGELOG: both DOM slaves entries, one of them the missing act-base bullet)
- `042ddde7` List plugs and vaginal piercings in the Bondage panel (other session; BondageCatalog.cpp, devices.md, CLAUDE.md, KB, CHANGELOG)
- `a1abafa6` Leave whipping to Injury Engine when it is installed (other session; whip YAMLs, CHANGELOG)
- The `OStimNet` submodule pointer and the untracked `extern/` are left uncommitted.

SkyrimNet_DOM (`dom-slave-state`): KNOWLEDGEBASE.md (the two 2026-11-28 entries), checkpoints 01–05 + log MANIFESTs. `z-plan.md` is left uncommitted (user notes).

## Not yet tested

- 04 Next #4 regression: a non-DOM primary still uses the plain N−1 bands (`dom=false`), and a cuddle still runs on its timer.
- An NPC-only DOM primary scene (fallback gain 2, 60 s cap off).

## Next

1. Optional regression from "Not yet tested".
2. If the stale post-melt gain ever matters: reset `domPassiveGain` on the melt / when DOM arousal drops.
3. The remaining z-plan.md items (Parse/Punish rings, rape reason popup, non-slave orgasm narration, Flowers pose stop).
