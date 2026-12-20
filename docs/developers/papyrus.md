# Developer guide (Papyrus)

How SkyrimNet_DOM bridges Diary of Mine to SkyrimNet. For YAML/prompt editing, see [../authors/actions.md](../authors/actions.md) and [../authors/prompts.md](../authors/prompts.md). Overview: [../players/overview.md](../players/overview.md).

Also: [../authors/events.md](../authors/events.md) · [../authors/punishment.md](../authors/punishment.md) · [../authors/content.md](../authors/content.md). Contracts: [../reference/papyrus-rules.md](../reference/papyrus-rules.md), [../reference/json-keys.md](../reference/json-keys.md), [../reference/protocol-tokens.md](../reference/protocol-tokens.md).

## Role

Bridge **Diary of Mine** ↔ **SkyrimNet**, with sex/punish scenes going through **SkyrimNet_SexLab**. Do **not** modify Diary of Mine scripts — call `DOM_Keys` / `DOM_API` / `DOM_Actor` only.

## Key paths

| Path | Role |
|------|------|
| `SKSE_Source/` | `SkyrimNet_DOM.dll` (DomObedience natives); CMake `--preset release` |
| `Scripts/Source/` | Edit Papyrus (`.psc`) here |
| `Scripts/` | Compiled `.pex` output |
| `Headers/` | Import headers for Caprica / project |
| `skyrimse.ppj` | Papyrus project (imports + compile) |
| `SKSE/Plugins/SkyrimNet/external/goodprovider.dom/` | Beta 25 content plugin (actions + prompts + dialogue_actions; `manifest.json`) |
| `SKSE/Plugins/SkyrimNet/config/plugins/SkyrimNet_DOM/` | Settings schema (`Plugin_SkyrimNet_DOM`, `dom.events.*`) |
| `SKSE/Plugins/SkyrimNet_SexLab/webui/` | Overlay TargetMenu: Actor **DOM options** (`0800_dom_options.json` → `TM_OpenWheel`, opens the DOM wheel) and Scene `0810_dom_abuse.json` + **DOM Info** MainPanel `MainPanels/0850_dom_info.json` (deploys into SexLab’s webui folder) |
| `manifest/DOM.md` | WebUI interaction contract (TargetMenu leaves, panels, All Slaves) |

## Script map

| Script | Responsibility |
|--------|----------------|
| `SkyrimNet_DOM_Main` | Init / Setup; load punishment indexes + `punishment_reason.json`; register decorators; kick Actions/Events Setup; `ApplyPluginConfig` / `OnPluginConfigSaved` |
| `SkyrimNet_DOM_Events` | DOM → Direct Narration / `RegisterEvent` / short-lived events; SexLab anim start/end hooks; Ext2 gated by `dom.events.ext2`; honors `ShouldSkipEventNarration` — see [../authors/events.md](../authors/events.md) |
| `SkyrimNet_DOM_Actions` | YAML-callable executes: scenes, masturbate, dress/undress, `Wash_Execute` (self-wash or `SkyrimNet_DOM_Bath.Drive`), `DOMOrder_Execute` (gated DOM_Keys wrapper), `WebUI_StartScene_*` (TargetMenu consensual gate), `AddPunishmentReason`. `GateSlave` ignores `sex` and `masturbate` orders while `IsRunningAway` is true |
| `SkyrimNet_DOM_Obedience` | Hidden: `TryOrder` / `TryOrderSexCast` / `ShouldSkipEventNarration`; rolls `DOM_Mind.WillObey(..., do_msg=false)` and emits refuse/obey DN or sex `RegisterEvent`. `narrate=false` (LLM-chosen orders, via `GateSlave`) skips the obey DN; adding a parameter means recompiling every caller, including `SkyrimNet_DOM_Menu`. `FillObedience` / `RefusePercent` estimate refusal odds for `dom_get_actor_info` without side effects; `PassDomRoll` arms DOM's obedient timer so LLM orders survive DOM's own roll |
| `SkyrimNet_DOM_Bath` | Hidden: `Drive` runs a partnered bath for the TargetMenu, holding each of the three stages until the speech queue is empty; `FollowDomBath` narrates a bath DOM is running; `CanSelfWash` and `NarrateSelfWash` serve the slave washing themselves. Stage text is in `StageText`. `IsDriven` is true for the whole of a `Drive` bath, and `TryOrder` ignores orders while it is. `WornGear` / `RestoreGear` redress the player; `StandUp` ends the NPCs' last idle |
| `SkyrimNet_DOM_Native` | Hidden natives implemented by `SkyrimNet_DOM.dll` (kind catalog, skip table, narration strings, gestures, `PunishDecisionSetFaction` / `PunishDecisionSetEnabled` / `PunishFollowupSetEnabled` / `PunishFollowupArm`) |
| `SkyrimNet_DOM_API` | Shared helpers (`GetSlave`, `AddPunishmentReason`, scene wrappers, tracing) |
| `SkyrimNet_DOM_Decorators` | Registers `dom_get_actor_info` (thin / slaver / slave buckets) — [../reference/json-keys.md](../reference/json-keys.md) |
| `SkyrimNet_DOM_Menu` | SexLab overlay dispatcher on quest `0x800`: DOM Info view (`WebUI_DomInfoOpen` → `SkyrimNet_DOM_InfoPanel.BuildPanelJson` → `WebUI_PushMainPanelData`), live punish/praise (`WebUI_PushCascadeChoices`), Scene comfort-by-pain (`TM_ListComfortPainActions` / `TM_DoComfortByPain`), `TM_StatusApply`, `TM_DoNamed`/`TM_DoOrder`/`TM_DoFollow`/`TM_DoFollowDistance`/`TM_DoFollowApply`/`TM_DoWalkingApply`/`TM_DoRestrain`/`TM_DoMasturbate`/`TM_DoTrainer`/`TM_DoSack`. Training **sex** is DOM `WebUI_StartScene_*` (gated); **rape** is SexLab `scene_start` (ungated). Abuse **comfort sex/rape** use `WebUI_StartScene_Comfort_*` (transform + mind, no DOM `Anim_Sexlab`). Abuse **punish** is live `panel: fields` via `TM_PunishPanelOpen` (custom/`no reason`; method **rape** → `TM_PunishRapeRecord` + SexLab scene, no `Anim_Sexlab`; other methods → `TM_DoPunish`). Order **follow** is distance buttons with live label (`follow` / `follow: short`, modes 0–3). Order **walking** is `panel: fields` with `applyOnChange`. Abuse insult/flatter/threaten/promise/non-sex comfort use `TransformDialogue`. Furniture restrain variants are `TM_ListRestrainVariants` → `panel: fields`. Gated `TM_*` leaves use `GateOrder` / `TryOrder`; ungated / missing DLL fall back to `OrderNarration`. Trace tag `SkyrimNet_DOM_Menu`. Contract: [../../manifest/DOM.md](../../manifest/DOM.md). Also hosts the DOM hotkey wheel's events. Page payloads are `close | list | sel|<formId>|<role> | run | rung`. `WheelSelect` answers `domWheelRetarget`. `wheel_open_scope` (`slaves` / `trainers`) reaches `GateOrderGroup` through `WheelGroupScope()`, and the All Trainers path is `TrainersGroupOrder` / `TM_TrainersAll`. |
| `SkyrimNet_DOM_Wheel` | Hidden globals for the wheel page: `ResolveRole`, `BuildOpenJson(menu, target, ref, role, withActors)` (adds `sel`, `actors` [{id,name,s,t,d}], `state.hired`), `BuildListJson` and `Dispatch` (op `trainersall`). Ring tree: `checkpoints/2026-11-19-wheel/wheels.md`. |
| `SkyrimNet_DOM_DebugPanel` | Hidden globals for the **DOMSlaveDebug** view (debug mode only): `BuildJson(core, actor, enabled)` → SexLab `actor_form` payload; `Apply(core, actor, json)` writes the changed ids through `DOM_Mind` / `DOM_Actor` setters and returns the count. Built from a field table: keep the ids in `BuildJson` and `Apply` matched. Opened by `SkyrimNet_DOM_Menu.WebUI_DomDebugOpen`, saved by `WebUI_DomDebugSave`. Contract: [../../manifest/DOM.md](../../manifest/DOM.md). |
| `SkyrimNet_DOM_InfoPanel` | Hidden globals: `BuildPanelJson(core, events, actor)` → SexLab `actor_profile` payload for the **DOM Info** view (port of the PrismaUI-for-DOM mod's `DOMPrismController` BuildStats / BuildAdditionalInfo / BuildDiaryNotif; live events from `SkyrimNet_DOM_Events.GetNotifications`) |
| `SkyrimNet_DOM_PlayerRef` | Load-game refresh |

Legacy `Register_Actions()` from `actions.json` is commented out — SkyrimNet loads YAML from `external/goodprovider.dom/actions/`.

## Punishment pipeline

Full checklist: [../authors/punishment.md](../authors/punishment.md).

1. DOM’s `PunishmentReasons.json` (StorageUtilData) → numeric indexes
2. `SKSE/Plugins/SkyrimNet_DOM/punishment_reason.json` → LLM-facing names / aliases → those indexes
3. Slave line → `SkyrimNet_DOM.dll` `PunishDecision` (decision template `dom/slave_misbehaved`) → ModEvent `SkyrimNet_DOM_PunishReason` → `Events.OnPunishReasonDecision` → `SkyrimNet_DOM_API.AddPunishmentReason` → `RegisterEvent("Reason to Punish", …)`. `Events.Register_PunishDecision` pushes `DOMPlayerSlaveFaction`; `ApplyPunishDecisionConfig` pushes `dom.events.punish_decision` and `dom.events.punish_followup`.
4. `DOMOnPunished` → `Events.OnPunished` → `PunishFollowupArm` → the slave's next spoken line (30 s) → decision `dom/slave_punish_response` → ModEvent `SkyrimNet_DOM_PunishResponse` → `Events.OnPunishResponse`: `defiant` → `AddPunishmentReason` (same reason); `learned` → `punish_praise_map.json` → `PraiseIndex` → `DOM_Mind.SetNextPraiseReasonSilent`.
4. Injury Engine torture: `Injury_Engine_Torture(Form attacker, Form victim, String source, Int hits, String cause)` → `Events.OnInjuryTorture`. The first hit runs `StartPunishingByIndex(.., 0, "pain")` and `StartTortureReason`, which uses `TakePanelReason`, then `OpenPunishReasons`, then `Menu.OpenTortureReasonList` (SexLab `Choice_Open`) or a random reason, then `ApplyTortureReason`. Every hit runs `mind.HandlePunishmentOnHit`. The list's pick runs `Menu.TM_DoTortureReason(speaker, reason, slaveId)`.
5. Healing Hands: `Injury_Engine_HealStart(Form caster, Form target, Int source)` → `Events.OnInjuryHealStart` (source 1 = spell, caster has `0x04D3F2` equipped). Shocked slave (`mind.mood == "shock"`) → `ComfortCareNoHug`. Otherwise the player with `dom.praise.heal_choose_reason` gets `Menu.OpenHealPraiseList` (SexLab `Choice_Open`, reasons from `PraiseReasonList` + custom). The pick runs `Menu.TM_DoHealPraise(speaker, slaveId, reason)`, and Close gives no praise. Everyone else: `StartPraising(caster, DefaultPraiseReason(mind), "tell")` ("being a good slave" / "being a good slaver"; also used for a blank custom).
6. SexLab Aid: `SkyrimNet_SexLab_AidStart` (sender = target, strArg `"<spell|potion>|<caster FormID signed decimal>"`, numArg = health) → `Events.OnSexLabAidStart` → the same `HealSlave` routing, any caster, no Healing Hands check. SexLab sends it once per health Aid on another actor (`Aid::Apply`, `Aid::StartChannel`).

## SexLab bridge / arousal

- YAML order/pose/chore executes call `SkyrimNet_DOM_Actions.DOMOrder_Execute` (DomObedience then `DOM_Keys`). YAML sex/punish/masturbate still call `SkyrimNet_DOM_Actions` scene helpers, which forward into **SkyrimNet_SexLab**. Social Be_/praise/insult stay on `DOM_Keys`.
- Watch the [8-parameter](../authors/actions.md) limit (`style` dropped on some signatures).
- DOM owns arousal; SLSO and other arousal mods do not drive DOM’s arousal factor ([../players/overview.md](../players/overview.md)).
- Anim start/end + orgasm notification routing: [../authors/events.md](../authors/events.md).
- Live masturbate threads: `GetThreads` walks `DOM02.actorAliases` / `GetMaxActorCount` (`GetActorCount` / `actorArray` lag until after Mind `AfterAssign`). `StartScene_masturbate` / `StopScene_Masturbate` call `SaveThreadsJson` so paused SexLab `0050` does not keep a stale dump. On SexLab 0.36.5+ that is a shim kept for DOM: `Scene_Manager.SaveThreadsJson` → `PushDomThreads` → native `Threads_SetDom`, and SexLab's C++ writes `sexlab_get_threads` / `threads.json`. Keep calling `SaveThreadsJson` (works on older SexLab too).
- Build: DOM compiles against `SkyrimNet_SexLab\Scripts\Source`, so `skyrimse.ppj` also imports SexLab `Headers_Source` and `Headers_Source\LoversLedger` (stubs those scripts reference). See [KNOWLEDGEBASE.md](../../KNOWLEDGEBASE.md).
- Overlay live lists: SexLab native `WebUI_PushCascadeChoices` + `index.html` `setCascadeChoices`. Rebuild the SexLab SKSE plugin if that native is missing; without it punish/praise stay empty after the opener click. Do not bake `punishment_reason.json` into overlay catalogs.

## Paused actor JSON

DN paths call `SaveActorInfo`, writing `SKSE/Plugins/SkyrimNet_DOM/actors/<DisplayName>.json` for paused-prompt fallback. Live prompts use `dom_get_actor_info` — see [../authors/prompts.md](../authors/prompts.md) and [../authors/events.md](../authors/events.md).

## When YAML is not enough

1. Add or change a Papyrus function on `SkyrimNet_DOM_Actions` (or API helper)
2. Recompile via `skyrimse.ppj` (or Caprica with the same imports)
3. Point YAML `scriptName` / `executionFunctionName` / `parameterMapping` at the new signature
4. Keep Headers in sync if you maintain stripped headers for Caprica

Parameter names and counts in YAML must match Papyrus exactly.

## Conventions

Do not restate contracts here — see [../reference/papyrus-rules.md](../reference/papyrus-rules.md), [../reference/json-keys.md](../reference/json-keys.md), [../reference/protocol-tokens.md](../reference/protocol-tokens.md).

## Compile / tools

- Project compile: `skyrimse.ppj` / Cursor task **`compile: pyro`** when available
- SKSE plugin: `SKSE_Source` CMake `--preset release` from a VS 2022 x64 Developer Prompt (vcpkg CommonLibSSE-NG; copies `SkyrimNet_DOM.dll` to `SKSE/Plugins/`)
- Caprica / Champollion under game `tools/` (see [AGENTS.md](../../AGENTS.md))
- Always include commented lines when citing line numbers

## Dependencies in code

Setup fails without Diary of Mine. Actions/Events bind to `SkyrimNet_SexLab.esp` for scene manager / SexLab hooks. OStim / UDNG are soft checks where present.
