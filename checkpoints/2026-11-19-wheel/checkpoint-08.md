# checkpoint-08: all-slaves wheel lock-up fixed (pool-recased `NULL`), Back button dropped, TargetMenu → one "DOM options" button

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-11-29 · **not committed**

Supersedes checkpoint-07.
Logs: [logs/2026-11-29-16-46-46/](logs/2026-11-29-16-46-46/) (16:38–16:42 session, the wheel lock-up)

## Goal

1. The user reported "Magelight got stuck": the game kept UI mode and Escape did nothing after opening the wheel.
2. z-plan.md (user, same session): drop the wheel's Back button (Escape goes back), and replace every DOM option in SexLab's TargetMenu with one **DOM options** button that opens the wheel.

## Findings

- [Magelight.log](logs/2026-11-29-16-46-46/Magelight.log) **L667**: the all-slaves open payload is `{"kind":"Group","title":"All Slaves",…,"target":NULL,…}`. **L668**: `open parse FAILED JSON Parse error: Unexpected identifier "NULL"`. After that, every key logs `keydown … ctx=false depth=0`. The page had captured Escape (`__escapecapture`), its keydown returns early without `ctx`, and nothing sent `close`, so `WheelClose` never ran.
- [SkyrimNet_DOM.log](logs/2026-11-29-16-46-46/SkyrimNet_DOM.log) shows the same keys as `Wheel pick view=10 payload=dbg|keydown …` and never a `close`.
- Slave opens (L341, L499, L572, L637) had a real target object and parsed fine.
- Root cause: `SkyrimNet_DOM_Wheel.ActorJson` returned the Papyrus literal `"null"`. The case-insensitive string pool returned it as `NULL`, the same recasing that made `group` → `Group` (KB "Pool recases values"). This is our bug: Magelight passed the string through unchanged.

## Changes

- [SkyrimNet_DOM_Wheel.psc](../../Scripts/Source/SkyrimNet_DOM_Wheel.psc): `BuildOpenJson` writes `"target"` only when there is one. `ActorJson` returns `{}` for None, never a bare word. Compiled (`compile: pyro`, 1 succeeded).
- [index.html](../../Magelight/SkyrimNet_DOM/views/wheel/index.html):
  - `domWheelOpen` lowercases `:NULL/:TRUE/:FALSE`, and on a parse failure sends `close`.
  - keydown: Escape with no `ctx` sends `close` (safety net).
  - **No Back/Close hub:** `#hub.none` hides the centre unless the ring has a `▶ Start` (punish / praise / restrain / sex). The hub is left out of arrow navigation when hidden, and Enter/Space with nothing hot moves to the top slot.
- [SkyrimNet_DOM_Menu.psc](../../Scripts/Source/SkyrimNet_DOM_Menu.psc): `WheelOpen` (crosshair) now calls the new `WheelOpenFor(ref)`. The new `TM_OpenWheel(speaker, target)` takes the overlay actor (None when the overlay focus is All Slaves), waits ≤ 3 s (`WaitMenuMode(0.1)` loop) for SexLab's overlay to release Magelight UI mode, then calls `WheelOpenFor`. Compiled.
- TargetMenu: new [0800_dom_options.json](../../SKSE/Plugins/SkyrimNet_SexLab/webui/TargetMenu/Actor/options/0800_dom_options.json) (`TM_OpenWheel`, `closeWebUI: true`, always eligible). `git rm` removed the 9 Actor pulldowns `0800_dom_order` … `0880_dom_sack` and their one-shot generator `tools/_gen_webui_wheels.py`. Scene `0810_dom_abuse.json` is **kept** (user's choice: the wheel has no in-scene rings).
- Docs: manifest/DOM.md (TargetMenu section rewritten; the Scene section is kept), AGENTS.md, docs/developers/papyrus.md, docs/players/overview.md, KNOWLEDGEBASE.md (overlay file list; two new entries: JSON literals recased, TargetMenu → wheel handoff).

## Not yet tested (in game)

- All-slaves wheel (crosshair on nothing) opens and renders. Escape closes it.
- No centre button on plain rings; `▶ Start` still shows on punish / praise / restrain / sex setters. Escape steps back one ring at a time.
- TargetMenu **DOM options** on a slave, an NPC and All Slaves: the overlay closes and the wheel opens on the right ring. `SkyrimNet_DOM.log` shows `TM_OpenWheel target=… waited=N`. If `RequestUIMode` is refused (`UI mode refused` trace), the wait isn't enough.
- Scene TargetMenu still shows DOM **abuse** mid-scene.
- Non-wheel `TM_*` callers that used the removed pulldowns, such as the DOM Info "recommended actions", if any link there: check that nothing references a removed option.

## Next

1. Launch the game (MO2 picks up the repo's .pex and HTML), then run the tests above. Snapshot logs into a new `logs/<timestamp>/`.
2. If the handoff is refused, raise the wait or have SexLab release UI mode before queueing the call.
3. Commit after verification (z-plan.md stays uncommitted).
