# Punishment reasons

End-to-end mapping from LLM/YAML reason strings to Diary of Mine punishment indexes.

See also: [actions.md](actions.md) · [prompts.md](prompts.md) · [../developers/papyrus.md](../developers/papyrus.md)

## Pipeline

1. **DOM indexes** — `Data/SKSE/Plugins/StorageUtilData/Diary Of Mine/PunishmentReasons.json` loaded at Setup into `punishment_to_index` ([`SkyrimNet_DOM_Main.psc`](../../Scripts/Source/SkyrimNet_DOM_Main.psc)).
2. **SkyrimNet map** — [`SKSE/Plugins/SkyrimNet_DOM/punishment_reason.json`](../../SKSE/Plugins/SkyrimNet_DOM/punishment_reason.json) registers each `reason` (and each `alias`) → `index` + narration `description`.
3. **Decision model / Papyrus** — after each line a slave speaks, `SkyrimNet_DOM.dll` asks the decision template `prompts/decisions/dom/slave_misbehaved` whether the line implies a reason (see [Decision model](#decision-model)); an answer reaches `SkyrimNet_DOM_Events.OnPunishReasonDecision` → `SkyrimNet_DOM_API.AddPunishmentReason`. Papyrus order / scene paths (`StopScene_Masturbate`, `Words_Execute`, `DOMOrder_Execute` refusals) call `SkyrimNet_DOM_API.AddPunishmentReason` directly.
4. **DOM** — `slave.mind.AddNextPunishmentReason(index)`.
5. **SkyrimNet** — `RegisterEvent("Reason to Punish", msg, slave, superior)` (not Direct Narration).

Unknown reason tokens resolve to the default (`"no reason"` / index 0). Check the Papyrus log for `unknown reason token`.

## Injury Engine torture

Injury Engine torture of a DOM slave is a DOM pain punishment (`SkyrimNet_DOM_Events.OnInjuryTorture`, mod event `Injury_Engine_Torture`). The reason is picked once per DOM punishment, even when DOM started it from a weapon hit. It comes from the first source that applies:

1. **SexLab Punish panel**: the panel lists the slave's open reasons as `"<slave>" + description + "<owner>"` (`PanelPunishReasons`). A DOM text picked there is used. A SexLab strategy or request reason becomes `didnt obey`; anything else becomes `being a bad slave`.
2. **Player, setting `dom.punish.torture_choose_reason` on**: a WebUI list: "random", `being a bad slave` and `didnt obey` (always listed, for what the LLM missed), the other open reasons, "custom" (UIExtensions text box; the text is the event reason, the DOM index is `being a bad slave`) and "no reason" (DOM index 0). Until a pick, the punishment carries a random open reason. Closing the list, or an empty custom, keeps it and sends no event.
3. **Otherwise**: a random open reason; `being a bad slave` when there are none (`DOM_Mind.GetNextPunishmentReason`).

Then `SkyrimNet_DOM_API.ApplyTortureReason` names it on the punishment and sends `RegisterEvent("dom_torture_punish", "<torturer> is punishing <slave> because <she|he>" + description + "<torturer>.")`. A reason without a `description` reads "… because of <reason>." The pronoun comes from the slave's sex.

A pain punishment lasts until 20 seconds pass with no further lash (every lash restarts the 20 s) (`SkyrimNet_DOM_API.EndStalePainPunishment`, checked every 2 s and on each batch). After that the bridge ends it through DOM (`EndWhipping`, normal training), and the next lash starts a new one with a new reason pick. A punishment already running at load that the bridge never timed (a save leftover, trace `legacy:true`) ends at once, not after the cap. Leash trips and drags (Injury Engine sources `falling`, `leash_dragging`) are not torture.

The prompts name the method from the decorator's `punishment.method`: the Injury Engine source of the latest batch (`slapping`, `whipping`, `fire`, ...), or `pain` for a punishment Injury Engine did not report. DOM's `whipping_active` only means "a pain punishment is running".

## JSON entry shape

From [`punishment_reason.json`](../../SKSE/Plugins/SkyrimNet_DOM/punishment_reason.json) (full file is source of truth):

```json
{
  "reason": "refusing to have sex",
  "aliases": ["refused sex"],
  "index": 12,
  "description": " refused to have sex with "
}
```

| Field | Role |
|-------|------|
| `reason` | Canonical token the LLM / YAML should prefer |
| `aliases` | Alternate strings that map to the same `index` |
| `index` | Must match DOM’s punishment list index |
| `description` | Middle of narration: `slaveName` + `description` + `superiorName` + … |

Empty/missing description falls back to a generic “refused to obey … command to \<reason\>” sentence in the API.

## Decision model

Reasons a slave earns by what it says or does are not LLM actions. [`slave_misbehaved.prompt`](../../SKSE/Plugins/SkyrimNet/external/goodprovider.dom/prompts/decisions/dom/slave_misbehaved.prompt) is a SkyrimNet decision template (JEV or another `decisions` provider). `SkyrimNet_DOM.dll` (`Punish/PunishDecision.cpp`) sends it after every `dialogue` / `dialogue_npc` / `dialogue_background` line and every `direct_narration` that a slave (`DOMPlayerSlaveFaction` rank 1) originates:

- Question: "Does the last dialogue or narration of the slave's actions imply the slave did any of the following?" One `choice` criterion per reason; the key is the token with spaces as underscores (`didnt_obey`), plus `none: No, the slave did not.`
- Answer other than `none` → ModEvent `SkyrimNet_DOM_PunishReason` (strArg `"<token>|<superior FormID>"`, sender = slave) → `OnPunishReasonDecision`. Superior = the line's target when it is not a slave, else the player.
- Skipped while `ArmSkip` is armed (DOM's own refuse / obey narration already carries its reason), for 10 s after an accepted reason, and when setting `dom.events.punish_decision` is off. One request per slave in flight; a newer line asks once more afterwards.
- No decisions route (no provider set up, or its credit ran out): a warning in `SkyrimNet_DOM.log` with SkyrimNet's message, and nothing asked for 120 s. The next slave line after that tries again.
- Leaving out the owner's title is `being disrespectful` (13). The title is whatever the owner named in conversation, with DOM's Master / Mistress as the fallback. Any respectful title ("Teacher") is never disrespect on its own. The rule matches DOM (`DOM_Mind.IsNotRespectful` sets 13 when a slave ordered to be respectful fails its per-line roll).

The old reason-only actions (`DOMSlave_AddPunishmentReason`, `DOMSlave_Refused`, `DOMSlave_Sexual_Activities_Refused_Sex`, `DOMSLAVE_Sexual_Activities_Refused`) ship with `enabled: false`.

## Punishment follow-up

After a punishment, the slave's reply decides what happens next. DOM still does all the training.

1. `DOMOnPunished` → `Events.OnPunished` calls `SkyrimNet_DOM_Native.PunishFollowupArm(slave, reason, player)`. It does this before the punishment narration, and skips `"no reason"`.
2. The DLL arms a 30 s window. While the window is armed, `direct_narration` from the slave is ignored, because it is the punishment narration itself. The slave's next spoken line goes to [`slave_punish_response.prompt`](../../SKSE/Plugins/SkyrimNet/external/goodprovider.dom/prompts/decisions/dom/slave_punish_response.prompt) (`learned` / `defiant` / `unclear`) **instead of** `slave_misbehaved`.
3. `learned` / `defiant` → ModEvent `SkyrimNet_DOM_PunishResponse` (strArg `"<verdict>|<punish reason>|<superior FormID>"`, sender = slave) → `Events.OnPunishResponse`. Then the 10 s reason cooldown applies.
   - `defiant`: `SkyrimNet_DOM_API.AddPunishmentReason` with the same reason, which registers `Reason to Punish`.
   - `learned`: looks up [`punish_praise_map.json`](../../SKSE/Plugins/SkyrimNet_DOM/punish_praise_map.json) (DOM punishment name → DOM praise name). It resolves the praise index from DOM's own `PraisingReasons.json` (`DOM_Core.GetJSONPraisingReasonIndexByName`, checked against the name at that index) and calls `mind.SetNextPraiseReasonSilent(index)`, then registers `Learned from punishment`. A reason with no mapping only registers the event.
4. Setting: `dom.events.punish_followup` (default on). Neither branch trains stats directly. Training happens when the player punishes or praises, through DOM's JSON and train speed.

### Training a slave to use the title

- DOM's respect order (`should_be_respectful`, faction `DOMShouldBeRespectful`) makes a missing title punishable as reason 13 `being disrespectful`.
- `Punish013` in DOM's `PunishmentReasons.json` has no `check`, so every punishment for it is obedient and trains respect +0.15 (submission and resignation +0.05).
- `Praise013` `being respectful` trains respect +0.05 (check: anger).
- `respect_training` feeds `SkyrimNet_DOM_Obedience.RespectPercent` → `owner_address.level` (`rarely`, `sometimes`, `usually`, `always`) → `0551_dom_instructions.prompt`, which tells the LLM how often the slave says the title.
- The loop: missing title → `slave_misbehaved` gives `being_disrespectful` → punish → the reply is judged → praise (learned) or another reason 13 (defiant) → respect rises → the title shows up more often.

## Checklist: add a reason

1. Confirm the reason exists (or will exist) in DOM’s `PunishmentReasons.json` and note its **index**.
2. Add an object to `punishment_reason.json` with matching `index`, clear `reason`, optional `aliases`, and a `description` that reads well after the slave’s name.
3. Add a criterion to `prompts/decisions/dom/slave_misbehaved.prompt`: key = the token with spaces as underscores, one sentence. A token with characters other than letters and spaces needs an alias equal to its key with underscores turned back into spaces.
4. In-game: have a slave say something that implies it; `SkyrimNet_DOM.log` shows `PunishDecision: ... -> <token>`, the Papyrus log the resolved index and a `Reason to Punish` event — not a silent `"no reason"` fallback.

Template-only changes are not enough without a valid index and JSON registration.

## Tips

- Prefer aliases over inventing a second index for the same DOM reason.
- Index conflicts (same name, different index) are traced at load — fix the JSON, don’t ignore the log.
- Bio / decorator fields expose next/current reason names for prompts; they read DOM state, not the helper allowlist.
