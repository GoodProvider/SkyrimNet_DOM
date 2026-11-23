# Checkpoint 01: Coralyn not eligible for DOM sexual actions

Repo `SkyrimNet_DOM` · branch `dom-slave-state` · baseline `83e3960` (plus the uncommitted wheel work from `checkpoints/2026-11-19-wheel`)

Logs: [logs/2026-11-23-08-59-41/](logs/2026-11-23-08-59-41/MANIFEST.txt). The playthrough analysed here (08:42–08:49) is the rotated [SkyrimNet.2026-11-23_16-42-06.log](logs/2026-11-23-08-59-41/SkyrimNet.2026-11-23_16-42-06.log). The live `SkyrimNet.log` / `SkyrimNet_DOM.log` copies in that folder are from a later 08:52 session.

## Goal

Slave Coralyn (29000D95) should be offered `DOMSLAVE_Sexual_Activities`. In the last playthrough she wasn't.

## Findings

1. **No DOM action was eligible at all, not just sex.** All 3 action surfaces ([L5576, L7736, L12131](logs/2026-11-23-08-59-41/SkyrimNet.2026-11-23_16-42-06.log#L5576)) list 17 SexLab/SkyrimNet actions and zero `DOMSlave_*` actions. On 11-14 the same slave had 38 actions, about 20 of them DOM (`checkpoints/2026-11-14-masturbation-stop-bug/logs/2026-11-14-17-12-13/SkyrimNet.log` L5628).
2. **The DOM rules stopped at their first condition.** Each Coralyn warm-up logged 16 `dse_dm_FactionActorUsingDevice not found` warnings ([L4511-4546](logs/2026-11-23-08-59-41/SkyrimNet.2026-11-23_16-42-06.log#L4511)), all from SexLab actions. On 11-14 there were 71 and 112, because the DOM actions reached that condition too.
3. **Cause: the new echo guard `dom_slave_just_reacted(currentActor) == false`**, the first condition in all 64 DOM YAMLs. It registered fine ([L3171-3174](logs/2026-11-23-08-59-41/SkyrimNet.2026-11-23_16-42-06.log#L3171)) and returned the string `"false"`. SkyrimNet doesn't match a string `"false"` to the YAML bool `false`, and it logs no error when that happens. This is inferred from the evidence above, not documented by SkyrimNet.
4. **Separate bug:** `manifest.yaml:116` (`dom.wheel.key` description) had a bare `\` in a double-quoted string. yaml-cpp rejected it ([L303](logs/2026-11-23-08-59-41/SkyrimNet.2026-11-23_16-42-06.log#L303)), so `Plugin_SkyrimNet_DOM` never loaded and every DOM setting fell back to its default (L3941, L4407+). The 08:52 session shows the same failure.
5. Noise: `dom_get_actor_info` cache miss at the first render (warm-up race); `dse_dm_FactionActorUsingDevice` is missing because Devious Devices isn't installed.

## Results (done, not yet tested in game)

| File | Change |
|------|--------|
| `SKSE_Source/src/Obedience/ReactedDecorator.cpp` | Decorator returns `"1"` / `"0"` |
| `goodprovider.dom/actions/*.yaml` (64) | Echo guard is now `comparisonOperator: "<"`, `expectedValue: 1`. Grep confirms 64 blocks and no `false` left |
| `config/plugins/SkyrimNet_DOM/manifest.yaml` | `\` → `\\`; the file parses (PyYAML) |
| `docs/authors/actions.md`, `KNOWLEDGEBASE.md`, `CHANGELOG-developer.md` | Snippet, the two quirks, fix notes |
| `SKSE/Plugins/SkyrimNet_DOM.dll` | Rebuilt with `cmake --build build/release` on 2026-11-23 09:00; the post-build step copied it here |

## Not yet tested

- Whether SkyrimNet's numeric compare of the string `"0"` with `< 1` passes. Expected to work: it is the devkit's documented pattern, but unverified.
- That the echo guard still works: DOM actions should be hidden for 15 s after a wheel/overlay order.
- That the DOM settings load: no `PluginConfig: Failed` error, and the MCM / WebUI settings take effect.

## Fallback

If DOM actions are still missing with the new DLL: remove the `dom_slave_just_reacted` condition from the YAMLs, and have the Papyrus action handlers return early when `SkyrimNet_DOM_Native.JustReacted(akActor)` is true.

## Next

1. Deploy the rebuilt `SKSE/Plugins/SkyrimNet_DOM.dll` and YAMLs (MO2 mod folder), then start the game.
2. Talk to Coralyn as Bob, then check `SkyrimNet.log`:
   - no `PluginConfig: Failed ... SkyrimNet_DOM`;
   - `eligible actions:` includes `DOMSLAVE_Sexual_Activities` and other `DOMSlave_*`.
3. Ask her for a sex act; a SexLab scene should start through `DOMSLAVE_Sexual_Activities`.
4. Give her a wheel order. For about 15 s her surface should show no DOM actions, then they should come back.
5. Capture `SkyrimNet.log`, `SkyrimNet_DOM.log`, `SkyrimNet_SexLab.log` and `Papyrus.0.log` for checkpoint 02.
