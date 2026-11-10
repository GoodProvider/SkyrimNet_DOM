# Checkpoint 01: punishment reasons from the decision model (JEV)

Repo `SkyrimNet_DOM`, branch `dom-slave-state`, baseline `aef31fc` (uncommitted). Logs: [logs/2026-11-10-09-03-50/](logs/2026-11-10-09-03-50/MANIFEST.txt) (none copied; design and build only).

## Goal (from checkpoint-00)

Move the slave YAML actions that only add a punishment reason (no stage change) into a single JEV decision: "Does the last dialogue or narration of the slave's actions imply the slave did any of the following:", with one sentence per reason and a final "No, the slave did not." Check `punishment_reason.json` against PAH Diary of Mine. Add "failed to use superior's title" → "being disrespectful" only if DOM has nothing for a missing Master/Mistress.

## Decisions

- **Trigger lives in the DLL.** Papyrus has no dialogue callback, and SkyrimNet triggers can't call Papyrus. New [PunishDecision.cpp](../../SKSE_Source/src/Punish/PunishDecision.cpp) registers `PublicRegisterEventCallback` for `dialogue`, `dialogue_npc`, `dialogue_background` and `direct_narration`. When the originator is a slave (`DOMPlayerSlaveFaction` rank 1) it sends `PublicSendCustomDecisionToLLM("dom/slave_misbehaved")`. The pattern is copied from SexLab's `StrategyDecision.cpp`. This is the DLL's first SkyrimNet PublicAPI dependency (v12+). `CMakeLists.txt` adds the devkit CppAPI include.
- **Template** [slave_misbehaved.prompt](../../SKSE/Plugins/SkyrimNet/external/goodprovider.dom/prompts/decisions/dom/slave_misbehaved.prompt): a `choice` question with 39 reason keys plus `none` (40 keys). A key is the token with spaces replaced by `_`; the DLL turns `_` back into spaces. All keys were checked against `punishment_reason.json` names and aliases, and none were unresolved. The state includes the slave profile, `0551_dom_instructions` (orders such as silent or respectful), the superior and the line.
- **Answer path:** ModEvent `SkyrimNet_DOM_PunishReason` (strArg `"<token>|<superior FormID>"`, sender = slave) → `SkyrimNet_DOM_Events.OnPunishReasonDecision` → `SkyrimNet_DOM_API.AddPunishmentReason`. Superior = the line's target if it isn't a slave, otherwise the player.
- **Guards:** a slave with `ArmSkip` armed is skipped (DOM's refuse/obey narration already gave a reason). 10 s cooldown per slave after a reason. One request in flight per slave, with one follow-up for a newer line. After `no_decisions_route`: one warning, then nothing more until the next load. New setting `dom.events.punish_decision` (default on).
- **Old actions disabled, not deleted** (repo rule in `docs/authors/actions.md`): `DOMSlave_AddPunishmentReason`, `DOMSlave_Refused`, `DOMSlave_Sexual_Activities_Refused_Sex`, `DOMSLAVE_Sexual_Activities_Refused` are now `enabled: false`. Removed the two "ALWAYS CHOOSE …_Refused" lines from `0551_dom_instructions.prompt`. Deleted `prompts/helpers/dom_punishment_reason.prompt`, which nothing rendered.
- Kept as they are (they change state or are code-driven): `DOMSlave_Stop_Masturbating_Disallowed`, the `Words_Execute` / `DOMOrder_Execute` refusals, and `DOM_sexual_Refused` (non-slaves).

## Findings

- `punishment_reason.json` matches DOM's `PunishmentReasons.json` (Punish000–040). Index 20 is kept on purpose; 38 is `undefined038` in DOM as well. No changes needed.
- **DOM already punishes a missing Master/Mistress:** `DOM_Mind.IsNotRespectful` (`../PAH Diary of Mine/Scripts/Source/DOM_Mind.psc:9493-9530`) calls `SetNextPunishmentReasonSilent(13)` "being disrespectful" when a slave that is under `should_be_respectful` fails its per-line roll. The condition in checkpoint-00 therefore doesn't apply, and no new JSON entry was added. Instead, the `being_disrespectful` criterion also covers "while ordered to be respectful, addressed X without their title".
- Builds: the DLL builds cleanly (`cmake --build --preset build-release`; the configure preset is `release`, the build preset is `build-release`) and was copied to `SKSE/Plugins/SkyrimNet_DOM.dll`. Pyro: 8 succeeded, 0 failed.

## Not yet tested (in game)

- A `choice` with 40 options on Jev: whether answers are sensible and how much latency it adds.
- That `direct_narration` events carry `originatingActorFormId` for the slave, and that the `data` text key is one that `EventText` reads.
- Double reasons: a DOM order refusal narrated without `ArmSkip`, followed by the decision.
- Superior resolution when the slave speaks to another NPC.

## Next

1. Deploy (MO2 mod folder = repo) and load a save that has a rank-1 slave and a decisions provider (Jev).
2. Have the slave refuse to strip, cry, and speak while ordered silent. Check `SkyrimNet_DOM.log` for `PunishDecision: ask` / `-> <token>`, `Papyrus.0.log` for `OnPunishReasonDecision` and `AddPunishmentReason index:N`, and the DOM Info `next_reason`.
3. A neutral line should answer `none`. Turning `dom.events.punish_decision` off should stop the asks.
4. Capture `SkyrimNet_DOM.log`, `Papyrus.0.log` and the SkyrimNet log into `logs/<timestamp>/` for checkpoint-02.
5. Commit when it checks out.
