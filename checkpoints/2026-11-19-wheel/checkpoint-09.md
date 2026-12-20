# checkpoint-09: wheel title → actor pulldown (DOM's slave / trainer matrix), one root ring per scope

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-11-30 · **not committed**

Supersedes checkpoint-08. Checkpoint-08's changes are still uncommitted and untested in game, and this work builds on them.
Logs: none this session (design and code only). The next in-game session snapshots into `logs/<timestamp>/`.
Plan: `C:\Users\bhuff\.claude\plans\redesign-the-set-or-spicy-newell-of-454b547e-075e-4e6f-bcee-1adb535efa20.md`

## Goal

User request (2026-11-30):
- The top of the wheel becomes a pulldown: All Slaves, All Trainers, then every nearby NPC as "Slave X", "Trainer X" or plain "X".
- The crosshair actor is preselected. Otherwise it defaults to All Slaves.
- Each root ring is reduced to the activities for its scope.

Answers to the clarifying questions:
- **Mirror DOM's internal representation.** The pulldown is a matrix: a slave who is also a trainer has both a Slave cell and a Trainer cell on one row.
- **Sort:** slave+trainer, slave, trainer, others, then distance.
- **Placement:** the title bar becomes the pulldown, which frees slot T.

## Decisions

- "Trainer" means DOM's `isADOMTrainer` (DOM_Keys L803): hired slavers (`DOM_Keys.DOM01`, `DOM_SlaverManager`) plus slaves with `is_trainer`. If the crosshair is on a slave who is also a trainer, the wheel opens as **Slave**.
- The rings mirror DOM's call menus (from the leaf audit, which replaced part of the plan's table):
  - The **Trainer** ring keeps the old R-Slaver layout, which is DOM's `ShowCallSlaverMenu`: Status, Order, Speech, Physical, Management, Trainees. The plan's trimmed list was dropped because DOM itself offers Order / Speech / Physical to slavers.
  - **Other** keeps DOM's NPC menu, NPC abuse included. Its Training now opens a new `npc_train`, a copy of `DOMDoNPCTrainingMenu` without orgasm control, because `TM_StatusApply` orgasm needs a DOM mind and would narrate an order that does nothing.
- **All Slaves now reaches slaves only.** Under wheel scope `slaves`, `GateOrderGroup` forces `slavers=false`, so follow / stand / wait / praise / equip no longer go to hired slavers. The SexLab overlay path is unchanged.
- **All Trainers** uses the new `TrainersGroupOrder`: `is_group_order` + `DoOrder` on each trainer within 10000 units, with no obedience roll. That is the `DOMAllOrderSlavers` loop, but it calls `DoOrder` directly, because `RegisterForOrder` only subscribes when DOM `sendDOMOrders` is on. Narration: "X orders the trainers to …".
- `DOMDoActionActor` is never used for this loop: with no `DOM_Actor` it falls back to `DOMAllOrderSlaves` (DOM_Keys L6587, KB).

## Changes

- [SkyrimNet_DOM_Wheel.psc](../../Scripts/Source/SkyrimNet_DOM_Wheel.psc):
  - New role helpers `IsHiredSlaver` / `IsSlaveRole` / `IsTrainerRole` / `IsGroupRole` / `ScopeOfRole` / `ResolveRole`.
  - `BuildOpenJson(menu, target, ref, role, withActors)`: kinds are `slave | trainer | npc | gslaves | gtrainers | sack`. It adds `sel {id, role}`, and on open `actors` (from `ActorsJson` / `AddRow`: DOM02 slaves, DOM01 slavers, `ScanCellNPCs(3000)` others).
  - `StateJson` adds `hired`. `Dispatch` adds op `trainersall`.
- [SkyrimNet_DOM_Menu.psc](../../Scripts/Source/SkyrimNet_DOM_Menu.psc):
  - `WheelBeginDispatch(target, group, scope)`, plus new `WheelGroupScope`, `TrainersNear`, `TrainerNear`, `TrainersGroupOrder`, `TrainersNarration` and `TM_TrainersAll`.
  - `GateOrderGroup` honours the scope. `wheel_open_group` became `wheel_open_scope`.
  - `WheelOpenFor(ref, role)` and `TM_OpenWheel` (All Slaves focus → `allslaves`). New `sel` payload → `WheelSelect` → `domWheelRetarget`.
- [index.html](../../Magelight/SkyrimNet_DOM/views/wheel/index.html):
  - `#title` is the pulldown button (`… ▾`). `#picker` holds the matrix rows (sort, current-cell mark, scroll), with mouse and keyboard / d-pad navigation.
  - `domWheelRetarget`, `normalize` (pool casing of `kind` / `sel.role`) and `resetRoot`.
  - Rings: `r_slave` (T Follow, B Task / duty, no trainer swaps); `r_trainer` (replaces `r_slaver`, Dismiss only when `hired`); `r_npc` (T Abduction, `npc_train`); new `g_trainers`. `npc_status` Dismiss / Recruit come from `hired` / kind.
- Header stubs (compile-only, gitignored `Headers_Source/DOM`): `DOM_Keys.DOM01`, the new `DOM_SlaverManager.psc` and `DOM_Actor.DoOrder`.
- Docs: [wheels.md](wheels.md) (Title → pulldown, section 4 root table), [overview.md](../../docs/players/overview.md), [manifest/DOM.md](../../manifest/DOM.md), [papyrus.md](../../docs/developers/papyrus.md) (new `SkyrimNet_DOM_Wheel` row), KNOWLEDGEBASE (three entries: pulldown scope, the `DOMDoActionActor` fallback, header stubs).

## Verified

- `compile: pyro` succeeded with 0 failed for both scripts.
- Page logic: headless Edge harness (scratchpad, not in repo). Pool-cased payloads (`GSlaves`, `Trainer`, `NPC`) render the right root. The picker sorts Nia / Carolyn (slave+trainer, 300 / 900) before Ann / Mary before Bob before Lydia. Up → title, Enter → picker, Down + Right → `sel|112|trainer`. The retarget marks the current cell. Dismiss shows only when `hired`. All Trainers T sends `rung|named|follow`. Esc closes the picker first, then the wheel (`close`).

## Not yet tested (in game)

1. Nothing in the crosshair: the title reads `All Slaves ▾`. "All follow me" moves slaves only, not hired slavers.
2. The pulldown lists real actors in the right order and columns, and loaded / unloaded filtering looks right. Watch for a slow open with many NPCs (`GetDisplayName` per row).
3. Pick Trainer X: the ring switches without closing (`SkyrimNet_DOM.log`: `Wheel sel id=… role=trainer -> trainer`). Management → Gather trainees works.
4. All Trainers → All follow me / Fight for me / Gather trainees: hired slavers and slave trainers act, with one "orders the trainers to …" narration (`TrainersGroupOrder … trainers=N`).
5. Crosshair on a slave who is also a trainer → Slave preselected. On a hired slaver → Trainer. On an NPC → Other ring, where Training shows `npc_train`.
6. Gamepad: d-pad Up reaches the title, A opens the picker, B closes it.
7. Carried over from checkpoint-08: Escape on the all-slaves wheel, no centre button on plain rings, TargetMenu **DOM options** (All Slaves focus → All Slaves), Scene `0810_dom_abuse.json`.

## Next

1. Launch the game (MO2 picks up the repo's .pex and HTML), run the tests above, then snapshot logs into `logs/<timestamp>/`.
2. If an All Trainers order does nothing, look for DOM's `DoOrder` LogTrace on each trainer. `TrainersGroupOrder` calls `DoOrder` directly, so DOM's `sendDOMOrders` setting doesn't matter.
3. Commit checkpoint-08 and 09 together after verification (z-plan.md stays uncommitted).
