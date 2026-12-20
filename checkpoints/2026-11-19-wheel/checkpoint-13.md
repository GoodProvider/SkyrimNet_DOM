# checkpoint-13: Remove trainee fix, every DOM-slave reason pick opens the wheel's Reason ring

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-11-30 · **not committed**
Also changed: sibling `c:\Skyrim\dev\mods\SkyrimNet_SexLab` (branch `main`, not committed; it already had uncommitted work of its own).

Supersedes checkpoint-12. Checkpoints 08–13 are still uncommitted.
Logs: [logs/2026-11-30-18-48-41/](logs/2026-11-30-18-48-41/) (Papyrus.0.log, SkyrimNet_DOM.log, Magelight.log; see MANIFEST.txt).

## Goal

The user's results on checkpoint-12:
- **Add trainee** worked (Nia → Coralyn).
- **Remove trainee** "looped forever".
- The user asked that every reason selection for a DOM slave use the new Reason ring, including SkyrimNet_SexLab's reason panel.

## Results (user, checkpoint-12)

| # | Test | Result |
|---|------|--------|
| 2 | Add trainee lists slaves who aren't trainees, and picking Nia sets the trainer | verified ([Papyrus.0.log:1485](logs/2026-11-30-18-48-41/Papyrus.0.log)) |
| 3 | Remove trainee | **failed**: stuck on "loading..." |
| 1, 4, 5, 6 | Ring layouts, Management, ckpt-10 tests | not reported |

## Findings

- **Remove trainee root cause: string-pool recasing.**
  - The page sent `list|trainees|~` ([SkyrimNet_DOM.log:296](logs/2026-11-30-18-48-41/SkyrimNet_DOM.log)), and the ring never left "loading..." until Esc at 18:27:33.
  - `list|nontrainees|~` (line 298) worked.
  - Cause: DOM's `DOM_MCM.psc:3919` has `AddHeaderOption("Trainees")`, so `BuildListJson`'s reply id came back as `Trainees`. The page stored it under `Trainees|` while it waited on `trainees|`.
  - KNOWLEDGEBASE "List ids too".
- The rape test opened DOM's old SexLab `Choice_Open` list ([Papyrus.0.log:1578](logs/2026-11-30-18-48-41/Papyrus.0.log) `OpenRapeReasonList`). That's the panel being replaced.
- `custom` failed as a parameter name in a global `SkyrimNet_DOM_API` function ("custom is not a variable"). Renamed to `customText` (KB).

## Changes

DOM:
- `views/wheel/index.html`:
  - `listKey` (lowercased `id|arg`) in `needList`, `domWheelList` and `afterReason`.
  - Pick mode: open JSON `start {ring:"reason", kind, mode, title}` opens straight on the Reason ring with `pick: true`.
    - No pulldown. Back / Esc closes the wheel.
    - The list is requested with arg `pick`.
    - A pick sends `reason|mode|reason|custom`. The hub reads `custom reason`, and with text set, B runs it alone.
- `SkyrimNet_DOM_Menu.psc`:
  - `WheelOpenFor` is now `Bool` and takes `startJson`.
  - New: `WheelOpenReason`, `wheel_reason_mode`, `WheelReady`, `PUNISH_REASON_PICK_EVENT`, `OnPunishReasonPick`.
  - `OpenRapeReasonList`, `OpenTortureReasonList` and `OpenHealPraiseList` try the wheel first and fall back to `Choice_Open`.
  - `WheelClose` calls `Punish_Reopen("")` when a panel pick closes without a pick.
  - The list branch logs `list <id> len=`.
- `SkyrimNet_DOM_Wheel.psc`:
  - `Dispatch` op `reason`: rape / torture / heal / panel. Custom text replaces the reason.
  - `punish_reasons` with arg `pick` adds `random`.
- `SkyrimNet_DOM_API.psc`:
  - `PanelPunishReasons` sets the SexLab reason picker when the wheel works.
  - New `PanelReasonPicked`: panel text via `ReasonClause`, recorded for `PanelPunished`, then `Punish_Reopen`.
- Docs: KNOWLEDGEBASE, CHANGELOG-player / developer, [wheels.md](wheels.md) "Pick mode", [overview.md](../../docs/players/overview.md).

SkyrimNet_SexLab:
- `OrgasmEngine` `SetReasonPicker` / `GetReasonPicker`. The Papyrus native is in `SkyrimNet_SexLab_OrgasmEngine.psc`.
- `Hud.cpp OnPunish` sends `reasonPicker` per actor.
- `WebUI.cpp` listener `onPunishReasonPick`: hides the panel and sends the mod event.
- `Papyrus_WebUI.cpp` `Punish_Reopen`, declared in `SkyrimNet_SexLab_WebUI.psc`.
- `index.html`: `punishRenderReasonButton`, `reopenPunishPanel`, `PUNISH_CFG`.
- CHANGELOG-developer.

## Verified

- DOM `compile: pyro`: 3 succeeded, 0 failed (API, Menu, Wheel).
- SexLab `compile: pyro (main)`: 2 succeeded, 0 failed.
- SexLab CMake `build-release`: OK, with only the existing Hud.cpp:363 C4864 warning. DLL copied to `SKSE/Plugins/SkyrimNet_SexLab.dll`.
- Page JS: no syntax check was run (node isn't installed).

## Not yet tested (in game)

1. Trainer Coralyn → **Remove trainee** lists Nia. Picking her clears the trainer, and the narration says "remove a trainee". SkyrimNet_DOM.log has `list trainees len=`.
2. Player rapes a DOM slave in a non-DOM scene: the wheel opens with the title `rape X for` and `random` first. A pick logs `ApplyRapeReason`. Esc keeps DOM's own pick.
3. Injury Engine torture by the player: the ring opens. A pick → `ApplyTortureReason`. Esc → the pending narration goes out.
4. Healing Hands on a slave: the praise ring opens. A pick → `TM_DoHealPraise ... praised for`.
5. Custom text in the hub plus a pick, or B `▶ text`, uses the text as the reason.
6. SexLab Punish panel on a DOM slave:
   - The reason is a `… ▸` button, and it opens the ring.
   - A pick reopens the panel with the reason's sentence.
   - Esc reopens it unchanged.
   - Punish → `PanelPunished … -> <name>`.
   - Non-DOM actors keep the pulldown.
7. With the wheel off in the dashboard, tests 2–4 show the old list.
8. Tests 1, 4, 5 from checkpoint-12 and 4, 5 from checkpoint-10.

## Open questions

- Grey reasons (z-plan, carried over): should the Reason ring show reasons DOM doesn't currently include, greyed out?
- Timing: the wheel opening during a SexLab scene start (test 2) competes for Magelight UI mode. `WheelOpenReason` waits up to 3 s, then falls back to the list.

## Next

1. Deploy both mods (DOM scripts and page; SexLab DLL, pex and page) and run tests 1–8.
2. Capture SkyrimNet_DOM.log, Papyrus.0.log and SkyrimNet_SexLab.log for any failure.
3. After verification, commit DOM checkpoints 08–13 together, and the SexLab reason-picker change on its own.
