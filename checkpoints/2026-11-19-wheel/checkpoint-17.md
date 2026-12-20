# checkpoint-17: reason-ring queue and Untie gear ring built

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-12-01 · **not committed**

Supersedes checkpoint-16. Checkpoints 08–17 are still uncommitted.
Logs: none new. The evidence for this build is in [logs/2026-12-01-08-59-30/](logs/2026-12-01-08-59-30/) (checkpoint-16) and [logs/2026-12-01-08-47-12/](logs/2026-12-01-08-47-12/) (checkpoint-15).

## Goal

Build the checkpoint-15 plan (the user approved it):
- One reason ring per slave, opened in turn.
- Untie removes each item, using an inner ring of toggles.

## Changes

- **Reason-ring queue** ([SkyrimNet_DOM_Menu.psc](../../Scripts/Source/SkyrimNet_DOM_Menu.psc)):
  - When the ring is busy, `WheelOpenReason` queues a rape / torture / heal open (`WheelEnqueueReason`: up to 6, duplicates skipped) and returns true, so no old list opens.
  - `panel` keeps its `Punish_Reopen` fallback.
  - `WheelDequeueReason` opens the oldest entry whose slave is still loaded and alive and that waited under 60 s. It runs from `WheelClose` for closes without a pick, and after `Dispatch` for picks.
  - `WheelSetup` clears the queue. DOM.log lines: `queued (n) behind <mode>`, `dequeued <mode> <name> age= left=`, `dropped`.
- **Untie:**
  - `UntieGear` returns a CSV of `tie,gag,blind,cuffs,plugA,plugV`. It reads DOM's flags and also the ZaZ items worn, so it catches a gag or rope cuffs left by `ExitTieUp`.
  - The wheel state JSON has `gear` ([SkyrimNet_DOM_Wheel.psc](../../Scripts/Source/SkyrimNet_DOM_Wheel.psc)).
  - `TM_DoUntieItems` removes the picked items in that order, re-checking each one first:
    - tie: `ExitTieUpIfTied`
    - gag: `ExitGagged`
    - blind: `ExitBlindfolded`
    - cuffs: `ExitCuffed` + `RemoveCuffs`
    - plugs: `ExitPlugged`
  - One narration lists what was removed. `TM_DoRestrainEx untie` calls it, and `""` means all, so the SexLab overlay's Untie removes everything too.
  - Page ([views/wheel/index.html](../../Magelight/SkyrimNet_DOM/views/wheel/index.html)): `untieItem` and `setterUntie`.
    - One item: the button is `Remove <item>`.
    - More: the `untie` ring with toggles, hub `▶ Remove`.
    - Used by slave root R6, order L5 and restrain L7. L7 now also shows for a slave that only wears gear.
- **Stubs** (gitignored `Headers_Source/DOM`):
  - `DOM_Actor`: `ExitTieUpIfTied`, `ExitGagged`, `ExitBlindfolded`, `ExitCuffed`, `RemoveCuffs`, `ExitPlugged`, `IsCuffed`.
  - `DOM_ZAZ`: `GetEquippedCuffs`, `GetEquippedGag`, `GetEquippedBlindfold`.
- **Docs:** CHANGELOG-player / developer, KNOWLEDGEBASE (ExitTieUp MCM toggles, reason-ring queue), [wheels.md](wheels.md) (Untie ring section), [overview.md](../../docs/players/overview.md).
- **Build:** `compile: pyro`: 2 succeeded, 0 failed (Menu, Wheel). The page JS was **not** syntax-checked (no node on this machine); it was reviewed by eye only.

## Decisions

- On-duty slaves: DOM's `is_on_duty` is private, and `is_restrained` clears through DOM's behaviour state, so the tie step isn't read back. Instead, the `TM_DoUntieItems … removed= left=` trace in Papyrus.0.log shows what stayed on.
- Leash and ankle items: not in the Untie ring yet (no clean flag found).

## Not yet tested (in game)

1. Whip two slaves: two rings open one after the other, with no old list. DOM.log shows `queued` and then `dequeued`.
2. Gag + tie a slave → Untie → the inner ring with both on → Remove: both are gone (Papyrus.0.log `TM_DoUntieItems … left=` is empty).
3. Untie with one toggle off: that item stays on.
4. A slave with one item: Untie shows `Remove <item>` and removes it directly.
5. Restrain ring → `Untie (tied…)` opens the same ring.
6. Carried over: checkpoint-13 test 5 (hub custom text, B `▶ text`) and test 7 (wheel off → old lists).

Gaps: does `RemoveCuffs` free the rope arms pose cleanly after `ExitTieUp` (watch for a stuck bound idle)? Does the page render the `untie` ring (a JS error would show as a blank wheel; Magelight.log would have it)?

## Next

1. Launch the game (the build is deployed in place: `Scripts/*.pex` and `Magelight/…/index.html`) and run tests 1–5.
2. Copy SkyrimNet_DOM.log, SkyrimNet_SexLab.log, Magelight.log and Papyrus.0.log before relaunching.
