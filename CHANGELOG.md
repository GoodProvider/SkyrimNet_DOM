# Changelog

## [0.4.0](https://github.com/GoodProvider/SkyrimNet_DOM/releases/tag/0.4.0) — since [0.3.0](https://github.com/GoodProvider/SkyrimNet_DOM/releases/tag/0.3.0)
### DOM wheel
- New Magelight mod `Magelight/SkyrimNet_DOM/` (view `wheel`: popup layer, fullscreen, `gamepad: true`, VR head placement, minHost 1.6.0). `SkyrimNet_DOM_Menu.psc` owns the hotkey and the view (`WheelSetup`, `OnKeyDown`, `OnDomWheelPick`). New `SkyrimNet_DOM_Wheel.psc` builds the state and list JSON and dispatches picks (`BuildOpenJson`, `BuildListJson`, `Dispatch`). Gamepad and VR are untested.
- Settings: `dom.wheel.enabled` (on), `dom.wheel.key` (VK 220), `dom.wheel.key_shift` (on). SkyrimNet_SexLab ignores its own menu key while Shift is held.
- Targets: the crosshair actor, a burlap sack, or all slaves. The title pulldown has a Slave and a Trainer column, plus All Slaves and All Trainers.
- Setter rings for restrain variants and sex. `StartSex` runs `TryOrder` for DOM slaves, then `SkyrimNet_SexLab_Actions.StartScene_*`. Casts over 2 actors, Devious Devices bondage and DOM Info / Debug open the SexLab overlay.
- Scold, Punish and Praise: a reason ring, then a method ring. A custom message (up to 150 characters) is what the LLM hears; DOM still records the picked reason (`TM_DoPunishEx`, `TM_DoPraiseEx`, `TM_DoScold`).
- Slave trainers: `TM_DoTrainer` kinds `promote` / `demote` call `DOM_Actor.PromoteToSlaveMaster` / `DemoteFromSlaveMaster`; Add / Remove trainee lists.
- Untie: `UntieGear` and `TM_DoUntieItems` remove the tie, gag, blindfold, cuffs and plugs the player leaves on. Cuffs on a tied slave imply the tie, because DOM's tied loop re-equips the wrist rope. Known issue: clothes can come off after Remove; the cause is not confirmed.
- New group orders: shower, look, turn, come, drink, mark, brand, wear all, gag, blindfold and their removal, and comfort.

### Reason ring
- `SkyrimNet_DOM_Menu.WheelOpenReason` (modes `rape`, `torture`, `heal`, `panel`) is tried first; `Choice_Open` stays as the fallback. The fallback with the wheel off, and the centre button's custom text, are untested.
- Raping a slave outside a DOM scene now asks for a punishment reason (`OpenRapeReasonList`).
- SexLab's Punish panel keeps its list. Its custom entry opens the ring (`SkyrimNet_SexLab_OrgasmEngine.SetReasonPicker`), and the pick returns through `SkyrimNet_SexLab_WebUI.Punish_Reopen`.
- Several slaves at once: opens are queued (up to 6, 60 s each). Clicks in the first 400 ms are ignored.
- If another Magelight view (such as SkyrimNet's chat) holds UI mode, the ring waits up to 60 s and retries (untested).
- Fixed: the provisional reason set while the list was open could be one DOM turns into an order on every hit (masturbate, pose, strip, work). `SkyrimNet_DOM_API.ProvisionalTortureReason` skips those (`IsCorrectingReasonIndex`).

### Punishment judge
- `SKSE_Source/src/Punish/PunishDecision.cpp`: after each line a slave speaks, or a narration of the slave, the DLL sends decision `dom/slave_misbehaved` and adds the returned reason (ModEvent `SkyrimNet_DOM_PunishReason`). Needs SkyrimNet PublicAPI v12+ (Beta 26) and a decisions provider. Setting `dom.events.punish_decision`. See [docs/authors/punishment.md](docs/authors/punishment.md).
- `DOMSlave_AddPunishmentReason`, `DOMSlave_Refused`, `DOMSlave_Sexual_Activities_Refused_Sex` and `DOMSLAVE_Sexual_Activities_Refused` ship with `enabled: false`; `helpers/dom_punishment_reason.prompt` is removed. Without a decisions provider, slave lines add no reasons.
- Follow-up (untested): the slave's next line within 30 s of a punishment goes to `dom/slave_punish_response`. `learned` queues the matching praise reason (`punish_praise_map.json`); `defiant` adds the same punishment reason again. Setting `dom.events.punish_followup`.
- On `no_decisions_route` (no provider, or out of credit) the DLL logs SkyrimNet's message and asks again after 120 s (untested).

### Slave profiles
- `0305_dom_personality.prompt` and `0551_dom_instructions.prompt`: ladder REBEL, COWED, HOLLOWED, ASSENTED, PROFESSIONAL, then CONSECRATED VESSEL / STEADFAST SENTINEL / ADORING RELIC by mood once every training stat is 95 or more. Replaces THE DEVOTED / THE PROFESSIONAL / THE HOLLOWED. Tiers: [docs/authors/prompts.md](docs/authors/prompts.md).
- A line for every training stat from 0, including the new `training_mind.anger`; new bands in `0031_dom_love_loyal.prompt` and `0515_dom_skills.prompt`.

### Slaves and your title
- New decorator field `owner_address` (title, level from respect training). `0551` prefers the title the owner named in conversation and falls back to Master / Mistress.

### Cuddles comfort slaves
- `SkyrimNet_DOM_Events.ComfortSceneSlaves`: a SexLab scene with cuddle, comfort, affection or hug in its intent (else its animation tags) runs `ComfortCareNoHug` once per slave and thread. The comforter is the player, else the first partner who is not a slave. Setting `dom.comfort.cuddle`.

### Clean and prepare (untested)
- New `DOMSlave_Clean_Cock` and `DOMSlave_Clean_Pussy` call `SkyrimNet_DOM_Actions.CleanScene`: the obedience gate, then SexLab's `CleanScene`. Before, `DOMSlave_Sex_Two_*` outranked SexLab's clean actions for slaves.

### Narration
- `SkyrimNet_DOM_Obedience.TryOrder` narrates order and outcome in one DirectNarration. Group orders send one combined line (`GateOrderGroup`).
- New decorator `dom_slave_just_reacted` (DLL, SkyrimNet PublicAPI v5+): 64 actions are ineligible for 15 s after a menu order. Without `SkyrimNet_DOM.dll`, those actions are never eligible. See [docs/authors/actions.md](docs/authors/actions.md).
- Actions the LLM picks are registered as the slave's own (`RegisterSelfAction`, static `selfDesc` in 25 YAMLs) instead of "{player} orders {slave}" (untested).
- Prompts name the real punishment (`punishment.method`, from the Injury Engine source) instead of always whipping.
- `SkyrimNet_DOM_API.SetNarrationReason` hands the punishment reason to Injury Engine 0.3.1+, whose start line waits for the player's pick (untested).

### Bug Fixes
- Fixed: during sex, the LLM could keep choosing "be respectful" instead of reacting to the scene. Be respectful, be silent and cleaning are not offered during a scene, and an order the LLM chooses no longer narrates "{player} orders {slave}".
- Fixed: `0551` compared `obedience.mood` with its case intact. Papyrus can return `Angry`, which dropped the mood line.
- Fixed: `arousal_state` follows `is_aroused_for`, so a slave whose orgasm is impossible no longer reads as aroused.
- Fixed: a slave masturbating for DOM is no longer offered `SexLab_Sexual_Activities_One` (gate in SkyrimNet_SexLab 0.37.11).
- Fixed: DOM's placeholder reason `undefined020` shows as "refusing to masturbate".
- Fixed (untested): `SkyrimNet_DOM_PoseIdles.FixMissingIdle` swaps a pose idle the behavior graph does not have for another from the same DOM list. `StopOffset` ends the flower basket and drink tray idles when the slave leaves the pose.
- Fixed (untested): DOM melt text for the player and other non-slaves is dropped.

### WebUI
- `TargetMenu/Actor/options/0800_dom_options.json` (opens the wheel) replaces the nine `0800`-`0880` `dom_*.json` files. `Scene/options/0810_dom_abuse.json` stays.
- New MainPanel `0860_dom_slave_debug.json` (`SkyrimNet_DOM_DebugPanel`): view and edit every DOM value of a slave. Shown when `dom.debug.enabled` is on.

### Install
- **Requires SkyrimNet_SexLab 0.37.11 or later** (`SetReasonPicker`, `Punish_Reopen`, `CleanScene`, `actor_form` panels).
- **Requires Magelight UI 1.6.0 or later** for the wheel. Torture and heal features need Injury Engine; 0.3.1 or later is recommended. See [docs/players/requirements.md](docs/players/requirements.md).
- Upgrading: replace the old install instead of merging, so the removed `0800`-`0880` TargetMenu files don't stay behind.

### Build
- `SKSE_Source/CMakeLists.txt` reads the DLL version from the root `Makefile`; the 0.3.0 DLL still reported 0.2.0. The build needs `../SkyrimNet devkit/CppAPI`.
- `make release` also packs `Magelight/`. `skyrimse.ppj` imports Magelight UI's scripts. `tools/_gen_webui_wheels.py` is removed.

## [0.3.0](https://github.com/GoodProvider/SkyrimNet_DOM/releases/tag/0.3.0) — since [0.2.1](https://github.com/GoodProvider/SkyrimNet_DOM/releases/tag/0.2.1)
### Obedience
- The LLM now knows how obedient a slave is. Final instructions describe each of DOM's moods (love, jealousy, fear, shame and so on) and, for slaves who can refuse, how likely they are to, from trained to defiant.
- Long-term profiles: well-trained slaves can show as The Devoted, The Professional or The Hollowed.
- When the LLM has a slave obey an order, the order now goes through. Before, Diary of Mine could roll again and refuse just after the slave agreed. Orders from the TargetMenu still roll.
- A slave who is running away no longer starts a SexLab scene from a sex or masturbate order. The LLM's action can execute seconds after the slave agreed, and the scene used to override the escape.

### Baths
- TargetMenu bath me and bath you now run through `SkyrimNet_DOM_Bath.Drive`. Each of the three animation stages gets its own DirectNarration and holds until SkyrimNet's speech queue is empty.
- Baths started from DOM's own menu are narrated too: DirectNarration for the first stage, `DirectNarration_Optional` for the next two. A partnered bath no longer also narrates "is bathing".
- A finished partnered bath now ends with the `DirectNarration_Optional` line "{washer} stops washing {washed}, both stand up."
- A slave washing themselves now gets the DirectNarration "{slave} begins to wash body with a rag." from the TargetMenu shower and DOM's spell, replacing "is bathing". When it ends, the `DirectNarration_Optional` line "{slave} stops washing." follows.
- TargetMenu shower now rolls obedience once, using DOM's roll, as the spell does. A slave busy with an animation shows a notification and no order is narrated.
- Fixed: TargetMenu baths ignore orders from the LLM and the menu until the bath ends, so they can't pull the slave out of position. 12 actions that call DOM directly are ineligible while `DOMActionBathing` is set.
- Fixed: after a TargetMenu bath, non-player unbound participants are forced back to the default idle, and bath me re-equips what the player was wearing.
- New action `DOMSlave_Wash`: the LLM can have a slave wash themselves or their master.

### Diary of Mine 8.5.6d
- **Requires Diary of Mine 8.5.6d or later**, the only version tested against.
- Fixed: WebUI shower, bath me, bath you and Pose > Breasts work again (`SkyrimNet_DOM_Menu`): they called functions DOM removed. They now call `Interact_Bathing`, `Interact_BathClient`, `Interact_BathActor`, `DOMDoNPCBathClient`, `DOMDoNPCBathActor` and `DoBreastPresentation`. Out of water, shower follows DOM's own dry-off path.
- Fixed: `OnWashSelf` takes DOM's new `abuser` argument, so wash narration fires again with `dom.events.ext2` on.
- `punishment_reason.json` matches DOM's indices: 28 `refusing to bath`, new 35 `refusing to kiss`, 36 `refusing a bodycheck`, 37 `refusing to shower`, 39 `being a worthless slaver` (alias `being a bad slaver`), 40 `being a useless trainer`. The LLM token lists offer the new reasons.
- `slave_behaviours.json`: `showering` becomes `bathing`; adds `on_duty_restrained` and `jail_restrained`.

### Skyrim VR (untested)
- DOM's menus open on VR through SkyrimNet_SexLab's Magelight controller chord (`sexlab.editor.vr_*`, default Grip + A). There is no DOM UI code.
- `GestureWatch::Install` logs `(VR: unverified)` on VR. Its `AddTask` from the `NotifyAnimationGraph` thunk is an open VR-hang audit item (KNOWLEDGEBASE "DOM on Skyrim VR").

### Bug Fixes
- Fixed: `DOMSlave_StandHere`, `DOMSlave_DOMSlaveFollow`, and `DOMSlave_Display` now register with SkyrimNet: their static `arg` had a blank `value:`, which SkyrimNet rejects as `Static parameter 4 missing 'value' field`. It is now `value: ""`.
- Fixed: `SkyrimNet_DOM.dll` failed with Error 126 on PCs without Visual Studio. The 0.2.1 zip (and, by matching size, 0.2.0) packed a Debug build importing `MSVCP140D`, `VCRUNTIME140D`, `VCRUNTIME140_1D` and `ucrtbased`. The Release build links the CRT statically and needs no VC++ Redistributable. `make release` now runs `python_scripts/check_release_dll.py` first.
- Fixed: healing a slave in shock praised them instead of comforting them. `SkyrimNet_DOM_Events.HealSlave` compared `DOM_Mind.mood` to `"shocked"`, but DOM's value is `"shock"`, so `ComfortCareNoHug` never ran.

### Install
- **Requires SkyrimNet_SexLab 0.37.2 or later.** That release has the Magelight VR chord (`sexlab.editor.vr_*`) and `SkyrimNet_SexLab_Handler_DOM` reading arousal under DOM 8.5.6d (`PRISM_Sensuality`, `MOD_SocialBoldness`).
- **Requires Magelight UI 0.30.1 or later**, the host for SkyrimNet_SexLab's overlay. See [docs/players/requirements.md](docs/players/requirements.md).

### Build
- `SKSE_Source` builds on the vendored `lib/CommonLibSSE-NG` (MinLL/CommonLibVR, same pin as SkyrimNet_SexLab) with the static CRT; the `commonlibsse-ng-fork` vcpkg port is removed. A clean clone now builds (`cmake/x64-windows-static.cmake`).
- `make release` writes `versions/SkyrimNet DOM ${VERSION}.zip` and names the FOMOD "SkyrimNet DOM"; the malformed FOMOD description is fixed.
- `make release` stops at `check_dll` if `SKSE/Plugins/SkyrimNet_DOM.dll` links the Debug C++ runtime.
- Bundle `manifest.json` and settings `config/plugins/SkyrimNet_DOM/manifest.yaml` version 0.3.0. The DLL's embedded file version is still 0.2.0.

## [0.2.1](https://github.com/GoodProvider/SkyrimNet_DOM/releases/tag/0.2.1) — since [0.2.0](https://github.com/GoodProvider/SkyrimNet_DOM/releases/tag/0.2.0)

### Items
- Diary of Mine item YAMLs ship from the content plugin: `SKSE/Plugins/SkyrimNet/external/goodprovider.dom/items/diaryofmine-esm_EB8659.yaml` (Wrist Rope → Rope cuffs) and `diaryofmine-esm_BB1B47.yaml` (DOM Training Info, `show_in_prompts: false`; was `enabled: false`, which items refuse). Records use `form: "DiaryOfMine.esm|0x…"`; `config/items/diaryofmine_*.yaml` is removed. See [docs/authors/content.md](docs/authors/content.md).

### Bug Fixes
- Fixed: a just-captured slave fought a SkyrimNet_Leashed leash: she was yanked up, then forced back onto her back, and could not be talked to. A Leash Framework holder leash on a DOM slave now makes DOM follow the holder (`SkyrimNet_DOM_Events`: `OnLeashFrameworkLeash`, `SyncLeashFollow` in the 2s alias scan, 60 s window, waits for DOM `is_initializing`). Needs the matching SkyrimNet_Leashed update (DOM poses count as animation-owned; no re-leash of an already leashed speaker).

### Install
- Upgrading: delete any leftover `SKSE/Plugins/SkyrimNet/config/items/diaryofmine_*.yaml`. If SkyrimNet already migrated them into `overlay/items/diaryofmine-esm_*.yaml`, that copy overrides the shipped record; delete it to use the plugin's version.
- Needs the matching SkyrimNet_Leashed update for the leash fix.

### Build
- Bundle `manifest.json` and settings `config/plugins/SkyrimNet_DOM/manifest.yaml` version 0.2.1.
- `make release` no longer packs `SKSE/Plugins/SkyrimNet_DOM.pdb` (`7z -xr!*.pdb`); the 0.2.0 zip carried 32 MB of debug symbols.

## [0.2.0](https://github.com/GoodProvider/SkyrimNet_DOM/releases/tag/0.2.0) — since [0.1.0](https://github.com/GoodProvider/SkyrimNet_DOM/releases/tag/0.1.0)

### Poses and gestures
- LLM sees and narrates what slaves are visibly doing. `SKSE_Source/src/Gestures/GestureWatch.{h,cpp}` hooks `Character::NotifyAnimationGraph`; whitelisted DOM gesture events send ModEvent `SkyrimNet_DOM_Gesture` with a per-slave cooldown (natives `SkyrimNet_DOM_Native.Gesture*`). `Events`: `Register_Gestures`, `OnGesture`, `CheckPoseChange`, `DirectNarration_Optional` (DN when the queue is idle, else an event). `Decorators`: `PoseToString`; `Get_Actor_Info` gains `pose` and `gesture`. New settings `dom.events.poses` / `gestures` / `gesture_cooldown` / `gesture_debug`; data in `SKSE/Plugins/SkyrimNet_DOM/slave_poses.json` and `gestures.json`; `0055_dom_physical_activity.prompt` shows the held pose and latest gesture. Contract: [docs/reference/json-keys.md](docs/reference/json-keys.md).

### Torture counts as punishment
- Injury Engine torture of a DOM slave is a DOM pain punishment. `SkyrimNet_DOM_Events` registers `Injury_Engine_Torture` (`OnInjuryTorture`). The first hit runs `StartPunishingByIndex(attacker, 0, "pain")` unless DOM's own OnHit already started it (weapon whips). The first batch of each punishment picks the reason (`SkyrimNet_DOM_API.TortureReasonNamed`, a StorageUtil marker of `whipping_reason` + `whipping_pain_damage`). Every hit calls `mind.HandlePunishmentOnHit`, so hand and spell torture keep the punishment going. DOM ends it and trains (`EndPunishing` → `TrainAfterPunished`). The torturer is the player, or someone `DOM_Core.IsAllowedToPunish` allows.
- Reason: the SkyrimNet_SexLab Punish panel's pick (`SkyrimNet_DOM_API.TakePanelReason`) if there is one, else the player's WebUI list (new setting `dom.punish.torture_choose_reason`, default on, through SexLab `Choice_Open`: random, "being a bad slave" and "didnt obey" always, the other open reasons, custom via UIExtensions `UITextEntryMenu`, no reason), else a random open reason ("being a bad slave" when none). The list JSON is built as a string (`Menu.TortureReasonChoice`): the JContainers serializer dropped the options from the hit event. `ApplyTortureReason` sets `whipping_reason` / `whipping_reason_name` and sends `RegisterEvent("dom_torture_punish", "Bob is punishing Nina because she refused to comply with the sexual demands of Bob.")`. The list callbacks (`TM_DoTortureReason`, the heal praise callback) resolve the slave with `Game.GetFormEx`: `Game.GetForm` missed ESL slaves. Custom text gets the "being a bad slave" index (`NameRunningPunishment`, new `Main.Has_Punishment_Reason`): the default index 0 made DOM summarize and train on the provisional reason.
- Punish panel: `SkyrimNet_DOM_API.PanelPunishReasons` (called from SexLab `Handler_DOM.SeedPunishReasons` at scene start) adds the slave's open DOM reasons to the panel. `PanelPunished` (called from SexLab C++ before the hit) maps the pick: a DOM text → that reason, a SexLab strategy or request reason → "didnt obey", anything else → "being a bad slave".

### Healing counts as praise
- Healing Hands (Skyrim.esm `0x04D3F2`) cast on a DOM slave: a shocked slave (`DOM_Mind.mood == "shocked"`) gets DOM "care" comfort without the hug animation (`Injury_Engine_HealStart` → `ComfortCareNoHug`, which copies `StartComfortingWith` "care"). Any other slave is praised (`StartPraising(caster, reason, "tell")`). New setting `dom.praise.heal_choose_reason` (default on): the player gets a `Choice_Open` list of praise reasons (`Menu.PraiseReasonList`, shared with `TM_ListPraiseReasons`) plus custom → `Menu.TM_DoHealPraise`. The list always starts with `Menu.DefaultPraiseReason` ("being a good slave" / "being a good slaver"), which is also used with the setting off or a blank custom. Closing the list gives no praise. `TM_ListPraiseReasons` lists the default first too. The heal list JSON is a string too (`Menu.HealPraiseChoice`): from the Aid event the serialized list arrived empty.
- SkyrimNet_SexLab Aid heals (HUD, Aid panel, potion give, `SexLab_Aid` action) route the same way. Aid casts nothing, so Injury Engine sends no HealStart for it: `Events` registers SexLab's `SkyrimNet_SexLab_AidStart` (`OnSexLabAidStart`; sender = target, strArg `"<spell|potion>|<caster FormID>"`, numArg = health). Any health spell or potion counts; stamina-only Aid sends nothing. `OnInjuryHealStart` and `OnSexLabAidStart` share `Events.HealSlave`.

### Bug Fixes
- Fix slave sex (and other LLM-ordered actions) always being refused. `SkyrimNet_DOM_Obedience.TryOrder` called DOM `WillObey` with 5 args; DOM now takes 6 (`choose_not`), so the call aborted and returned false. LLM actions (`SkyrimNet_DOM_Actions.GateSlave`) no longer roll `WillObey` (new `TryOrder` param `rollObedience`, default true). Menu and Scene Creator orders still roll and now pass all 6 args. `Headers_Source/DOM/DOM_Mind.psc`: `WillObey` gains `choose_not=true`.
- Pain punishments no longer stick: `SkyrimNet_DOM_API.MarkPainActivity` is set on every Injury Engine torture batch, and a pain punishment idle for 20 s ends (`EndWhipping`) so the next hit reopens the reason list. Punishments left by an old save end at once. Player menu clicks roll `WillObey` (`rollObedience`); a refused comfort sex leaves no comfort on the mind. See [docs/authors/punishment.md](docs/authors/punishment.md).
- Remove the Healing Hands `hit` trigger (`triggers/Healing_Hands.yaml`, `weapon_id` 316402); `goodprovider.dom` no longer ships `triggers/`. Bundle `manifest.json` version 0.2.0.

### WebUI
- SkyrimNet_SexLab WebUI: DOM TargetMenu entries `SKSE/Plugins/SkyrimNet_SexLab/webui/TargetMenu/{Actor,Scene}/options/08xx_dom_*.json` (order, abuse, training, restrain, clothes, management, trainees, services, sack) and the **DOM Info** MainPanel `MainPanels/0850_dom_info.json` (type `actor_profile`, `Menu.WebUI_DomInfoOpen`, `SkyrimNet_DOM_InfoPanel.BuildPanelJson`). New setting `dom.info.show_enjoyment` (default off) adds the orgasm-meter inputs. Comfort-by-pain actions added to the DOM menu.

### Install
- Needs SkyrimNet_SexLab whose `Choice_Open` list supports `opensText` rows (inline text → first dynamic mapping).
- Needs Injury Engine with the `Injury_Engine_Torture` / `Injury_Engine_HealStart` mod events, and SkyrimNet_SexLab with `Choice_Open` and the `SkyrimNet_SexLab_AidStart` mod event.

### Build
- Compiles against SkyrimNet_SexLab 0.36.5.
- `Headers_Source/DOM` stubs: `DOM_Mind` (`IsComforted`, `TrainRespect`, `TrainAnger`, `MOD_Ease`, `HandlePunishmentOnHit`, `whipping_pain_damage`, `time_last_*`, `SetNextPraiseReasonSilent`, `CheckAndRegisterKink`, `TrainSkillPredator`), `DOM_Actor.SendExternalEventSSB`, `DOM_Core` (`IsAllowedToPunish`, `GetActorMind`, `DOMPlayerAlias`), `DOM_Diary.NotifyEndComforted`, new `DOM_PlayerAlias.psc`. `Headers_Source/` is not in git.

## 0.1.0 (since 0.0.6)

- Ship LLM actions, prompts, and the Healing Hands trigger as SkyrimNet Beta 25 external plugin `goodprovider.dom` (`SKSE/Plugins/SkyrimNet/external/goodprovider.dom/`). Loose `config/actions/`, `config/triggers/`, and `prompts/` are removed; Beta 25 does not read those folders.
- Action YAML filenames now equal in-file `name` (e.g. `DOMSlave_Sex_Two_Fucking.yaml`); `name` values unchanged. Trigger `Healing Hands` → `Healing_Hands`.
- Settings schema at [`config/plugins/SkyrimNet_DOM/manifest.yaml`](SKSE/Plugins/SkyrimNet/config/plugins/SkyrimNet_DOM/manifest.yaml) (`plugin.name` SkyrimNet_DOM, `dom.events.ext2` / `notification_ring` / `short_lived_ttl`). Papyrus `ApplyPluginConfig` reads `Plugin_SkyrimNet_DOM`.
- Requires SkyrimNet **0.25.0+**. Plugin should appear under Installed Plugins with an **External** badge. Item YAML stays at `config/items/` (moved to the content plugin in 0.2.1).
- Ext toggles (`SetSendExternalEvents*`) via `main.d_api` (`DOM_API`), not `d_core` — calling them on `DOM_Core` is a runtime no-op (HUD still shows; SkyrimNet never gets the ModEvent).
- Capture / abduction Direct Narration: Events `OnUpdate` (2s) walks `DOM02.actorAliases` (`GetMaxActorCount`); new player-owned aliases (`mind.is_player_slave`) get required `DirectNarration` once per FormID (`OnCaptureAssigned`). `GetActorCount` / `actorArray` stay empty until `UpdateActorArray` after Mind `AfterAssign`.
- Melt / climax routing: `IsDomMeltOrgasm` (`brain melts` / `mind melts` / `overwhelmed by orgasm` / `submerged by orgasm`; reject `your orgasm`). Player-climax tease (`squirms under your grasp` / `your orgasm submerges you`) is `OnNotifcationSkip` (no DN, no ring, no `DOMSlave_Orgasmed`).
- `GetThreads` walks `actorAliases` / `GetMaxActorCount` for live masturbate threads (incl. `DOMActionMasturbating`). `StartScene_masturbate` / `StopScene_Masturbate` dump SexLab `threads.json` via `SaveThreadsJson`.
- `RegisterObeyCommand` TTL from dashboard `dom.events.short_lived_ttl`; notification ring size from `dom.events.notification_ring` (existing rings keep size until load).
- Docs: `docs/players/*`, `docs/authors/*`, `docs/developers/papyrus.md`, KNOWLEDGEBASE aligned to plugin layout, Ext2/Ext3, capture DN, and melt vs tease.

## 0.0.6 (since 0.0.5)

- `dom_get_actor_info` fills thin / slaver / slave buckets (`dom_faction`, trainees, skills, career, orders, experience, love/loyal, virgin, promise, …) — contract: [docs/reference/json-keys.md](docs/reference/json-keys.md)
- Bio load gate uses `DOMActorFaction` (`0006_dom_variables.prompt`); new slices `0016`–`0031` for slaver/slave detail; `0515` skills sentences refined
- `AddNotification`: duplicate anywhere in the ring refreshes timestamp and rotates to newest; fans out to other DOM actors named in the text (`AddNotificationActor`)
- `OnNotificationSent`: player / non-actor / non-slave early returns commented out (wider delivery)
- `OnNotifcationSkip` / aged-notification filter: skip generic trainer / trainee / follow / fetch / punish-trainee status lines
- Docs: `docs/authors/prompts.md`, `docs/authors/events.md`, `docs/reference/json-keys.md` aligned to buckets and notification behavior

## 0.0.5 (since 0.0.3)

- Enabled `SetSendExternalEventsExt3(true)` so Dom melt/orgasm notifications reach `OnNotificationSent` → SexLab Handler DN (Ext3 was off; HUD melt showed while DN denied Dom slaves / Bob-only)
- Split two-person consensual sex into `DOMSlave_Sex_Two_Fucking` (penis) and `DOMSlave_Sex_Two_Giving` (`no_penis`); removed monolithic `DOMSlave_sex_start_2`
- Dropped `style` from punish and three-person sex YAML/Papyrus quest args to stay within SkyrimNet’s 8-parameter limit (2P sex still maps `style`)
- Fixed eligibility lock key to `skyrimnet_sexlab_scene_actor_lock` on Be/Pose/FightForMe/punish/sex category actions
- Tightened `Be_FlatteredSexy` eligibility (`required: true`); `Be_Refused` uses `rejector`
- Hardened null checks for punishment reasons, event registration, and masturbate stop/threads
- Animation-end cleanup now routes through `GetActorsFinishedWithScene` (incl. SexLab clear-animating)
- Moved author docs to `docs/` (players / authors / developers / reference); README/AGENTS/llms updated
- Release zip includes full `SKSE/` again (0.0.3 was scripts-only)
