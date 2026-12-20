# checkpoint-19: Untie cuffs on a tied slave got re-roped by DOM; cuffs now take the tie with them

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-12-01 · **not committed**

Supersedes checkpoint-18. Checkpoints 08–19 are still uncommitted.
Logs: [logs/2026-12-01-10-07-08/](logs/2026-12-01-10-07-08/) (SkyrimNet_DOM.log, SkyrimNet_SexLab.log, Magelight.log, Papyrus.0.log; see MANIFEST.txt). Game session 09:58–10:01.

## Goal

The user reported: "First attempt at untie: stripped actor of clothes, untied feet only. Verify that DOM isn't putting the restraints back on."

## Results

- **Checkpoint-18 page fix verified:** [Magelight.log:353](logs/2026-12-01-10-07-08/Magelight.log) `open parsed kind=Slave gear=["tie","Gag","Cuffs"]`. The pool recasing was the cause, and all three items now reach the ring.
- **DOM does put a restraint back on.**
  - The page sent only `cuffs` ([DOM.log:46](logs/2026-12-01-10-07-08/SkyrimNet_DOM.log) `run|restrain|untie|cuffs`), so Restraints and Gag were toggled off in the ring.
  - [Papyrus.0.log:1150](logs/2026-12-01-10-07-08/Papyrus.0.log) `picked=Cuffs has=tie,gag,cuffs`, then :1151 `UnEquipItemTight … Cuffs Rope`, then :1182 `removed=,cuffs left=tie,gag`.
  - Then :1198-1199 `AddItemNoChange/EquipItemTight … Wrist Rope` (10:00:23), [DOM.log:52](logs/2026-12-01-10-07-08/SkyrimNet_DOM.log) `AnimEvent offsetBoundStandingStartBack`, Papyrus.0.log:1200/1203 `will stand still` / `tied->Wait`.

## Findings

- The chain in DOM's own source (`PAH Diary Of Mine\Scripts\Source\DOM_Actor.psc`):
  1. In a tie-up, `Cuffs Rope` is DOM's `equipped_cuffs`. Removing only it leaves behaviour `tied`.
  2. `tied` state `OnBehaviourUpdateGameTime` (~19613-19621): "tied but has no cuffs", so `EnterWait()`.
  3. Behaviour change → `SetPrevPoseState` (~18290): previous behaviour `tied`, next behaviour moving, so it calls `Anim_IdleReset()` ("keep cuffs").
  4. `Anim_IdleReset` (~8682-8745) → `Anim_BoundStartBack` → `EquipCuffs(GetWristRope())`.
  - Result: the tie pose ends (feet free) and the arms are roped again. That matches what the user saw.
  - Which `Anim_IdleReset` branch fired is unknown (DOM's `LogAnim` is off). The AnimEvent proves `Anim_BoundStartBack` ran.
- **Stripping: not explained by our logs.** The user suspects Devious Devices.
  - Zad-NG is active: Papyrus.0.log:267 `[Restraints Under Outfit] Registered`, :1193 `[Zad-NG]: UpdateControls()` at 10:00:18 right after the cuffs came off.
  - VRTE_DDZaZ :1195/:1197 `restraint 2/3 released`.
  - DOM's own step was `TryWearClothes Should NOT be naked` → `SendOrderEquipInventory` (:1201-1202), which puts clothes on.
  - We made no fix for this, only added timing traces.

## Changes

- [SkyrimNet_DOM_Menu.psc](../../Scripts/Source/SkyrimNet_DOM_Menu.psc) `TM_DoUntieItems`:
  - When `cuffs` is picked without `tie` and `da.IsTied()`, it prepends `tie` and traces `cuffs implies tie`. The loop order (tie before cuffs) then exits the tie, then removes the rope for good.
  - Traces `body=<worn slot 32>` on the `picked=` and `removed=` lines.
  - 8 s after the narration it traces `late left=… body=… cuffs=…`.
  - New global `WornBodyName`.
- [views/wheel/index.html](../../Magelight/SkyrimNet_DOM/views/wheel/index.html) `setterUntie`: the hub `Remove:` line also lists `restraints` when Cuffs is on and Restraints is off. Display only; the payload is unchanged.
- KNOWLEDGEBASE: new quirk "Cuffs off a still-tied slave: DOM re-ropes the arms".
- CHANGELOG-developer / CHANGELOG-player: Untie notes.
- Build: `compile: pyro` → `SkyrimNet_DOM_Menu` 1 succeeded, 0 failed; `.pex` 10:07:56. The game loads the repo copy through MO2's virtual Data folder. JS not syntax-checked (no node); the change is 2 lines.

## Not yet tested (in game)

1. Gag + tie a slave → Untie → toggle Restraints and Gag off → the hub reads `Remove: restraints, cuffs` → Remove. Expect arms and legs free, no Wrist Rope. Papyrus.0.log: `cuffs implies tie`, later `late left=gag … cuffs=none`, no `EquipItemTight … Wrist Rope`.
2. All on → Remove: `late left=` is empty.
3. Restraints only: legs free, arms still bound (DOM design). Then Untie → `Remove cuffs` frees the arms, with no re-rope.
4. Stripping: note when the clothes come off. Compare the `body=` on the `picked=` / `removed=` / `late` lines with the `[Zad-NG]` / `VRTE_DDZaZ` lines.
5. Carried over: checkpoint-13 test 5 (hub custom text, B `▶ text`) and test 7 (wheel off → old lists).

Gaps: the stripping cause (DD suspected). Does the late `Utility.Wait(8.0)` hold up anything else in the wheel dispatch? (It runs after the narration, at the end of the dispatch.)

## Next

1. User: run tests 1–4 in game and report what they saw. The build is already in place.
2. Agent, next session: snapshot the four logs into `logs/<timestamp>/` before reading them.
