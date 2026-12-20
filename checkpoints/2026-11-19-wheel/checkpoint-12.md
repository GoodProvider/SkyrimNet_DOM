# checkpoint-12: trainer promote verified, Trainer ring without slave duplicates, Add / Remove trainee on the root

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-11-30 · **not committed**

Supersedes checkpoint-11. Checkpoints 08–12 are still uncommitted.
Logs: none snapshotted. No log review was needed, and `logs/` had no loose files.

## Goal

The user verified checkpoint-11's promote / demote and asked for two things:
1. Don't repeat slave options on a slave trainer's Trainer ring.
2. Put **Add trainee** and **Remove trainee** on the Trainer ring, each opening a list of slaves.

## Results (user)

| # | Test | Result |
|---|------|--------|
| ckpt-11 1–3 | Promote Coralyn, add trainee Nia, demote | verified ("trainer verified") |
| ckpt-10 4, 5 | All Trainers group orders, crosshair preselection | not reported |

## Changes

- `Magelight/SkyrimNet_DOM/views/wheel/index.html`:
  - `r_trainer` has two layouts:
    - **Slave trainer** (`!state.hired`): only L4 Management, L5 Trainees, R1 `Add trainee` (list `nontrainees` → `trainer|add|id`), R2 `Remove trainee` (list `trainees` → `trainer|unload_one|id`) and R6 Demote trainer.
    - **Hired slaver**: the same five, plus T Follow, Speech, Status, Order, Clothes, Sex, Flatter, Physical, Inventory and Diary. Praise and Comfort left the root because `npc_status` already has them (R2/R3).
  - `management` ring: Add trainee and Unload trainee (R2/R3) removed, since they moved to the root.
- `Scripts/Source/SkyrimNet_DOM_Menu.psc` `TM_DoTrainer unload_one`: orderDesc is now `remove a trainee`.
- Docs:
  - [wheels.md](wheels.md): R-Trainer rewritten (★ marks the slave-trainer slots), stale R-Slaver section merged into it, Management R2/R3 removed
  - [overview.md](../../docs/players/overview.md)
  - CHANGELOG-player / CHANGELOG-developer

## Findings

- No backend change was needed. `add` / `unload_one` and the `trainees` / `nontrainees` lists already existed ([SkyrimNet_DOM_Wheel.psc:411-436](../../Scripts/Source/SkyrimNet_DOM_Wheel.psc#L411-L436)).

## Verified

- `compile: pyro`: 1 succeeded, 0 failed (Menu).

## Open question (carried over)

- Grey reasons in the Reason ring (checkpoint-11). It's still unclear whether the user wants (a) all JSON reasons, with the ones that aren't queued in grey, or (b) to drop the extra reasons that DOM's own wheel doesn't show.

## Not yet tested (in game)

1. Trainer Coralyn's ring shows only Management, Trainees, Add trainee, Remove trainee and Demote trainer.
2. Add trainee lists slaves who aren't trainees yet, and picking Nia sets Coralyn as her trainer (check DOM Info).
3. Remove trainee lists only Coralyn's trainees. Picking Nia clears her trainer, and the narration says "remove a trainee".
4. A hired slaver's ring still has its full layout, and Praise / Comfort work from Status.
5. Management no longer has add / unload trainee.
6. Tests 4 and 5 from checkpoint-10.

## Next

1. Run tests 1–6 in game.
2. Settle the grey-reasons question.
3. After verification, commit checkpoints 08–12 together (z-plan.md stays uncommitted).
