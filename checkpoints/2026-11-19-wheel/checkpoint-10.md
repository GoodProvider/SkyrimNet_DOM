# checkpoint-10: reason ring + method ring for Scold / Punish / Praise (custom message dialog)

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-11-30 · **not committed**

Supersedes checkpoint-09. Checkpoint-08 and 09 are still uncommitted and untested in game, and this work builds on them.
Logs: none this session (design and code only, no loose files to move). The next in-game session snapshots into `logs/<timestamp>/`.
Plan: `C:\Users\bhuff\.claude\plans\pasted-content-id-93dd-all-glowing-fountain-of-10cc6347-93c2-434e-8fb5-4e4e5b00aba9.md`

## Goal

User request (z-plan.md, 2026-11-30):
- Every option that needs a reason (Scold, Punish, Praise) opens a **Reason Selection Ring**.
- Its centre button is `custom\nmessage`, which opens a dialog with a text field, Accept and Reject.
- DOM gets the picked reason. The custom message replaces the reason in the text sent to the LLM.
- If there is a method choice, a **Method Selection Ring** follows. Its top slot is `reason: <reason>`, which goes back.

## Decisions (user)

- The dialog is HTML inside the wheel, not UITextEntryMenu. If Magelight gives the page no keyboard text, report it rather than switching quietly.
- After Accept, the wheel goes back to the reason ring with the message held (hub shows `custom ✓`). The user then picks the reason.
- LLM wording is quoted speech: `Player scolds Lydia: "i told you not to cry"`. The message is cropped to 150 characters, with `..` appended when cropped.
- Group All scold / All praise are unchanged (DOM group orders take no reason).
- **No `▶ Start` button.** The last pick (the reason for Scold, the method for Punish / Praise, the reason for Praise with one type) runs the action and closes the wheel.
- Scold uses the `punish_reasons` list, because `DOM_Mind.StartScolding` (DOM_Mind.psc L20935) resolves its reason with `GetJSONPunishmentReasonIndexByName`.

## Changes

- [index.html](../../Magelight/SkyrimNet_DOM/views/wheel/index.html):
  - New `reasonRing` / `afterReason` / `methodRing`. `setterPunish` / `setterPraise` are removed.
  - Slots re-pointed to `sub(…, 'reason', {kind})`: `r_slave` R1 / R2 / R3, `r_trainer` R1, `abuse` T / L3 / R1, `npc_status` R2, `npc_abuse` L1 / R1.
  - Hub `fn` support in `activate(16)`. `#hub` gets `white-space: pre-line` and a new `.on` class.
  - Dialog `#dlg`: `openDialog` / `closeDialog` / `dialogKey`. While the dialog is open it owns the keys, and the text field owns typing, including Backspace and the wheel hotkey.
  - Readable crumb names (e.g. `scold reason`).
  - Payloads: `scold|reason|custom`, `punish|reason|type|custom`, `praise|reason|type|custom`.
- [SkyrimNet_DOM_Wheel.psc](../../Scripts/Source/SkyrimNet_DOM_Wheel.psc) `Dispatch`: new op `scold`. `punish` / `praise` pass `a4` (custom) to the `…Ex` functions.
- [SkyrimNet_DOM_Menu.psc](../../Scripts/Source/SkyrimNet_DOM_Menu.psc):
  - New `TM_DoPunishEx` / `TM_PunishRapeRecordEx` / `TM_DoPraiseEx(…, customMsg)`. The old signatures wrap them, so the SexLab overlay `parameterMapping` callers are unchanged.
  - New `TM_DoScold`: `StartScolding(speaker, r)`, where `no reason` → `""`. PAH slaves fall back to `DOMDoScold`. Ungated, like the old `named|scold`.
  - New `ReasonNarration` (with an empty custom message it falls through to `OrderNarration`), `CropText` and `CUSTOM_MAX` (150).
- `Headers_Source/DOM/DOM_Actor.psc` (gitignored stub): `StartScolding(Actor, string reason = "")`.
- Docs:
  - [wheels.md](wheels.md): new "Reason ring" and "Method ring" sections replace the Punish / Praise setters. Links, the Scold rows and the DOM menu map are updated.
  - [overview.md](../../docs/players/overview.md).
  - [manifest/DOM.md](../../manifest/DOM.md): `…Ex` and `TM_DoScold` rows.
  - CHANGELOG-developer.
  - KNOWLEDGEBASE: the scold reason namespace, and `custom` cannot be used as a Papyrus parameter name.

## Findings

- Pyro rejected a `String custom` parameter with `custom is not a variable` (Menu.psc L279 / L286 at the time). Renaming it to `customMsg` fixed the build. KB entry added.

## Verified

- `compile: pyro`: 2 succeeded, 0 failed (Menu, Wheel).
- Headless Edge harness (scratchpad `harness_tests.js` / `run_harness.py`, not in repo): **33/33 PASS**.
  - Scold → `run|scold|crying|i told you / not to cry` (the `|` is escaped).
  - Punish → method ring, T goes back, then `run|punish|being angry|rape|~`.
  - Praise with one type runs directly. Praise with two types → method ring → `run|praise|obeying|reward|~`.
  - Dialog: prefilled. Esc keeps the old text. Arrows reach Reject. An empty Accept clears the message. Backspace and the hotkey while typing don't go back or close.
  - Abuse ring Scold → reason ring.

## Not yet tested (in game)

**Carried over from checkpoint-09:**
1. Nothing in the crosshair: the title reads `All Slaves ▾`. "All follow me" moves slaves only, not hired slavers.
2. Pulldown order, columns, and loaded / unloaded filtering. Watch for a slow open with many NPCs.
3. Pick Trainer X: the ring switches without closing (`Wheel sel … role=trainer -> trainer`). Management → Gather trainees works.
4. All Trainers → follow / fight / gather: the trainers act, with one "orders the trainers to …" narration (`TrainersGroupOrder … trainers=N`).
5. Crosshair preselection: slave+trainer → Slave, hired slaver → Trainer, NPC → Other (Training shows `npc_train`).
6. Gamepad: d-pad Up reaches the title, A opens the picker, B closes it.
7. Checkpoint-08 carry-over: Escape on the all-slaves wheel, no centre button on plain rings, TargetMenu **DOM options**, Scene `0810_dom_abuse.json`.

**New (this checkpoint):**

8. Scold → reason ring lists the punishment reasons. A pick scolds, and `SkyrimNet_DOM.log` shows `TM_DoScold reason=…`. DOM's notification / diary names the reason.
9. Punish → reason → method. `reason: X` goes back. Every type starts; rape starts a SexLab scene.
10. Praise → reason → type, or directly when there is only one type.
11. **The dialog takes typed text in Magelight** (biggest risk). Accept → `custom ✓`. SkyrimNet.log shows `ReasonNarration` with `Player scolds X: "…"`. A long message is cropped with `..`.
12. Reject / Esc keeps the ring. The wheel hotkey typed in the field doesn't close the wheel.
13. VR: no keyboard. The dialog can be rejected, and the ring works without a custom message.

## Next

1. Launch the game (MO2 picks up the repo's .pex and HTML), run tests 1–13, then snapshot logs into `logs/<timestamp>/`.
2. If typing does nothing in the dialog, check `dbg|dialog open` in the page log and whether keydown events reach the page. Raise it with the user before falling back to UITextEntryMenu.
3. After verification, commit checkpoints 08, 09 and 10 together (z-plan.md stays uncommitted).
