# checkpoint-04: wheel opened every category as "all slaves" (fixed, not re-tested)

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `5e156f3` · 2026-11-26 · **not committed**

Supersedes checkpoint-03.

## Goal

First in-game run of the Shift + `\` wheel. On a single slave, clicking any category (Status, Abuse, …) opened the ring titled "all slaves" instead of that slave's ring. Magelight highlighted the right slot before each click.

## Status

- The wheel was committed in `5e156f3` (the checkpoint-03 work).
- One-line page fix made, not yet run in game. No Papyrus, DLL or YAML change, so nothing to recompile.

## Results (files)

| File | Change |
|---|---|
| `Magelight/SkyrimNet_DOM/views/wheel/index.html` | `domWheelOpen` lowercases `ctx.kind` and `ctx.state.behaviour` before any compare |
| `KNOWLEDGEBASE.md` | "Pool recases values (DOM wheel)" entry under the string-pool quirks |

The player changelog was not changed: the wheel is still in Unreleased, so this fixes unreleased work.

## Findings

Logs: [logs/2026-11-26-09-55-24/](logs/2026-11-26-09-55-24/) ([MANIFEST.txt](logs/2026-11-26-09-55-24/MANIFEST.txt)).

- **Root cause:** [Papyrus.0.log L2602](logs/2026-11-26-09-55-24/Papyrus.0.log) `[skyrimnet_dom_wheel.BuildOpenJson] Slave Slave Coralyn`.
  - The trace prints `kind + " " + title` (`SkyrimNet_DOM_Wheel.psc:85`), so `kind` was `"Slave"`. Papyrus's case-insensitive string pool gave the `"slave"` literal the casing it had first seen.
  - The page's `root` compares `k === 'slave'` case-sensitively. That failed, so it fell to `RINGS.g_slaves()`, whose categories all carry `g: true`. Every click therefore opened a group ring.
  - The root title still read "Slave Coralyn" because `stack[0].g` came from `kind === 'group'`, which was false.
- **No pick reached Papyrus:** L2603 `WheelClose page` is the only other wheel line. There is no `Dispatch`. [Magelight.log](logs/2026-11-26-09-55-24/Magelight.log) L1333, L1342 and L1375 show three Esc presses: back, back, close.
- **Ruled out:**
  - hit-testing (you confirmed the highlight was right)
  - the dispatch / `WheelBeginDispatch` focus override (never reached)
  - the manifest: Magelight.log L42-46 shows it loaded with `view 2 gamepad on (keys)`, and L279 shows the script adopting it
- **Same exposure:** `state.behaviour` compares (`follow_player`, `travel`, `guard`), and the `trainer` / `slaver` kind checks. The fix covers both. List `v` values only go back to Papyrus, which ignores case.
- The DOM native UIExtensions wheel ran later (09:46:55–09:47:46, praise / punish reason). That was DOM's own menu, not this wheel.

## Not yet tested

- The fix itself (see Next 2).
- Everything in the checkpoint-03 "Not yet tested" list beyond opening the wheel: every op family, DN wording, `dom_slave_just_reacted`, gamepad, VR, and older Magelight.

## Next

1. **Deploy:** make sure MO2 serves the updated `index.html`. Restart the game, or leave the wheel closed for 120 s so the view hibernates and reloads the page.
2. **In-game (SE):**
   - Shift + `\` on a slave: the root shows Abuse / Status / Order / … / Diary, not "All follow me" / "All kneel".
   - Abuse, then Scold: the title stays the slave's name, and `Papyrus.0.log` shows `Dispatch named scold … group=False`.
   - The top "All slaves" slot still opens the group ring, and a group pick logs `group=True`.
   - Repeat on a trainer, a slaver, a plain NPC and a following slave ("Follow: following").
3. Then continue with the checkpoint-03 "Not yet tested" list. Capture `Papyrus.0.log`, `Magelight.log`, `SkyrimNet_DOM.log` and `SkyrimNet.log`.
4. Commit when asked (`index.html` + KB hunk; the KB file also has other sessions' uncommitted hunks, so use `git add -p`).

**Rollback:** revert the three added lines in `domWheelOpen`.
