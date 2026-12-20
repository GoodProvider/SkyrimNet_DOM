# checkpoint-14: torture ring stray click, Punish panel custom-only, "undefined020" reason

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-12-01 · **not committed**
Also changed: sibling `c:\Skyrim\dev\mods\SkyrimNet_SexLab` (branch `main`, not committed, page + CHANGELOG only).

Supersedes checkpoint-13. Checkpoints 08–14 are still uncommitted.
Logs: [logs/2026-12-01-08-24-57/](logs/2026-12-01-08-24-57/) (Papyrus.2.log = the test session, SkyrimNet_DOM.log excerpt; see MANIFEST.txt).
The test session's SkyrimNet_DOM.log, SkyrimNet_SexLab.log and Magelight.log were overwritten by game relaunches at 08:16 / 08:19. The DOM.log lines quoted below were read before that.

## Goal

The user's results on checkpoint-13, plus three requests:
- Test 3: check whether the torture ring closed on an option pick or on a plain click.
- Test 6: go back to SexLab's Punish panel pulldown. Only its custom reason should open the DOM ring. The Aid panel stays as it is.
- Find where the "undefined" option (`undefined020`) comes from, and remove it.

## Results (user, checkpoint-13)

| # | Test | Result |
|---|------|--------|
| 1 | Remove trainee | verified |
| 2 | Rape reason ring | verified (DOM.log 08:02:59 / 08:05:09 `run|reason|rape|…`) |
| 3 | Torture reason ring | **closed by a stray click**, no pick (below) |
| 4 | Healing Hands praise ring | verified (`TM_DoHealPraise … praised for having a soft pussy`, [Papyrus.2.log:3150](logs/2026-12-01-08-24-57/Papyrus.2.log)); it opened twice |
| 5 | Custom text in hub | not tested |
| 6 | Punish panel | worked as built ([Papyrus.2.log:3511](logs/2026-12-01-08-24-57/Papyrus.2.log) `PanelReasonPicked`); user wants it changed |

## Findings

- **Test 3:**
  - DOM.log: 08:03:45.364 `domWheelOpen`, then 45.512 `dbg|close() ctx=true`, then 45.728 `Close`. The reasons list only arrived at 45.913.
  - No `keydown 27` came before the close, so a click did it: `#veil` → `back()` → `close()`, because a pick-mode stack has one entry.
  - The pending narration then went out ("18 strokes for didnt listen", 08:04:00).
  - Hidden-wheel keydowns logged `ctx=true`: `runParts` hides the wheel but keeps `ctx`.
- **Test 4 double open:**
  - Injury Engine sends a heal start and a heal end ([Papyrus.2.log:3051, 3094](logs/2026-12-01-08-24-57/Papyrus.2.log)). `WheelOpenReason heal` ran twice (08:06:43.6 and 44.8) with no close between.
  - Cause: `wheel_open` is only set inside `WheelOpenFor`, after its latent calls.
- **`undefined020`:**
  - DOM's `PAH Diary Of Mine\SKSE\Plugins\StorageUtilData\Diary Of Mine\PunishmentReasons.json` has `Punish020: "undefined020"`. It's the only copy installed.
  - DOM's code uses index 20 as "refusing to masturbate" (`DOM_Actor.psc` ~12830, 13493). `GetNextPunishmentReason` returns the JSON name, so the ring and the panel listed it.
  - Also placeholders: `Punish038`, and 15 `PraisingReasons.json` entries.
  - DOM resolves reasons by name, so only the label may change.

## Changes

DOM:
- `views/wheel/index.html`:
  - `freshClick`: slot / hub / veil / contextmenu clicks are ignored for 400 ms after `domWheelOpen` (`openedAt`, logged `click ignored fresh <what>`).
  - Pick mode: a veil click does nothing (`veil ignored pick`).
  - Keydown: a hidden `#wrap` counts as closed.
- `SkyrimNet_DOM_Menu.psc`:
  - `WheelOpenReason` claims `wheel_reason_mode` / new `wheel_reason_slave` before the wait loop. Same slave + mode → `duplicate`, returns true (no fallback list).
  - These are cleared in `WheelClose`, on a failed open and in `WheelSetup`.
  - `PraiseReasonList` skips `undefined*`.
- `SkyrimNet_DOM_Main.psc`: `punishment_index_to_label` (JIntMap from `punishment_reason.json`) and `Get_Punishment_Label`.
- `SkyrimNet_DOM_API.psc`:
  - New `ReasonLabel`.
  - `OpenPunishReasons` skips unnamed placeholders.
  - Panel / torture / rape fallback sentences, `whipping_reason_name` and `current_punishment_reason_name` use the label.
- `SkyrimNet_DOM_Wheel.psc` `punish_reasons`: label from `ReasonLabel`; the value stays DOM's name.
- `SKSE/Plugins/SkyrimNet_DOM/punishment_reason.json`: index 20 alias `undefined020`, so `ReasonClause` has a description.
- Docs: KNOWLEDGEBASE (4 entries), CHANGELOG-player / developer, [wheels.md](wheels.md) "Pick mode", [overview.md](../../docs/players/overview.md), z-plan answers.

SkyrimNet_SexLab:
- `PrismaUI/views/SkyrimNet_SexLab/index.html` `punishRenderReason`:
  - The pulldown always shows. Its custom entry calls `onPunishReasonPick` for a `reasonPicker` actor; otherwise it opens SexLab's own dialog.
  - `punishRenderReasonButton` is removed.
- No DLL / pex change.
- CHANGELOG-developer amended.

## Verified

- DOM `compile: pyro`: 4 succeeded, 0 failed (Main, API, Menu, Wheel).
- Page JS: no syntax check (node isn't installed).

## Not yet tested (in game)

1. Torture with a whip, still clicking as the ring opens:
   - The ring stays open. DOM.log may show `click ignored fresh`.
   - A deliberate pick → `ApplyTortureReason`.
   - Esc → the pending narration.
2. Healing Hands: the praise ring opens once. DOM.log `WheelOpenReason heal … duplicate`.
3. SexLab Punish panel on a DOM slave:
   - The normal pulldown shows. A listed reason stays in the panel.
   - **custom** → DOM ring. A pick reopens the panel with the reason text; Esc reopens it unchanged.
   - Punish → `PanelPunished … -> <name>`.
   - Non-DOM actor: custom → SexLab text dialog.
4. A slave with "refusing to masturbate" open: the ring and panel show that label, not `undefined020`. A pick punishes for index 20 (no `unknown reason token` in Papyrus).
5. Carried over: checkpoint-13 test 5 (hub custom text, B `▶ text`) and test 7 (wheel off → old lists).

## Open questions

- Grey reasons (z-plan, carried over).
- DOM's own notifications may still print `undefined020`. That's upstream data, and could be reported to the Diary of Mine author.

## Next

1. Deploy DOM scripts, page and `punishment_reason.json`, and the SexLab page. Run tests 1–5.
2. **Copy SkyrimNet_DOM.log, SkyrimNet_SexLab.log, Magelight.log and Papyrus.0.log before relaunching the game.**
3. After verification, commit DOM checkpoints 08–14 together, and the SexLab reason-picker change on its own.
