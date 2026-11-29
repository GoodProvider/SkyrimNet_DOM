# 01 — DOM slave never orgasms in SexLab scenes

Repo: SkyrimNet_DOM (`dom-slave-state`, baseline `5e156f3`) + sibling SkyrimNet_SexLab (`main`, uncommitted edits)
Logs: [logs/2026-11-26-09-24-16/](logs/2026-11-26-09-24-16/) (SkyrimNet_DOM.log, SkyrimNet_SexLab.log, SkyrimNet.log, Papyrus.0.log; see MANIFEST.txt)

## Goal

Coralyn (DOM slave, 0x29000D95) never orgasmed. Scenes: Nia whipping/oral at 08:46, then a Bob (player) thread at 08:51–09:08 with YokeDoggy → YokeLayingAnal → Molag BJ → MissA, then a cuddle at 09:19. She begged "let me peak" the whole time. The user forced the orgasm with the hotkey (webui force) at 09:03:05.

## Findings

1. **SexLab engine side was fine.** In every scene the slave is in DOM-decides mode (`SetDomSlave ... on (DOM decides)`, [SkyrimNet_SexLab.log:1764](logs/2026-11-26-09-24-16/SkyrimNet_SexLab.log#L1764)). The engine sent 23 step rolls with `share=0.1`, so she was not blocked (lines 1880–5310, `dom step 0x29000d95 steps=1`). Her only orgasm is the forced one: `orgasm 0x29000d95 source=webui ... forced=true` ([:5110](logs/2026-11-26-09-24-16/SkyrimNet_SexLab.log#L5110)).
2. **None of the 23 `Handler_DOM.StepRoll` calls reached its `base:` trace** (0 `StepRoll` lines in either log). The HUD label was "orgasm likely", which means she was aroused and not refractory, so `CouldOrgasm` passed. The silent exit is therefore `PlayedBase(mind) <= 0`: DOM's `hadVaginalSex/hadAnalSex/hadOralSex` were all false.
3. **DOM's own roll never ran for her either.** `IsOrgasmingAfterArousal()` is logged once all session, and that call is for **Master Bob** ([Papyrus.0.log:2577](logs/2026-11-26-09-24-16/Papyrus.0.log#L2577)). DOM's `handleSexOrgasm` ran for Coralyn at 08:50:17 and 08:52:47 ([Papyrus.0.log:1753](logs/2026-11-26-09-24-16/Papyrus.0.log#L1753), [:2574](logs/2026-11-26-09-24-16/Papyrus.0.log#L2574)). Both times it skipped the roll because `chance` (from the act flags) was 0. By contrast, on 2026-11-14 her SexLab rolls did reach `IsOrgasmingAfterArousal` (checkpoints/2026-11-14-masturbation-stop-bug), and DOM_Mind.pex dates from 11-06. So the change is in her saved state, not the DOM build.
4. **Cause (~85%):** DOM (houseCARL build, `PAH Diary Of Mine/Scripts/Source/DOM_Mind.psc` ~10253) sets the act flags in `handleSexStart` only `if !ostim_driven`. `DOM_Ostim.OnThreadEnd` returns early on "participants is ZERO", so `FinishOStimThread` never clears `ostim_driven`, and it stays stuck on an actor after an OStim/OStimNet scene. `BeginOStimThread` skips the player, which is why Bob's roll ran and Coralyn's never did. `ostim_driven` is private, so this cannot be read directly. The new trace (below) will confirm it.
5. Secondary: DOM's full `handleSexOrgasm` runs only once per thread (`had_handle_orgasm`), at the first `OrgasmStart`, which here was the player's (08:52:47). In a long thread that keeps changing animations, the step rolls are the slave's only chance afterwards.

## Changes (uncommitted)

SkyrimNet_SexLab:
- `Scripts/Source/SkyrimNet_SexLab_Handler_DOM.psc`: new `SyncSceneActs(actor, v, a, o)`. It calls `mind.SetOStimDriven(false)`, ORs the acts into `had*Sex`, and traces `v/a/o before -> after`. `StepRoll` now traces its two early exits (`cannot orgasm`, `no act base`).
- `Scripts/Source/SkyrimNet_SexLab_Handler_DOM_Interface.psc`: `SyncSceneActs` stub.
- `Scripts/Source/SkyrimNet_SexLab_Scene.psc` `Engine_SetSkills`: computes `act_vaginal/anal/oral` once and calls `handler_dom.SyncSceneActs` for each DOM slave position (scene start and every animation change).
- `skyrimse.ppj`: added the `Magelight UI\Source\Scripts` import. Without it, Handler_DOM failed to compile: `SkyrimNet_DOM_Menu.psc(3166) variable Magelight is undefined`, from the DOM wheel commit 5e156f3.
- `docs/developers/orgasm-engine.md`: Act flags bullet and StepRoll exit traces.
- Compiled with Pyro: Handler_DOM, Handler_DOM_Interface and Scene .pex at 09:30, 0 failures. The P+ bridge ppj was not rebuilt; it doesn't contain these scripts.

SkyrimNet_DOM:
- `Headers_Source/DOM/DOM_Mind.psc` (local stub, gitignored): `SetOStimDriven(bool)`.
- `KNOWLEDGEBASE.md`: stuck `ostim_driven` quirk.

## Not yet tested

- In game: that `SyncSceneActs` logs `false/false/false -> true/...` for Coralyn at scene start (this confirms the cause), and that step rolls then log `StepRoll ... base:` and eventually `orgasm (rape|sex)`.
- Non-houseCARL DOM builds don't have `SetOStimDriven`. There the call logs a Papyrus "function not found" error and returns; the flags are still set. Untested.

## Next

1. Load the save. Start a SexLab scene with Coralyn (any vaginal/anal/oral anim) and play until a few `dom step ... steps=1` lines appear.
2. In SkyrimNet_SexLab.log, check for `SyncSceneActs Coralyn v/a/o ... -> ...` and `StepRoll Coralyn base:` / `orgasm`. Take a snapshot in the next session.
3. If she orgasms naturally: commit both repos (SexLab: fix + ppj; DOM: KB).
4. If `no act base` still appears after SyncSceneActs, the flags are being reset somewhere else; check DOM's `handleSexEnd` / ApplyOStimSexTraining paths.
