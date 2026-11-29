# DOM events → SkyrimNet

How Diary of Mine activity reaches the LLM: Direct Narration, aged notifications, and SkyrimNet events. Source: [`SkyrimNet_DOM_Events.psc`](../../Scripts/Source/SkyrimNet_DOM_Events.psc).

See also: [../developers/papyrus.md](../developers/papyrus.md) · [prompts.md](prompts.md) · [punishment.md](punishment.md)

## Why chat can be quiet

DOM emits far more activity than we forward as Direct Narration. Much of it lands in history, short-lived events, or a per-actor **notification ring buffer** that bio prompts age into minutes/hours/days. Occasional manual Direct Narration still helps frame the story you want (see [../players/overview.md](../players/overview.md)).

## Delivery paths

| Path | When | Effect |
|------|------|--------|
| `DirectNarration` | High-signal moments that should speak now | DN via SkyrimNet_SexLab utilities; always runs `SaveActorInfo` first |
| `DirectNarration_Optional` | Most ModEvent / notification handlers | Tries optional DN; on decline → `AddNotification` |
| `RegisterEvent` | Structured facts (e.g. lost virginity, reason to punish) | SkyrimNet event history (not necessarily DN) |
| `RegisterShortLivedEvent` | Ephemeral context | TTL’d event; expires from short-lived store |

`AddPunishmentReason` (API) uses `RegisterEvent("Reason to Punish", …)` — see [punishment.md](punishment.md). Reasons from slave lines come from the decision model through ModEvent `SkyrimNet_DOM_PunishReason` (`OnPunishReasonDecision`, setting `dom.events.punish_decision`). After `DOMOnPunished`, the slave's reply is judged through ModEvent `SkyrimNet_DOM_PunishResponse` (`OnPunishResponse`, setting `dom.events.punish_followup`): `defiant` queues the same reason again, `learned` queues the mapped praise reason and registers `Learned from punishment`. See [punishment.md](punishment.md#punishment-follow-up).

## SaveActorInfo (paused bio JSON)

Every DN / optional-DN path calls `SaveActorInfo(slave)`, which writes:

```
Data/SKSE/Plugins/SkyrimNet_DOM/actors/<DisplayName>.json
```

That file is what prompts use when time is paused (`read_json("SkyrimNet_DOM/actors/<name>.json")`). Live play prefers the `dom_get_actor_info` decorator instead. See [prompts.md](prompts.md). Keys: [../reference/json-keys.md](../reference/json-keys.md).

## What is registered today

On Setup, Events enables DOM external Ext / Ext1 / **Ext3** via **`DOM_API.SetSendExternalEvents*`** (`main.d_api` on quest `DOM01`) and registers a **subset** of ModEvents, plus SexLab anim hooks. Do not call those toggles on `DOM_Core` — they are not runtime methods there. Dashboard settings live at `SKSE/Plugins/SkyrimNet/config/plugins/SkyrimNet_DOM/manifest.yaml` (`dom.events.*`); Papyrus reads `Plugin_SkyrimNet_DOM` via `GetConfig*`.

**Live (examples):** `DOMOnCallForHelp`, `DOMOnKinkDiscovered`, `DOMOnLostVirginity`, `DOMOnRunaway`, `DOMOnMoodChange`, `DOMOnBehaviourChange`, `DOMOnNotificationSent` (needs Ext3), `HookAnimationStart` / `HookAnimationEnd`.

**Ext2 (off by default):** `dom.events.ext2` in the SkyrimNet dashboard. When on, `SetSendExternalEventsExt2(true)` and Ext2 handlers (`DOMOnPraised`, `DOMOnPunished`, inspections, comfort, etc.) register. Default off is spam control. `DOMOnSex` stays with SkyrimNet_SexLab.

**Poses and gestures (player slaves):** `0055_dom_physical_activity.prompt` shows the held pose (`pose`, from `DOM_Actor.poseId` via `slave_poses.json`) in place of `behaviour`, plus the latest idle gesture (`gesture`, about 30 game minutes). When a pose starts (`Events.CheckPoseChange` in the 2s alias scan) or a gesture plays (`OnGesture`), `DirectNarration_Optional` sends a DN when SkyrimNet is idle, otherwise a `dom_pose` / `dom_gesture` event. DOM fires no event for gestures: `SkyrimNet_DOM.dll` hooks `Character::NotifyAnimationGraph`, matches the anim event names that `Register_Gestures` registers (DOM_Core idle forms and pose strings, DOM `Animations.json` lists named in `gestures.json`), and sends ModEvent `SkyrimNet_DOM_Gesture` with a per-slave cooldown. Settings: `dom.events.poses`, `dom.events.gestures`, `dom.events.gesture_cooldown`, and `dom.events.gesture_debug` (logs every anim event on slaves to `SkyrimNet_DOM.log`; use it to add names to `gestures.json` `animation_events`).

**Leash Framework (soft):** with `Leash.esm`/`.esp` loaded, `LeashFramework_OnLeash` (`OnLeashFrameworkLeash`) marks a holder-leashed actor for 60 s. The 2s alias scan (`SyncLeashFollow`) then makes the DOM slave follow the holder (`EnterFollowTarget`, as DOM's own leash command does) once DOM has finished initializing. This keeps a leash from another mod (SkyrimNet_Leashed) from fighting DOM's restrained floor pose after capture.

**Orgasm feed:** Prefer `DOMOnNotificationSent` over `DOMOnOrgasm` (notifications arrive faster in testing). `DOMOnOrgasm` stays unregistered to avoid double-calling `DOMSlave_Orgasmed`. Only Dom melt/climax phrasing (`brain melts`, `mind melts`, `overwhelmed by orgasm`, `submerged by orgasm`, and not `your orgasm`) is routed to `SkyrimNet_SexLab_Handler_DOM`; that branch returns (no DN from Events — Handler / OrgasmCustom owns DN). Do **not** match bare `"orgasm"`: the player-climax tease (`squirms under your grasp as your orgasm submerges you`) is `OnNotifcationSkip` (no DN, no notification ring). Orgasm-control HUD is also not a climax. Without Ext3, melt HUD still shows but ModEvent never fires → SexLab Combined can deny Dom slaves or narrate Bob-only while Dom melt fired.

## Notification ring buffer

`AddNotification` keeps a per-actor ring (JMap keyed by FormID), with game-time stamps. Size is `dom.events.notification_ring` (default **20**). New rings use the current size; existing rings keep theirs until you load a save. A duplicate anywhere in the ring refreshes its timestamp and moves to newest. It also fans out via `AddNotificationActor` to other DOM actors whose display name appears in the text. Bio slice `7200_dom_notifications.prompt` ages these into human-readable windows.

`OnNotificationSent` skips noise via `OnNotifcationSkip` (including generic trainer/trainee/follow/fetch lines and `"was just captured"`). `TryOrder` arms `ShouldSkipEventNarration` for ~4s; `OnNotifcationSkip` / `DirectNarration_Optional` drop vanilla `SendNotificationOrder` and Ext2 order DNs for that slave. Melt/climax still runs first. SexLab StageStart DN is never on this path. Player / non-actor / non-slave early returns are currently commented out — delivery is wider than “DOM slave only.”

**Capture / abduction:** `StartMood` “was just captured” is too late (end of Mind `AfterAssign` / `SetPersonality`). Events instead scans `DOM02.actorAliases` every 2s (`GetMaxActorCount`). `GetActorCount` / `actorArray` stay empty until `UpdateActorArray` after Mind `AfterAssign`. A new player-owned alias (`mind.is_player_slave`) gets required `DirectNarration` (`OnCaptureAssigned`) once per FormID. Existing aliases are seeded on load. Do not hang capture DN on `notificationType == "freshly captured"` — that type is also used for personality/training blurbs.

## SexLab hooks

`HookAnimationStart` / `HookAnimationEnd` keep scene state in sync with SkyrimNet_SexLab. Scene **starts** from YAML go through [actions.md](actions.md) → `SkyrimNet_DOM_Actions` → SexLab scene helpers, not through these ModEvents.

A cuddle / comfort / affection / hug scene (SexLab `Scene.intent` or animation tags) gives each DOM slave in it care comfort once per thread (`ComfortSceneSlaves`, setting `dom.comfort.cuddle`). It is checked at `HookAnimationStart` and at SkyrimNet_SexLab's `SkyrimNet_SexLab_AnimationChanged`, which covers the in-thread "Cuddle after sex" switch.

## Tips

- Prefer changing handlers or DN text in `SkyrimNet_DOM_Events` over editing Diary of Mine.
- If something “never shows up,” check whether its ModEvent is registered, whether Ext toggles were set on `d_api` (not `d_core`), whether Ext3 is on for notifications, and whether it uses optional DN vs `RegisterEvent` only. Capture/abduction DN is `OnCaptureAssigned` (new `DOM02` alias), not `OnNotificationSent`.
- Re-enable Ext2 only deliberately (dashboard **Enable Ext2 events**) — DOM is spammy; optional DN + notifications exist to absorb volume.
