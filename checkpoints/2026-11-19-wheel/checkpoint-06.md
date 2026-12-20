# checkpoint-06: missing idle found (GS Poses not installed), pose idles detected/greyed/substituted, stuck wheel instrumented

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `f0b8658` · 2026-11-27 · **not committed** (checkpoint-05 work + this)

Supersedes checkpoint-05.

## Goal

1. Find out why the slave did not take the pose idle, detect that in game, and grey the option out.
2. Find the **root cause** of the wheel that stayed open with no ring and ignored Esc (08:13:16), so an issue can go to Magelight or SkyrimNet. The goal is proof, not a workaround.

## Status

- **Verified in game (by you):**
  - checkpoint-05's labels.
  - Pose on a chair works.
- **Idle cause: found (~90%).** The new detection, grey-out and substitution are built and compiled, but not tested in game.
- **Stuck wheel: cause not proven.** Instrumentation is built. It needs the repro below.

## Results (files)

| File | Change |
|---|---|
| `SKSE_Source/src/Papyrus/Bridge.cpp` (+ `SKSE/Plugins/SkyrimNet_DOM.dll`, `.pdb`) | New natives `HasAnimEvent(Actor, String)` → 1 / 0 / -1 and `HasAnimEvents(Actor, String[])`, which read each loaded graph's `hkbBehaviorGraphStringData::eventNames` (case-insensitive). New `Log(String)` writes `[papyrus] …` to `SkyrimNet_DOM.log` |
| `SKSE_Source/src/plugin.cpp` | `spdlog::flush_on(info)`, so a killed game keeps the log tail |
| `Scripts/Source/SkyrimNet_DOM_Native.psc` | Declarations for the three natives |
| `Scripts/Source/SkyrimNet_DOM_PoseIdles.psc` (new) | Wheel type → DOM JSON key, and poseId → keys (113 = Submissive + Sexy, 104 = Cleaning + Broom). `PoseOffJson` lists types with zero available idles and logs every candidate as 1/0. `FixMissingIdle` swaps a missing `quietPose` for the first available entry of the same list (`SetQuietPose` + `Anim_IdleReset`) and checks each new pose string once (StorageUtil `SkyrimNet_DOM_pose_idle_checked`) |
| `Scripts/Source/SkyrimNet_DOM_Events.psc` | `CheckPoseChange` (2 s capture scan) calls `FixMissingIdle` first |
| `Scripts/Source/SkyrimNet_DOM_Wheel.psc` | `StateJson` adds `"poseOff":[…]` |
| `Scripts/Source/SkyrimNet_DOM_Menu.psc` | **Diagnostics only.** `WLog` traces each step: key press (and why it was ignored), crosshair ref (formID / base / type / name), JSON length, ShowView before and after plus `IsVisible`, `RequestUIMode` result plus `GetUIModeView`, `Call` before and after, every `OnDomWheelPick` payload on entry, `UIModeExited`, close begin and end. A `dbg|…` payload is logged and ignored |
| `Headers_Source/DOM/DOM_Actor.psc` | Stubs: `SetQuietPose`, `Anim_IdleReset`, `PoseMarker` |
| `Magelight/SkyrimNet_DOM/views/wheel/index.html` | The single-slave Pose ring shows `<label> (no idle)` (disabled) for `poseOff` types; the group ring is unchanged. **Diagnostics:** `dbg()` writes to `console.log` and `send('dbg|…')` at page load, open entry (type / len / first 300 chars), parse ok or FAILED, render done (slot count, `#wrap` hidden, rect, viewport), render THREW, every keydown (key, `ctx`, depth), `close()`, `window.onerror`. `send()` now logs a missing bridge or a thrown send. **Behaviour unchanged:** Escape is still captured at load, so the bug can still reproduce |
| `KNOWLEDGEBASE.md` | Replaced the open "stands normally" entry with the GS Poses finding. Added: chair `PoseMarker` steals the crosshair; the stuck-wheel facts plus the PageUp exit; killed game loses log tails |
| `…\My Games\Skyrim Special Edition\SKSE\Magelight.json` (game config, new) | `{ "consoleLog": "all" }` so the page's `console.log` reaches `Magelight.log`. **Delete it after the repro** |

Build: CMake `--preset release` succeeded, and the DLL was copied to `SKSE/Plugins` (08:35:15). Pyro: 5 succeeded, 0 failed (08:38:55).

## Findings

Logs: [logs/2026-11-27-08-33-56/](logs/2026-11-27-08-33-56/) ([MANIFEST.txt](logs/2026-11-27-08-33-56/MANIFEST.txt)). The freeze session is [Papyrus.1.log](logs/2026-11-27-08-33-56/Papyrus.1.log) + [SkyrimNet.2026-11-27_16-08-16.log](logs/2026-11-27-08-33-56/SkyrimNet.2026-11-27_16-08-16.log). The `session-0823-*` files are the later 08:23 session. **That session's `SkyrimNet_DOM.log` and `Magelight.log` were overwritten at 08:22.** I read them in place before that, and the quotes below are the only record.

### Idle (drinks, not flowers)

- Only `type=drinks` was ordered ([Papyrus.1.log](logs/2026-11-27-08-33-56/Papyrus.1.log) L1136). No log has a flowers order.
- DOM log (overwritten), Coralyn `29000D95`:
  - 08:12:20.215 `LooseDialogueResponsePositive`
  - 20.948 `IdleForceDefaultState`
  - **21.315 `GS413 REJECTED`**
  - Chair later: 08:13:13.269 `DoMIdleSeat2 -> -` (accepted)
- Where `GS413` comes from:
  - DOM `DoDrinks` → `DOM_Animator.GetDrinksPose` → `GetPoseFromArray(JSONanim_PoseDrinks)`, indexed by personality, so it is always the same entry for her.
  - `Animations.json` `DOMPoseDrinks` = `OffsetCarryMQ201DrinkR, OffsetCarryMQ201DrinkTray, OffsetCarryPotStart, GS411, GS413`.
- `GS1…GS489` are the **GS Poses** idles. **GS_SLAL SE** (enabled in the "SkyrimNet DOM" and "SkyrimNet SexLab" profiles) is a SexLab scene pack (`FNIS_GS_SLAL_List.txt`: `GS_Normal01_A1_S1…`). No installed mod defines `GS4xx`.
- Most DOM pose lists contain GS entries: female Ass, Breast, Front, Sexy, Submissive, Exercise, Cleaning, Dance, Music, and Cute (bare `GS`).
- Flowers has one candidate (`OffsetFlowerBasketStart`). Its status is unknown until the new startup log line.

### Stuck wheel (08:13:16)

**Papyrus** ([Papyrus.1.log](logs/2026-11-27-08-33-56/Papyrus.1.log)):
- L1154-1170: the chair order was dispatched at 08:13:11, and its chain ran to `skip armed` at 08:13:15.
- **L1171** 08:13:16: `BuildOpenJson Group All Slaves`. This is the last line in the file. Anything after it may have been lost when the game was killed.
- The kind was **group**. The crosshair most likely hit Coralyn's `PoseMarker` chair (`DoChair` → `SetVehicle`).

**Magelight (overwritten log):**
- 08:13:16.384 `SetUIMode(true, paused) begin - view 10 'Wheel' of SkyrimNet_DOM` → `UI mode ON` → `view 10 focused` → `MagelightFocus` / `Cursor Menu` OPENED. `RequestUIMode` therefore returned.
- No `[view 10 console/ERROR]` or `InvokeJS/ERROR`. The level in effect was `consoleLog=warnings`, which hides `console.log`.
- Esc `WM_KEYDOWN … -> to the page (it captured Escape)` at 08:13:24.246, 28.763, 28.947, 45.815, 46.031, 46.248.
- 08:13:34.142 `keyboard device read answers 0x8007000c`.
- 08:13:44.151 `stall: none sampled - the game presented no frame for 1652 ms while its window was in the background`. You had alt-tabbed out, so this is not a hang.

**SkyrimNet** ([SkyrimNet.2026-11-27_16-08-16.log](logs/2026-11-27-08-33-56/SkyrimNet.2026-11-27_16-08-16.log)): main thread 55100 kept logging (`BaseConfig` lookups) until 08:13:41. The game was alive and UI mode was stuck.

**Page facts:**
- It captures Escape at load (before any open).
- keydown returns while `ctx` is null.
- `domWheelOpen` returned silently on a parse error (now logged).

**Undecided cause.** Which of these happened?
- A: Papyrus never called `Call`.
- B: Magelight did not deliver it.
- C: The page got it and failed.
- D: The page rendered invisibly.
- E: The page's `close` never ran in Papyrus (VM busy or stalled).

Hypothesis (unproven): the open came about 5 s after the chair dispatch, while its Papyrus chain was still running.

## Not yet tested

- Everything in Results.
- From checkpoint-03: its earlier "Not yet tested" list still stands.

## Next

1. **Deploy:** MO2 serves the new `SkyrimNet_DOM.dll`, the five `.pex` files (`SkyrimNet_DOM_Native`, `_PoseIdles`, `_Events`, `_Wheel`, `_Menu`) and `index.html`. `Magelight.json` is already in place. Restart the game, and check that `Magelight.log` says `settings loaded (… consoleLog=all)`.
2. **Idles (SE):**
   - a. Open Coralyn's wheel → Pose. `SkyrimNet_DOM.log` gets one `[papyrus] PoseIdles.PoseOffJson Coralyn <type> <key> ok=N/M …` line per type. Expect `GS411=0 GS413=0`, the offsets = 1, and a definitive answer for flowers. Types with ok=0 read "(no idle)".
   - b. Serve drinks. Within about 2 s: `FixMissingIdle Coralyn poseId:20 missing idle GS413 -> OffsetCarryMQ201DrinkR`. She holds a drink pose for 20 s, and no `GS413 REJECTED` appears.
   - c. If she still stands: look for a `REJECTED` / `->` line for the substitute. Turn on DOM MCM "Log animations" and look for `Anim_IdleReset waiting for equipment` (silent return). If that's it, switch the fix to `Anim_PoseByString(alt)`.
3. **Stuck-wheel repro.** Keep gesture debug on. For each case: press the hotkey, wait 3 s, press Esc. **If it sticks, press PageUp. Do not kill the game.** PageUp ends UI mode, and we can then see whether queued `close` payloads run late (Papyrus busy) or never (dropped). Copy `SkyrimNet_DOM.log`, `Magelight.log`, `Papyrus.0.log` and `SkyrimNet.log` before restarting.
   1. Aim at empty space, with no order in the last minute.
   2. Order Pose on a chair. After more than 10 s, aim at her (the marker).
   3. Order Pose on a chair. **Within 5 s**, aim at her.
   4. Like 3, but aim at empty space.
   5. Within 5 s of any other order, open her own wheel (aim at her standing).
4. **Decide the layer** from the `[papyrus] Wheel …` / `dbg|` lines and the `[view 10 console]` lines:

   | What the logs show | Failing layer |
   |---|---|
   | `Call domWheelOpen before` but no `after` | Magelight native blocks |
   | `after`, but no page `open entry` | Magelight did not deliver |
   | `open parse FAILED` / `render THREW` | ours |
   | `render done wrapHidden=false rect=…` but nothing on screen | Magelight draw |
   | page `keydown 27` / `close()` but no `[papyrus] Wheel pick … close` | ModEvent dropped, or Papyrus VM stalled (check other scripts' traces, and what runs after PageUp) |

5. **Then:**
   - Draft `issue-<magelight|skyrimnet>.md` here; post only with your OK.
   - Fix ours: `WheelOpen` maps a non-actor ref to the slave whose `da.PoseMarker == ref`; capture Escape only after a successful render, and release it on close.
   - Strip the diagnostics, and delete `Magelight.json`.
6. **Optional content fix:** install **GS Poses SE** and run Nemesis/FNIS. `GS4xx` then report 1, and no substitution happens.
7. Commit when asked. The changes span checkpoint-05 + 06: `.psc` / `.pex`, `index.html`, `Bridge.cpp`, `plugin.cpp`, `GestureWatch.cpp`, `.dll` / `.pdb`, `Headers_Source/DOM/DOM_Actor.psc`, the KB hunks, the checkpoints.

**Rollback:**
- `git checkout --` the changed tracked files (the old `.dll` and `.pex` are tracked).
- Delete `Scripts/Source/SkyrimNet_DOM_PoseIdles.psc` and `Scripts/SkyrimNet_DOM_PoseIdles.pex`.
- Delete `Magelight.json`.
