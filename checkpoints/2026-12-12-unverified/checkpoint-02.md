# Checkpoint 02: 0.4.0 released as a draft, with the untested items marked

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branches `dom-slave-state` and `main` (same commit) · baseline `a2aae98` · 2026-12-20
Sibling `c:\Skyrim\dev\mods\SkyrimNet_SexLab` · `main` · release 0.37.13

Supersedes [checkpoint-01.md](checkpoint-01.md) for status. [checkpoint-00.md](checkpoint-00.md) still holds the pass criteria and the "if it fails" steps.
Logs: none copied. The live session of 2026-12-20 08:48 to 08:51 holds only startup lines (DOM.log 12 lines, no slave activity).

## Goal

Release 0.4.0. User decisions: the GitHub Release stays a **draft**, `main` and the tag are pushed, and untested items ship marked `(untested)`.

## Results

- Version 0.4.0 in `Makefile`, `fomod/info.xml`, both plugin manifests, `vcpkg.json` and the DLL file version (`9627bf22...`, same hash in the zip, the repo and the build output).
- Zip: `versions/SkyrimNet DOM 0.4.0.zip`, 141 files, no `.pdb`, no removed TargetMenu menus.
- Scripts: a forced full Pyro compile to a scratch folder gave 14 succeeded, 0 failed against current SexLab, all the same size as the shipped `.pex`. The shipped files were not replaced.
- Requirements raised: SkyrimNet_SexLab 0.37.11 (first tag with `SetReasonPicker`, `Punish_Reopen` and the masturbation gate), Magelight UI 1.6.0 (wheel `minHost`), Injury Engine 0.3.1 recommended. The judge needs SkyrimNet Beta 26+ (PublicAPI v12).

## Findings

- The "be respectful during sex" fix was listed under 0.3.0, but `a36028f` came after the tag. Moved to 0.4.0.
- The stock "bastard" insult and "Teacher is disrespect" never shipped (no `owner_address` or judge in 0.3.0), so they have no changelog bullet.
- Changes the old notes missed, now listed: missing pose idles, props left after a pose, melt text for non-slaves, the rape reason list.
- Pyro skips up-to-date scripts, so a normal run does not check them against a newer SexLab.

## Not yet tested (in game)

1. **A2:** open the SkyrimNet chat box, then heal a slave. The praise ring opens after chat closes. Then a normal heal, a rape and a torture.
2. **A3:** gag and tie a slave, then Remove. Note when the clothes come off.
3. **A4a:** a custom reason typed in the Reason ring's centre button is used.
4. **A4b:** with the wheel off, rape, torture and heal show the old lists.
5. **Issue #2:** decisions provider off or out of credit, then restored without loading a save.
6. "Clean my cock" / "prepare her pussy" to a slave starts `DOMSlave_Clean_*`.
7. A pose the slave picks reads `{slave} strikes a cute pose.`, with no "orders".
8. Punishment follow-up: `punish_response ... -> learned / defiant` in DOM.log.
9. Injury Engine's first torture line has the reason; Serve drinks and Flowers poses start and leave no prop behind; the player's orgasm has no "brain melts" line.

Carried unchanged: the rest of tier B, tier B2 (clone bios, not built), tier C, gamepad and VR.

## Open, not tests

- The draft GitHub Release needs publishing.
- GitHub #1 (Debug DLL): fixed since 0.3.0, still open without a reply. GitHub #2: close after test 5.
- `release-guide.xml` is not well-formed XML (line 45, `unless_asked` without a value).
- Untracked on purpose: `z-plan.md` edits, `.claude/`, `.log` files, older checkpoint folders.

## Next

1. User: publish the draft, then play tests 1-9. The 0.4.0 build is in place.
2. Agent: snapshot the logs into `logs/<timestamp>/` before reading them. DOM.log should start with `v0-4-0-0`.
3. Fix what fails for 0.4.1, and remove the matching `(untested)` marks.
