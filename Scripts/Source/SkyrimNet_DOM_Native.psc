Scriptname SkyrimNet_DOM_Native Hidden

;/
Native helpers implemented by SkyrimNet_DOM.dll (DomObedience).
Mode: 0 ungated, 1 order DirectNarration, 2 sex RegisterEvent only.
/;

Int Function KindMode(String kind) Global Native
Int Function KindReason(String kind) Global Native
Int Function KindFacet(String kind) Global Native
Int Function KindTraining(String kind) Global Native

Function ArmSkip(Actor slave, Int ms) Global Native
Bool Function ShouldSkipEventNarration(Actor slave) Global Native
; Echo window after a hotkey/overlay order DN (decorator dom_slave_just_reacted reads it; DOM YAML actions check it).
Function ArmReacted(Actor slave, Int ms) Global Native
Bool Function JustReacted(Actor slave) Global Native

String Function MakeRefuseNarration(String superiorName, String slaveName, String actionDesc) Global Native
String Function MakeObeyNarration(String superiorName, String slaveName, String actionDesc) Global Native
String Function MakeSexOrderEvent(String superiorName, String slaveName, String actionDesc) Global Native

; Gesture watch (Character::NotifyAnimationGraph hook). Matches send ModEvent
; "SkyrimNet_DOM_Gesture" (strArg = key, sender = actor) for actors in the faction.
Function GestureRegisterEvent(String animEvent, String key) Global Native
Function GestureRegisterIdle(Idle idle, String key) Global Native
Function GestureClear() Global Native
Function GestureSetFaction(Faction watched) Global Native
Function GestureSetEnabled(Bool enabled, Int cooldownMs) Global Native
Function GestureSetDebug(Bool enabled) Global Native

; Punishment reasons from SkyrimNet's decision model (prompts/decisions/dom/slave_misbehaved). After each line a
; slave in the faction (rank 1) speaks, an implied reason sends ModEvent "SkyrimNet_DOM_PunishReason"
; (strArg = "<reason token>|<superior FormID, decimal>", sender = slave).
Function PunishDecisionSetFaction(Faction watched) Global Native
Function PunishDecisionSetEnabled(Bool enabled) Global Native
; After DOMOnPunished: judge the slave's next spoken line (30 s) as its reply -> ModEvent SkyrimNet_DOM_PunishResponse
Function PunishFollowupSetEnabled(Bool enabled) Global Native
Function PunishFollowupArm(Actor slave, String reason, Actor superior) Global Native
