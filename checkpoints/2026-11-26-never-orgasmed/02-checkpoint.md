# 02 — DOM slave never orgasms: no act base in orgasm-expected non-V/A/O animations

Repo: SkyrimNet_DOM (`dom-slave-state`, baseline `f0b8658`) + sibling SkyrimNet_SexLab (`main`, baseline `21c42c2d`, uncommitted edits)
Logs: [logs/2026-11-28-19-09-14/](logs/2026-11-28-19-09-14/) (SkyrimNet_SexLab.log, SkyrimNet_DOM.log, SkyrimNet.log, Papyrus.0.log; see MANIFEST.txt)

## Goal

Playthrough 2026-11-28 18:47–19:03: Coralyn (DOM slave, 0x29000D95) never orgasmed. Scenes: three cuddles (Ace_LyingCuddlingApproach, Ace_CuddleFromBehind, Ace_LapPillow), then one sex scene **APFisting** (18:56:48–19:01, requested `Tags: Vaginal`, style forcefully), then Ace_StandingHandHolding. The user forced her orgasm from the webui at 18:59:08.

## Findings

1. **01's fix works.** `SyncSceneActs` runs at every stage, and DOM's `ostim_driven` is no longer the blocker.
2. **The cuddles are correct.** Nobody was expected to orgasm (`NoPrimary_StageStart ... nobody expected to orgasm`).
3. **APFisting has no Vaginal/Anal/Oral tag.** Its tags (`SkyrimNet_SexLab/SKSE/Plugins/SkyrimNet_SexLab/slal/SexLab_Builtin.json`) are `AP,Sex,Straight,Pussy,Hands,Missionary,Kneeling,Beds,Fisting,Dirty,Aggressive,AggressiveDefault,Rough`. The user confirmed that fisting is not vaginal, but position 0 is orgasm expected. Bob (0x14) was `orgasm expected false` ([SkyrimNet_SexLab.log:2139](logs/2026-11-28-19-09-14/SkyrimNet_SexLab.log#L2139)), and Coralyn was expected.
4. Because of that, the acts were all false: `SetSceneActs ... vaginal false anal false oral false` and `SyncSceneActs Coralyn v/a/o False/False/False -> False/False/False` ([:2134](logs/2026-11-28-19-09-14/SkyrimNet_SexLab.log#L2134), [:2135](logs/2026-11-28-19-09-14/SkyrimNet_SexLab.log#L2135)).
5. **The engine did its part.** It sent real step rolls: `dom step 0x29000d95 steps=1 ... share=0.1`, the first at [:2250](logs/2026-11-28-19-09-14/SkyrimNet_SexLab.log#L2250), 8 in total up to 19:00:39. Every `Handler_DOM.StepRoll` exited with `--- Coralyn no act base: v/a/o=False/False/False`. There are 102 of these lines, the first at [:2162](logs/2026-11-28-19-09-14/SkyrimNet_SexLab.log#L2162) and the last at [:3237](logs/2026-11-28-19-09-14/SkyrimNet_SexLab.log#L3237). Cause: `PlayedBase` only knows DOM's `had*Sex` flags.
6. Her only orgasm is the forced one: `orgasm 0x29000d95 source=webui ... forced=true` ([:2895](logs/2026-11-28-19-09-14/SkyrimNet_SexLab.log#L2895)).
7. DOM's own `handleSexOrgasm` has the same blind spot (DOM_Mind ~10255 sets the flags only from the `Anal`/`Oral`/`Vaginal` tags). That is houseCARL's DOM code, so it is left alone.

## Decisions

- Fisting stays non-vaginal. The SexLab detection of the V/A/O tags is unchanged.
- When a DOM slave's position is orgasm expected and no V/A/O act is on, the step roll's base is **min(MOD_Vaginal, MOD_Anal, MOD_Oral)** (user's choice). DOM's `had*Sex` flags are not touched, so DOM's training and virginity tracking don't change.

## Changes (uncommitted)

SkyrimNet_SexLab:
- `Scripts/Source/SkyrimNet_SexLab_Handler_DOM.psc`:
  - new `SetSceneExpected(actor, expected)` (StorageUtil `skyrimnet_sexlab_dom_scene_expected`, with a trace) and `SceneExpected(actor)`.
  - `PlayedBase(mind, akActor)` falls back to the lowest act base when the slave is expected and has no act. Its 3 callers (`ScoreBase`, the enjoyment breakdown, `StepRoll`) pass the actor, so the HUD and the DOM Info enjoyment section match the roll.
  - The `no act base` trace now prints `expected:`.
- `Scripts/Source/SkyrimNet_SexLab_Handler_DOM_Interface.psc`: `SetSceneExpected` stub.
- `Scripts/Source/SkyrimNet_SexLab_Scene.psc` `Engine_SetSkills`: after the final `expected` (no_orgasm and clean applied), DOM slave positions call `handler_dom.SetSceneExpected`.
- `docs/developers/orgasm-engine.md`: "Act base fallback" bullet; the `no act base` exit wording.
- Compiled with Pyro (`skyrimse.ppj`): Scene, Handler_DOM and Handler_DOM_Interface, 3 succeeded and 0 failed (19:10). The P+ bridge ppj was not rebuilt; it doesn't contain these scripts.

SkyrimNet_DOM:
- `KNOWLEDGEBASE.md`: quirk "DOM has no act base for orgasm-expected acts without a Vaginal / Anal / Oral tag".

## Not yet tested

- In game: `SetSceneExpected Coralyn True`, then `StepRoll Coralyn base:<min> share:0.1 ...` and, eventually, a natural `StepRoll Coralyn orgasm (sex|rape)`.
- Whether min(V/A/O) is strong enough to land within a 5-stage scene, given a step share of 0.1. It can be tuned if not.
- There is no end-of-scene unset. The key is overwritten at every scene start and animation change, which is the only time StepRoll runs. Outside a scene, a stale `1` could only affect HUD estimates.

## Next

1. Deploy (the .pex files are already built in SkyrimNet_SexLab/Scripts). Load the save and start an orgasm-expected non-V/A/O scene with Coralyn (APFisting, or a fingering / cunnilingus anim).
2. Check SkyrimNet_SexLab.log for `SetSceneExpected`, `StepRoll Coralyn base:` and a natural `orgasm`, without using the webui force.
3. Regression: in a cuddle, she logs `SetSceneExpected ... False` and gets no base. In a Vaginal anim, the base equals MOD_Vaginal.
4. If she orgasms naturally, commit both repos: SexLab (Handler_DOM, Interface, Scene, .pex, doc) and DOM (KB, this checkpoint).
