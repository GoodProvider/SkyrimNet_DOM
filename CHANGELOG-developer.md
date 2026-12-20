https://github.com/GoodProvider/SkyrimNet_DOM/releases/tag/0.3.0

Requires SkyrimNet 0.25.0 (Beta 25) or later, SkyrimNet_SexLab 0.37.2 or later and Magelight UI 0.30.1 or later.

## Unreleased
### Punishment judge recovers after the provider runs out of credit (issue #2, checkpoints/2026-12-12-unverified)
- `SKSE_Source/src/Punish/PunishDecision.cpp`: `no_decisions_route` starts a 120 s back-off (`g_noRouteUntil`, `kNoRouteBackoffSeconds`) instead of latching off until the next load. The warning carries SkyrimNet's own `message`; one line when decisions answer again.
- `SKSE_Source/CMakeLists.txt`: the DLL version comes from the root `Makefile` `VERSION` (it still said 0.2.0). Rebuild the DLL after a version bump.
### Owner title from conversation, no stock insult (checkpoints/2026-12-06-owner-title)
- `0551_dom_instructions.prompt`: the address tiers use `dom_title_hint` (the title the owner named in conversation, else `owner_address.title`); the `rarely` tier no longer prints `owner_address.bad_name` (it made every unaccepted-owner line say "bastard"); `addr_level`, `dom_mood` and `dom_level` are compared through `lower()` (`obedience.mood` arrived as `Angry`, which dropped the mood line).
- `decisions/dom/slave_misbehaved.prompt`: `being_disrespectful` uses the demanded title, not a fixed Master/Mistress; a respectful title other than Master/Mistress is never disrespect on its own.
- `docs/authors/punishment.md`, `docs/authors/prompts.md`, `KNOWLEDGEBASE.md`.
### Provisional torture reason never a DOM correcting reason (checkpoints/2026-11-19-wheel checkpoint-21)
- `SkyrimNet_DOM_API.psc`: `IsCorrectingReasonIndex` (2, 10, 15, 16, 20, 22, 25, 30, 32: `DOM_Actor.CorrectBehaviour` orders, run on every hit with `whipping_reason`), `ProvisionalTortureReason` (random open non-correcting reason, else "being a bad slave").
- `SkyrimNet_DOM_Events.StartTortureReason`: the provisional reason on the ring path comes from `ProvisionalTortureReason`. "random" picks and the no-ring path keep `RandomOpenReason`.
- SkyrimNet_SexLab `SexLab_Sexual_Activities_One.yaml`: `is_in_faction currentActor DOMActionMasturbating == false`.
### Wheel: reason ring waits out another view's UI mode (checkpoints/2026-11-19-wheel checkpoint-20)
- `SkyrimNet_DOM_Menu.WheelOpenReason`: when `WheelOpenFor` is refused while another Magelight view holds UI mode (SkyrimNet chat took it 0.1 s before the heal ring asked), keep `wheel_reason_mode` claimed, wait up to 60 s (`tries` < 600 × 0.1 s) and retry; stop on slave dead / unloaded, a refusal with UI mode free, or timeout (then the old list). DOM.log: `UI mode taken by view N, waiting`, `waited= attempts= ok=`.
### Punishment reason in Injury Engine's torture narration
- `SkyrimNet_DOM_API.psc`: `KEY_IE_REASON*`, `SetNarrationReason`, `NarrationReasonPending`, `NarrationReasonNone`, `TouchNarrationReason`, `ClearNarrationReason`, `TortureReasonSentence` (names only, no pronouns). `ApplyTortureReason` sets the sentence before its `dom_torture_punish` event; `EndStalePainPunishment` clears it.
- `SkyrimNet_DOM_Events.psc`: `ScanCaptureAliases` sets `injury_engine.narration_reason_expected` (now + 5 s) on each slave when Injury_Engine.esp is loaded; `OnInjuryTorture` sends `NarrationReasonNone` when the batch is not a punishment, clears the old reason on a fresh punishment and refreshes it on every later batch; `StartTortureReason` holds Injury Engine's start line for the player's reason list (`NarrationReasonPending`, 30 s, provisional random reason).
- Needs Injury_Engine with the narration reason contract (`Injury_Engine_Main.ReasonFor` / `ReasonHeld`); older Injury_Engine ignores the keys.
### Cuddle comfort (checkpoints/2026-11-28-cuddle-comfort)
- `SkyrimNet_DOM_Events.psc`: `IsComfortScene` (SexLab `Scene.intent` contains cuddl / comfort / affection / hug, else animation tags cuddling / cuddle / hug via `AnimDb_CsvHasTag`), `ComfortSceneSlaves` (comforter = player, else the first non-slave; `ComfortCareNoHug` per slave, once per tid via StorageUtil `skyrimnet_dom.cuddle_tid`). Called from `SexLab_AnimationStart` and the new `OnSexLabAnimationChanged` (`SkyrimNet_SexLab_AnimationChanged`). `SexLab_AnimationEnd` clears the tid. `OnComforted` says "comforts X by cuddling" when `skyrimnet_dom.comfort_how == "cuddle"`.
- `SkyrimNet_DOM_Main.psc`: `cuddle_comfort` from `dom.comfort.cuddle` (manifest bool, default on, category Praise).
### Wheel: promote / demote slave trainer
- `SkyrimNet_DOM_Menu.TM_DoTrainer`: kinds `promote` / `demote` call `DOM_Actor.PromoteToSlaveMaster` / `DemoteFromSlaveMaster` (slaves only; DOM's dialogue fragment `DOMThugSlavePromote` is the only other caller).
- `SkyrimNet_DOM_Wheel` state JSON: `isTrainer` (`DOM_Actor.is_trainer`).
- Wheel `status` ring R7 `Trainer: ON/OFF`; `r_trainer` R6 `Demote trainer` when not a hired slaver.
- `r_trainer` root: R1 `Add trainee` (list `nontrainees`) and R2 `Remove trainee` (list `trainees`, kind `unload_one`), moved from `management` R2/R3. A slave trainer (`!state.hired`) gets only L4 Management, L5 Trainees, R1, R2, R6; Praise / Comfort leave the hired root (still on `npc_status`). `TM_DoTrainer unload_one` orderDesc `remove a trainee`.
- `Headers_Source/DOM/DOM_Actor.psc` (stub): `PromoteToSlaveMaster()`, `DemoteFromSlaveMaster()`.
### Wheel: reason-ring queue and Untie gear ring (checkpoints/2026-11-19-wheel checkpoint-15/16)
- `SkyrimNet_DOM_Menu.psc`: `WheelOpenReason` queues a busy rape / torture / heal open (`WheelEnqueueReason`, cap `WHEEL_Q_MAX` 6, duplicates skipped) and returns true, so no fallback list opens; `panel` keeps `Punish_Reopen`. `WheelDequeueReason` opens the oldest entry still loaded, alive and under 60 s, from `WheelClose` (non-pick closes) and after `Dispatch` (picks). `WheelQueueClear` in `WheelSetup`. DOM.log: `queued` / `dequeued`.
- `SkyrimNet_DOM_Menu.psc`: `UntieGear` (CSV `tie,gag,blind,cuffs,plugA,plugV` from `is_restrained` / `IsTied`, `has_mouth_gag`, `has_blindfold`, `IsCuffed`, `has_plug_*` plus `DOM_ZAZ.GetEquipped{Gag,Blindfold,Cuffs}`), `TM_DoUntieItems` (`ExitTieUpIfTied`, `ExitGagged`, `ExitBlindfolded`, `ExitCuffed` + `RemoveCuffs`, `ExitPlugged`; each step re-checks the item; one narration "have the gag and the blindfold removed"). `TM_DoRestrainEx untie` calls it with the flag CSV (`""` = all).
- `SkyrimNet_DOM_Wheel.psc` state JSON: `gear` array.
- `views/wheel/index.html`: `gearOf`, `untieItem` (1 item → `restrain|untie|<id>`, more → `untie` ring), `setterUntie` (toggles, hub `▶ Remove` → `restrain|untie|<csv>`). Used by the slave root R6, order L5 and restrain L7. `gearOf` matches ids ignoring case (`GEAR_ID`): `StringUtil.Split` pieces arrive pool-recased (`Gag`, `Cuffs`) and were dropped, leaving only `tie` (checkpoint-18). `setterUntie` hub label lists `restraints` when Cuffs is on but Restraints is off (display only).
- `TM_DoUntieItems`: `cuffs` on a `da.IsTied()` slave adds `tie`. Otherwise DOM's tied loop calls `EnterWait`, and `SetPrevPoseState` → `Anim_IdleReset` → `Anim_BoundStartBack` re-equips `Wrist Rope` (KNOWLEDGEBASE). Traces `body=` (worn slot 32) before and after, plus `late left= body= cuffs=` 8 s after the narration (checkpoint-19).
- `Headers_Source/DOM/DOM_Actor.psc` (stub): `ExitTieUpIfTied`, `ExitGagged`, `ExitBlindfolded`, `ExitCuffed`, `RemoveCuffs`, `ExitPlugged`, `IsCuffed`. `DOM_ZAZ.psc` (stub): `GetEquippedCuffs`, `GetEquippedGag`, `GetEquippedBlindfold`.
### Wheel: reason picks and Remove trainee fix (checkpoints/2026-11-19-wheel checkpoint-13)
- `views/wheel/index.html`: `listKey` (lowercased `id|arg`) for `needList`, `domWheelList` and `afterReason`. Fixes Remove trainee's endless "loading..." (pool recased the reply id `trainees` → `Trainees`). Pick mode: open JSON `start {ring:"reason", kind, mode, title}` makes `resetRoot` open on the `reason` ring with `pick: true` (no pulldown, Back / Esc closes). The list is requested with arg `pick`. A pick sends `reason|mode|reason|custom`, and with a custom text B runs it alone.
- `SkyrimNet_DOM_Menu.psc`:
  - `WheelOpenFor` returns Bool and takes `startJson`
  - new `WheelOpenReason(slave, mode, title)` (modes `rape` / `torture` / `heal` / `panel`, waits ≤ 3 s for Magelight UI mode), `wheel_reason_mode`, `WheelReady`, `PUNISH_REASON_PICK_EVENT`, `OnPunishReasonPick`
  - `OpenRapeReasonList` / `OpenTortureReasonList` / `OpenHealPraiseList` try the wheel first and keep `Choice_Open` as the fallback
  - `WheelClose` reopens the SexLab Punish panel (`Punish_Reopen("")`) when a panel pick closes without a pick
  - `OnDomWheelPick list` logs `list <id> len=` to SkyrimNet_DOM.log
- `SkyrimNet_DOM_Wheel.psc`: `Dispatch` op `reason` (custom text replaces the reason) → `TM_DoRapeReason` / `TM_DoTortureReason` / `TM_DoHealPraise` / `SkyrimNet_DOM_API.PanelReasonPicked`. `BuildListJson punish_reasons` arg `pick` adds `random` first.
- `SkyrimNet_DOM_API.psc`:
  - `PanelPunishReasons` calls `SkyrimNet_SexLab_OrgasmEngine.SetReasonPicker(slave, "SkyrimNet_DOM_PunishReasonPick")` when `WheelReady()`
  - new `PanelReasonPicked(slave, reason, customText)` (random → `RandomOpenReason`, panel text via `ReasonClause`, recorded in `KEY_PANEL_TEXT` / `KEY_PANEL_NAME` for `PanelPunished`) → `SkyrimNet_SexLab_WebUI.Punish_Reopen(text)`
- Needs SkyrimNet_SexLab with `SetReasonPicker` / `Punish_Reopen`.
### Wheel reason picks: stray clicks, duplicates, DOM placeholder reasons (checkpoint-14)
- `views/wheel/index.html`: `freshClick` ignores `#slots` / `#hub` / `#veil` / `contextmenu` clicks for `OPEN_GRACE_MS` (400) after `domWheelOpen` (`openedAt`). In pick mode (`ctx.start`, one-entry stack) a `#veil` click does nothing. The keydown handler treats a hidden `#wrap` as closed (`runParts` keeps `ctx`).
- `SkyrimNet_DOM_Menu.WheelOpenReason`: claims `wheel_reason_mode` / new `wheel_reason_slave` before the wait loop. A repeat for the same slave and mode logs `duplicate` and returns true (no fallback list). Cleared in `WheelClose`, on a failed open and in `WheelSetup`.
- SkyrimNet_SexLab Punish panel: the reason pulldown stays; only its custom entry calls `onPunishReasonPick` for a `reasonPicker` actor (SexLab `index.html` `punishRenderReason`; `punishRenderReasonButton` removed). DOM side unchanged.
- DOM `PunishmentReasons.json` names index 20 `undefined020` (DOM code: "refusing to masturbate"):
  - `SKSE/Plugins/SkyrimNet_DOM/punishment_reason.json`: index 20 alias `undefined020` (description for `ReasonClause`)
  - `SkyrimNet_DOM_Main`: `punishment_index_to_label` (JIntMap, filled by `Load_Punishment_Reasons`), `Get_Punishment_Label(name)`
  - `SkyrimNet_DOM_API`: `ReasonLabel(reason)`; `OpenPunishReasons` skips unnamed placeholders; panel / torture / rape fallback text, `whipping_reason_name` and `current_punishment_reason_name` use the label (the index and the value sent to DOM stay DOM's)
  - `SkyrimNet_DOM_Wheel.BuildListJson punish_reasons`: value DOM's name, label `ReasonLabel`; `SkyrimNet_DOM_Menu.PraiseReasonList` skips `undefined*`
### Wheel reason ring and method ring (z-plan 2026-11-30)
- `Magelight/SkyrimNet_DOM/views/wheel/index.html`: Scold / Punish / Praise (slave root, Abuse, trainer and NPC rings) open the new `reason` ring (reasons around, hub = custom message dialog `#dlg`), then the `method` ring (T `reason: …` goes back). The last pick runs; the `setterPunish` / `setterPraise` Start rings are gone. Payloads `scold|reason|custom`, `punish|reason|type|custom`, `praise|reason|type|custom`. Group All scold / All praise unchanged.
- `SkyrimNet_DOM_Wheel.Dispatch`: op `scold`; `punish` / `praise` pass the custom message.
- `SkyrimNet_DOM_Menu.psc`: `TM_DoPunishEx`, `TM_PunishRapeRecordEx`, `TM_DoPraiseEx` (old signatures wrap them with `""`), new `TM_DoScold`, `ReasonNarration`, `CropText`, `CUSTOM_MAX` (150).
- `Headers_Source/DOM/DOM_Actor.psc` (stub): `StartScolding(Actor, string reason = "")`.
### DOM hotkey wheel (checkpoints/2026-11-19-wheel)
- New Magelight mod `Magelight/SkyrimNet_DOM/` (`manifest.json`: view `wheel`, layer popup, fullscreen, `gamepad: true`, VR head placement, minHost 1.6.0; `views/wheel/index.html`: ring tree, F12 slot geometry, setter rings for Punish / Praise / restrain Variant / Sex, pickers). `Makefile` packs `Magelight`. `skyrimse.ppj` imports `Magelight UI\Source\Scripts`.
- Settings manifest: `dom.wheel.enabled` (bool, on), `dom.wheel.key` (`hotkey`, VK 220), `dom.wheel.key_shift` (bool, on), category Wheel. `SkyrimNet_DOM_Main.ApplyPluginConfig` calls `SkyrimNet_DOM_Menu.WheelSetup`.
- `SkyrimNet_DOM_Menu.psc`: `WheelSetup` (Magelight `RegisterMod` / `FindView` / `CreateView` fallback, `RegisterListener domWheelPick`, `RegisterForKey` via `VkToDxScanCode`), `OnKeyDown` (Shift via `Input.IsKeyPressed(42/54)`), `OnDomWheelPick` (`close` / `list|id|arg` / `run|op|...` / `rung|op|...`), `OnDomWheelUIModeExited`. `WheelBeginDispatch` / `WheelEndDispatch`: `FocusActor` / `FocusKind` / `IsAllSlaves` follow the wheel target, not the SexLab overlay focus, while it dispatches.
- New `Scripts/Source/SkyrimNet_DOM_Wheel.psc`: `BuildOpenJson` (kind slave / trainer / slaver / npc / sack / group, plus label state), `BuildListJson` (punish / praise reasons and types, restrain variants, actors, slaves, trainees), `Dispatch` onto `TM_*`, DOM_Keys direct calls (`DomDirect`), SexLab `TM_Hug` / `TM_CleanCum`, overlay hand-off (`SkyrimNet_SexLab_Menu.ProcessHotkey`), `StartSex` (TryOrder kind sex for DOM slaves, then `SkyrimNet_SexLab_Actions.StartScene_*`).
- `Headers_Source/DOM/DOM_Keys.psc` (stub): `DOMDoOpenDiary`, `DOMDoStatus`, `DOMDoFixMe`, `DOMDoDismiss`, `DOMDoRecruit`, `DOMActorAbduction`, `DOMRansomManage`, `DOMDoChoke`, `DOMDoAllowOrgasm`, `DOMSetExample`, `DOMDoNPCTraitsVerbose`, `DOMDoNPCFeelingsVerbose`, `DOMDOMood`, `DOMDoRemovePlug`.
### One-line narration for menu orders (wheel and overlay)
- `SkyrimNet_DOM_Obedience.TryOrder` (narrate path): the DN is now `{superior} orders {slave} to {action}. {slave} obeys.` and arms `ArmReacted` (15 s, `REACTED_MS`). New `TryOrderQuiet` for group orders (roll, refusal reason, obey_command, no DN).
- `SkyrimNet_DOM_Menu.GateOrderGroup`: one combined DN `{speaker} orders {his/her} slaves to {desc}. Mary obeys. Sue refuses.` (`GroupNarration`, `GroupOrderDesc`, `JoinNames`, `Possessive` from the actor's sex). Masturbate (mode 2) with no refusal is a `RegisterEvent`. `TM_MaidAllGated` / `TM_JailAllGated` go through `GroupTask` (combined DN). Group events DOM narrates itself (`DomNarratesGroupEvent`: Praise, Scold, Insult, Flatter, Threaten, Promise, Strip, StripAll) get no menu DN.
- `TM_StatusApply`: the DN names the toggle direction ("stop acting respectful", "speak freely again", ...).
- `OrderNarration` arms `ArmReacted` for its target.
- `TM_DoNamedGroup(speaker, keys, fn, type = "")`: new group rows shower, look, turn, come, drink (potion / alcohol), mark, brand, wearall, gag, blindfold, gagblind, ungag, unblindfold, ungagblind (DOM group events `Shower`, `LookAtMe`, ..., `RemoveGagAndBlindfold`) and comfort (per-slave `StartComfortingWith`; DOM has no group comfort). `OrderEventKind` maps the new events and the group pose events (`DoChair` ... `DoPussyPresentation`).
- `TM_DoRestrainEx(speaker, target, kind, flag, doGag, doBlind)`: `TM_DoRestrain` keeps its overlay signature and passes `false, false`.
### Echo guard decorator
- New `SKSE_Source/src/Obedience/ReactedDecorator.cpp`: registers `dom_slave_just_reacted(actor)` (SkyrimNet PublicAPI v5+, `"1"` / `"0"`) at kDataLoaded. `DomObedience`: `ArmReacted` / `JustReacted` (own table, cleared with the skip table). Natives `ArmReacted`, `JustReacted`.
- Every `goodprovider.dom/actions/*.yaml` with eligibility rules (64 files) gains `dom_slave_just_reacted(currentActor) < 1` as its first condition. Without `SkyrimNet_DOM.dll` that decorator is missing and those actions are not eligible.
- Fix (checkpoints/2026-11-23-sex-eligibility): the first version returned `"true"` / `"false"` and the YAML compared it with `== false`. A string `"false"` never matched the YAML bool, so no DOM action was eligible for any slave (Coralyn had 0 DOM actions in each action surface).
- Fix: `config/plugins/SkyrimNet_DOM/manifest.yaml` `dom.wheel.key` description had a bare `\` in a double-quoted string. yaml-cpp rejected it (`unknown escape character`), so the whole `Plugin_SkyrimNet_DOM` config failed to load and every setting fell back to its default. Now `\\`.
### Sibling: SkyrimNet_SexLab
- `SKSE_Source/src/WebUI.cpp` `KeyHandler::ProcessEvent`: the menu hotkey is ignored while Shift is held (`GetAsyncKeyState(VK_SHIFT)`), so Shift + \ reaches only the DOM wheel.
### Clean actions
- New `DOMSlave_Clean_Cock.yaml` / `DOMSlave_Clean_Pussy.yaml` (priority 9, same eligibility as `DOMSlave_Sex_Two_Giving`) call new `SkyrimNet_DOM_Actions.CleanScene(speaker, superior, target, part, style)`. It runs `GateSlave` (sex kind), then SexLab `SkyrimNet_SexLab_Actions.CleanScene`. Cause: SexLab's `SexLab_Clean_*` (priority 5) lost to `DOMSlave_Sex_Two_*` (8) for slaves, and skipped the obedience gate. `DOMSlave_Sex_Two_Giving` description now points cleaning at `DOMSlave_Clean_*`.
### Self-worded LLM actions
- `SkyrimNet_DOM_Actions.RegisterSelfAction(slave, superior, selfDesc, actionDesc)`: `obey_command` short-lived event worded `{slave} {selfDesc}.` (fallback `{slave} chooses to {actionDesc}.`). Cause: LLM-chosen actions still registered `{superior} orders {slave} to ...` via `RegisterObeyCommand`.
- `SkyrimNet_DOM_Obedience.TryOrder`: new `selfDesc` param. `narrate=false` calls `RegisterSelfAction` and, for sex (mode 2), skips the `Order` RegisterEvent. `GateSlave` and `DOMOrder_Execute` gain `selfDesc`. LLM callers (`gate < 0`: sex scenes, `CleanScene`, dress/undress, wash, `DOMOrder_Execute`) call `RegisterSelfAction`.
- 25 `DOMOrder_Execute` YAMLs (`DOMSlave_DoCute.yaml`, `DOMSlave_Kneel.yaml`, ...): new static `selfDesc`; `akTarget` description "The slave doing this".
- `Headers_Source/OStim/OActor.psc` (`GetSceneID`), new `OThread.psc`: synced from SkyrimNet_SexLab so `SkyrimNet_SexLab_Scene_Manager` compiles in this project. `SkyrimNet_DOM_Menu.pex` rebuilt for the new `TryOrder` signature.
### DOMSlaveDebug view (debug mode)
- Settings manifest: new bool `dom.debug.enabled` ("Debug mode", category Debug, default off). `SkyrimNet_DOM_Main.psc`: `debug_mode`.
- New `SKSE/Plugins/SkyrimNet_SexLab/webui/MainPanels/0860_dom_slave_debug.json` (`type: actor_form`, `eligibilityRules` → `plugin_config_bool`). Needs the SkyrimNet_SexLab build with `actor_form` and MainPanel `eligibilityRules`.
- New `Scripts/Source/SkyrimNet_DOM_DebugPanel.psc` (`BuildJson`, `Apply`). `SkyrimNet_DOM_Menu.psc`: `WebUI_DomDebugOpen`, `WebUI_DomDebugSave`.
- `SkyrimNet_DOM_DebugPanel.psc`: readable mood captions (`inlove` → "in love", `empty_minded`, `just_captured`); values unchanged. The hidden moods past `loyal` and the panel staying open after Debug off were SexLab fixes (`actor_form` grid select, gated-selection drop).
- `Headers_Source/DOM/DOM_Mind.psc` (stub): `canChangeMood`, `timer_for_enslaved`, `HEXACO_Base`, `next_punishment_reason_slot`, `SetHEXACOValue`, `RemoveNextPunishmentReason`. `DOM_Core.psc` (stub): `GetJSONNumberOfPunishmentReasons`.

### Slave profile tiers (community prompt edits)
- `SkyrimNet_DOM_Decorators.psc`: exports `training_mind.anger` (`DOM_Mind.anger_training`).
- `0305_dom_personality.prompt`: a line for every `training_mind` stat from 0 (anger guarded with `existsIn`), and the SLAVE PROFILE ladder REBEL → COWED → HOLLOWED → ASSENTED → PROFESSIONAL → CONSECRATED VESSEL / STEADFAST SENTINEL / ADORING RELIC. Top tiers need every stat ≥ 95 and pick by `obedience.mood` (`inlove` / `loyal` / `jealous`·`depressed`·`insecure`); `charmed` never reaches one. Replaces THE DEVOTED / THE PROFESSIONAL / THE HOLLOWED from `0551`.
- `0551_dom_instructions.prompt`: one "SLAVE PROFILE: <name>" line (same tier logic as `0305`); new gag wording; "choose a Refused action" → "do not verbally agree; refusal is judged from the dialogue" (those actions are disabled); "hypersensitive" typo.
- `0031_dom_love_loyal.prompt`: a header per stat, new band wording, explicit "None." band for a stat at 0.
- `0515_dom_skills.prompt`: rewritten bands about learning to give and get pleasure; Oral now has its header.

### Punishment reasons from the decision model
- New `SKSE_Source/src/Punish/PunishDecision.{h,cpp}`: first SkyrimNet PublicAPI use in the DLL (v12+; `CMakeLists.txt` adds `../../SkyrimNet devkit/CppAPI`). Registers `dialogue`, `dialogue_npc`, `dialogue_background`, `direct_narration` callbacks; for a `DOMPlayerSlaveFaction` rank-1 originator it sends decision `dom/slave_misbehaved` and, for an answer other than `none`, ModEvent `SkyrimNet_DOM_PunishReason` (strArg `"<token>|<superior FormID>"`, sender = slave). Skips armed `ArmSkip` slaves, 10 s cooldown after a reason, one request in flight per slave, `no_decisions_route` latch until the next load.
- New `prompts/decisions/dom/slave_misbehaved.prompt`: one `choice` criterion per reason token (spaces as underscores) plus `none`.
- `SkyrimNet_DOM_Native.psc` / `Papyrus/Bridge.cpp`: `PunishDecisionSetFaction`, `PunishDecisionSetEnabled`.
- `SkyrimNet_DOM_Events.psc`: `Register_PunishDecision`, `ApplyPunishDecisionConfig`, `OnPunishReasonDecision` → `SkyrimNet_DOM_API.AddPunishmentReason`. `SkyrimNet_DOM_Main.psc`: `punish_decision_enabled` from `dom.events.punish_decision` (new bool in the settings manifest, default true).
- `DOMSlave_AddPunishmentReason`, `DOMSlave_Refused`, `DOMSlave_Sexual_Activities_Refused_Sex`, `DOMSLAVE_Sexual_Activities_Refused`: `enabled: false`. `0551_dom_instructions.prompt`: dropped the two "ALWAYS CHOOSE ..._Refused" lines. Removed `prompts/helpers/dom_punishment_reason.prompt` (nothing rendered it).
- Punishment follow-up: `PunishDecision.cpp` adds `ArmFollowup` / `SetFollowupEnabled` (natives `PunishFollowupArm`, `PunishFollowupSetEnabled`). An armed slave's next spoken line within 30 s goes to the new `prompts/decisions/dom/slave_punish_response.prompt` (`learned` / `defiant` / `unclear`) instead of `slave_misbehaved`. Its `direct_narration` lines are ignored while armed. The verdict sends ModEvent `SkyrimNet_DOM_PunishResponse` (strArg `"<verdict>|<reason>|<superior FormID>"`).
- `SkyrimNet_DOM_Events.psc`: `OnPunished` arms the follow-up before narrating. New `OnPunishResponse`: `defiant` → `AddPunishmentReason` (same reason); `learned` → new `SKSE/Plugins/SkyrimNet_DOM/punish_praise_map.json` → `PraiseIndex` → `DOM_Mind.SetNextPraiseReasonSilent`, plus `RegisterEvent("Learned from punishment")`. `SkyrimNet_DOM_Main.psc`: `punish_followup_enabled` from `dom.events.punish_followup` (new bool, default true).
- `Headers_Source/DOM/DOM_Core.psc` (local stub): added `GetJSONPraisingReasonIndexByName`, `GetJSONPraisingReasonNameByIndex`.
- PAH Diary of Mine review: `punishment_reason.json` matches DOM 8.5.6d `PunishmentReasons.json`. A missing Master / Mistress is already DOM reason 13 `being disrespectful` (`DOM_Mind.IsNotRespectful`), so no new reason; the decision's `being_disrespectful` criterion covers it.

## 0.3.0
### Obedience
- `SkyrimNet_DOM_Obedience`: new `RefusePercent`, `RefuseLevel`, `AddLikelyRefusal`, `FillObedience` (no `WillObey` call) and `PassDomRoll`. Level thresholds 15/40/70 on the `generic` kind; `likely_refuses` lists `sex`, `respectful`, `naked`, `pose` at 50% or more.
- `SkyrimNet_DOM_Decorators.FillSlaveFields`: writes `obedience.*`; `is_obedient` is kept.
- `SkyrimNet_DOM_Actions.GateSlave`: `PassDomRoll` when `rollObedience=false` and `gate != 0`, because DOM handlers such as `SetShouldBeRespectful` roll `WillObey` again.
- `SkyrimNet_DOM_Actions.GateSlave`: returns 0 for kinds `sex` and `masturbate` when new `IsRunningAway` (`DOM_Core.IsFleeing`) is true. `StartScene_Nonconsensual_Two` skips `GateSlave`, so it checks `victim` directly.
- `DOMSlave_ActRespectful`, `DOMSlave_ActSilent`, `DOMSlave_BeMyMaid`: ineligible during a scene (`SexLabAnimatingFaction`, `OStimActorCountFaction`, `skyrimnet_sexlab_scene_actor_lock`). They were the only `DOMOrder_Execute` actions without that lock.
- `SkyrimNet_DOM_Obedience.TryOrder`: new `narrate` parameter (default true). `SkyrimNet_DOM_Actions.GateSlave` passes `rollObedience`, so LLM-chosen orders no longer send `{superior} orders {slave}` as a DirectNarration, which made the slave pick the same action again. `RegisterObeyCommand` still runs. The `gate < 0` narration in `DOMOrder_Execute` and `Wash_Execute` is removed for the same reason.
- `0551_dom_instructions.prompt`: `obedience.*` branches for all 22 moods, three long-term profiles, with the old `is_obedient` branch as the fallback for older saved JSON.
- `Headers_Source/DOM/DOM_Mind.psc` (local stub): added `MoodReactionFactor`, `HEXACO_Facets`, `HEXACO_InverseFacets`, `TRAINING_Stats`.

### Baths
- New `SkyrimNet_DOM_Bath` (Hidden, global; no ESP change). `Drive` reimplements `DOM_Interactor.Interact_BathClient` / `Interact_BathActor` with `WaitForQuiet` between stages (`GetSpeechQueueSize`, minimum DOM's `8.0 + perfectionism`, 12s no-speech grace, 60s cap). Unlike DOM, it restores the speaker's follower pose instead of the target's twice.
- `SkyrimNet_DOM_Menu.TM_DoNamed`: `bath_me` / `bath_you` call `Drive`, after `FinishOrder` because `Drive` blocks.
- `SkyrimNet_DOM_Events.OnBehaviourChange`: `bathing` at `DOMBathingMode` rank 3/4 calls `FollowDomBath` unless `DOM_bath_driven` is set. Stage timing there is an estimate from DOM's timer.
- `SkyrimNet_DOM_Bath`: `StageText` stage 4 is the optional end line. `Drive` sends it after `EndJSONAnimation` unless interrupted; `FollowDomBath` sends it when `DOMBathingMode` is removed, within a 60s cap.
- `SkyrimNet_DOM_Events.OnBehaviourChange`: `bathing` at rank 2 calls `SkyrimNet_DOM_Bath.NarrateSelfWash` instead of narrating "is bathing". Leaving `bathing` narrates "stops washing." through the same `current` check as "stops masturbating."; partnered baths store `bathing_partner` so they skip it.
- `SkyrimNet_DOM_Menu.TM_DoNamed`: `shower` checks `SkyrimNet_DOM_Bath.CanSelfWash`, then calls `TryOrder` with `rollObedience=false`, because `DOM_Mind.StartBathing` makes the same `WillObey(28,-15,2)` roll.
- `Headers_Source/DOM` (local stubs): added `DOM_Interactor`, `DOM_Bathing`, `DOM_EquipUtil`, the JSON animation calls on `DOM_Actor`, and `DOM_Interactor.CanAnimateActor`.
- `actions/DOMSlave_Wash.yaml` -> `SkyrimNet_DOM_Actions.Wash_Execute(speaker, superior, who)`: `who=master` gates on `bath_me` and calls `Drive(core, speaker, superior, false)`; anything else gates on `shower` and calls `Interact_Bathing`. Both check `CanSelfWash` first. Eligibility adds `DOMActionBathing` rank `< 0`.
- `SkyrimNet_DOM_Bath.Drive`: `DOM_bath_driven` is set before the strip and cleared on refusal. `StandUp` sends `IdleForceDefaultState` to non-player, unbound participants after `EndJSONAnimation`. `WornGear` / `RestoreGear` re-equip the player's own gear for bath me, on refusal too, because DOM's redress can't equip the player.
- `SkyrimNet_DOM_Obedience.TryOrder`: returns 0 while `SkyrimNet_DOM_Bath.IsDriven(slave)`, with no refusal or punishment.
- 12 actions that call `DOM_Keys` directly (`DOMSlave_BePromised*`, `DOMSlave_Be_PromisedFreedom`, `DOMSlave_BeScolded`, `DOMSlave_Be_FlatteredSexy`, `DOMSlave_Be_InsultedDegrading`, `DOMSlave_Be_PraisedGropeAss`, `DOMSlave_Be_PraisedHoldChin`, `DOMSlave_Be_PraisedKissDominant`, `DOMSlave_InspectFront`): eligibility requires `DOMActionBathing` rank < 0.

### Diary of Mine 8.5.6d
- Minimum DOM is now 8.5.6d (the only version verified).
- `SkyrimNet_DOM_Menu`: removed `DoShower`, `DoBathMaster`, `DoBathMe`, `DOMDoNPCBathMe`, `DoBreastsPresentation` replaced by `Interact_Bathing`, `Interact_BathClient`, `Interact_BathActor`, `DOMDoNPCBathClient`, `DOMDoNPCBathActor`, `DoBreastPresentation`. The NPC bath-you call is now `(target, speaker)`.
- `SkyrimNet_DOM_Events.OnWashSelf`: added `Form abuser` to match `SendExternalEventSASB("WashSelf", ...)`.
- `punishment_reason.json`, `dom_punishment_reason.prompt`, `DOMSlave_AddPunishmentReason.yaml`: indices 28, 35-37, 39, 40 follow DOM's `PunishmentReasons.json`; index 20 stays because DOM's code still uses it.
- `slave_behaviours.json`: `bathing`, `on_duty_restrained`, `jail_restrained`. `tied up` is only a `GetBehaviourString()` label; the behaviour value is `tied`.
- `Headers_Source/DOM` (local stubs): stale members removed and new names added. SkyrimNet_SexLab builds against them and needs its matching `Handler_DOM` change.

### Skyrim VR (untested)
- No UI code in DOM: its overlays open on VR with SexLab's Magelight controller chord (`UiEngine::BindVrChord`, `sexlab.editor.vr_*`).
- `GestureWatch::Install` logs `(VR: unverified)` on VR. Its thunk's `AddTask` (it can run on the main thread) is an open VR-hang audit item.

### Bug Fixes
- Fixed: `actions/DOMSlave_StandHere.yaml`, `DOMSlave_DOMSlaveFollow.yaml`, `DOMSlave_Display.yaml`: static `arg` changed from blank `value:` (YAML null) to `value: ""`. SkyrimNet refused all three at `ActionLibrary.cpp:599` (`Static parameter 4 missing 'value' field`), then `CustomActionManager.cpp:214`.
- Fixed: 0.2.1 (and, by matching size, 0.2.0) shipped a Debug `SkyrimNet_DOM.dll`, which fails with Error 126 without Visual Studio. The Release build uses the static CRT, and `make release` now refuses a Debug DLL.
- Fixed: `SkyrimNet_DOM_Events.HealSlave` tests `DOM_Mind.mood == "shock"`, not `"shocked"`, which is what only `DOM_Core.GetMood` returns. `ComfortCareNoHug` could not run before.

### Install
- SkyrimNet_SexLab 0.37.2 or later is required: it has the VR chord and the `Handler_DOM` that reads arousal under DOM 8.5.6d
- Magelight UI 0.30.1 or later is required to host SexLab's overlay

### Build
- `SKSE_Source` now uses the vendored CommonLib with the static CRT, so a clean clone builds
- The zip and FOMOD are named "SkyrimNet DOM"; the malformed FOMOD description is fixed
- `make release` refuses a Debug `SkyrimNet_DOM.dll`
- Manifests at 0.3.0; the DLL's embedded file version is still 0.2.0

## 0.2.1

### Items
- Item YAMLs ship in the content plugin: `external/goodprovider.dom/items/diaryofmine-esm_EB8659.yaml` and `diaryofmine-esm_BB1B47.yaml`; `config/items/` copies removed
- DOM Training Info uses `show_in_prompts: false` (was `enabled: false`, which items refuse) and is now hidden from NPC equipment in prompts

### Bug Fixes
- Fixed: a Leash Framework holder leash on a DOM slave makes DOM follow the holder (`SkyrimNet_DOM_Events.OnLeashFrameworkLeash`, `SyncLeashFollow`)

### Install
- A legacy file SkyrimNet migrated into `overlay/items/` overrides the plugin record; users must delete it
- The leash fix needs the matching SkyrimNet_Leashed update

### Build
- Manifests at 0.2.1; the release zip no longer includes the 32 MB `SkyrimNet_DOM.pdb`

## 0.2.0

### Poses and gestures
- Slave poses and gestures are sent to the AI through a new SKSE hook and `dom.events.*` settings

### Torture counts as punishment
- Injury Engine torture of a slave is a DOM pain punishment (`Injury_Engine_Torture`) and trains them
- The player picks the reason (`dom.punish.torture_choose_reason`); the Punish panel lists DOM reasons
- SkyrimNet is told why through the `dom_torture_punish` event

### Healing counts as praise
- Healing Hands and SexLab Aid (`SkyrimNet_SexLab_AidStart`) praise the slave; a shocked slave gets care
- The reason list is `dom.praise.heal_choose_reason`

### Bug Fixes
- Fixed: LLM-ordered actions were always refused after DOM's `WillObey` gained a sixth argument
- Fixed: pain punishments stuck; they now end after 20 s idle (`EndWhipping`)
- Removed the Healing Hands `hit` trigger

### WebUI
- DOM TargetMenu entries `08xx_dom_*` and the **DOM Info** MainPanel `0850_dom_info.json`
- `dom.info.show_enjoyment` adds the orgasm-meter inputs

## 0.1.0

https://github.com/GoodProvider/SkyrimNet_DOM/releases/tag/0.1.0

Requires SkyrimNet 0.25.0 (Beta 25) or later. LLM actions and prompts install as plugin `goodprovider.dom` (External on the Plugins page). Do not use Plugins > Import Old Content for this mod's files.

- Actions, prompts, and Healing Hands now live in the SkyrimNet plugin folder. Files left in the old `prompts/` or `config/actions/` places are ignored.
- Tune Ext2 spam, notification history size, and short-lived event lifetime in the SkyrimNet dashboard (`dom.events.*`).
- Newly captured slaves get Direct Narration when they are assigned, instead of waiting for a late “just captured” mood.
- Slave melt/climax text still drives orgasm narration; the “squirms as your orgasm” tease no longer counts as the slave climaxing.
- Masturbating DOM slaves show up in SexLab activity prompts even when the game is paused.
