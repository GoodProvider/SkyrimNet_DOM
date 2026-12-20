# DOM WebUI interaction contract

Source of truth for DOM rows and panels in the SexLab overlay. Catalog JSON and `SkyrimNet_DOM_Menu` `TM_*` must match this file. Diary of Mine sources are read-only.

Player path: SexLab overlay hotkey (`\`) → target pulldown (nearby + **All Slaves**) → left TargetMenu (SexLab rows plus eligible DOM pulldowns) → views **Status** or **Slaves** (alongside Scene Menu / Animation / Log / Settings).

Do **not** call any `DOM_Keys` function that `OpenMenu()` / `UIWheelMenu` / `Message.Show` (`DOMDo*Menu`, `ShowCall*`, `ShowDOM*`, `DOMAll*Menu`, `DOMWheelTraits` as a blocking wheel). Call leaves only.

---

## Input model

| Control | Role |
|---------|------|
| Views pulldown | SexLab MainPanels plus DOM **DOM Info** (`0850_dom_info.json`, `actor_profile`) when `SkyrimNet_DOM.esp` is loaded. (Status / Slaves below were removed in `978fdce`.) **None** clears the right host. Non-`sexlab` `source` shows as a leading superscript on the view label (`DOM` Status). |
| Target pulldown | Nearby actors as SexLab today, plus sentinel **All Slaves** (`id: all_slaves`, no FormID) from the Slaves MainPanel JSON. Player stays a normal actor. Do **not** treat player focus as group. |
| Crosshair | Still seeds the default actor on overlay open. All Slaves is an explicit pick. |

Selecting **All Slaves**:

- `Target_Current` is `None`; `focusKind = all_slaves`
- TargetMenu rebuilds with group eligibility
- Views switch to **Slaves** (roster is primary)
- **Status** in this focus shows a group count summary — not a stale single-slave editor

Row click on Slaves: `onMainPanelRow` → set `Target_Current` to that FormID (allowed if far; SexLab already keeps current focus in the nearby list) → open **Status**.

---

## closeWebUI

| Surface | `closeWebUI` | Why |
|---------|--------------|-----|
| TargetMenu execute | `true` | `Focus(..., pause=true)` blocks SexLab `StartThread` and DOM packages |
| Live punish/praise / furniture list openers | `false` | `TM_PunishPanelOpen` / `TM_ListPraiseReasons` / `TM_ListPraiseTypes` / `TM_ListRestrainVariants` keep overlay open |
| Status / Slaves open, config toggles | `false` | Player can flip several flags. Mind-flag leaves apply immediately. Package work (task / jail / follow) runs when the overlay later hides |

---

## Eligibility

C++ evaluates `eligibilityRules` at catalog build (not a paused Papyrus decorator). Fail the gate **or** leave a pulldown with zero children → the option is omitted.

New condition (SexLab host):

```json
{ "decoratorName": "webui_focus_kind", "comparisonOperator": "==", "expectedValue": "all_slaves" }
```

`!=` omits the row when the sentinel is selected. Existing `is_in_faction` / `get_faction_rank` / `is_in_combat` still apply when `currentActor` is set; they fail closed if focus is the sentinel.

Actor-type snippets (boolean `expectedValue` is fine; SexLab `AsNumber`):

```json
{ "decoratorName": "get_faction_rank", "arguments": ["currentActor", "DOMPlayerSlaveFaction"], "comparisonOperator": ">", "expectedValue": 0 }
{ "decoratorName": "is_in_faction", "arguments": ["currentActor", "DOMPlayerSlaverFaction"], "comparisonOperator": "==", "expectedValue": true }
```

| Who | Rule |
|-----|------|
| Single slave | `webui_focus_kind != all_slaves` and `DOMPlayerSlaveFaction` rank `> 0` (includes trainer rank 2) |
| Trainer | slave faction rank `== 2` |
| Slaver | `DOMPlayerSlaverFaction` |
| NPC | not slave, not slaver |
| All Slaves | `webui_focus_kind == all_slaves` |
| On duty | `DOMActionOnDuty` — omit follow/stand/wait/masturbate/task (vanilla lock); bag still allowed |

Each TargetMenu pulldown has a root `logicalOperator: OR` gate so the left column shows only pulldowns that can be used **on** the focused actor. Slave-only pulldowns are omitted when the target is not a slave.

| Pulldown | Usable on | Omitted for |
|----------|-----------|-------------|
| order | slave **or** slaver **or** All Slaves | NPC / player |
| abuse | slave **or** slaver **or** NPC **or** All Slaves | — |
| training | slave **or** slaver **or** All Slaves | NPC / player |
| restrain | slave **or** All Slaves | slaver / NPC / player |
| clothes | slave **or** All Slaves | slaver / NPC / player |
| management | slaver **or** slave rank `== 2` (trainer) | NPC / All Slaves / rank-1 slave |
| trainees | slaver **or** slave rank `== 2` | NPC / All Slaves / rank-1 slave |
| services | NPC (not slave, not slaver) | slave / slaver / All Slaves |
| sack | any overlay focus (crosshair `DOM_BurlapSack`) | — |

Fleeing actors: wheels no-op (`DOMCore.IsFleeing`). Omit via combat/flee when a C++ condition exists; Papyrus leaves still return early.

---

## TargetMenu (unified left column)

**Actor menu: one button (2026-11-29).** `TargetMenu/Actor/options/0800_dom_options.json` is a single `papyrus` leaf, **DOM options**, which calls `SkyrimNet_DOM_Menu.TM_OpenWheel(speaker, target)` with `closeWebUI: true`. It opens the DOM hotkey wheel (`Data/Magelight/SkyrimNet_DOM/views/wheel/index.html`) on the overlay's actor, or on All Slaves when the overlay focus is All Slaves. The wheel's title is an actor pulldown in DOM's model: All Slaves / All Trainers, then Slave X / Trainer X cells, and others by name. Each choice has its own root ring (checkpoint-09). SexLab queues the Papyrus call and then hides its overlay, so `TM_OpenWheel` waits up to 3 s for Magelight UI mode to be released before `WheelOpenFor`. The wheel's rings replace the old order / abuse / training / restrain / clothes / management / trainees / services / sack pulldowns (`0800_dom_order.json` … `0880_dom_sack.json`, removed together with their generator `tools/_gen_webui_wheels.py`; see git history). The ring tree is in `checkpoints/2026-11-19-wheel/wheels.md`. The wheel runs the same `TM_*` entry points, so narration and DomObedience gating are unchanged.

The root has `"source": "dom"` and `"requiresPlugin": "SkyrimNet_DOM.esp"`. Non-`sexlab` sources render as a 50% badge in the upper left above the option.

**Order DN (DomObedience):** gated `TM_*` leaves call `SkyrimNet_DOM_Obedience.TryOrder` (native catalog + silent `WillObey(..., do_msg=false)`). Refuse DN: `{slave} refuses {superior}'s command to {action}.` plus `RegisterEvent("Reason to Punish", …)`. Obey DN: `{superior} orders {slave} to {action}.` plus `RegisterObeyCommand`. Group / All Slaves rolls **per slave**. Do **not** call `slave.StartPunishing(..., "rape")` from UI (that path runs `Anim_Sexlab`); use `TM_PunishRapeRecord` + a SexLab scene. **DOM leash is not here**: SkyrimNet_Leashed owns leash UI. Do not call `DOMDo*Menu` / `ShowDOM*` / `OpenMenu()`.

### `TargetMenu/Scene/options/0810_dom_abuse.json` — abuse (mid-scene)

SexLab swaps Actor → Scene catalogs while focus is animating. Scene abuse is speech-only (no punish / upkeeping / comfort sex\|rape):

| Label | Leaf | close |
|-------|------|-------|
| Praise | same live `TM_ListPraiseReasons` cascade | false then true |
| Scold / Insult / Flatter / Threaten / Promise (+ * all) | same as Actor | true |
| comfort care\|guilt\|threat\|insult | `SpeakAsPlayer` / `TM_DoNamed` | true |
| comfort pain | `TM_ListComfortPainActions` → slap face / slap ass / twist nipple / slap breasts / custom → `TM_DoComfortByPain` (`*{speaker} comforts {target} by {painAction}*` TransformDialogue + `StartComfortingWith(..., "pain")`) | false then true |


---

## Main panels

Install under `SKSE/Plugins/SkyrimNet_SexLab/webui/MainPanels/` (this repo overlays into SexLab’s Data path). `"source": "dom"` and `"requiresPlugin": "SkyrimNet_DOM.esp"` on each file.

### DOM Info — `0850_dom_info.json` (`actor_profile`)

`openFunction` `SkyrimNet_DOM_Menu.WebUI_DomInfoOpen` → `SkyrimNet_DOM_InfoPanel.BuildPanelJson(core, events, WebUI_GetFocusActor())` → `WebUI_PushMainPanelData`. SexLab re-runs it on every target change. Same data and role rules as the PrismaUI-for-DOM mod (0.158) `DOMPrismController`:

| Role | Pills | Sections (in order) |
|------|-------|---------------------|
| slave | Status (`GetTrainingStatusName`), Mood | Recommended, Personality (bipolar 12-axis), Training (14 bars, combat ×100/127), Love (6 bars), Events, notes |
| trainer | School (dominant slaver skill + method tip), Mood | as slave + Slaver Skills (unipolar 6-axis) |
| slaver | School, Mood | Recommended, Personality, Slaver Skills, Events, notes |
| free person | — | Personality from `DOMGenerator.GetNPCTraits`, live Events, notes |

Events: the last 3 diary memories (`memory_abuse_*`) plus the last 3 live notifications (`SkyrimNet_DOM_Events.GetNotifications`), oldest → newest, with a relative age and the game date as the tooltip. Notes: virginity (faction rank 0), easy/difficult to train, good trainer, market worth (slaves only), trainee roster or trainer sentence. No target (All Slaves sentinel) → `empty` text.

### DOMSlaveDebug — `0860_dom_slave_debug.json` (`actor_form`)

Listed only while `dom.debug.enabled` is on: MainPanel `eligibilityRules` → SexLab `plugin_config_bool` `["SkyrimNet_DOM", "dom.debug.enabled"]`, checked on every overlay open.

`openFunction` `SkyrimNet_DOM_Menu.WebUI_DomDebugOpen` → `SkyrimNet_DOM_DebugPanel.BuildJson(core, WebUI_GetFocusActor(), main.debug_mode)` → `WebUI_PushMainPanelData`. Any actor with a DOM mind (slave, trainer, slaver); otherwise `empty`. Sections: Status (read-only), Mind training, Sex & skill training (`sex` read-only: DOM averages vaginal/anal/oral), Love / loyal (0–200), Slaver skills, Personality (12 axes), Mood (21 state codes), Timers (`obedient_timer` blank = unchanged), Orders, Arousal & body, Experience, Slaver career, Virginity (0–4), Misc (promise oath, love interest), Punishment (queue read-only, add reason, clear queue).

Save → `WebUI_DomDebugSave(speaker, target, "save", json)` → `SkyrimNet_DOM_DebugPanel.Apply`: only the changed ids, written through `DOM_Mind` / `DOM_Actor` property setters. Order: personality (base first, then `SetHEXACOValue`), stats, punishment queue, mood last (`canChangeMood = true` first). Each write traces `set <id> <old> -> <new>`. SexLab closes the overlay (`closeWebUI: true`); the handler also calls `WebUI_CloseOverlay` if it is still visible. Ignored while debug mode is off.

### Status — `0300_dom_status.json` (`actor_detail`)

Focused actor. Empty/wrong bucket must not happen: slave / trainer / slaver / NPC use the matching [json-keys.md](../docs/reference/json-keys.md) bucket from `Get_Actor_Info` / `FillSlaveFields`.

**Read-only (v1):** name, title, owner, trainer (`is_trainer` + `GetTrainer()` display name — UI field `trainer`, not a new decorator key), standing order (`behaviour` via `slave_behaviours.json`), mood sentence, obedient, `training_mind` / `training_sex`, punishment next/current, restrained / bound / jailed, `orders.*`, arousal triad, gear flags, promise, love/loyal. Personality / feelings / long status text: display strings from `DOMDoStatus` / `DOMDOMood` / `DOMWheelTraits` / `NPCWheelFeelings` **message helpers** (`NPCStatsMessage`, `NPCMoodMessage`, `DOMTraitsMessage`, `NPCFeelingsMessage`) — never `OpenMenu()`.

**Config (old Status wheel):** respectful, silent, fight for me, orgasm allow/deny, task (maid / `DOMDoWork` types 1–6 / jail modes 1–7).

| Control | Leaf |
|---------|------|
| Respectful | `DOMDoBeRespectful` / group `BeRespectful` |
| Silent | `DOMDoBeSilent` / group `BeSilent` |
| Fight | `DOMDoFightForMe` / group `FightForMe` |
| Orgasm / No orgasm | `DOMDoSetOrgasmStatus` / group `FreeOrgasm` / `NoOrgasm` |
| Maid / sweep | `DOMDoCleanTheMess` |
| Work 1–6 | `DOMDoWork(actor, type)` / group `Work` |
| Jail 1–7 | `EnterJailTravel(mode)` (standstill / wait / tied / cuffs back / front / crossed / cuffed) |

Papyrus: `TM_StatusPanelOpen` / `TM_StatusPanelClose` / `TM_StatusApply`.

All Slaves: count summary (`owned`, `nearby`, `on_duty`, `restrained`) plus the same group Status buttons (respectful / silent / fight / orgasm / noorgasm / task). Personality/feelings stay read-only.

### Slaves — `0400_dom_slaves.json` (`data_table`)

All owned slaves via `DOM02.actorAliases` / `GetMaxActorCount()` (not `GetActorCount` / `actorArray` — those lag). Not nearby-only.

v1 columns: Name, Trainer, Standing order, Duty/task, Respectful, Silent, Fight, Orgasm, Restrained/jailed, Next punishment.

Cap at 43 rows (MCM page size). If more aliases exist, set `truncated: true`. Click row → FormID focus → Status (`rowClickMainPanel: status` on this file).

Papyrus: `TM_SlavesPanelOpen` / `TM_SlavesPanelClose`.

Sentinels and roster-click live on this JSON (not a ControlPanel mode file):

```json
"rowClickMainPanel": "status",
"sentinels": [{ "id": "all_slaves", "label": "All Slaves", "mainPanel": "slaves" }]
```

---

## Overlay install path

SexLab loads TargetMenu/MainPanels only from `Data/SKSE/Plugins/SkyrimNet_SexLab/webui/`. This repo authors DOM files there (MO2 overlay). SexLab git does not vendor them. There is no ControlPanel mode JSON and no `catalogRoot` swap.

---

## Papyrus dispatcher (`SkyrimNet_DOM_Menu` on quest `0x800`)

Trace tag: `SkyrimNet_DOM_Menu` (not `SkyrimNet_DOM_Event`).

| Function | Role |
|----------|------|
| `TM_ModeOpened` / `TM_ModeClosed` | Unused traces (ControlPanel modes removed) |
| `TM_StatusPanelOpen` / `TM_StatusPanelClose` | Build `actor_detail` JSON; `WebUI_PushMainPanelData` |
| `TM_SlavesPanelOpen` / `TM_SlavesPanelClose` | Walk aliases; `data_table` JSON |
| `TM_StatusApply(speaker, target, control, value)` | respectful / silent / fight / orgasm / task / `jail:1`–`jail:7`; All Slaves group leaves |
| `OrderNarration(speaker, target, orderDesc)` | Fallback / ungated: `{player} orders {name\|the slaves} to {orderDesc}.` via `DirectNarration`; `RegisterObeyCommand` when target set |
| `GateOrder` / `FinishOrder` / `GateOrderGroup` | DomObedience: `TryOrder` then execute; group rolls per slave; `FinishOrder` only if native missing (`-1`) |
| `SpeakAsPlayer(speaker, target, line)` | `SkyrimNetApi.TransformDialogue` then `RegisterObeyCommand`; no order DN (insult/flatter/threaten/promise/comfort) |
| `TM_DoOrder(speaker, target, eventName, type, flag)` | `DOMDoActionActor`; Promise uses `SpeakAsPlayer`; bags / slavers / slaves group flags |
| `TM_DoFollow(speaker, target, kind, type)` | Legacy one-shot: `distance` / `follow_walk4` start follow; `wait_distance` / `walk4` do not; leftover `cuff` / `uncuff` do not. Overlay cuffing uses `TM_DoRestrain`. No `leash` / `unleash` |
| `TM_DoFollowDistance(speaker, target, distance)` | Order Follow distance buttons: tight/close/short/long → modes 0–3; DN includes distance; no walk-on-four |
| `TM_DoFollowApply(speaker, target, distance, walk4)` | Legacy Follow fields Start (walk 0 walking / 1 crawling) |
| `TM_DoWalkingApply(speaker, target, walkType)` | Walking type pick: `walking` / `four` / `knees` |
| `TM_DoNamed` | Poses, kiss, clothes extras, NPC shower/feed, group event names; `bath_me` / `bath_you` run `SkyrimNet_DOM_Bath.Drive` (blocks until the bath ends); `shower` stops if the slave is busy and leaves the obedience roll to DOM; insult/flatter/threaten/comfort (non-sex) use `SpeakAsPlayer` |
| `TM_DoRestrain(speaker, target, kind, flag)` | tie / furniture `*ByIndex` / gag / plug / blindfold / cuff; group `DOMAllOrderSlaves` event strings |
| `TM_ListRestrainVariants(speaker, target, kind)` | Live furniture names from `restrains/{kind}.json` as `panel: fields` variant select + Start → `TM_DoRestrain` |
| `TM_DoMasturbate(speaker, target, kind)` | pose start / `harder` / `stop` |
| `TM_PunishPanelOpen` / `TM_ListPraiseReasons` / `TM_ListPraiseTypes` | `WebUI_PushCascadeChoices` live lists / fields; punish reasons always include **custom** (`opensText`) and **no reason**; method **rape** expands scene options |
| `TM_DoPunish(speaker, target, reason, type)` / `TM_DoPraise` | Non-rape `StartPunishing` / `StartPraising`; **no reason** uses `StartPunishingByIndex(..., 0, …)` for pain; rejects `type=rape` |
| `TM_PunishRapeRecord(speaker, target, reason)` | Mind-only rape record (no `Anim_Sexlab`); JS then fires SexLab `StartScene_Nonconsensual_*` |
| `TM_DoPunishEx` / `TM_PunishRapeRecordEx` / `TM_DoPraiseEx(…, customMsg)` | Bodies of the three above (which pass `""`). DOM wheel reason ring: a non-empty `customMsg` replaces the reason in the narration only (`ReasonNarration`: `X punishes Y: "…"`, cropped to `CUSTOM_MAX` 150 with `..`) |
| `TM_DoScold(speaker, target, reason, customMsg)` | DOM wheel reason ring: `DOM_Actor.StartScolding(speaker, reason)` (punishment-reason names; `no reason` → `""`), PAH fallback `DOMDoScold`; ungated |
| `TM_DoTrainer` / `TM_ListSackOptions` / `TM_DoSack` | trainer hub / sack by slave bag state |
| Sex / rape / comfort sex\|rape | Training consensual sex → `WebUI_StartScene_Consensual_*` (gated); comfort sex/rape → `WebUI_StartScene_Comfort_*` (transform + mind, no DOM `Anim_Sexlab`); rape / SexLab root `0110_sex` → SexLab Actions (ungated). Scene Creator carries `_source` (`dom`\|`sexlab`) |

SexLab natives: `WebUI_PushMainPanelData`, `WebUI_PushCascadeChoices`, `WebUI_GetFocusActor`, `WebUI_GetFocusKind`. Cascade JSON uses `ObjectToLowerCaseKeyJson` (string pool remaps `name`/`label`/`options`). Field schema: `fieldId` / `caption` / `choices` / choice `val`+`caption` (+ `opensText`). MainPanel JSON also uses `ObjectToLowerCaseKeyJson`.

---

## Payload envelopes (SexLab host)

Do not mix table and detail in one object.

`data_table`:

```json
{ "panel": "data_table", "id": "slaves", "columns": [], "rows": [], "truncated": false }
```

`actor_detail`:

```json
{ "panel": "actor_detail", "id": "status", "fields": [], "controls": [] }
```

Row: `{ "formId": 123, "cells": ["Name", ...] }`. Field: `{ "id", "label", "value" }`. Control: `{ "id", "label", "widget": "toggle"|"select"|"button", "value", "options": [] }`.

---

## Direct hotkeys (map onto TargetMenu / Status; do not call wheels)

| Hotkey default | Maps to |
|----------------|---------|
| Inventory (O) | order → inventory |
| Praise / scold | abuse |
| Bag in/out | order bag |
| Abduction (H) | services |
| Follow / follow-all | order |
| Diary | out of overlay UI (native `DOMOpenDiary`) |
| Status / mood / traits / feels | Status panel display |
| Fixme (K) | out of overlay UI |

Out of overlay UI: `moveKey` bone tooling, debug test-pose, diary as a panel. Sack is a wheel ring (crosshair on a `DOM_BurlapSack`).

---

## Do not

- Edit Diary of Mine / PAH sources
- Add a second UI view (DOM uses SexLab's Magelight view)
- YAML parser for overlay catalogs
- Duplicate SexLab DD bondage / SexLab leash / outfit StorageUtil
- DOM leash UI (SkyrimNet_Leashed owns leash rows)
- Claim VR parity
- Commit unless asked
