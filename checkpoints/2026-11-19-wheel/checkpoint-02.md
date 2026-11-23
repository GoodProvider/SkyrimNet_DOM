# checkpoint-02: DOM hotkey wheel, revision 2 (narration, Magelight, answers applied)

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `83e3960` · 2026-11-20

## Goal

Add an optional DOM hotkey wheel that is on by default, uses `|` (Shift + `\`) by default, and doesn't need the SkyrimNet_SexLab overlay. It is drawn with **Magelight UI**, uses the F12 ring's panel positions and font size, and covers every slave option from Diary of Mine, the DOM overlay and SkyrimNet_SexLab. Every option tells the LLM what happened in one line. This session was still design only, with no code.

## Results

[wheels.md](wheels.md) revision 2:
- §1 Hotkey: `dom.wheel.key` as SkyrimNet `type: "hotkey"` (VK 220) plus a `dom.wheel.key_shift` bool. The DOM DLL reads the key; SexLab ignores `\` while Shift is held.
- §2 Renderer: Magelight view `wheel` (popup layer, fullscreen, pauses the game). The title shows the target (`slave Mary`, `all slaves`).
- **§3 Telling the LLM (new):** type codes DN / O / E / S / —, and five rules:
  - one line per press
  - order plus outcome in one DN
  - one combined DN for 👥 groups
  - the `dom_slave_just_reacted` decorator on every DOM YAML action
  - no double narration
- **Type and Narration columns on every table** (about 300 rows), with example lines that follow DOM's own event wording.
- §5: the group branches the wheel needs are added to `SkyrimNet_DOM_Menu` (gag, blindfold, upkeeping, comfort, wear-all).
- §7: the Sex setter drops `And`. Casts over 2 hand off to SexLab's Scene Creator.
- §9 Input (new): mouse, gamepad and VR. Built in, but untested.
- §11: revision 1 answers recorded; 7 new questions.
- Status ring fix: DOM Info and DOM Debug both had R3. Debug, Diary and Fix me now move down one slot each.

Nothing outside this folder changed.

## Decisions

From your answers to checkpoint-01 §9 and this session's questions:

| Topic | Decision |
|---|---|
| Key collision | SkyrimNet_SexLab's C++ KeyHandler (`SKSE_Source/src/WebUI.cpp`) ignores `\` while Shift is held |
| Title | Where the F12 title bar is: the target's name (`slave Mary`, `all slaves`) |
| Ring tech | Magelight UI (1.7.1, Nexus 193303); SkyrimNet_Leashed and Injury_Engine already use it |
| Hotkey field | `type: "hotkey"` already exists in SkyrimNet (SexLab `manifest.yaml` L156). DOM adds `dom.wheel.key` and `dom.wheel.key_shift` |
| Outfit rings | Postponed |
| 3+ actors | SkyrimNet_SexLab Scene Creator (`scene_creator` panel) |
| Missing `TM_*` | Added as branches in `SkyrimNet_DOM_Menu`, not direct DOM calls (my call, so the wheel and overlay share one path; overrule if you want direct calls) |
| VR | Support built in; players test it |
| Pause | Yes: `RequestUIMode(view, pauseGame = true)` |
| Hotkey vs chat orders | Chat: the LLM decides how the slave behaves. Hotkey: DOM's obedience gate decides, and the LLM is told the result in one DN (`Bob orders Mary to stay silent. Mary obeys.`) |
| Group orders | One combined DN: `Bob orders his slaves to kneel. Mary kneels. Sue refuses to kneel.` |
| YAML echo | New decorator `dom_slave_just_reacted`; every DOM YAML action requires it to be false |

## Findings

- **The narration plumbing already exists:**
  - `TryOrder` (`Scripts/Source/SkyrimNet_DOM_Obedience.psc` L31–80) rolls `WillObey`, sends one DN and arms a 4 s skip window (`ArmSkip`, L55).
  - `MakeObeyNarration` (`SKSE_Source/src/Obedience/DomObedience.cpp` L163) returns only `X orders Y to <action>.` It needs the outcome appended (§3 rule 2).
  - `MakeRefuseNarration` (L155) already gives the outcome.
- **Group orders narrate per slave today:** `GateOrderGroup` (`SkyrimNet_DOM_Menu.psc` L174–209) calls `TryOrder` on each slave, giving N lines. Rule 3 needs a quiet `TryOrder` mode and a collect step. The existing `narrate = false` path also swaps in the self-action event, so it can't be reused as is.
- **DOM already narrates many results as O** (`SkyrimNet_DOM_Events.psc` L1370–1620): OnPunished, OnComforted, OnPraised, OnFlattered, OnInsulted, OnPromised, OnThreatened, OnUndress, OnWashSelf, OnBranded, OnSalute, OnRecruited and OnReleased. Their wording ("… Mary submits and undresses.") is the model for the new DN lines.
- **SexLab narrates its own actions:**
  - bondage finish: `Handler_UDNG.psc` L548, DN
  - Hug: DN
  - Clean cum: DN, or E when silent
  - The wheel adds nothing to these.
- **Decorator API:** SkyrimNet `PublicRegisterDecorator` (`SkyrimNet devkit/CppAPI/PublicAPI.h` L466, API v5+) works in both templates and `eligibilityRules`. `SKSE_Source` needs the devkit include (AGENTS.md).
- **Magelight Papyrus API** (`c:\Skyrim\dev\mods\Magelight UI\Source\Scripts\Magelight.psc`):
  - `CreateView` / `FindView`, `RequestUIMode(view, pauseGame)`
  - `Call`, `RegisterListener` → ModEvent `Magelight_JS_<name>`
  - `PlaySound`, `SetHibernate`
  - `BindHotkey` takes a bare DX scancode with no modifier, so Shift + `\` must be read by DOM's DLL.
  - Pages live in `Data/Magelight/<modId>/`. HUD-layer views can't take UI mode (Injury_Engine KNOWLEDGEBASE L105–119).
- **Magelight VR:** OpenVR overlays, laser + trigger, B/Y leaves a page. Gamepad on flat Skyrim is left to the mod.
- **Web search** found no "MageLight UI" page. The mod exists locally (`c:\Skyrim\dev\mods\Magelight UI`, meta.ini modid 193303, 1.7.1).

Logs: none needed for a design session. There is no `logs/` folder and nothing to move, so no snapshot was taken.

## Not yet tested

Everything. This is design only, with no code, ESP or script changes. VR and gamepad input will stay "players test" even after implementation.

## Next

1. Review [wheels.md](wheels.md) revision 2, especially:
   - the §3 rules
   - the narration examples you want reworded
   - the O vs DN split, for example Scold or Insult left to DOM's events
   Then answer §11 Q-N1 to Q-N7.
2. Read Magelight's docs (`github.com/Severause/MagelightUI`) for the manifest format, controller chords and the C++ API. Decide whether the key handler and gamepad forwarding live in `SkyrimNet_DOM.dll`. That is recommended, because `BindHotkey` has no modifiers.
3. Check the code-side items:
   - `SetFollowMode` / `SetWaitMode` indexes (`DOMDoFollowMenu` L7760, `…2` L7810) and the `DOMDoWork` order (L8611)
   - the `ShouldSkipEventNarration` coverage of each suppressed DOM event (Q-N3)
   - a SexLab entry point that opens the Scene Creator with a seeded cast (Q-N6)
4. Write the implementation plan:
   - `manifest.yaml` fields
   - the DLL input sink and the `dom_slave_just_reacted` decorator
   - the `MakeObeyNarration` outcome, quiet `TryOrder` and combined group DN
   - the new `TM_*` branches and the `TM_DoRestrain` gag/blindfold parameters
   - the Magelight view, ring JSON and dispatcher
   - the YAML eligibility rule on every `goodprovider.dom/actions/*.yaml`
   - the sibling SexLab Shift guard
5. After implementation: compile with **compile: pyro** and the CMake `--preset release` build. Test in game on SE first, then VR separately (players).
