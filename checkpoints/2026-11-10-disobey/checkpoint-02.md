# Checkpoint 02: punishment follow-up (title training)

Repo `SkyrimNet_DOM`, branch `dom-slave-state`, baseline `75b7f7d` (checkpoint-01 work committed; this session's changes are uncommitted). Logs: [logs/2026-11-10-10-03-17/](logs/2026-11-10-10-03-17/MANIFEST.txt) (the checkpoint-01 verification run).

## Goal

Train slaves to use their owner's title without changing DOM, following DOM's settings. The user chose:
- After a punishment, JEV judges the slave's reply.
- `learned` queues the matching DOM praise reason. `defiant` queues the same punishment reason again.
- No direct stat training.
- The follow-up applies to all reasons.

## Verified (checkpoint-01, committed as 75b7f7d)

- [SkyrimNet_DOM.log:6-37](logs/2026-11-10-10-03-17/SkyrimNet_DOM.log): `PunishDecision: installed (PublicAPI v14, 4 event types)`. Coralyn's lines resolve to `moaning`, `being disrespectful` ("bastard", "lizard", "you beast"), `begging to stop` and `none`.
- [Papyrus.0.log:3198-7711](logs/2026-11-10-10-03-17/Papyrus.0.log): `OnPunishReasonDecision` → `AddPunishmentReason Index:26 / 13 / 1`.

## Findings

- DOM already has a title loop:
  - The respect order sets `should_be_respectful`, and a failed per-line roll gives reason 13 (`DOM_Mind.IsNotRespectful`, `../PAH Diary of Mine/Scripts/Source/DOM_Mind.psc:9493`).
  - **`Punish013` has no `check`**, so every punishment for 13 trains respect +0.15 (`TrainForReason`, DOM_Mind.psc:15475-15545). `Praise013` "being respectful" trains respect +0.05.
  - Respect feeds `RespectPercent` → `owner_address.level` → `0551_dom_instructions.prompt`. Punishing 13 alone already raises title use over time. The follow-up adds feedback and a reward path.
- `OnPunished` originates its narration from the slave, so the DLL would treat it as the slave's reply. While a follow-up is armed, `direct_narration` is ignored, and arming happens before the narration.
- Papyrus natives run on the VM thread, so `ArmFollowup` hops to the main thread with `AddTask`.

## Changes (uncommitted)

- `SKSE_Source/src/Punish/PunishDecision.{h,cpp}`: `ArmFollowup` and `SetFollowupEnabled`. An armed slave's next spoken line within 30 s goes to `dom/slave_punish_response` instead of `slave_misbehaved`. The verdict sends ModEvent `SkyrimNet_DOM_PunishResponse` (`"<learned|defiant>|<reason>|<superior FormID>"`) and starts the 10 s cooldown. `OnEvent` now passes `narration` to `OnLine`.
- `Papyrus/Bridge.cpp`, `SkyrimNet_DOM_Native.psc`: `PunishFollowupArm` and `PunishFollowupSetEnabled`.
- New `prompts/decisions/dom/slave_punish_response.prompt`: `verdict` choice (`learned` / `defiant` / `unclear`), with extra rules for "being disrespectful" (title) and "talking".
- New `SKSE/Plugins/SkyrimNet_DOM/punish_praise_map.json`: 18 punishment names mapped to DOM praise names.
- `SkyrimNet_DOM_Events.psc`:
  - `OnPunished` arms the follow-up (skips `"no reason"`).
  - New `OnPunishResponse`: `defiant` → `AddPunishmentReason`; `learned` → `PraiseIndex` → `SetNextPraiseReasonSilent` and `RegisterEvent("Learned from punishment")`.
  - `Register_PunishDecision` and `ApplyPunishDecisionConfig` are wired up.
- `SkyrimNet_DOM_Main.psc`: `punish_followup_enabled` from new setting `dom.events.punish_followup` (manifest, default true).
- `Headers_Source/DOM/DOM_Core.psc` stub: `GetJSONPraisingReasonIndexByName`, `GetJSONPraisingReasonNameByIndex`.
- Docs: `docs/authors/punishment.md` (follow-up and title-training sections), `events.md`, `docs/developers/papyrus.md`, `CHANGELOG-developer.md`, `KNOWLEDGEBASE.md`. The map is documented in punishment.md, not json-keys.md, because json-keys covers emitted JSON only.
- Builds: the DLL builds clean (`build-release`) and was copied to `SKSE/Plugins/`. Pyro: 3 succeeded, 0 failed.

## Not yet tested (in game)

- Whether `DOMOnPunished`'s `punish_reason` string matches the map keys for female slaves. DOM has separate F/M reason names, and they are mostly identical.
- Whether `SkyrimNet_DOM_Native.PunishFollowupArm` runs before the narration event reaches the DLL (it should, since arming queues a task before `DirectNarration_Optional`).
- JEV's answer quality on `slave_punish_response`, especially telling `unclear` (pain or crying) apart from `learned`.
- Whether DOM's praise picks up the queued praise reason when the player praises from the menu (`DefaultPraiseReason`).

## Next

1. Deploy and load a save that has a rank-1 slave under the respect order.
2. Get a `being disrespectful` reason (a reply with no title or an insult), then punish. `SkyrimNet_DOM.log` should show `punish_response armed`, then `punish_response ask` on the slave's next line (not the narration), then `-> learned|defiant|unclear`.
3. On `learned`: Papyrus shows `OnPunishResponse ... praise reason 13 being respectful`, and DOM Info shows the next praise reason. Praise the slave and check that respect rises. On `defiant`: `AddPunishmentReason Index:13`.
4. Turn `dom.events.punish_followup` off: no `armed` lines.
5. Capture `SkyrimNet_DOM.log`, `Papyrus.0.log` and `SkyrimNet.log` for checkpoint-03, then commit.
