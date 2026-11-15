# Checkpoint 01: "you may stop" did not end a SexLab forced-masturbation scene

Repo: `c:\Skyrim\dev\mods\SkyrimNet_DOM` · Branch: `dom-slave-state` · Baseline: `14278a2` (checkpoint-00 YAML fix still uncommitted)
Code change in sibling `c:\Skyrim\dev\mods\SkyrimNet_SexLab` · Branch: `main` · Baseline: `fe27339f` (uncommitted, alongside other work already pending there)

## Goal

Playtest 2026-11-14 16:27. Bob told Coralyn "masturbate", which started a SexLab scene (that part is fine). Then "you may stop" twice, and the scene kept going.

## Logs

[logs/2026-11-14-17-12-13/](logs/2026-11-14-17-12-13/) ([MANIFEST.txt](logs/2026-11-14-17-12-13/MANIFEST.txt)).

- The game was restarted at 16:55 before the snapshot. The bug session is in [SkyrimNet.2026-11-15_00-26-04.log](logs/2026-11-14-17-12-13/SkyrimNet.2026-11-15_00-26-04.log) (SkyrimNet names rotated logs in UTC) and [Papyrus.1.log](logs/2026-11-14-17-12-13/Papyrus.1.log).
- That session's `SkyrimNet_DOM.log` and `SkyrimNet_SexLab.log` were overwritten. The unprefixed copies in the folder are from the 16:55 session.

## Findings

All references below are to `SkyrimNet.2026-11-15_00-26-04.log` unless they say otherwise.

- [:6148](logs/2026-11-14-17-12-13/SkyrimNet.2026-11-15_00-26-04.log#L6148): "masturbate" turn. There were 38 eligible actions, including both DOM's `DOMSLAVE_Sexual_Activities` and SexLab's `SexLab_Sexual_Activities_One`.
- The LLM picked `SexLab_Sexual_Activities_One`. The drill-down chose `SexLab_Masturbation_Forced` (`forceful`), which ran `SkyrimNet_SexLab_Actions.StartScene_Nonconsensual_One`. That call passes `victim=speaker`, so **Coralyn became the scene's victim**.
- [Papyrus.1.log:1167](logs/2026-11-14-17-12-13/Papyrus.1.log#L1167): DOM logged "Scene was not started through DOM", so `DOMActionMasturbating` was never set. [:1191](logs/2026-11-14-17-12-13/Papyrus.1.log#L1191): SexLab thread 0 started (`B_Billyy_ChairDildo`).
- [:9021](logs/2026-11-14-17-12-13/SkyrimNet.2026-11-15_00-26-04.log#L9021) and :10031 ("you may stop" turns): only 10 eligible actions, none of them a stop. Both times: "No ACTION: line found".
- Why no stop was eligible:
  - SexLab `SEXLAB_STOP.yaml` required `SkyrimNet_SexLab_Faction_Victim < 0`. That rule assumes an aggressor NPC who stops instead; a solo forced scene has none.
  - DOM's `DOMSLAVE_Stop_Masturbating.yaml` requires `DOMActionMasturbating`, which only DOM's own masturbate sets.
- This is unrelated to the `rollObedience` mapping-count bug in checkpoint-00.

## Decision

The user chose to fix this in **SkyrimNet_SexLab**, not DOM. A victim may stop when they are **alone** in the scene. Victims in multi-actor scenes still never get Stop.

## Changes (SkyrimNet_SexLab)

- `SKSE_Source/src/Decorators.cpp` + `include/Decorators.h`:
  - `ActorSceneCount(Actor*)`: the number of positions in the actor's `g_threads` entry, 0 when none.
  - New decorator callback `SceneActorCount`.
- `SKSE_Source/src/Config.cpp` `RegisterDecorators`: registers `sexlab_scene_actor_count`.
- `SKSE_Source/src/ActionCatalog.cpp` `EvalCondition`: handles the same decorator, so the WebUI evaluator agrees with SkyrimNet.
- `SKSE/Plugins/SkyrimNet/external/goodprovider.sexlab/actions/SEXLAB_STOP.yaml`:
  - Rule 1 (AND): `SexLabAnimatingFaction > 0`, `sexlab_npc_stop_allowed == 1`.
  - Rule 2 (OR): `SkyrimNet_SexLab_Faction_Victim < 0`, `sexlab_scene_actor_count == 1`.
- Docs:
  - `docs/authors/actions.md` (NPC Stop paragraph + decorator list).
  - `KNOWLEDGEBASE.md` ("Solo forced scene had no stop path").
  - `CHANGELOG-developer.md` / `CHANGELOG-player.md` (Unreleased → Stop).
- There is no Papyrus change: `Scene_Manager.Action_Stop` has no victim check. `actions_index.json` doesn't need regenerating because it has no eligibility rules.

## Verified

- `cmake --build build/release --config Release` succeeded. The post-build step copied `SKSE/Plugins/SkyrimNet_SexLab.dll` (17:14:42), and the DLL contains the string `sexlab_scene_actor_count`.

- In game (user, 2026-11-15): the fix works. A solo forced scene stops when the slave is told "you may stop".

## Not yet tested

- Nothing reported as outstanding. If not already covered: a two-actor non-consensual scene must still not offer `SEXLAB_STOP` to the victim.

## Next

1. Deploy SkyrimNet_SexLab (DLL + `SEXLAB_STOP.yaml`) if the game doesn't load the repo folder directly. Do the same for the DOM YAMLs from checkpoint-00. Restart the game.
2. SkyrimNet_SexLab.log at startup should show `RegisterDecorators: registered sexlab_scene_actor_count`.
3. Tell a slave "masturbate". If SexLab's forced masturbation starts, say "you may stop". Expected:
   - The `eligible actions` line lists `SEXLAB_STOP`.
   - It is parsed and run.
   - SkyrimNet_SexLab.log shows `Action_Stop speaker: <slave>`, and the scene ends.
4. Regression: in a two-actor rape scene the victim's eligible list must not include `SEXLAB_STOP`.
5. If DOM's own masturbate fires instead, test stop allowed and stop disallowed (checkpoint-00 items).
6. If it passes, commit separately:
   - SexLab: only the files listed above. The SexLab repo has other unrelated uncommitted work.
   - DOM: the checkpoint-00 YAMLs + KNOWLEDGEBASE + checkpoints.
