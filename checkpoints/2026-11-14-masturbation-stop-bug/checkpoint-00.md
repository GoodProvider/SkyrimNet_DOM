# Checkpoint 00: masturbation stop error

Repo: `c:\Skyrim\dev\mods\SkyrimNet_DOM` · Branch: `dom-slave-state` · Baseline: `14278a2` (fix uncommitted)

## Goal

In the 2026-11-14 playtest, Coralyn was told to stop masturbating. The LLM picked `DOMSlave_Stop_Masturbating_Allowed`, but the action errored and never ran.

## Findings

Logs: [logs/2026-11-14-15-52-33/](logs/2026-11-14-15-52-33/) ([MANIFEST.txt](logs/2026-11-14-15-52-33/MANIFEST.txt)).

- [SkyrimNet.log:50367](logs/2026-11-14-15-52-33/SkyrimNet.log#L50367): the LLM chose `DOMSLAVE_Stop_Masturbating`, then drilled down to `DOMSlave_Stop_Masturbating_Allowed` with `superior: Bob` ([:50682](logs/2026-11-14-15-52-33/SkyrimNet.log#L50682)).
- [SkyrimNet.log:50696](logs/2026-11-14-15-52-33/SkyrimNet.log#L50696): `[error] ActionLibrary.cpp:689 PapyrusQuestAction: Parameter mapping count (4) doesn't match function parameter count (5) for action 'DOMSlave_Stop_Masturbating_Allowed'`.
- Cause: `StopScene_Masturbate(intent, speaker, Superior, allowed=false, rollObedience=false)` and `StartScene_masturbate(intent, speaker, Superior, position="", rollObedience=false)` in [SkyrimNet_DOM_Actions.psc:89-117](../../Scripts/Source/SkyrimNet_DOM_Actions.psc#L89-L117) gained `rollObedience` (commits `4dae3c9` / `a36028f`). The YAMLs that call them still had 4 mappings. SkyrimNet doesn't use Papyrus defaults; the count has to match exactly.
- [Papyrus.0.log:3074](logs/2026-11-14-15-52-33/Papyrus.0.log#L3074): about 20 s later Coralyn stopped through DOM's own behaviour change (`Masturbate->follow_player`), not through the action.
- The same bug affected the start actions `DOMSlave_Sex_One` and `DOMSlave_Start_Masturbate_Harder`. They didn't fire during this session.

## Changes

All in `SKSE/Plugins/SkyrimNet/external/goodprovider.dom/actions/`. I added a 5th mapping, `- type: static / name: rollObedience / value: false`, to:

- `DOMSlave_Stop_Masturbating_Allowed.yaml`
- `DOMSlave_Stop_Masturbating_Disallowed.yaml`
- `DOMSlave_Sex_One.yaml`
- `DOMSlave_Start_Masturbate_Harder.yaml`

`false` is the LLM-path value: according to `GateSlave`, the LLM's choice is final and only menu clicks roll obedience. No Papyrus change and no recompile.

`KNOWLEDGEBASE.md`: added "parameterMapping must cover defaulted Papyrus params too".

## Verified

- A script check compared every DOM action YAML's mapping count with its `Scripts/Source` signature. The masturbate mismatches are gone. The rest of the list is YAMLs that call external scripts (`dom_keys`, `skynet_library`, `iactions_drunksystem`, `skyrimnet_sexlab_actions`) with no source in this repo, so they weren't checked.

## Not yet tested

- In-game: stop allowed, stop disallowed, start (`[position] masturbate`), and masturbate harder.

## Next

1. Deploy the four YAMLs (if the game doesn't read the repo folder directly) and restart the game. SkyrimNet loads actions at startup.
2. Order a slave to masturbate, then to stop. Also try a stop without permission.
3. Check SkyrimNet.log for no `Parameter mapping count` errors, and Papyrus.0.log for `StopScene_Masturbate` / `GateSlave` traces.
4. If it passes, commit (YAMLs + KNOWLEDGEBASE + this checkpoint).
