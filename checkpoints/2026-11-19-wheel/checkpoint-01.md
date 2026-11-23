# checkpoint-01: DOM hotkey wheel, tree drafted

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `83e3960` · 2026-11-19

## Goal

Add an optional DOM hotkey wheel that is on by default, uses `|` by default, and doesn't need the SkyrimNet_SexLab overlay. Its rings use the SkyrimNet F12 ring's panel positions and font size. It covers every slave option from Diary of Mine (`DOM_Keys`), the DOM overlay menus and SkyrimNet_SexLab. This session drafted the tree only, with no code.

## Results

- [wheels.md](wheels.md) has the full tree, from the root down to every nested ring:
  - root routing
  - 👥 group rings
  - 𖦏 single-target rings
  - setter rings (Punish, Praise, restraint Variant, SexLab Bondage, SexLab Sex intent)
  - pickers
  - a coverage table that maps every DOM `Show*Menu` and overlay or SexLab option file to its ring
  - open questions
- Nothing outside this folder changed.

## Decisions (from review of the first plan)

- **Layout:** 16 panel positions (T, L1–L7, R1–R7, B) plus a centre hub. Positions and font size were measured from [option-location-font-size.png](option-location-font-size.png) and given in vh (wheels.md §2). Nothing else from the F12 ring is copied.
- **Many options per ring:** DOM's 8-slot pairs are merged, for example Pose with Sexy pose, Follow 1 with Follow 2, and Cuffs with Plugs (Gear).
- **Current state is written into each option's label**, for example `Follow: tight`, `Respectful: ON` or `Gag: ball gag`.
- **Setter rings** put **▶ Start** on the hub. The slots set values and the hub runs the action. This applies to Punish, Praise, Variant, Bondage and Sex.
- **SkyrimNet_SexLab is required**, so SexLab-backed slots are always present.
- **Sex uses SkyrimNet_SexLab's intent:**
  - Fields: intent, with, and, victim, method, direction, style, setting, plus DOM kink tags.
  - Presets fill the fields from SexLab's `0110/0150/0300/0400/0420` defaults.
  - This replaces DOM's sex, kinky and rape wheels.
- **Restrain gag, plug, blindfold and cuffs:** these become SkyrimNet_SexLab's bondage panel as a wheel. Its 14 DD groups fill L1–L7 and R1–R7, and the hub calls `TM_BondageFinish`. DOM's own Gear ring is used only when Devious Devices is missing.
- **Leash is left out** because SkyrimNet_Leashed owns it ([manifest/DOM.md](../../manifest/DOM.md) "Do not").
- **Leaves reuse `SkyrimNet_DOM_Menu.TM_*`**, the same entry points the overlay JSONs use.

## Findings

Sources:
- DOM wheel tree: [DOM_Keys.psc](DOM_Keys.psc)
  - root routing `DOMDoCallMenu` L825
  - every `Show*Menu` is capped at 8 slots (UIExtensions `UIWheelMenu`)
  - order-ring state logic L1249–1351
  - SN bridge helpers L11872–12023
- SexLab scene-start vocabulary: `../SkyrimNet_SexLab/PrismaUI/views/SkyrimNet_SexLab/index.html`
  - `SS_SEX/AFFECTION/PUNISH_LEAVES` L6250–6268
  - `SS_INTENTS` L6279
  - `SS_SETTINGS` L6284
  - styles forcefully / normally / gently
- SexLab bondage: index.html `BONDAGE_GROUP_ORDER` L5006 (14 groups) and the device tree split at L8104. Calls go through `SkyrimNet_SexLab_Handler_UDNG.psc` (`TM_BondageRefresh` L280, `TM_BondageFinish` L439, `TM_BondageOnWebUIClosed` L434).

Gaps in `Scripts/Source/SkyrimNet_DOM_Menu.psc`:
- **`TM_DoRestrain`** (L1768) always passes `do_gag=false, do_blindfold=false` to `DOM*ByIndex`. The Variant setter's Gag and Blindfold toggles need new parameters.
- **`TM_DoNamedGroup`** (L1366) has no branch for comfort, shower, look, turn, come, drink, mark, brand or wear-all. `TM_DoRestrain`'s group path has no gag or blindfold. So G-Upkeeping, G-GagBlind, All comfort and Wear all need new branches or a direct call into DOM.
- **`TM_StatusApply`** task values are `maid`, `jail:<n>` and `work:<n>`. The `<n>` order is still to be checked against `DOMDoWork` L8611.
- **`TM_DoSack`** kinds are `""` (open), `tie` and `take`.

Other findings:
- **Key collision:** the SexLab overlay hotkey is `\` ([manifest/DOM.md](../../manifest/DOM.md) L5), and `|` is Shift+`\`.
- **F12 ring spec:** the SkyrimNet devkit docs have no spec for it. The screenshot is the only reference.

Logs: none needed for a design session. There is no `logs/` folder and nothing to move, so no snapshot was taken.

## Not yet tested

Everything. This is design only, with no code, ESP or script changes.

## Next

1. You review [wheels.md](wheels.md), especially the slot placement of the root rings and the Sex and Bondage setters, and answer its §9 open questions:
   - key collision
   - title bar
   - ring technology (PrismaUI vs other)
   - hotkey field type in the settings schema
   - SexLab outfit fields
   - 4-actor scenes
   - missing `TM_*` branches
   - VR
2. Read SexLab's `outfit` panel fields (`TM_Outfit`) and draw the Undress and Dress setter rings.
3. Check the `SetFollowMode` / `SetWaitMode` mode indexes (`DOMDoFollowMenu` L7760, `…2` L7810) and the `DOMDoWork` indexes.
4. Pick the ring technology, then write the implementation plan:
   - `dom.wheel.enabled` / `dom.wheel.key` in `config/plugins/SkyrimNet_DOM/manifest.yaml`
   - the key handler
   - the ring renderer
   - the dispatcher onto `TM_*`
   - the new `TM_*` branches from Findings
5. After implementation: compile with **compile: pyro** and test in game (SE first; VR separately).
