# checkpoint-20: Untie verified; heal ring lost a UI-mode race to SkyrimNet chat, so it now waits and retries

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `b7de3fd` · 2026-12-01 · **not committed**

Supersedes checkpoint-19. Checkpoints 08–20 are still uncommitted.
Logs: [logs/2026-12-01-10-57-14/](logs/2026-12-01-10-57-14/) (SkyrimNet_DOM.log, SkyrimNet_SexLab.log, Magelight.log, Papyrus.0.log; see MANIFEST.txt). Game session about 10:10–10:56.

## Goal

The user reported: "Untie verified. Healing opened the Praise panel instead of the Praise ring."

## Results

- **Untie (checkpoint-19 tests 1–3): verified by the user.** The `cuffs implies tie` fix works.
- **Heal → praise:** 5 heals of Nia this session. 4 opened the ring normally (DOM.log:10251, 19958, 20015, 22562 `ok=TRUE`). One failed:
  - [DOM.log:13021](logs/2026-12-01-10-57-14/SkyrimNet_DOM.log) 10:22:45.066 `WheelOpenReason heal Nia The Nerd: duplicate`. This is the second Injury Engine heal event, dropped correctly.
  - [Magelight.log:1844](logs/2026-12-01-10-57-14/Magelight.log) 10:22:45.188 `SetUIMode(true, paused) begin - view 4 'chat' of SkyrimNetChat`. The chat box took UI mode.
  - Magelight.log:1854 10:22:45.323 `RequestUIMode: UI mode is held by SkyrimNetChat`. DOM.log `RequestUIMode=False uiModeView=4`, then 10:22:45.435 `waited=0 ok=False`.
  - `OpenHealPraiseList` fell back to the old SexLab Choice list. That list waited for chat and opened when chat released (Magelight.log:1867 10:22:57.848), as view 8 `SkyrimNet_SexLab` (:1877 10:22:58.103). This is the "Praise panel" the user saw.

## Findings

- A race, not a routing bug. `WheelOpenReason`'s `IsUIModeActive` wait loop found UI mode free (`waited=0`). Chat grabbed it about 0.1 s later, between `ShowView` and `RequestUIMode`, so the request was refused and the old list opened.
- Why chat opened then is not explained by our logs. Possibly the player pressed the chat key, or SkyrimNet opened it with the slave's reply (the PunishDecision line logged at 10:22:45.360). Either way, the wheel must not give up while another view holds UI mode.

## Changes

- [SkyrimNet_DOM_Menu.psc](../../Scripts/Source/SkyrimNet_DOM_Menu.psc) `WheelOpenReason`:
  - Keeps the `wheel_reason_mode` / `wheel_reason_slave` claim and loops: wait while `IsUIModeActive` (0.1 s steps, total cap 600 = 60 s, the queue's age limit), then `WheelOpenFor`.
  - On a refusal while another view holds UI mode (`GetUIModeView() != wheel_view`), it logs `UI mode taken by view N, waiting` and loops.
  - It stops on: slave dead or unloaded, a refusal with UI mode free, or the timeout. Then it falls back to the list as before.
  - Log line is now `waited=<ticks> attempts=<n> ok=`.
  - Also covers the old 3 s cap: before, a chat open longer than 3 s at heal time made `WheelOpenFor` fail outright.
- KNOWLEDGEBASE: new quirk "Another Magelight view can take UI mode between the check and `RequestUIMode`".
- CHANGELOG-developer / CHANGELOG-player: entries.
- Build: `compile: pyro` → 1 succeeded, 0 failed; `SkyrimNet_DOM_Menu.pex` 10:58. The game loads the repo copy through MO2's virtual Data folder.

## Not yet tested (in game)

1. Open the SkyrimNet chat box, then heal a slave (or heal, then open chat at once). Expect: no old list. After chat closes, the praise ring opens. DOM.log: `UI mode taken by view 4, waiting` (or `waited=N` > 0), then `ok=TRUE`.
2. A normal heal still opens the ring at once (`waited=0 attempts=1 ok=TRUE`).
3. Rape and torture reason rings use the same path. A quick check that they still open.
4. Carried over: checkpoint-19 test 4 (stripping, Devious Devices suspected), and checkpoint-13 tests 5 and 7.

Gaps: during the wait, the heal event's Papyrus thread blocks for up to 60 s. Other reason opens queue behind the claim, which is intended. If chat stays open longer than 60 s, the old list still appears.

## Next

1. User: run tests 1–3 in game and report what they saw. The build is already in place.
2. Agent, next session: snapshot the four logs into `logs/<timestamp>/` before reading them.
