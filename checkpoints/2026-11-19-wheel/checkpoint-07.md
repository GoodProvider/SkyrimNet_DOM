# checkpoint-07: Parse/Punish lists fixed, pose detection reads the real event table, flowers prop dropped, non-slave melt dropped, rape reason popup

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `f0b8658` · 2026-11-27 · **not committed** (checkpoint-05 + 06 + this)

Supersedes checkpoint-06.

## Goal

Your in-game results from the 08:48–09:20 session:

1. The Parse and Punish rings never loaded their reasons.
2. A rape started from SkyrimNet_SexLab should show the reason popup.
3. Bob is not a slave, so he should get normal orgasm narration. Brain melts are for slaves only.
4. Pose: Flowers worked, but stopping it ended the idle and left the flowers in her hands.

## Status

- **Verified in game (by you):** the Flowers pose plays.
- **All four fixes are built** (DLL 09:26; Pyro 09:29: 5 succeeded, 0 failed). **None is tested in game yet.**
- **New finding:** checkpoint-06's idle detection was wrong. It greyed out working poses. The DLL is fixed, but the fix is untested.
- **Stuck wheel:** did not reproduce. Every open this session closed cleanly (see Findings). The cause is still unproven.

## Results (files)

| File | Change |
|---|---|
| `Scripts/Source/SkyrimNet_DOM_Menu.psc` | **Parse/Punish:** the `list` payload now reads `listId` / `arg` through `SkyrimNet_DOM_Wheel.Arg()`, which decodes `~` to empty. **Rape:** new `OpenRapeReasonList`, `RapeReasonChoice`, `TM_DoRapeReason` and `RapeRecordKey`. `TM_PunishRapeRecord` stamps `SkyrimNet_DOM_rape_record_time` on the slave |
| `Scripts/Source/SkyrimNet_DOM_Events.psc` | **Melt:** `OnNotificationSent` drops melt text when `!IsDOMSlave(actor)`. **Flowers:** `OnBehaviourChange` calls `PoseIdles.StopOffset` when leaving `Pose`. **Rape:** `SexLab_AnimationStart` calls new `StartRapeReason(Thread, actors)` when `HasPlayer` |
| `Scripts/Source/SkyrimNet_DOM_API.psc` | New `ApplyRapeReason(rapist, slave, reason)`. It sets `mind.current_punishment_reason` / `_name` and sends SkyrimNet event `dom_rape_punish` ("Bob is raping Coralyn as punishment because …") |
| `Scripts/Source/SkyrimNet_DOM_PoseIdles.psc` | New `StopOffset(actor, why)`. It checks that `OffsetStop` exists, sends it, and logs `PoseIdles.StopOffset … known=N` |
| `Scripts/Source/SkyrimNet_DOM_Native.psc` | Comment only (detection source) |
| `SKSE_Source/src/Papyrus/Bridge.cpp` (+ `SKSE/Plugins/SkyrimNet_DOM.dll`, `.pdb`) | `HasAnimEvent(s)` now also searches `BShkbAnimationGraph::projectDBData` (`unkA0` name → id map, `unkD0` all events), not only the root behavior's `eventNames`. `HasAnimEvents` logs `HasAnimEvents <formid> graph N root=… dbMap=… dbList=…` |
| `KNOWLEDGEBASE.md` | 5 entries: the root-graph eventNames trap, offset props after stand, the wheel list `~` arg, DOM melting the player, and DOM naming the rape reason at `EndPunishing` |

## Findings

Logs: [logs/2026-11-27-09-21-34/](logs/2026-11-27-09-21-34/) ([MANIFEST.txt](logs/2026-11-27-09-21-34/MANIFEST.txt)).

### 1. Parse / Punish rings: our bug (proven)

- [SkyrimNet_DOM.log](logs/2026-11-27-09-21-34/SkyrimNet_DOM.log) L93-94 (09:04:12): the page sent `list|punish_reasons|~` and `list|punish_types|~`.
- The page encodes an empty arg as `~` (`index.html` `enc`). It waits on the key `punish_reasons|` (`needList`, L665-667).
- `OnDomWheelPick` passed the raw `~` to `BuildListJson`. The reply came back as `"arg":"~"`, and `domWheelList` stored it under `punish_reasons|~`. The ring kept showing "loading...".
- `Dispatch` already decoded `~` through `Arg()`. The `list` branch did not.

### 2. Rape from SkyrimNet_SexLab: no popup existed for this path

- [SkyrimNet_SexLab.log](logs/2026-11-27-09-21-34/SkyrimNet_SexLab.log) L1779 (09:06:19): a scene-creator start with `victims: [Coralyn] assailants: [Bob] tag:…rape`.
- [Papyrus.0.log](logs/2026-11-27-09-21-34/Papyrus.0.log):
  - L1586 / L1604: DOM says `Scene was not started through DOM`.
  - Only the torture path (`StartTortureReason`) and the overlay rape order (`TM_PunishRapeRecord`) handle reasons.
- At scene end (L2101-2110, 09:16:06) DOM chose the reason itself: `HandleSexEnd EndPunishing punishing by player` → `Punishing … with Rape for Orgasming`.
- DOM source (`PAH Diary Of Mine/Scripts/Source/DOM_Mind.psc`):
  - `EndPunishing` (L21117+) takes the next open reason only when `current_punishment_reason <= 0`.
  - `StartPunishing` (L21018-21021) bails while `sex_active`.
  - So `ApplyRapeReason` writes the reason fields directly.
- `StartRapeReason` skips the popup in these cases:
  - `dom.punish.torture_choose_reason` is off (this setting now covers rape too).
  - The player is a victim.
  - A Punish-panel reason exists (it is applied without asking).
  - `TM_PunishRapeRecord` ran in the last 60 s.
  - DOM already has `current_punishment_reason > 0`.

### 3. Bob's brain melt: our routing

- [Papyrus.0.log](logs/2026-11-27-09-21-34/Papyrus.0.log) L2086-2087 (09:16:01): `Bob's brain melts…` → `OnNotificationSent Bob melt orgasm`.
- DOM sends this for any DOM actor, the master included (`DOM_Mind.psc` L11641).
- [SkyrimNet_SexLab.log](logs/2026-11-27-09-21-34/SkyrimNet_SexLab.log):
  - L2407: `NoteExternalOrgasm 0x14 source=Dom`.
  - L2408: `OrgasmCustom for Bob`.
  - L2412-2433: the narration became `Bob's brain melts…Bob's brain melts…. Bob is orgasming. again.`
- **Sibling bug (SkyrimNet_SexLab, not fixed):** `StashOrgasm` shows `text:Bob's brain melts, as he is submerged by orgasm{n}'s brain melts…` (L2412). The custom text was stored as a `{n}` template and then concatenated twice. That will still happen for slave melts.

### 4. Flowers stop: offset layer

- [SkyrimNet_DOM.log](logs/2026-11-27-09-21-34/SkyrimNet_DOM.log):
  - L668 (09:17:17): `OffsetFlowerBasketStart -> -` (accepted).
  - Stand at L693 (09:17:42): only `IdleForceDefaultState`, and no offset stop.
- [Papyrus.0.log](logs/2026-11-27-09-21-34/Papyrus.0.log) L2272-2281: `DOMDoStandStill`, then `OnBehaviourChange Pose->Wait`.
- `Offset*` idles run on the offset layer and attach their prop. Vanilla ends them with `OffsetStop`.
- Confidence about 85% that `OffsetStop` is the right event and is enough. The new log line shows `known=1/0`.

### 5. Pose detection was giving false "missing" answers

- [SkyrimNet_DOM.log](logs/2026-11-27-09-21-34/SkyrimNet_DOM.log) L74-83:
  - `Chair DOMIdleSeat1=0 DoMIdleSeat2=0`
  - `drinks OffsetCarryMQ201DrinkR=0 …` (vanilla)
  - Every DOM-own idle `=0`
- But checkpoint-06 recorded `DoMIdleSeat2 -> -` accepted at 08:13:13, and you saw the chair pose work.
- So the root behavior's `eventNames` lacks events from referenced behaviors, and the wheel greyed out working poses (Chair, drinks, cute, dance, submissive…).
- Positives were right: `OffsetFlowerBasketStart=1` (flowers played) and `IdleFluteStart` / `IdleLuteStart` / `IdleDrumStart=1`.
- Fix: also search the project's event DB, which the engine uses to accept or reject events.
- **Risk:** `ProjectDBData` is a reverse-engineered layout (CommonLib comments). It is the same on SE and AE in the NG struct. The VR layout is unverified (SE ≠ VR).

### Stuck wheel

- This session had 6 opens: 09:03:58, 09:05:43, 09:17:07, 09:17:37, 09:18:50 and 09:18:53.
- [SkyrimNet_DOM.log](logs/2026-11-27-09-21-34/SkyrimNet_DOM.log) L73-111 and L310-333:
  - Each open ran `ShowView` → `RequestUIMode=TRUE` → `Call before/after` → `open entry` → `parsed` → `render done wrapHidden=false`.
  - Each close ran `close begin` → `close end uiModeView=0` → `UIModeExited`.
- `render done … rect=3840x0`: `#wrap` reports height 0, even though rings drew. That is harmless here, but a candidate for case D (renders invisibly).
- None of the 5 repro cases from checkpoint-06 was run deliberately. `Magelight.json` (consoleLog=all) is still in place.

## Not yet tested

- Everything in Results.
- From checkpoint-06: `FixMissingIdle` substitution, and the stuck-wheel repro cases.
- From checkpoint-03: its earlier list still stands.

## Next

1. **Deploy:** MO2 serves the new `SkyrimNet_DOM.dll` (09:26) and the five `.pex` files (`SkyrimNet_DOM_Events`, `_API`, `_Menu`, `_PoseIdles`, `_Native`). Restart the game.
2. **Detection:**
   - Open Coralyn's wheel → Pose.
   - Expect `HasAnimEvents 29000D95 graph 0 root=… dbMap=… dbList=…` with `dbList` around 2000.
   - Expect `PoseOffJson Coralyn Chair … DoMIdleSeat2=1`, and the vanilla `OffsetCarry*=1`. `GS4xx` should stay 0.
   - Chair and drinks should no longer read "(no idle)".
   - If they still read 0: send the log. **Do not trust the grey-out** until this passes.
3. **Flowers:** Pose → Flowers, then Stand. Expect `PoseIdles.StopOffset Coralyn Pose->Wait known=1`, and the basket should disappear. Also try Serve drinks → Stand (now offset idles again, `OffsetCarryMQ201DrinkR` via `FixMissingIdle`).
4. **Parse / Punish rings:** wheel → Punish (and Parse) → the reasons and types should list.
5. **Rape popup:** start a rape of Coralyn from the SkyrimNet_SexLab scene creator.
   - A "rape Coralyn for" list should appear right after the scene starts.
   - Pick a reason. Expect `ApplyRapeReason index:N …`, and at scene end `Punishing … with Rape for <your reason>`.
   - Also check that the overlay's DOM rape order does **not** ask twice (`DOM rape order already named the reason`).
6. **Bob orgasm:** when Bob climaxes, expect `OnNotificationSent Bob not a slave, melt dropped` and only SexLab's normal orgasm line. A slave melt should still narrate.
7. **Stuck wheel:** checkpoint-06 Next §3 still stands (PageUp if it sticks; don't kill the game).
8. **Later:**
   - Fix the SkyrimNet_SexLab `StashOrgasm` duplicate-text bug (sibling repo).
   - Document the `dom_rape_punish` event in `docs/authors/events.md`.
   - Strip the wheel diagnostics and delete `Magelight.json` once the wheel is settled.
9. Commit when asked. The changes span checkpoints 05-07.

**Rollback:**
- `git checkout --` the changed tracked files (the old `.dll` and `.pex` are tracked).
- Delete `Scripts/Source/SkyrimNet_DOM_PoseIdles.psc` and `Scripts/SkyrimNet_DOM_PoseIdles.pex`.
- Delete `…\SKSE\Magelight.json`.
