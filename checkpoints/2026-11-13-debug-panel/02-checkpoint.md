# Checkpoint 02: DOMSlaveDebug: mood list and stuck-panel fixes, built, untested in game

Repos:
- `SkyrimNet_DOM` · branch `dom-slave-state` · baseline `75b7f7d`. Uncommitted, together with the checkpoint-01 work and the punish-decision and community-prompt work.
- `SkyrimNet_SexLab` · uncommitted: `ActionCatalog.cpp`, `index.html`, `SkyrimNet_SexLab.dll` and docs (checkpoint-01 work plus this session's).

Plan: `C:\Users\bhuff\.claude\plans\enable-debug-added-debug-composed-starfish.md`
Logs: none. Both issues were found by reading the code; no `logs/` folder was made.

## Goal
Fix what the first in-game test of the DOMSlaveDebug view (checkpoint 01) found.

## User test (2026-11-13)
- Debug on: DOMSlaveDebug appeared in Views and showed in the main panel location.
- Setting the training states to "full" worked.
- **The Mood pulldown stopped at `loyal`**, so the slave could not be set to in love.
- **Debug off**: the view left the Views list, but **the panel stayed open** in the main location.

## Findings
1. **The moods were clipped, not missing.**
   - `SkyrimNet_DOM_DebugPanel.psc:289` sends all 21 moods, with `inlove` at option 14, right after `loyal`.
   - SexLab `positionOpenPulldownMenu` caps the menu at 50vh with `overflow-y:auto`, and Ultralight draws no scrollbar.
   - The DOM token `inlove` is correct (`DOM_Mind.psc:1481`). The setter (`DOM_Mind.psc:273-305`) accepts it unless the mood is busy or the slave is passed out.
2. **A gate hid the key from its own close path.**
   - `ActionCatalog.cpp` `FindMainPanelByKey` skips entries that fail `PassesMainPanelGate`.
   - After Debug went off, `ClearMainPanelSelection` cleared the key without `CloseMainPanelEntry`, so `concealForeignMainPanel` never ran.
   - `BuildMainPanelsCatalog` still sent `selected: <debug key>`.
   - JS `configureControlPanel` never hid `#actor-form-panel`.
3. Inside a main panel, `position:fixed` pulldown menus are offset by the panel's containing block (about 91 px in headless Edge).

## Changes
### SkyrimNet_SexLab
- `SKSE_Source/src/ActionCatalog.cpp`:
  - `FindMainPanelByKey(key, gated = true)`.
  - `ClearMainPanelSelection` and the `SwitchMainPanel` prev-close look the key up ungated.
  - `BuildMainPanelsCatalog` drops a selection that fails the gate: it closes the panel and logs `BuildMainPanelsCatalog: selection '<key>' dropped (gate)`.
- `PrismaUI/views/SkyrimNet_SexLab/index.html`:
  - `configureControlPanel` clears a selected key that is not in the list. With no selection it hides the foreign hosts (data-table, actor-detail, actor-info, actor-profile, actor-form) and leaves the builtins alone.
  - `actor_form` selects get the class `af-pulldown`, plus `af-pulldown-wide` when they have more than 10 options. A wide select opens as a 3-column grid (CSS `.pulldown.af-pulldown-wide.open .pulldown-menu`).
  - `positionOpenPulldownMenu`, for `.af-pulldown`:
    - sets maxHeight to `vh - 2*gap`;
    - slides the menu up so it fits on screen;
    - corrects for the measured containing-block offset.
- DLL rebuilt (release) and copied to `SKSE/Plugins/SkyrimNet_SexLab.dll` (10:22).
- Docs: `docs/developers/webui.md`, `CHANGELOG-developer.md`, `KNOWLEDGEBASE.md` (the gated-off-while-open rule, and Ultralight drawing no scrollbar).

### SkyrimNet_DOM
- `SkyrimNet_DOM_DebugPanel.psc:289`: readable captions `in love`, `empty minded` and `just captured`. The values are unchanged. Pyro: 1 succeeded, 0 failed (`.pex` 10:23).
- `CHANGELOG-developer.md`: one line.

## Verified
- SexLab DLL release build: clean.
- Pyro: clean.
- Headless Edge harness `C:\Users\bhuff\AppData\Local\Temp\claude\0aafe94520b8dea3\d3bc745b-6a7a-43f2-8ce1-7a4ff86196a8\scratchpad\aftest2\`, run at window heights 900 and 420:
  - the 21-mood select opens as a grid, with every option inside the viewport;
  - at 420 px the menu slides up;
  - clicking "in love" gives the diff `{"mood":"inlove"}`;
  - `configureControlPanel({panels:[settings], selected:""})` hides `#actor-form-panel`, and so does the same call with the stale `selected:"dom_slave_debug"`;
  - no JS errors.

## Not yet tested
- In game, under Magelight (SE and VR):
  - the grid select;
  - the menu offset correction;
  - the gated-selection drop.
- Whether a set `inlove` holds. DOM's mood swing (`DOM_Mind.psc:6254`) can move it to depressed, jealous or insecure.
- The checkpoint-01 items still open: personality changes holding, and the JContainers bool parse.

## Next
1. Deploy SexLab's `index.html` and DLL, and DOM's `SkyrimNet_DOM_DebugPanel.pex`.
2. Debug on, then open DOMSlaveDebug on a slave:
   - the Mood pulldown shows all 21 options in 3 columns;
   - pick "in love" and Save;
   - `Papyrus.0.log` shows `set mood <old> -> inlove`, with no "mood refused".
3. Reopen DOM Info and check that the mood shows as in love.
4. With DOMSlaveDebug open, turn Debug off in the dashboard, then reopen the overlay:
   - the main area is empty;
   - the SexLab log shows `selection 'dom_slave_debug' dropped (gate)`.
5. Capture `SkyrimNet_SexLab.log`, `Papyrus.0.log` and `SkyrimNet_DOM.log` for checkpoint 03.
6. If all of that passes, commit SexLab and DOM separately.
