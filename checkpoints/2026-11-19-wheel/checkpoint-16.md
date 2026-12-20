# checkpoint-16: checkpoint-15 tests ran on the old build

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-12-01 · **not committed**

Supersedes checkpoint-15. Checkpoints 08–16 are still uncommitted.
Logs: [logs/2026-12-01-08-59-30/](logs/2026-12-01-08-59-30/) (SkyrimNet_DOM.log, SkyrimNet_SexLab.log, Magelight.log, Papyrus.0.log; see MANIFEST.txt). Game session about 08:54–08:57.

## Goal

Review the user's results for the checkpoint-15 tests (torture ring queue, Untie gear ring).

## Results (user)

| # | Test | Result |
|---|------|--------|
| 1 | Whip two slaves → two rings, one after the other | **failed**: Nia got the ring, Coralyn got the panel |
| 2 | Gag + tie → Untie → inner ring with both items on | **failed**: Untie didn't open the Remove Restraints ring (from the Slave ring, and from Slave ring → restrained → untie) |

## Findings

- **Cause of both: the checkpoint-15 plan was never built.** Every `.pex` is from 08:27, before checkpoint-15 was written (08:53). The source has no `queue`, `setterUntie` or `"gear"`.
- The logs show the old behaviour, as expected:
  - [DOM.log:154](logs/2026-12-01-08-59-30/SkyrimNet_DOM.log) `WheelOpenReason torture: already open (torture)` comes 1 s after Nia's open (line 146). The second slave then fell back to the old list.
  - [DOM.log:46, 96](logs/2026-12-01-08-59-30/SkyrimNet_DOM.log) `payload=run|restrain|untie` has no item list, so it's the old untie-everything path (`ExitTieUpIfTied`).
- No new defects. The checkpoint-15 plan (steps 1–6) and its gaps stand.

## Not yet tested (in game)

- Checkpoint-15 tests 1–3 (queue, Untie ring, Untie with one toggle off), once built.
- Carried over: checkpoint-13 test 5 (hub custom text, B `▶ text`) and test 7 (wheel off → old lists).

## Next

1. The user approves the `.psc` / `index.html` edits. Then build checkpoint-15 steps 1–6 and run `compile: pyro`.
2. In game: rerun the checkpoint-15 tests (whip two slaves; gag + tie → Untie ring → Remove; Untie with one item; one toggle off).
3. Copy the logs before relaunching the game.
