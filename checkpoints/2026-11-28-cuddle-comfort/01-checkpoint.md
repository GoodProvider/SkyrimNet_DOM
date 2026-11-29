# Checkpoint 01: SexLab cuddle = DOM comfort

Repo: SkyrimNet_DOM · branch `dom-slave-state` · baseline `f0b8658` (working tree already had unrelated uncommitted
wheel / DLL work; nothing committed this session).

## Goal
A SkyrimNet_SexLab cuddle should comfort a DOM slave. User decisions (2026-11-28): **every** such scene comforts
(no shock gate like healing), and the scope covers cuddling **and** comfort / affection / hug scenes.

## Results (built, untested in game)
- `Scripts/Source/SkyrimNet_DOM_Events.psc`
  - `IsComfortScene(thread)`: true when SexLab `Scene.intent` (via `Scene_Manager.GetSceneByThread(thread, true, false)`)
    contains `cuddl` / `comfort` / `affection` / `hug`, else when the animation tags match `cuddling` / `cuddle` /
    `hug` (`AnimDb_CsvHasTag`). Traces intent, tags and the result.
  - `ComfortSceneSlaves(thread, fn)`: gated by `main.cuddle_comfort`. Comforter = the player, else the first
    non-slave. Calls `ComfortCareNoHug(comforter, slave, actor)` once per slave per tid (StorageUtil
    `skyrimnet_dom.cuddle_tid` = tid+1). A slave-only scene does nothing.
  - Hooks: end of `SexLab_AnimationStart`; the new `OnSexLabAnimationChanged` (registers
    `SkyrimNet_SexLab_AnimationChanged`, for the in-thread last-stage "Cuddle after sex"). `SexLab_AnimationEnd`
    clears the tid.
  - `OnComforted`: when `skyrimnet_dom.comfort_how == "cuddle"` (set only for a player comforter, the only path that
    sends `DOMOnComforted`), narrates "{player} comforts {slave} by cuddling", then the accepted/rejected suffix.
- `Scripts/Source/SkyrimNet_DOM_Main.psc`: `cuddle_comfort` ← `dom.comfort.cuddle` (default true), in the config trace.
- `SKSE/Plugins/SkyrimNet/config/plugins/SkyrimNet_DOM/manifest.yaml`: "Cuddles comfort slaves" (Praise category).
- Docs: `KNOWLEDGEBASE.md` ("Cuddle = care comfort"), `docs/players/overview.md`, `docs/authors/events.md`,
  `CHANGELOG-player.md`, `CHANGELOG-developer.md`.
- `compile: pyro`: 2 succeeded, 0 failed (Events, Main).

## Findings
- Cuddle start paths: new thread (YAML `SexLabComfortCuddle` / `SexLab_Nonsexual_*`, TargetMenu, Scene Creator)
  → `HookAnimationStart`. The last-stage cuddle (`SkyrimNet_SexLab_Scene.LastStage_NoteIntent` sets
  `intent = "cuddling"`) switches inside the thread; SexLab sends `SkyrimNet_SexLab_AnimationChanged`
  (`Scene.psc` `QueueAnimationChangeStage`).
- YAML intents vary: `cuddling`, `affectionate cuddling`, `physically comforting each other`, `showing physical
  affection`, so the check uses substrings.
- The Ext2 narration of `OnComforted` only appears when `dom.events.ext2` is on (default off). Without it, DOM's own
  `NotifyEndComforted` widget still runs for a player comforter.

## Not yet tested
- Whether `Scene.intent` is set by the time `HookAnimationStart` fires for each start path (the tag fallback
  covers it).
- Whether `SkyrimNet_SexLab_AnimationChanged` fires after `LastStage_NoteIntent` for "Cuddle after sex".
- An NPC slaver as comforter (the `casterMind` branch of `ComfortCareNoHug`).

## Logs
`logs/2026-11-28-18-44-18/` (MANIFEST only; no logs were needed this session).

## Next
1. Deploy `Scripts/SkyrimNet_DOM_Events.pex`, `Scripts/SkyrimNet_DOM_Main.pex` and the manifest.yaml; load a save.
2. In game: TargetMenu Cuddle with a slave; sex → last stage "Cuddle after sex"; change animation mid-cuddle (no
   second comfort); a comfort / affection action; a slave + slave cuddle and plain sex (no comfort); toggle
   "Cuddles comfort slaves" off. Optionally turn on Ext2 to check the "by cuddling" narration.
3. Capture `SkyrimNet_DOM.log`, `Papyrus.0.log` and `SkyrimNet_SexLab.log`. Look for traces `IsComfortScene`,
   `ComfortSceneSlaves` (fn name), `ComfortCareNoHug ... broken:`.
4. Then commit (subject e.g. "Let SexLab cuddles comfort DOM slaves").
