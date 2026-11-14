# Checkpoint 03: debug panel and community prompts verified and committed; punish follow-up committed but untested

Repos:
- `SkyrimNet_DOM` · branch `dom-slave-state` · baseline `75b7f7d`. New commits:
  - `c919e8f` punish follow-up (untested in game; also carries the shared hunks for CHANGELOG, KB, `_Main`, `manifest.yaml` and `papyrus.md`)
  - `0a1a605` community prompts
  - `0e197e7` DOMSlaveDebug view
  - Tree is clean apart from untracked `.claude/` and `checkpoints/`.
- `SkyrimNet_SexLab` · branch as before · baseline `3c2df04e`. New commit `cc204a12` (actor_form, MainPanel gate, gated-close fix, wide pulldown).
  - **Not committed:** `SKSE/Plugins/SkyrimNet_SexLab.dll`. It also contains the uncommitted Scene-style / OrgasmEngine / HUD work. Commit it together with that work.

Logs: [logs/2026-11-14-09-18-10/](logs/2026-11-14-09-18-10/MANIFEST.txt) (`SkyrimNet_DOM.log`, `SkyrimNet_SexLab.log`, `Papyrus.0.log`, `SkyrimNet.log`).

**This directory is now the only active checkpoint directory** for this work. It absorbs:
- `checkpoints/2026-11-13-new-prompts/checkpoint-01.md`, which is superseded by this file;
- the open items from `checkpoints/2026-11-10-disobey/checkpoint-02.md`.

## Goal
Close out the verified work from the user's in-game test (2026-11-14), commit it, and gather the open threads into one place.

## Verified (user, in game, 2026-11-14)
- **DOMSlaveDebug** (02-checkpoint): the view opens, the Mood pulldown reaches all moods, and Debug off removes the panel.
  - [SkyrimNet_SexLab.log:473-474](logs/2026-11-14-09-18-10/SkyrimNet_SexLab.log): `SwitchMainPanel: selected 'dom_slave_debug'`. It appears again at :652 and :831.
  - [Papyrus.0.log:1833](logs/2026-11-14-09-18-10/Papyrus.0.log): `Coralyn: set mood from Sad to inlove canChangeMood=TRUE`. Also :1540 Angry→Sad, :1876 inlove→jealous, :1907 jealous→insecure. All are `canChangeMood=TRUE` debug sets, so these are probably the user cycling the profile tiers.
  - No `dropped (gate)` line appears in this run. The debug-off fix is verified on the user's report: the JS `configureControlPanel` path hides the panel without needing the C++ drop.
- **Community prompts** (new-prompts checkpoint-01): `0305`, `0031` and `0515` render with no warnings. `0551` renders, and the user confirmed the profile tiers change.

## Findings
- [SkyrimNet.log:5043-5044](logs/2026-11-14-09-18-10/SkyrimNet.log): `0551_dom_instructions rendered with 1 missing variable(s)`, `variable 'dom_actor.is_slave' not found at line 41:28`.
  - **This is an old issue.** Line 41 (`{% if dom_actor.loaded and dom_actor.is_slave %}`) is the same in `75b7f7d`.
  - Likely cause: for some NPC, `dom_actor` came from a JSON file or decorator object that has no `is_slave` key. `SkyrimNet_DOM_Decorators.psc` writes `is_slave` in both the slave/slaver path (:312) and the not-DOM path (:263), so an older or other-source file is the suspect.
  - It only logs once a minute, and the expression evaluates as false. Low priority. Fix: guard with `existsIn(dom_actor, "is_slave")`, or find the object source.

## Absorbed from new-prompts checkpoint-01 (summary)
- Top tier = all training stats ≥ 95 + mood:
  - `inlove` → CONSECRATED VESSEL
  - `loyal` → STEADFAST SENTINEL
  - `jealous` / `depressed` / `insecure` → ADORING RELIC
  - `charmed` never reaches a top tier
- The full profile is in `0305`. `0551` has one line, recomputed with the same logic; keep them in sync.
- `training_mind.anger` is now exported.

## Not yet tested
- **Punish follow-up** (`c919e8f`), all of disobey/checkpoint-02's "Not yet tested":
  - female reason names matching `punish_praise_map.json`;
  - whether arming runs before the narration event;
  - JEV `learned` / `defiant` / `unclear` quality;
  - whether a queued praise reason is used by menu praise.
- How long `inlove` holds against DOM's mood swing (`DOM_Mind.psc:6254`).
- The Magelight grid pulldown and offset correction in **VR** (only SE has been tested).
- SexLab `KNOWLEDGEBASE.md` still calls the MainPanel gate "built, untested in game". Update the label when the DLL is committed.

## Next
1. Punish follow-up test:
   - Load a rank-1 slave under the respect order and get a `being disrespectful` reason.
   - Punish. `SkyrimNet_DOM.log` should show `punish_response armed`, then `ask` on the slave's next spoken line, then `-> learned|defiant|unclear`.
   - On `learned`: Papyrus shows `OnPunishResponse ... praise reason 13`, and praising raises respect. On `defiant`: `AddPunishmentReason Index:13`.
   - Turn `dom.events.punish_followup` off: no `armed` lines.
2. Optional: guard `0551` line 41 against a missing `is_slave`.
3. Reply to the prompt contributor: what we took, and the bugs found (capitalised keys, missing anger, `== 100`, the 0 band, the mood-based top tier).
4. SexLab: finish and commit the Scene-style / OrgasmEngine / HUD work together with the DLL.
5. Capture `SkyrimNet_DOM.log`, `Papyrus.0.log` and `SkyrimNet.log` for checkpoint 04.
