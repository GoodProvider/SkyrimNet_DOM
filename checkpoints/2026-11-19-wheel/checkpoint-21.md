# checkpoint-21: Coralyn's masturbation loop came from a provisional torture reason, then SexLab scenes on top

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-12-06 · **not committed**
Also `c:\Skyrim\dev\mods\SkyrimNet_SexLab` · branch `main` · baseline `161a53cd` · one YAML, **not committed**

Supersedes checkpoint-20. Checkpoints 08–21 are still uncommitted. Checkpoint-20's tests are still open (carried below).
Logs: [logs/2026-12-01-10-57-14/](logs/2026-12-01-10-57-14/), same game session as checkpoint-20 (10:10–10:56). Added [SkyrimNet.2026-12-01_18-10-25.log](logs/2026-12-01-10-57-14/SkyrimNet.2026-12-01_18-10-25.log) (the rotated SkyrimNet log for that session; see MANIFEST.txt).

## Goal

The user asked what loop kept Coralyn masturbating, and whether it was DOM's masturbation or SexLab's scenes.

## Findings

Both were involved, layered on each other:

1. **Diary of Mine started it, triggered by our provisional reason.**
   - Bob whipped Coralyn while her torture Reason ring was queued behind Nia's ring ([DOM.log:289](logs/2026-12-01-10-57-14/SkyrimNet_DOM.log) `queued (1) behind torture`).
   - `StartTortureReason` names the running punishment with a random open reason while the ring is up. It picked index 20 `undefined020` = "refusing to masturbate". Checkpoint-14 gave that placeholder a label, so `OpenPunishReasons` no longer skips it.
   - [Papyrus.0.log:2575](logs/2026-12-01-10-57-14/Papyrus.0.log) `reason:20`.
   - DOM's `DOM_Actor.OnHit` calls `CorrectBehaviour(akAbuser, mind.whipping_reason)` on every hit (`PAH Diary Of Mine\Scripts\Source\DOM_Actor.psc` ~1828/1839). Reason 20 → `ResumeMasturbate()` (~13493).
   - Papyrus.0.log:2602 (10:14:33) `Forcing a shocked Coralyn to touch herself`, then :2700 (10:14:41) `starts masturbating` / :2831 `Wait->Masturbate`.
   - The player's pick (`crying`, :2687, 10:14:39) came after DOM had already acted.
2. **SkyrimNet_SexLab added scenes on top.**
   - The DOM narration reached the LLM. On that turn Coralyn picked `SexLab_Sexual_Activities_One` (SkyrimNet log :11870), which led to `SexLab_Masturbation_Forced` (:12243, 10:14:47). That scene ended 10:26:31.
   - At 10:34:50 she picked it again → `SexLab_Masturbation_Start` (:94433). That scene ended 10:35:51.
   - `SexLab_Sexual_Activities_One` had no DOM gate. DOM's own `DOMSlave_Sex_One` already excludes `DOMActionMasturbating`.
3. **Why it lasted:** DOM's behaviour stayed `masturbate` for 33 minutes. After each SexLab scene ended, DOM narrated "Teasing ... with being forced to masturbate" (Papyrus.0.log:5557, :7109). The state only cleared on the wheel's Follow order at 10:48:01 (:9764).

## Changes

- [SkyrimNet_DOM_API.psc](../../Scripts/Source/SkyrimNet_DOM_API.psc):
  - New `IsCorrectingReasonIndex`. It returns true for DOM's `CorrectBehaviour` order reasons: 2 strip, 10 sweep, 15 pose, 16 wait, 20 masturbate, 22 strip, 25 follow, 30 work, 32 crawl.
  - New `ProvisionalTortureReason`: a random open reason that isn't a correcting one, else "being a bad slave". It traces `skipping correcting reason X`.
- [SkyrimNet_DOM_Events.psc](../../Scripts/Source/SkyrimNet_DOM_Events.psc) `StartTortureReason`: the provisional reason (ring path only) now comes from `ProvisionalTortureReason`.
  - Esc keeps the provisional reason, so Esc now trains on a neutral reason.
  - The "random" pick and the no-ring path (`torture_choose_reason` off) still use `RandomOpenReason` unchanged. Those are a real choice, and DOM correcting the slave there is its design.
- SkyrimNet_SexLab `SKSE/Plugins/SkyrimNet/external/goodprovider.sexlab/actions/SexLab_Sexual_Activities_One.yaml`: adds the condition `is_in_faction currentActor DOMActionMasturbating == false`. This follows the same pattern as the optional `dse_dm_FactionActorUsingDevice`.
  - While DOM's masturbate runs, the slave gets DOM's actions instead (`DOMSLAVE_Stop_Masturbating`, `DOMSlave_Start_Masturbate_Harder`).
- KNOWLEDGEBASE, CHANGELOG-developer, CHANGELOG-player updated.
- Build: `compile: pyro` → 2 succeeded, 0 failed. `SkyrimNet_DOM_API.pex` and `SkyrimNet_DOM_Events.pex` are dated 2026-12-06 10:22:14. Both repos load through MO2's virtual Data folder. The game wasn't running.

## Not yet tested (in game)

1. Whip two slaves fast, so the second Reason ring queues. Give the second slave an open "refusing to masturbate" (or "didnt pose") reason. Expect:
   - Papyrus.0.log: `ProvisionalTortureReason: skipping correcting reason ...`
   - `OnInjuryTorture ... reason:` is not 20/15/22/...
   - No `Forcing ... to touch herself` / `Wait->Masturbate` before the pick.
2. Pick "refusing to masturbate" on purpose. DOM should still order masturbation (its design).
3. While a slave is in DOM masturbate (`DOMActionMasturbating`), say something sexual. The SkyrimNet eligible list must not have `SexLab_Sexual_Activities_One`. "You may stop" → `DOMSLAVE_Stop_Masturbating`.
4. Carried over from checkpoint-20: tests 1–3 (heal ring waits for chat), checkpoint-19 test 4 (stripping, DD suspected), checkpoint-13 tests 5 and 7.

Gaps:
- The SexLab gate also blocks SexLab's masturbation for a DOM slave who is in DOM's masturbate behaviour without the faction-based check failing. The two always come together (DOM sets the faction in `StartBehaviour`, ~19456).
- SkyrimNet_SexLab's WebUI ActionCatalog evaluator must resolve `DOMActionMasturbating` by editor ID like other optional factions. Not checked in its source.

## Next

1. User: run tests 1–3 (and the carried checkpoint-20 tests) in game and report what they saw. The build is already in place.
2. Agent, next session: snapshot SkyrimNet_DOM.log, SkyrimNet_SexLab.log, Papyrus.0.log and SkyrimNet.log into `logs/<timestamp>/` before reading them.
3. Commit separately when verified: SkyrimNet_SexLab gets only `SexLab_Sexual_Activities_One.yaml` (the repo has other pending work).
