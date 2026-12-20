# checkpoint-05: pose labels fixed; slave stood normally after Serve drinks (instrumented)

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `f0b8658` · 2026-11-27 · **not committed** (label + DLL work)

Supersedes checkpoint-04.

## Goal

1. Commit the verified second-level fix.
2. Show the order wording ("Serve drinks") on the wheel instead of the DOM idle name.
3. Find out why the slave did not take the Serve drinks idle.

## Status

- **Verified in game (by you):** checkpoint-04's fix. Categories open the slave's own ring. The fix was already committed as `a2489dd`. `f0b8658` adds checkpoint-04.
- **Labels: done, compiled, not tested in game.**
- **Idle: not fixed.** The cause is narrowed to the SkyrimNet dialogue package. A DLL rebuild adds the logging needed to prove it.

## Results (files)

| File | Change |
|---|---|
| `Scripts/Source/SkyrimNet_DOM_Wheel.psc` (+ `.pex`) | `BuildOpenJson` sends `"poseId"` (`da.poseId` while `is_behaviour_pose`, else -1) in place of `"pose"` (the `GetPose()` idle name) |
| `Magelight/SkyrimNet_DOM/views/wheel/index.html` | `POSES` table (slot, label, named type, group event, poseId) and `poseLabel()`. One table feeds both the single and group pose rings. Root reads `Posing: Serve drinks`. Pose ring top reads `Stop: Serve drinks` |
| `SKSE_Source/src/Gestures/GestureWatch.cpp` (+ `SKSE/Plugins/SkyrimNet_DOM.dll`, `.pdb`) | In gesture debug mode, logs events the graph refused: `AnimEvent <id> <event> REJECTED` |
| `KNOWLEDGEBASE.md` | Two entries: `GetPose()` is an anim event name, use `poseId`; and the open "stands normally" finding |

Ring labels follow `TM_DoPose`'s `orderDesc`: Pose on a chair, Hold a light, Hold flowers, Serve drinks, Pose cute, Dance, Play music, Pose submissive, Present ass, Present breasts, Present pussy. Display / Kneel / Stand at attention are unchanged. Ids with no slot show as Attentive (10), Exercise (103), Cleaning (104), Holding a pose (105), or "Posing" for anything else.

## Findings (idle)

Logs: [logs/2026-11-27-07-54-50/](logs/2026-11-27-07-54-50/) ([MANIFEST.txt](logs/2026-11-27-07-54-50/MANIFEST.txt)). The game restarted at 07:43, so the pose session is in `Papyrus.1.log` and `SkyrimNet.2026-11-27_15-33-30.log`. The 07:36 `SkyrimNet_DOM.log` was overwritten; its lines are quoted below.

- Papyrus ran correctly ([Papyrus.1.log](logs/2026-11-27-07-54-50/Papyrus.1.log)):
  - L1187-1190: `run|named|pose|drinks` → `TM_DoNamed fn=Pose type=drinks` → `TryOrder obeyed kind=drinks`
  - L1193: `ChooseAnswerYes`
  - L1194: `CheckPoseChange poseId:20`
  - L1199: `Wait->Pose`
  - `fn=Pose` is pool-recased, which is harmless because Papyrus `==` ignores case.
- DLL anim events for Coralyn (from the overwritten `SkyrimNet_DOM.log`):
  - 07:36:04.703 `LooseDialogueResponsePositive`
  - 04.953 / 05.020 `IdleStopInstant`
  - 04.986 / 05.053 `StartIdleAnimationDriven`
  - **05.187 `IdleForceDefaultState`**
  - Then nothing accepted until the log ended.
- SkyrimNet ([SkyrimNet.2026-11-27_15-33-30.log](logs/2026-11-27-07-54-50/SkyrimNet.2026-11-27_15-33-30.log)):
  - 07:36:04.349 DN `Bob orders Coralyn to serve drinks. Coralyn obeys.` (our `FinishOrder`)
  - L6471-6481 (04.907): `StartDialogue Coralyn > Bob`, `TalkToPlayer` applied (pri=30)
  - L8537-8544 (07:36:48.9): `EndDialogue` and `TalkToPlayer` removed
  - So the package covered the whole time she stood normally.
- **Hypothesis (~70%):** the order narration starts a SkyrimNet dialogue. The TalkToPlayer package or dialogue state cancels DOM's pose idle, and DOM does not re-apply it when the package lifts. Alternatives:
  - DOM-internal: `behaviour_is_busy` / `wait_for_equipment` after `TryWearClothes` / `RegisterForOrder event=EquipInventory` (L1196-1197). `Anim_PoseByString` returns early on busy (PAH `DOM_Actor.psc` L7825).
  - The graph rejected the pose event. Before this DLL, rejected events were not logged.

## Not yet tested

- The new labels in game (root, pose ring, group pose ring).
- The rejected-event DLL logging.
- Everything in checkpoint-03's "Not yet tested" list.

## Next

1. **Deploy:** MO2 serves the new `SkyrimNet_DOM.dll`, `SkyrimNet_DOM_Wheel.pex` and `index.html`. Restart the game.
2. **Labels (SE):**
   - On a slave, the Pose ring shows "Serve drinks", "Hold flowers", ….
   - After a pose is accepted, reopen the wheel: the root shows `Posing: Serve drinks` and the ring top shows `Stop: Serve drinks`.
   - The group (All slaves) Pose ring shows the same labels.
3. **Idle repro.** Turn on DOM MCM "Log animations" and keep gesture debug on. On one slave, wait 20 s after each:
   - a. DOM's **native** key menu → Serve drinks (no SkyrimNet narration).
   - b. Wheel → Pose → Serve drinks.
   - c. Wheel → Pose → Dance.
   - Capture `Papyrus.0.log`, `SkyrimNet_DOM.log`, `SkyrimNet.log` and `Magelight.log` before restarting the game, because they rotate.
4. **Decide from the logs.**
   - a holds the pose and b doesn't: the cause is ours. Candidate fix: in `TM_DoPose`, after `FinishOrder`, re-check after the dialogue package lifts. If the slave is still `is_behaviour_pose` with the same `poseId`, call `slave.Anim_IdleReset()`, which routes posing actors to `Anim_Pose` (PAH L8695-8699). Hook the re-check on SkyrimNet dialogue end or a short `RegisterForSingleUpdate` loop. Target ≥90% confidence first.
   - Both fail: the cause is DOM-internal. Read the `DOM_Actor:Animation:` lines for the early return.
5. Commit when asked: `.psc` / `.pex`, `index.html`, `GestureWatch.cpp` / `.dll` / `.pdb`, the KB hunks, and this checkpoint.

**Rollback:** `git checkout --` the six changed files (the old `.pex` and `.dll` are tracked).
