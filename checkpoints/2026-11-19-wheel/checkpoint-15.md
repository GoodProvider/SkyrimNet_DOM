# checkpoint-15: torture ring for a second slave, Untie gear ring

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-12-01 · **not committed**

Supersedes checkpoint-14. Checkpoints 08–15 are still uncommitted.
Logs: [logs/2026-12-01-08-47-12/](logs/2026-12-01-08-47-12/) (SkyrimNet_DOM.log, SkyrimNet_SexLab.log, Magelight.log, Papyrus.0.log; see MANIFEST.txt). Game session 08:32–08:45.

## Goal

The user's checkpoint-14 results, plus two new issues:
- Whip torture hit two slaves. Coralyn got the ring; Nia got the old list.
- Untie on Nia: the first untie removed the rope only, and the gag stayed. Later Restrain → Untie did nothing visible.

## Results (user, checkpoint-14)

| # | Test | Result |
|---|------|--------|
| 1 | Torture ring while still clicking | Coralyn's ring stayed open and was picked ([DOM.log:417](logs/2026-12-01-08-47-12/SkyrimNet_DOM.log) `run|reason|torture|crying`). **The second slave (Nia) got the old list** (below) |
| 2 | Healing Hands opens once | verified ([DOM.log:455, 460](logs/2026-12-01-08-47-12/SkyrimNet_DOM.log) `heal … duplicate`) |
| 3 | Punish panel pulldown + custom → ring | verified ([SexLab.log:807, 819](logs/2026-12-01-08-47-12/SkyrimNet_SexLab.log)) |
| 4 | "refusing to masturbate" label | verified in the ring and panel |
| 5 | Hub custom text, wheel off | not tested |

## Findings

- **Torture, second slave:**
  - Coralyn's event (reason 27) claimed the ring. Nia's event came 0.2 s later.
  - DOM.log:406 `WheelOpenReason torture: already open (torture)` → returned false → `OpenTortureReasonList` ([Papyrus.0.log:2247](logs/2026-12-01-08-47-12/Papyrus.0.log)), which is the SexLab TargetMenu list the user saw as "the Panel".
  - Nia's pick from that list still worked (SexLab.log:242 `TM_DoTortureReason … crying`).
- **Untie (cause):**
  - Each Untie ran `DOM_Keys.DOMDoUntie` → `DOM_Actor.ExitTieUpIfTied` ([Papyrus.0.log:1191–1393](logs/2026-12-01-08-47-12/Papyrus.0.log), 3×).
  - `ExitTieUp` (`PAH Diary Of Mine/Scripts/Source/DOM_Actor.psc:6814`) removes the gag, blindfold and cuffs only when DOM's MCM `removeGagToggle` / `removeBlindfoldToggle` / `removeCuffsToggle` are on.
  - After the first call `is_restrained` is false, so the next calls return at once. `ExitTieUpIfTied` also returns when `is_on_duty`.
  - DOM has per-item removals: `RemoveGag` / `ExitGagged` (5789 / 6526), `ExitBlindfolded` (6551), `RemoveCuffs` (6013), `ExitCuffed` (6594, only `Anim_BoundStop`), `ExitPlugged(akAbuser, is_vaginal)` (6679). State flags: `has_mouth_gag`, `has_blindfold`, `IsCuffed()`, `has_plug_anal`, `has_plug_vaginal`, `is_restrained`, `has_leash`.
- **`undefined020` still in one place:** SexLab.log:609 `Punishing … with Rape for undefined020` is DOM_Core's own notification (upstream data, already an open question).

## Decisions (user)

- Torture with several slaves: **queue a ring per slave**. When one closes, the next opens. No old list.
- Untie: when the slave has more than one item, open an **inner ring** listing each item as a toggle (all on by default), with a centre **Remove** button. With one item, Untie removes it directly.

## Plan (not yet built)

Confidence: torture queue ~85%, Untie ring ~80% (gaps below).

1. **Reason-ring queue** (`SkyrimNet_DOM_Menu.psc`):
   - `WheelOpenReason`: when the ring is busy with another slave or mode, append `(mode, slave)` to a queue (skip duplicates, cap ~6) and return true, so no old list opens.
   - `WheelClose` of a reason ring: after dispatch, take the next queued entry still loaded and alive, younger than ~60 s, and call `WheelOpenReason` for it.
   - Clear the queue in `WheelSetup`. Log `queued` / `dequeued`.
2. **Gear state** (`SkyrimNet_DOM_Wheel.psc` JSON builder ~245): add `"gear":["tie","gag","blind","cuffs","plugA","plugV"]`, listing only the items present.
3. **Untie ring** (`views/wheel/index.html` `restrain` ~627):
   - One item: `act('Remove <item>', 'restrain', 'untie', <item>)`.
   - More than one: a `setterUntie` sub-ring following `setterVariant` (toggles like `Gag:` / `Blindfold:`), every item on, hub `▶ Remove` → `['restrain','untie',csv]`.
   - Group "Untie all" stays as it is.
4. **Dispatch** (`SkyrimNet_DOM_Wheel.psc` `restrain` → `TM_DoRestrainEx` untie): a CSV removes, in this order:
   - tie: `ExitTieUpIfTied(player)`
   - gag: `ExitGagged`
   - blind: `ExitBlindfolded(player)`
   - cuffs: `ExitCuffed` + `RemoveCuffs(player)`
   - plugs: `ExitPlugged(player, v)`
   - Each step re-checks its flag, so the MCM toggles inside `ExitTieUp` can't cause a double removal. One narration lists what was removed.
5. **Stubs:** add the DOM_Actor members above to `Headers_Source/DOM/DOM_Actor.psc` (gitignored; see KNOWLEDGEBASE:297).
6. **Docs:** KNOWLEDGEBASE (ExitTieUp MCM toggles; reason-ring queue), CHANGELOG-player / developer, wheels.md, overview.md.

Gaps to check while building:
- Does `ExitCuffed`'s `Anim_BoundStop` remove the cuff item, or only the pose? DOM's own `DOMDoUnCuff` calls only `ExitCuffed`.
- What `is_on_duty` does to the tie-up step: report it in the narration rather than skipping silently.
- Leg / ankle items: DOM has `GetAnkleSteel` / `GetAnkleIron`, but no flag was found yet. Leash: include it only if `DOMDoUnleash` fits.
- The user's note "left gag and arms tied" is ambiguous. In-game test 2 will show which items stayed.

## Not yet tested (in game)

Carried over: checkpoint-13 test 5 (hub custom text, B `▶ text`) and test 7 (wheel off → old lists).

## Next

1. Build steps 1–6 (needs the user's OK: `.psc` edits), then `compile: pyro`.
2. In game:
   - Whip two slaves: two rings in turn, no old list. DOM.log `queued` / `dequeued`.
   - Gag + tie a slave → Untie → inner ring with both on → Remove: both are gone. Untie a slave with one item → it's removed directly.
   - Untie with one toggle off: that item stays.
3. **Copy SkyrimNet_DOM.log, SkyrimNet_SexLab.log, Magelight.log and Papyrus.0.log before relaunching the game.**
