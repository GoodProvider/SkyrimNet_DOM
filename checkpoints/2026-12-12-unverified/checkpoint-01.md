# Checkpoint 01: wheel work committed, judge recovers from no credit, DLL reports 0.3.0

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` (no upstream, not pushed) · 2026-12-20 · wheel commit `7af7791`, the fixes are in the commit after it
Sibling `c:\Skyrim\dev\mods\SkyrimNet_SexLab` · `main` · release 0.37.13

Supersedes [checkpoint-00.md](checkpoint-00.md) for status. Its tables still hold the pass criteria and the "if it fails" steps.
Logs: none copied. The live logs of 2026-12-19 hold only DOM startup lines, no slave activity.

## Goal

Answer "what is still open?", commit the pending wheel work, and fix the two small code items found on the way.

## Closed

- **A1** (provisional torture reason, deliberate pick, no SexLab scene on top): all three tests verified in game by the user.
- **Owner title** render row in tier B: already verified in `2026-12-06-owner-title/checkpoint-01.md`.
- **Wheel checkpoints 08-21 uncommitted:** committed as `7af7791`.
- **"Needs the next SkyrimNet_SexLab release":** the masturbation gate (`a36d38da`), Shift + menu key, clean / prepare and the Punish panel reason picker are all in SexLab's released source (0.37.13).
- **Crash logs 2026-12-12 and 2026-12-19:** they fault in `Modex.dll` and `EngineFixes.dll`. No DOM frames.

## Changes

- `SKSE_Source/src/Punish/PunishDecision.cpp` (issue #2): `no_decisions_route` starts a 120 s back-off instead of a latch until the next load. The warning carries SkyrimNet's own message. One info line when decisions answer again.
- `SKSE_Source/CMakeLists.txt`: the DLL version is read from the root `Makefile` `VERSION`. `vcpkg.json` is 0.3.0.
- Docs: `docs/authors/punishment.md`, KNOWLEDGEBASE, CHANGELOG-developer, `release-guide.xml` (rebuild the DLL after a version bump).
- No player changelog entry for issue #2: the judge is newer than 0.3.0, so no player had the bug.

## Verified

- Release build without errors. `check_release_dll.py` OK. The deployed DLL (2026-12-20 08:44:38) reports 0.3.0 and has the same SHA-256 as the build output (`7758d0f0...`).
- Not run in game.

## Not yet tested (in game)

1. **A2:** open the SkyrimNet chat box, then heal a slave. The praise ring opens after chat closes (DOM.log `waited=N`, `ok=TRUE`). Then a normal heal, a rape and a torture: each ring opens.
2. **A3:** gag and tie a slave, then Remove. Note when the clothes come off. Devious Devices is suspected.
3. **A4a:** type a custom reason in the Reason ring's centre button. That text is used.
4. **A4b:** turn the wheel off in the dashboard. Rape, torture and heal show the old lists.
5. **Issue #2:** with the decisions provider off or out of credit, DOM.log shows `SkyrimNet has no decisions route (...) trying again in 120 s`. Restore it without loading a save: `decisions are answering again` follows on a slave line after the wait. Assumes SkyrimNet itself brings the route back (unproven).

Carried unchanged from checkpoint-00: the rest of tier B, tier B2 (clone bios, not built), tier C (before 0.3.0) and VR.

## Open, not tests

- `dom-slave-state` is not pushed or merged to `main`.
- Next release: raise the required SkyrimNet_SexLab version (0.37.2) in the changelogs and drop the "needs the next SkyrimNet_SexLab release" lines. CHANGELOG-player has no entry for the punishment judge, which is new since 0.3.0.
- GitHub #1 (Debug DLL): the 0.3.0 zip's DLL has no Debug runtime imports. The issue has no reply and is still open.
- GitHub #2: close after test 5.
- `release-guide.xml` is not well-formed XML (line 45, `unless_asked` without a value). Older than this session, left alone.
- Untracked on purpose: `z-plan.md` edits, `.claude/backups/`, `.log` files, older checkpoint folders.

## Next

1. User: play tests 1-4 in one session; test 5 when convenient. The build is in place.
2. Agent: snapshot `SkyrimNet_DOM.log`, `SkyrimNet_SexLab.log`, `Papyrus.0.log` and `SkyrimNet.log` into `logs/<timestamp>/` before reading them. DOM.log should start with `v0-3-0-0`.
3. Fix what fails, then prepare the release.
