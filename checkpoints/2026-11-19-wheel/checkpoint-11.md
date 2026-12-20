# checkpoint-11: in-game results for checkpoint-10, wheel promote / demote slave trainer

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-11-30 · **not committed**

Supersedes checkpoint-10. Checkpoints 08, 09 and 10 are still uncommitted.
Logs: none snapshotted. The user reported results in z-plan.md, the work needed no log review, and `logs/` had no loose files.

## Goal

1. Record the user's in-game results for checkpoint-10's test list.
2. Test 3 ("Trainer X → Management → Gather trainees") was blocked: the user's question was "how do I make Coralyn a trainer (of Nia)". Answer: the wheel had no way to do it. DOM sets `DOM_Actor.is_trainer` only in `PromoteToSlaveMaster()`, and DOM calls that only from the dialogue fragment `DOMThugSlavePromote`. The user chose to add a wheel toggle (AskUserQuestion: "Add to wheel").

## Results (user, z-plan.md)

| # | Test | Result |
|---|------|--------|
| 1 | Nothing in the crosshair → `All Slaves ▾`; All follow me reaches slaves only | verified |
| 2 | Pulldown order / columns / filtering | looked good |
| 3 | Trainer X ring switch, Management → Gather trainees | **blocked**: no trainer slave (fixed below, retest) |
| 4, 5 | All Trainers group orders, crosshair preselection | not reported |
| 6 | Gamepad | left for players |
| 7 | Checkpoint-08 carry-over | verified |
| 8–12 | Scold / Punish / Praise reason + method rings, custom message dialog | verified |
| 13 | VR | left for players |

## Changes

- `Scripts/Source/SkyrimNet_DOM_Menu.psc` `TM_DoTrainer`: new kinds `promote` and `demote`. Each one:
  - checks the target is a DOM slave (`mind.is_slave`)
  - calls `DOM_Actor.PromoteToSlaveMaster()` / `DemoteFromSlaveMaster()`
  - traces `promote|demote <name> is_trainer=…` and narrates "become a slave trainer" / "stop being a slave trainer"
- `Scripts/Source/SkyrimNet_DOM_Wheel.psc` state JSON: new `isTrainer` (`da.is_trainer`).
- `Magelight/SkyrimNet_DOM/views/wheel/index.html`:
  - slave `status` ring R7: `Trainer: ON/OFF` (promote ↔ demote)
  - `r_trainer` R6: `Demote trainer` when not a hired slaver (hired slavers keep `Dismiss slaver`)
- `Headers_Source/DOM/DOM_Actor.psc` (gitignored stub): `PromoteToSlaveMaster()`, `DemoteFromSlaveMaster()`.
- Docs:
  - [wheels.md](wheels.md): status R7, trainer R6
  - [overview.md](../../docs/players/overview.md): "Make a slave a trainer"
  - CHANGELOG-developer / CHANGELOG-player
  - KNOWLEDGEBASE: where `is_trainer` comes from

## Findings

- DOM source (`PAH Diary Of Mine/Scripts/Source/DOM_Actor.psc` L21897–21945):
  - Promote sets faction rank 2 in `DOMPlayerSlaveFaction` / `DOMNotPlayerSlaveFaction`. It returns early when the rank is already 2, and it separates the slave from their own trainer.
  - Demote unloads all trainees, calls `EnterFollowPlayer` and sets rank 1.
- DOM's punish reason wheel (`DOM_Keys.psc` L2570–2660) greys nothing out. It lists:
  - the slave's queued reasons (max 8)
  - crying, being angry and posture correction, when each one applies
  - "being a bad slave" only when nothing else is listed

  Our reason ring always adds bad slave / disobey / no reason, and it has no posture correction.

## Verified

- `compile: pyro`: 2 succeeded, 0 failed (Menu, Wheel).

## Open question

- The user's note: "Reason Select Ring doesn't include grey text reasons that DOM currently doesn't include." Unclear which way they want it. Two readings:
  - (a) Show all JSON reasons, with the ones that aren't queued in grey.
  - (b) Drop the extra reasons that DOM's own wheel doesn't show (bad slave / disobey when other reasons exist).

  Ask before changing anything.

## Not yet tested (in game)

1. Slave Coralyn → Status → `Trainer: OFF` → ON. The pulldown now shows **Trainer Coralyn**, and `SkyrimNet_DOM.log` has `TM_DoTrainer promote Coralyn is_trainer=TRUE`.
2. Trainer Coralyn → Management → Add trainee » Nia → List trainees. DOM Info on Nia shows trainer Coralyn. Then Gather trainees (the old test 3).
3. Demote, from Status `Trainer: ON` or Trainer ring R6: trainees are unloaded and Coralyn follows the player.
4. Tests 4 and 5 from checkpoint-10 (All Trainers group orders, crosshair preselection).

## Next

1. Run tests 1–4 in game, then snapshot logs into `logs/<timestamp>/`.
2. Settle the grey-reasons question with the user.
3. After verification, commit checkpoints 08–11 together (z-plan.md stays uncommitted).
