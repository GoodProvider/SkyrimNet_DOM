# Editing YAML actions

Users are expected to tweak and add SkyrimNet actions. This guide covers the DOMSlave YAML set.

See also: [prompts.md](prompts.md) · [punishment.md](punishment.md) · [events.md](events.md) · [../developers/papyrus.md](../developers/papyrus.md)

## Where

SkyrimNet Beta 25+ reads this mod's LLM content from the **external plugin** folder. Folder name must equal `manifest.json` `id`.

| Path | Role |
|------|------|
| `SKSE/Plugins/SkyrimNet/external/goodprovider.dom/` | Plugin root (`manifest.json`) |
| `…/actions/` | Action YAML (filename stem must equal in-file `name`) |
| `…/prompts/` | Bio / helper / user_final_instructions prompts |

Do **not** use `SKSE/Plugins/SkyrimNet_DOM/actions.json` — that file is legacy and is no longer registered.

Settings schema (dashboard, not LLM files) lives at `SKSE/Plugins/SkyrimNet/config/plugins/SkyrimNet_DOM/manifest.yaml`.

## Copy a sibling

Start from an existing file in the same family:

| Family | Examples | Typical executor |
|--------|----------|------------------|
| `Be_` | flatter, insult, praise-tell, promises, scold, refuse | `DOM_Keys` / `DOMDoActionActor` |
| `Act*` / pose / chores / follow / drink | `ActSilent`, kneel, dance, Follow, DrinkAlcohol | `SkyrimNet_DOM_Actions.DOMOrder_Execute` |
| Dress / Undress | `DOMSlave_Dress.yaml`, `DOMSlave_Undress.yaml` | `SkyrimNet_DOM_Actions` |
| Wash | `DOMSlave_Wash.yaml` (`who`: `yourself` or `master`) | `SkyrimNet_DOM_Actions` |
| `sex_` / masturbate / stop-masturbate | 2P penis / no_penis, 3P, refuse, harder, stop allowed/disallowed | `SkyrimNet_DOM_Actions` |
| `punish_` | spanking, whipping/oral, refused, other | `SkyrimNet_DOM_Actions` |

Category parents (e.g. `SkyDOM_Be_Told.yaml`, `SkyDOM_Pose.yaml`) group related actions — keep `customCategory` aligned with siblings. The YAML filename must equal the in-file `name` (case-insensitive).

Two-person consensual sex is split into siblings (copy the matching one):

| File | Action name | `setting_name` | Notes |
|------|-------------|----------------|-------|
| `DOMSlave_Sex_Two_Fucking.yaml` | `DOMSlave_Sex_Two_Fucking` | `""` | Maps `style`; methods `pussy\|mouth\|ass` |
| `DOMSlave_Sex_Two_Giving.yaml` | `DOMSlave_Sex_Two_Giving` | `"no_penis"` | Maps `style`; oral/handjob-style methods |

There is no monolithic `DOMSlave_sex_start_2.yaml`.

## Key fields

| Field | Role |
|-------|------|
| `name` | Unique action id (e.g. `DOMSlave_Be_PraisedTell`) |
| `description` | LLM-facing text — this drives action **selection** |
| `customCategory` | Groups the action for SkyrimNet (e.g. `SkyDOM_Be`) |
| `enabled` | `false` to disable without deleting |
| `questEditorId` | Quest that owns the script (`DOM02Topic` for DOM_Keys, `SkyrimNet_DOM` for our Actions) |
| `scriptName` | Papyrus script to call |
| `executionFunctionName` | Function on that script |
| `parameterMapping` | Maps LLM/runtime args → Papyrus parameters |
| `eligibilityRules` | When the action may appear |
| `defaultPriority` | Optional priority hint |

## Hard limit: 8 parameters

SkyrimNet has a **hard limit of 8 parameters** on action YAMLs (`parameterMapping` entries passed to `ExecuteQuestFunction`). A 9th argument will not work — trim static/dynamic params, fold values into Papyrus defaults, or split into separate actions.

## Two execution styles

### 1. DOM_Keys (social only)

Player-performed social (praise, insult, promise, inspect, scold). Example: [`DOMSlave_Be_PraisedTell.yaml`](../../SKSE/Plugins/SkyrimNet/external/goodprovider.dom/actions/DOMSlave_Be_PraisedTell.yaml)

- `scriptName: DOM_Keys`
- `executionFunctionName: DOMDoActionActor`
- Static params usually include `the_event` (e.g. `Praise`), `type` (e.g. `tell`), and `the_flag`

Copy a `Be_` sibling and change the static event/type values to match DOM’s expected strings.

### 2. SkyrimNet_DOM_Actions (orders / sex / punish / dress)

Orders that tell a slave to **do** something go through `DOMOrder_Execute` (DomObedience then `DOM_Keys`). Sex/punish/masturbate/dress call other Actions functions. Example order: [`DOMSlave_Kneel.yaml`](../../SKSE/Plugins/SkyrimNet/external/goodprovider.dom/actions/DOMSlave_Kneel.yaml)

Common execute functions:

- `DOMOrder_Execute` — gated `DOM_Keys` wrapper (`op`: `entertain` / `action` / `follow` / `stand` / `display`)
- `StartScene_Consensual_Two` / `StartScene_Nonconsensual_Two`
- `StartScene_masturbate` / `StopScene_Masturbate`
- `UndressDress_Execute` / `Dress_Execute`
- `Wash_Execute`
- `AddPunishmentReason`

**Parameter names in YAML must match the Papyrus function signature** (see [../developers/papyrus.md](../developers/papyrus.md)). Wrong names or counts fail at runtime. Stay within the **8-parameter** hard limit above.

`StartScene_Consensual_Three` and `StartScene_Nonconsensual_Two` omit `style` from the quest mapping and always pass `style=""` into SexLab. Two-person consensual YAML (`DOMSlave_Sex_Two_Fucking` / `DOMSlave_Sex_Two_Giving`) still maps `style` into `StartScene_Consensual_Two`.

Dress also uses Papyrus eligibility helpers:

```yaml
eligibilityScriptName: SkyrimNet_DOM_Actions
eligibilityFunctionName: Dress_IsEligible
```

## parameterMapping types

- `speaker` — the acting NPC (usually the slave)
- `static` — fixed `value` (event name, method, flags)
- `dynamic` — filled by the LLM / SkyrimNet (e.g. `superior`, `target`, `style`, `reason`)

Keep `name` identical to the Papyrus / DOM argument name.

## Eligibility recipes

Reuse conditions from a sibling. Slave vs non-slave is a **faction rank**, not a boolean.

### `DOMPlayerSlaveFaction` rank

| Pattern | Typical check | Examples |
|---------|---------------|----------|
| Player slave | `get_faction_rank` `== 1` (or category parent `> 0`) | Follow, Dress, Pose, most `Be_` children |
| Non-slave | `get_faction_rank` `== -1` | `DOMSlave_DOMFollowNonSlave.yaml`, other `*_non_slave` / patched siblings |

Copy a `*_non_slave.yaml` sibling when the order should apply to non-slaves (often a different `scriptName` / SkyrimNet library execute).

### Scene / device lock stack

Most movement / pose / sex / punish actions also require the speaker is free:

| Check | Intent |
|-------|--------|
| `is_in_combat` == false | Not fighting |
| `SexLabAnimatingFaction` rank `< 1` | Not in SexLab anim |
| `OStimActorCountFaction` not in faction (where used) | Not in OStim |
| `dse_dm_FactionActorUsingDevice` not in faction | Not on a device |
| `DOMActionTied` rank `< 0` (where used) | Not DOM-tied for that action |
| `papyrus_util` `HasIntValue` `skyrimnet_sexlab_scene_actor_lock` == false | Not locked by SkyrimNet_SexLab scene |

Category parents (`SkyDOM_Be_Told.yaml`, `SkyDOM_Pose.yaml`, `DOMSLAVE_Sexual_Activities.yaml`, …) often define the shared lock stack — keep children aligned.

Tighten rules for scene actions; keep social `Be_` rules lighter when appropriate. Any uncategorized action a slave could pick mid-scene needs the SexLab, OStim and scene-lock checks: `DOMSlave_ActRespectful` once lacked them and displaced the slave's reactions to sex.

### Papyrus eligibility helpers

Dress / undress also call script-side checks:

```yaml
eligibilityScriptName: SkyrimNet_DOM_Actions
eligibilityFunctionName: Dress_IsEligible   # or Undress_IsEligible
```

YAML faction rules alone are not enough for those actions.

## Punishment reasons

Refuse / punish-other actions pass a `reason` string into `AddPunishmentReason`. Full checklist: [punishment.md](punishment.md).

Short version: strings must resolve via `punishment_reason.json` + DOM indexes + `dom_punishment_reason.prompt`. YAML-only changes are not enough.

## Disable vs delete

Prefer `enabled: false` over deleting files (physical praise and Pose_Submissive already use this).

## Tips

- Optimize `description` for LLM selection clarity, not long prose
- After changing Papyrus execute functions, recompile and update YAML mappings together
- Test eligibility by checking faction / scene state of the speaker
