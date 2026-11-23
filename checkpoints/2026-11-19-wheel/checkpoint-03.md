# checkpoint-03: DOM hotkey wheel, first implementation (built, not run in game)

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `83e3960` · 2026-11-20 · **not committed**
Sibling `c:\Skyrim\dev\mods\SkyrimNet_SexLab` · branch `main` (head `04914e98`) · one C++ edit, **not committed**

Supersedes checkpoint-02.

## Goal

Build the wheel designed in [wheels.md](wheels.md) revision 2: a Shift + `\` hotkey wheel drawn with Magelight UI, covering the DOM / overlay / SexLab slave options, with one LLM line per pick and no YAML echo.

## Status

- Everything compiles:
  - Pyro: Menu, Main, Obedience, Native and the new Wheel script, 0 failures.
  - `SkyrimNet_DOM.dll`, built with CMake release and copied to `SKSE/Plugins/`.
  - `SkyrimNet_SexLab.dll`, built in its own `build/release` (not copied anywhere; deploy it yourself).
  - The page script parses (esprima).
- **Nothing has run in game yet.**

The checkpoint-02 §11 questions were not answered before "do it". I used these defaults; overrule any of them:

| Q | Default used |
|---|---|
| Q-N1 small adjustments | Follow / wait distance and Walking run through the existing `TM_DoFollow` / `TM_DoWalkingApply`, which already narrate as an order DN (gated). No new S events were added. |
| Q-N2 echo window | **15 s** (`SkyrimNet_DOM_Obedience.REACTED_MS`), its own table, separate from the 4 s `ArmSkip` |
| Q-N3 suppressed DOM events | Not audited. `ArmSkip` still covers what it covered before. |
| Q-N4 group O rows | Left as DOM's own per-slave events. The menu adds no DN for them (`DomNarratesGroupEvent`). |
| Q-N5 gamepad / VR open | No chord. Gamepad works *inside* the wheel through the manifest's `gamepad: true` (keys style). Nothing opens it from a pad or a VR controller yet. |
| Q-N6 Scene Creator seeding | Not built. "More actors", the 3some / 4some slots, Bondage and DOM Info / Debug call `SkyrimNet_SexLab_Menu.ProcessHotkey(0)`, which opens the overlay on the crosshair actor; you then pick the panel yourself. |
| Q-N7 indexes | Resolved from `DOM_Keys.psc`. See Findings. |

## Results (files)

| File | Change |
|---|---|
| `Magelight/SkyrimNet_DOM/manifest.json` (new) | View `wheel`: popup, fullscreen, `gamepad: true`, VR `head` placement, `hibernateMs` 120000, `minHost` 1.6.0 |
| `Magelight/SkyrimNet_DOM/views/wheel/index.html` (new) | Ring tree (all wheels.md rings except the Bondage setter and the outfit rings), slot geometry from §2, title, hub (Back / Close / ▶ Start), setter rings (Punish, Praise, restrain Variant with Gag / Blindfold, Sex), pickers with 15-per-page paging. Input: mouse, right-click back, Esc back, arrows + Enter (also the gamepad in keys style), wheel key closes. |
| `Scripts/Source/SkyrimNet_DOM_Wheel.psc` (new) | `BuildOpenJson`, `StateJson`, `BuildListJson`, `Dispatch`, `DomDirect`, `SexLabDirect`, `OpenOverlay`, `StartSex`, `WireDirection` |
| `Scripts/Source/SkyrimNet_DOM_Menu.psc` | Wheel event side (`WheelSetup`, `OnKeyDown`, `OnDomWheelPick`, `OnDomWheelUIModeExited`, `WheelOpen` / `WheelClose`). `WheelBeginDispatch` overrides `FocusActor` / `FocusKind` / `IsAllSlaves`. Combined group DN (`GateOrderGroup`, `GroupTask`, `GroupNarration`, `GroupOrderDesc`). New group rows in `TM_DoNamedGroup`, `TM_DoRestrainEx` (gag / blindfold), toggle-direction wording in `TM_StatusApply`, `OrderNarration` arms the echo window |
| `Scripts/Source/SkyrimNet_DOM_Obedience.psc` | `TryOrder` appends `{slave} obeys.` and arms `ArmReacted`. New `TryOrderQuiet`, `REACTED_MS` |
| `Scripts/Source/SkyrimNet_DOM_Native.psc` | `ArmReacted`, `JustReacted` |
| `Scripts/Source/SkyrimNet_DOM_Main.psc` | `wheel_enabled` / `wheel_vk` / `wheel_shift`, read in `ApplyPluginConfig`, passed to `WheelSetup` |
| `Headers_Source/DOM/DOM_Keys.psc` (stub) | 14 DOM_Keys functions the wheel calls directly |
| `SKSE_Source/src/Obedience/ReactedDecorator.cpp` (new), `DomObedience.{h,cpp}`, `Papyrus/Bridge.cpp`, `plugin.cpp` | `dom_slave_just_reacted` decorator, reacted table, natives, registration at kDataLoaded |
| `goodprovider.dom/actions/*.yaml` (64) | `dom_slave_just_reacted(currentActor) == false` as the first condition |
| `config/plugins/SkyrimNet_DOM/manifest.yaml` | `dom.wheel.enabled`, `dom.wheel.key` (hotkey, VK 220), `dom.wheel.key_shift`, category Wheel |
| `skyrimse.ppj`, `Makefile` | Magelight import, `Magelight` folder in the release zip |
| `KNOWLEDGEBASE.md`, `CHANGELOG-player.md`, `CHANGELOG-developer.md`, `docs/players/overview.md`, `docs/authors/actions.md` | Wheel, narration and decorator docs |
| Sibling `SkyrimNet_SexLab/SKSE_Source/src/WebUI.cpp` | `KeyHandler::ProcessEvent` ignores the menu hotkey while Shift is held |

**Keep apart when committing:** the tree already held uncommitted work from other sessions (the self-action YAML `selfDesc` edits, `DOMSlave_Clean_*`, `SkyrimNet_DOM_Actions.psc`, KB / changelog hunks). The 64 YAML files mix both changes. Stage the wheel hunks with `git add -p`.

## Deviations from wheels.md

- **Hotkey read in Papyrus, not the DLL:** `RegisterForKey(dx)` plus `Input.IsKeyPressed(42/54)` for Shift. That is simpler, has no new input sink, and it's the same on SE and VR. (§1 said "the DLL reads the key".)
- **Gamepad** goes through Magelight 1.6's manifest `gamepad: true` (A = Enter, B = Esc, stick / d-pad = arrows). The page moves focus to the nearest slot in that direction. There is no angle-to-slot stick mapping and no DLL forwarding (§9).
- **Obey sentence** is the fallback `{slave} obeys.` everywhere. There are no per-leaf obeyDesc lines (`Mary kneels.`) yet, because that would mean threading an extra argument through every `TM_*` (§3 rule 2).
- **Small adjustments** (follow distance, walking) stay gated order DNs, not S (Q-N1).
- **Group restrain** takes no variant or gag (DOM's group events have none). The 👥 Variant ring is a single ▶ Start.
- **Bondage setter** (§6) not built: it's an overlay hand-off.
- **Outfit rings** are still postponed, as decided.
- **Custom punish / praise reason** (text entry) is left out. The reason picker lists open reasons, crying, angry, being a bad slave, didn't obey and no reason.
- **Sex tags** are sent as `method,tag,tag` in the SexLab `method` argument. SexLab's own panel resolves tags in C++ first (`onAnimDbResolveTags`); the wheel skips that step (untested).
- **Glyphs:** labels use only `»`, `●`, `○` and `▶`. There's no 👥 or 𖦏, which Ultralight's fonts may not have.

## Findings

- **DOM_Keys indexes (Q-N7):**
  - The task wheel's index 0 "Sweeping" is `DOMDoCleanTheMess` (maid). `DOMDoWork` types are **1–6**: mining, cut wood, cook, forage, harvest, create (`DOM_Keys.psc` L1659). wheels.md §6 Task had them off by one.
  - Follow and wait modes are 0–5: menu 2 adds 2 (L7760, L7810, L7900).
  - `EnterJailTravel` modes are **1–6** (`DOMDoJail` L8654: `ShowJailMenu + 1`). wheels.md had 0–5.
- **DOM has no group comfort:** `DOMAllAbuseMenu` (L2203) leaves index 5 empty. The wheel comforts each slave in turn (`GroupComfort`).
- **Group DOM events**, all `DOMAllOrderSlaves(event, type)`:
  - Upkeeping (L2374): `Shower`, `LookAtMe`, `TurnAround`, `ComeHere`, `DrinkThis` potion / alcohol, `MarkMe`, `BrandMe`
  - Clothes (L6538): `WearAll`
  - Gag (L9202): `AddGag`, `AddBlindfold`, `AddGagAndBlindfold`, `Remove*`
  - Pose (L5688): `DoChair` … `DoMusic`, `DoSubmissive`, `DoAssPresentation`, `DoBreastPresentation`, `DoPussyPresentation`
- **Stale overlay focus:** `TM_DoNamed` / `TM_StatusApply` / `TM_DoRestrain` decide group vs single from `WebUI_GetFocusKind()`. Without `WheelBeginDispatch` a wheel pick on Mary could have become an all-slaves order after the overlay was last left on All Slaves.
- **Magelight docs** are local at `SkyrimNet_SexLab/extern/MagelightUI/docs/` (PAPYRUS.md, MANIFEST.md, SDK.md). That answers checkpoint-02 Next 2.
- **Unknown decorator** (`SkyrimNet devkit/docs/modding/WORKFLOW_PROMPTS.md` L99): "A name that is not registered fails the render." So every DOM YAML action now depends on `SkyrimNet_DOM.dll` (KB entry).

Logs: none for this session. It was build only, with no game run. There is no `logs/` folder and nothing to move.

## Not yet tested

Everything in game. Specifically:
- Shift + `\` opens the wheel, bare `\` still opens the SexLab overlay (needs the new SexLab DLL), and the key closes the wheel.
- The game pauses. Esc and right-click go back, then close. PageUp closes, and the view hides.
- The title per target kind, and labels showing state.
- Each op family:
  - `named`, `order`, `status`, `follow`, `walking`, `restrain` with gag / blindfold, `masturbate`, `punish` (including rape), `praise`
  - `trainer`, `sack`, `group`, `dom`, `sexlab`, `overlay`, `sex`
- DN wording:
  - single: `Bob orders Mary to kneel. Mary obeys.`, and a refusal
  - group combined line, and a mixed obey / refuse group
  - toggle direction (`stop acting respectful`)
- `dom_slave_just_reacted`: DOM YAML actions still appear normally, and don't for 15 s after a wheel order (check `SkyrimNet.log` for decorator errors).
- Overlay orders now also say `… Mary obeys.` and arm the window (a shared path; check it reads well).
- Gamepad (Magelight 1.6+), VR, and an older Magelight (manifest refused → `CreateView` fallback).

## Next

1. **Deploy:**
   - `SkyrimNet_DOM.dll` is already in `SKSE/Plugins/`.
   - Copy `SkyrimNet_SexLab/SKSE_Source/build/release/Release/SkyrimNet_SexLab.dll` into SexLab's `SKSE/Plugins` (or run its usual deploy).
   - Make sure MO2 sees this repo's new `Magelight/` folder.
2. **In-game test (SE first):** run the "Not yet tested" list. Capture `SkyrimNet_DOM.log`, `Papyrus.0.log`, `Magelight.log` and `SkyrimNet.log`. Look for `WheelSetup view=`, `Dispatch`, `GroupNarration` and `dom_slave_just_reacted decorator registered`.
3. **Answer, or confirm the defaults for,** Q-N1 to Q-N7 (table above). The likely follow-ups:
   - per-leaf obeyDesc lines (`Mary kneels.`)
   - Scene Creator seeding and an overlay entry point that opens a given panel (DOM Info, Bondage)
   - a gamepad / VR open chord
4. **Then:** audit `ShouldSkipEventNarration` coverage (Q-N3); the Bondage setter ring; custom reason text entry; checking the sex `method,tags` mapping against SexLab's resolve.
5. **Commit** when asked, wheel hunks only (`git add -p`), with a matching SexLab commit. Release order: SexLab first (Shift guard), then DOM.

**Rollback:**
- Revert the files above. The YAML decorator lines can be removed with the same script in reverse.
- Or turn the wheel off with `dom.wheel.enabled`. That doesn't remove the YAML dependency on the DLL.
