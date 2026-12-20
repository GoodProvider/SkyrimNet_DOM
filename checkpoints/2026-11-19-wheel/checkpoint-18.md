# checkpoint-18: Untie ring lost gag / cuffs to pool recasing; page fixed

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-12-01 · **not committed**

Supersedes checkpoint-17. Checkpoints 08–18 are still uncommitted.
Logs: [logs/2026-12-01-09-55-51/](logs/2026-12-01-09-55-51/) (SkyrimNet_DOM.log, SkyrimNet_SexLab.log, Magelight.log, Papyrus.0.log; see MANIFEST.txt). Game session 09:50–09:54.

## Goal

Review the checkpoint-17 test results and fix what failed.

## Results

- **Test 1 (two whipped slaves) verified:**
  - [DOM.log:138](logs/2026-12-01-09-55-51/SkyrimNet_DOM.log) `WheelOpenReason torture Coralyn: queued (1) behind torture`.
  - [DOM.log:169](logs/2026-12-01-09-55-51/SkyrimNet_DOM.log) `dequeued torture Coralyn age=7 left=0`, then Coralyn's reason ring opens and she gets a reason pick (line 206).
- **Test 2 (gag + tie, then Untie) failed.** The user saw no item ring, only a direct untie that freed the legs.
  - [Papyrus.0.log:1157](logs/2026-12-01-09-55-51/Papyrus.0.log) `TM_DoUntieItems Nia The Nerd picked=tie has=tie,gag,cuffs`.
  - [Papyrus.0.log:1325](logs/2026-12-01-09-55-51/Papyrus.0.log) `removed=,tie left=gag,cuffs`.
  - The same thing happened 3 times (DOM.log:46, 93, 247: `payload=run|restrain|untie|tie`).

## Findings

- Papyrus saw all three items, but the page sent only `tie`. That is the single-item path (`untieItem` with `gear.length === 1`), so the page's `gearOf` kept only one id.
- Cause: the KNOWLEDGEBASE "Pool recases values" quirk.
  - `StateJson` builds `gear` with `StringUtil.Split(UntieGear(...), ",")`, and each piece comes back in the string pool's casing (`Gag`, `Cuffs`).
  - `gearOf` filtered with the exact-case `GEAR_LABEL[id]`, so it dropped those two.
  - The Papyrus side looked right because `CsvHas` (SKSE `StringUtil.Find`) ignores case.
- This is inferred, not proven: the open JSON body isn't logged (only `len=657`). The new debug line below will show it.
- Side note: [Papyrus.0.log:2650](logs/2026-12-01-09-55-51/Papyrus.0.log) `DOM_ZAZ.hasKeywordBlindfold` hits HasKeyword on None inside `GetEquippedBlindfold` (an empty worn slot, in DOM's own code). It's harmless: the call returns None and `UntieGear` carries on.

## Changes

- [views/wheel/index.html](../../Magelight/SkyrimNet_DOM/views/wheel/index.html):
  - `gearOf` maps ids through a lowercase table (`GEAR_ID`) and returns the canonical id (`gag`, `plugA`), so the payload back to Papyrus is unchanged.
  - The `open parsed` debug line now prints `gear=<raw array>`, so Magelight.log shows what Papyrus sent.
- KNOWLEDGEBASE: "Split pieces too (Untie ring)" bullet under "Pool recases values".
- CHANGELOG-developer: note on the Untie entry.
- Build: page only, no Papyrus change, no compile. JS not syntax-checked (no node); the change is 4 lines, reviewed by eye.

## Not yet tested (in game)

1. Gag + tie a slave → Untie: the inner ring shows Restraints, Gag, Cuffs (all on) → `▶ Remove`: all gone. Papyrus.0.log `TM_DoUntieItems … left=` is empty. Magelight.log `open parsed kind=slave gear=[...]` shows the raw casing (expect `"Gag"` / `"Cuffs"` if the cause is right).
2. Untie with one toggle off: that item stays on.
3. A slave with one item: Untie shows `Remove <item>` and removes it directly.
4. Restrain ring → `Untie (tied…)` opens the same ring.
5. Carried over: checkpoint-13 test 5 (hub custom text, B `▶ text`) and test 7 (wheel off → old lists).

Gaps carried over: does `RemoveCuffs` after `ExitTieUp` free the rope-arms pose cleanly (watch for a stuck bound idle)?

## Next

1. User: run tests 1–4 in game and report what they saw. The page is already deployed (the mod manager reads the repo copy).
2. Agent, next session: snapshot SkyrimNet_DOM.log, SkyrimNet_SexLab.log, Magelight.log and Papyrus.0.log into `logs/<timestamp>/` before reading them.
