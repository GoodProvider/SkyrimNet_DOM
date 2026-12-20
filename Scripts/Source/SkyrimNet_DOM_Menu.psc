Scriptname SkyrimNet_DOM_Menu extends Quest

SkyrimNet_DOM_Actions Property actions Auto

int Property SLAVES_ROW_CAP = 43 AutoReadOnly

Function Trace(String func, String msg, Bool Notification = false) global
    SkyrimNet_DOM_API.Trace_Helper("SkyrimNet_DOM_Menu", func, msg, Notification)
EndFunction

SkyrimNet_DOM_Main Function GetMain()
    SkyrimNet_DOM_Main main = (self as Quest) as SkyrimNet_DOM_Main
    if main
        return main
    endif
    return Game.GetFormFromFile(0x800, "SkyrimNet_DOM.esp") as SkyrimNet_DOM_Main
EndFunction

SkyrimNet_DOM_Actions Function GetActions()
    if actions
        return actions
    endif
    actions = (self as Quest) as SkyrimNet_DOM_Actions
    if actions
        return actions
    endif
    actions = Game.GetFormFromFile(0x800, "SkyrimNet_DOM.esp") as SkyrimNet_DOM_Actions
    return actions
EndFunction

DOM_Keys Function GetKeys()
    SkyrimNet_DOM_Main main = GetMain()
    if main
        return main.d_keys
    endif
    return None
EndFunction

DOM_Core Function GetCore()
    SkyrimNet_DOM_Main main = GetMain()
    if main
        return main.d_core
    endif
    return None
EndFunction

DOM_API Function GetApi()
    SkyrimNet_DOM_Main main = GetMain()
    if main
        return main.d_api
    endif
    return None
EndFunction

DOM_SlaveManager Function GetSlaveManager()
    DOM_Core core = GetCore()
    if core
        return core.DOM02
    endif
    return None
EndFunction

; DOM hotkey wheel (SkyrimNet_DOM_Wheel): while it dispatches, its target and group mode replace the SexLab overlay's
; focus, so a stale overlay focus ("all_slaves") can't turn a single-slave pick into a group order.
Bool wheel_dispatching = false
Actor wheel_target = None
Bool wheel_group = false
String wheel_scope = ""

; scope: "slaves" (All Slaves) | "trainers" (All Trainers) | "" (one actor). See GateOrderGroup.
Function WheelBeginDispatch(Actor target, Bool group, String scope = "")
    wheel_dispatching = true
    wheel_target = target
    wheel_group = group
    wheel_scope = scope
    if group && scope == ""
        wheel_scope = "slaves"
    endif
EndFunction

Function WheelEndDispatch()
    wheel_dispatching = false
    wheel_target = None
    wheel_group = false
    wheel_scope = ""
EndFunction

; The wheel's group scope while it dispatches, "" otherwise (SexLab overlay callers keep the old behaviour).
String Function WheelGroupScope()
    if wheel_dispatching && wheel_group
        return wheel_scope
    endif
    return ""
EndFunction

; DOM's isADOMTrainer set near the player: hired slavers (DOM_Keys.DOM01) and slave trainers (DOM02 is_trainer).
; Distance follows DOMAllOrderSlavers (10000 units). Returns a retained JArray of actors; the caller releases it.
Int Function TrainersNear()
    int arr = JValue.retain(JArray.object())
    Actor player = Game.GetPlayer()
    DOM_Keys keys = GetKeys()
    if keys && keys.DOM01
        int n = keys.DOM01.actorCounter
        int i = 0
        while i < n
            DOM_Actor sl = keys.DOM01.GetActorByIndex(i)
            if sl
                Actor a = sl.GetActorRef()
                if TrainerNear(player, a)
                    JArray.addForm(arr, a)
                endif
            endif
            i += 1
        endwhile
    endif
    DOM_SlaveManager mgr = GetSlaveManager()
    if mgr && mgr.actorAliases
        int n = mgr.GetMaxActorCount()
        int i = 0
        while i < n
            DOM_Actor sl = mgr.actorAliases[i] as DOM_Actor
            if sl && sl.is_trainer
                Actor a = sl.GetActorRef()
                if TrainerNear(player, a)
                    JArray.addForm(arr, a)
                endif
            endif
            i += 1
        endwhile
    endif
    return arr
EndFunction

Bool Function TrainerNear(Actor player, Actor a)
    return a && a != player && !a.IsDead() && a.Is3DLoaded() && !IsFleeingActor(a) && player.GetDistance(a) <= 10000.0
EndFunction

; All Trainers group order. Not DOMDoActionActor: with no DOM_Actor it falls back to DOMAllOrderSlaves.
; Mirrors DOMAllOrderSlavers (is_group_order, no obedience roll) but calls DoOrder directly: RegisterForOrder only
; subscribes when DOM's sendDOMOrders is on, and the order would then wait for DOMSendEvt.sendDOMOrder.
Function TrainersGroupOrder(Actor speaker, String eventName, String type, String desc)
    int arr = TrainersNear()
    int n = JArray.count(arr)
    Actor player = Game.GetPlayer()
    int sent = 0
    int i = 0
    while i < n
        Actor a = JArray.getForm(arr, i) as Actor
        DOM_Actor sl = SlaveOf(a)
        if sl
            sl.is_group_order = true
            sl.DoOrder(player, eventName, type, false)
            sent += 1
        endif
        i += 1
    endwhile
    JValue.release(arr)
    Trace("TrainersGroupOrder", eventName + " type=" + type + " trainers=" + sent)
    if sent == 0
        Debug.Notification("No trainers nearby")
        return
    endif
    TrainersNarration(speaker, desc)
EndFunction

; OrderNarration says "the slaves" for a group; the All Trainers ring addresses the trainers.
Function TrainersNarration(Actor speaker, String orderDesc)
    if !speaker
        speaker = Game.GetPlayer()
    endif
    SkyrimNet_SexLab_Utilities.DirectNarration(speaker.GetDisplayName() + " orders the trainers to " + orderDesc + ".", speaker, None)
EndFunction

; All Trainers ring: trainer management on every trainer (gather | display | unload_all).
Function TM_TrainersAll(Actor speaker, String kind)
    DOM_Keys keys = GetKeys()
    if !keys
        Trace("TM_TrainersAll", "d_keys is None")
        return
    endif
    int arr = TrainersNear()
    int n = JArray.count(arr)
    int i = 0
    while i < n
        Actor a = JArray.getForm(arr, i) as Actor
        if kind == "gather"
            keys.DOMDoGatherTrainees(a)
        elseif kind == "display"
            keys.DOMDoDisplayTrainees(a)
        elseif kind == "unload_all"
            keys.DOMDoUnloadTrainees(a)
        endif
        i += 1
    endwhile
    JValue.release(arr)
    Trace("TM_TrainersAll", kind + " trainers=" + n)
    if n == 0
        Debug.Notification("No trainers nearby")
        return
    endif
    String desc = "gather their trainees"
    if kind == "display"
        desc = "display their trainees"
    elseif kind == "unload_all"
        desc = "unload all their trainees"
    endif
    TrainersNarration(speaker, desc)
EndFunction

Actor Function FocusActor()
    if wheel_dispatching
        return wheel_target
    endif
    return SkyrimNet_SexLab_WebUI.WebUI_GetFocusActor()
EndFunction

String Function FocusKind()
    if wheel_dispatching
        if wheel_group
            return "all_slaves"
        endif
        return "actor"
    endif
    return SkyrimNet_SexLab_WebUI.WebUI_GetFocusKind()
EndFunction

Bool Function IsAllSlaves()
    return FocusKind() == "all_slaves"
EndFunction

Function PushJson(String json)
    if json == ""
        Trace("PushJson", "empty json")
        return
    endif
    SkyrimNet_SexLab_WebUI.WebUI_PushMainPanelData(json)
EndFunction

Function Obey(Actor speaker, Actor target, String desc)
    SkyrimNet_DOM_Actions act = GetActions()
    if act && target
        act.RegisterObeyCommand(target, speaker, desc)
    endif
EndFunction

Function OrderNarration(Actor speaker, Actor target, String orderDesc)
    if !speaker
        speaker = Game.GetPlayer()
    endif
    String who = "the slaves"
    if target
        who = target.GetDisplayName()
    endif
    String msg = speaker.GetDisplayName()+" orders "+who+" to "+orderDesc+"."
    ; source=superior, target=slave — slave-as-source makes SkyrimNet attribute the order to the focus actor
    SkyrimNet_SexLab_Utilities.DirectNarration(msg, speaker, target)
    if target
        Obey(speaker, target, orderDesc)
        if SkyrimNet_DOM_Obedience.NativeReady()
            SkyrimNet_DOM_Native.ArmReacted(target, SkyrimNet_DOM_Obedience.REACTED_MS())
        endif
    endif
EndFunction

; Wheel reason ring: with a custom message the LLM hears the player's words instead of the reason
; ("Player scolds Lydia: "i told you not to cry""). Empty custom = OrderNarration as before.
Int Function CUSTOM_MAX() global
    return 150
EndFunction

String Function CropText(String s, Int n) global
    if StringUtil.GetLength(s) <= n
        return s
    endif
    return StringUtil.Substring(s, 0, n - 2) + ".."
EndFunction

Function ReasonNarration(Actor speaker, Actor target, String orderDesc, String verb, String customMsg)
    if customMsg == ""
        OrderNarration(speaker, target, orderDesc)
        return
    endif
    if !speaker
        speaker = Game.GetPlayer()
    endif
    String msg = speaker.GetDisplayName() + " " + verb + " " + TargetName(target) + ": \"" + CropText(customMsg, CUSTOM_MAX()) + "\""
    Trace("ReasonNarration", msg)
    SkyrimNet_SexLab_Utilities.DirectNarration(msg, speaker, target)
    if target
        Obey(speaker, target, orderDesc)
        if SkyrimNet_DOM_Obedience.NativeReady()
            SkyrimNet_DOM_Native.ArmReacted(target, SkyrimNet_DOM_Obedience.REACTED_MS())
        endif
    endif
EndFunction

; -1 ungated/no dll (caller OrderNarration), 0 refuse, 1/2 already narrated
Int Function GateOrder(Actor speaker, Actor target, String kind, String actionDesc)
    return SkyrimNet_DOM_Obedience.TryOrder(speaker, target, kind, actionDesc)
EndFunction

Function FinishOrder(Actor speaker, Actor target, String actionDesc, Int gateResult)
    if gateResult < 0
        OrderNarration(speaker, target, actionDesc)
    endif
EndFunction

String Function NamedOrderKind(String fn)
    if fn == "stand" || fn == "wait" || fn == "favor" || fn == "bag" || fn == "display"
        return fn
    endif
    if fn == "kneel" || fn == "salute" || fn == "attention" || fn == "naked" || fn == "drink"
        return fn
    endif
    if fn == "shower" || fn == "bath_me" || fn == "bath_you" || fn == "look" || fn == "turn" || fn == "come"
        return fn
    endif
    if fn == "follow_actor" || fn == "noweapons" || fn == "weapons" || fn == "noarmor" || fn == "armor"
        return fn
    endif
    return ""
EndFunction

String Function OrderEventKind(String eventName)
    if eventName == "Follow"
        return "follow"
    elseif eventName == "StandStill" || eventName == "WaitHere"
        return "stand"
    elseif eventName == "Display"
        return "display"
    elseif eventName == "Kneel"
        return "kneel"
    elseif eventName == "Salute"
        return "salute"
    elseif eventName == "Attention"
        return "attention"
    elseif eventName == "Masturbate"
        return "masturbate"
    elseif eventName == "BeNaked" || eventName == "DontBeNaked"
        return "naked"
    elseif eventName == "BeRespectful"
        return "respectful"
    elseif eventName == "BeSilent"
        return "silent"
    elseif eventName == "FightForMe" || eventName == "DontFightForMe"
        return "fight"
    elseif eventName == "WalkOnFour"
        return "walk4"
    elseif eventName == "ComeHere"
        return "come"
    elseif eventName == "LookAtMe"
        return "look"
    elseif eventName == "DrinkThis"
        return "drink"
    elseif eventName == "InBag"
        return "bag"
    elseif eventName == "Work"
        return "work"
    elseif eventName == "NoOrgasm" || eventName == "FreeOrgasm"
        return "orgasm"
    elseif eventName == "Shower"
        return "shower"
    elseif eventName == "TurnAround"
        return "turn"
    elseif eventName == "WearAll"
        return "naked"
    elseif eventName == "StripWeapons"
        return "noweapons"
    elseif eventName == "StripArmor"
        return "noarmor"
    elseif eventName == "FollowIfPosing"
        return "follow"
    elseif eventName == "DoChair"
        return "chair"
    elseif eventName == "DoLight"
        return "light"
    elseif eventName == "DoFlowers"
        return "flowers"
    elseif eventName == "DoDrinks"
        return "drinks"
    elseif eventName == "DoCute"
        return "cute"
    elseif eventName == "DoDance"
        return "dance"
    elseif eventName == "DoMusic"
        return "music"
    elseif eventName == "DoSubmissive"
        return "submissive"
    elseif eventName == "DoAssPresentation"
        return "ass"
    elseif eventName == "DoBreastPresentation"
        return "breasts"
    elseif eventName == "DoPussyPresentation"
        return "pussy"
    endif
    return ""
EndFunction

; Group orders DOM narrates itself, one event per slave (OnPraised, OnUndress, ...): the menu adds no DN.
Bool Function DomNarratesGroupEvent(String eventName)
    return eventName == "Praise" || eventName == "Scold" || eventName == "Insult" || eventName == "Flatter" \
        || eventName == "Threaten" || eventName == "Promise" || eventName == "Strip" || eventName == "StripAll"
EndFunction

; his / her from the actor's sex in game (not from the name).
String Function Possessive(Actor akActor)
    if akActor && akActor.GetLeveledActorBase().GetSex() == 1
        return "her"
    endif
    return "his"
EndFunction

; Words after "{speaker} orders {his} slaves to " for a group order event; "" when unknown.
String Function GroupOrderDesc(Actor speaker, String eventName, String type)
    String who = SpeakerName(speaker)
    if eventName == "Follow"
        return "follow"
    elseif eventName == "FollowIfPosing"
        return "stop posing and follow"
    elseif eventName == "StandStill"
        return "stand still"
    elseif eventName == "WaitHere"
        return "wait here"
    elseif eventName == "Kneel"
        return "kneel"
    elseif eventName == "Attention"
        return "stand at attention"
    elseif eventName == "Display"
        return "display themselves"
    elseif eventName == "Salute"
        return "salute"
    elseif eventName == "Masturbate"
        return "masturbate"
    elseif eventName == "BeNaked"
        return "stay naked"
    elseif eventName == "DontBeNaked"
        return "get dressed"
    elseif eventName == "WearAll"
        return "wear everything they carry"
    elseif eventName == "StripWeapons"
        return "put away their weapons"
    elseif eventName == "StripArmor"
        return "take off their armor"
    elseif eventName == "EquipInventoryForced"
        return "put their gear back on"
    elseif eventName == "Shower"
        return "wash themselves"
    elseif eventName == "LookAtMe"
        return "look at "+who
    elseif eventName == "TurnAround"
        return "turn around"
    elseif eventName == "ComeHere"
        return "come to "+who
    elseif eventName == "DrinkThis"
        if type == "alcohol"
            return "drink alcohol"
        endif
        return "drink a potion"
    elseif eventName == "MarkMe"
        return "be marked as "+who+"'s property"
    elseif eventName == "BrandMe"
        return "be branded with "+who+"'s brand"
    elseif eventName == "AddGag"
        return "be gagged"
    elseif eventName == "AddBlindfold"
        return "be blindfolded"
    elseif eventName == "AddGagAndBlindfold"
        return "be gagged and blindfolded"
    elseif eventName == "RemoveGag"
        return "have their gags removed"
    elseif eventName == "RemoveBlindfold"
        return "have their blindfolds removed"
    elseif eventName == "RemoveGagAndBlindfold"
        return "have their gags and blindfolds removed"
    elseif eventName == "InBag"
        return "crawl into burlap sacks"
    elseif eventName == "OutBag"
        return "come out of their burlap sacks"
    elseif eventName == "GatherBag"
        return "stay in their sacks while "+who+" gathers them"
    elseif eventName == "BeRespectful"
        return "be respectful"
    elseif eventName == "BeSilent"
        return "stay silent"
    elseif eventName == "FightForMe"
        return "fight for "+who
    elseif eventName == "DontFightForMe"
        return "stop fighting for "+who
    elseif eventName == "FreeOrgasm"
        return "orgasm freely"
    elseif eventName == "NoOrgasm"
        return "deny themselves any orgasm"
    elseif eventName == "Work"
        return "work"
    elseif eventName == "TieUp"
        return "be tied up"
    elseif eventName == "Chain"
        return "be chained"
    elseif eventName == "Post"
        return "be tied to posts"
    elseif eventName == "Cage"
        return "get into cages"
    elseif eventName == "Cross"
        return "be put on crosses"
    elseif eventName == "Pillory"
        return "be locked in pillories"
    elseif eventName == "Wheel"
        return "be bound to wheels"
    elseif eventName == "Untie"
        return "be untied"
    elseif eventName == "DoChair"
        return "pose on a chair"
    elseif eventName == "DoLight"
        return "hold up a light"
    elseif eventName == "DoFlowers"
        return "pose with flowers"
    elseif eventName == "DoDrinks"
        return "serve drinks"
    elseif eventName == "DoCute"
        return "pose cutely"
    elseif eventName == "DoDance"
        return "dance"
    elseif eventName == "DoMusic"
        return "play music"
    elseif eventName == "DoSubmissive"
        return "take a submissive pose"
    elseif eventName == "DoAssPresentation"
        return "present their asses"
    elseif eventName == "DoBreastPresentation"
        return "present their breasts"
    elseif eventName == "DoPussyPresentation"
        return "present their pussies"
    endif
    return ""
EndFunction

; "Mary", "Mary and Sue", "Mary, Sue and Ann"
String Function JoinNames(int names)
    int n = JArray.count(names)
    String out = ""
    int i = 0
    while i < n
        if i > 0
            if i == n - 1
                out += " and "
            else
                out += ", "
            endif
        endif
        out += JArray.getStr(names, i)
        i += 1
    endwhile
    return out
EndFunction

; One combined line for a group order: "{speaker} orders {his} slaves to {desc}. Mary obeys. Sue refuses."
; sexOrder: obedience mode 2 (masturbate) is a RegisterEvent when nobody refused; SexLab narrates the scenes.
; Releases both arrays.
Function GroupNarration(Actor speaker, String desc, int obeyed, int refused, Actor first, Bool sexOrder)
    if !speaker
        speaker = Game.GetPlayer()
    endif
    String msg = SpeakerName(speaker)+" orders "+Possessive(speaker)+" slaves to "+desc+"."
    int no = JArray.count(obeyed)
    int nr = JArray.count(refused)
    if no == 1
        msg += " "+JoinNames(obeyed)+" obeys."
    elseif no > 1
        msg += " "+JoinNames(obeyed)+" obey."
    endif
    if nr == 1
        msg += " "+JoinNames(refused)+" refuses."
    elseif nr > 1
        msg += " "+JoinNames(refused)+" refuse."
    endif
    JValue.release(obeyed)
    JValue.release(refused)
    Trace("GroupNarration", msg)
    if sexOrder && nr == 0
        SkyrimNetApi.RegisterEvent("Order", msg, speaker, first)
    else
        SkyrimNet_SexLab_Utilities.DirectNarration(msg, speaker, first)
    endif
EndFunction

Function GateOrderGroup(Actor speaker, DOM_Keys keys, String kind, String actionDesc, String eventName, String type, Bool slavers)
    if !keys
        return
    endif
    String desc = GroupOrderDesc(speaker, eventName, type)
    if desc == ""
        desc = actionDesc
    endif
    ; Wheel pulldown scope: All Slaves reaches slaves only, All Trainers reaches DOM's trainer set only.
    String scope = WheelGroupScope()
    if scope == "trainers"
        TrainersGroupOrder(speaker, eventName, type, desc)
        return
    elseif scope == "slaves"
        slavers = false
    endif
    if kind == "" || !SkyrimNet_DOM_Obedience.NativeReady()
        if slavers
            keys.DOMAllOrderSlavesAndSlavers(eventName, type, false)
        else
            keys.DOMAllOrderSlaves(eventName, type, false)
        endif
        if !DomNarratesGroupEvent(eventName)
            OrderNarration(speaker, None, desc)
        endif
        return
    endif
    DOM_SlaveManager mgr = GetSlaveManager()
    Actor player = Game.GetPlayer()
    if !mgr || !mgr.actorAliases
        return
    endif
    ; One quiet roll per slave, then one combined DN (wheels.md section 3 rule 3).
    int obeyed = JValue.retain(JArray.object())
    int refused = JValue.retain(JArray.object())
    Actor first = None
    Bool sexOrder = false
    int n = mgr.GetMaxActorCount()
    int i = 0
    while i < n
        DOM_Actor slave = mgr.actorAliases[i] as DOM_Actor
        Actor akRef = None
        if slave
            akRef = slave.GetActorRef()
        endif
        if akRef && akRef != player && !IsFleeingActor(akRef)
            Int r = SkyrimNet_DOM_Obedience.TryOrderQuiet(speaker, akRef, kind, desc)
            if !first
                first = akRef
            endif
            if r == 0
                JArray.addStr(refused, akRef.GetDisplayName())
            else
                if r == 2
                    sexOrder = true
                endif
                keys.DOMDoActionActor(akRef, eventName, type, false)
                JArray.addStr(obeyed, akRef.GetDisplayName())
            endif
        endif
        i += 1
    endwhile
    if JArray.count(obeyed) + JArray.count(refused) == 0
        JValue.release(obeyed)
        JValue.release(refused)
        Trace("GateOrderGroup", "no slaves for "+eventName)
        return
    endif
    GroupNarration(speaker, desc, obeyed, refused, first, sexOrder)
EndFunction

Function SpeakAsPlayer(Actor speaker, Actor target, String line)
    if line != ""
        SkyrimNetApi.TransformDialogue(line)
    endif
    if target
        Obey(speaker, target, line)
    endif
EndFunction

String Function TargetName(Actor target)
    if target
        return target.GetDisplayName()
    endif
    return "them"
EndFunction

String Function SpeakerName(Actor speaker)
    if !speaker
        speaker = Game.GetPlayer()
    endif
    if speaker
        return speaker.GetDisplayName()
    endif
    return "I"
EndFunction

Actor Function ActorFromId(String otherId)
    if otherId == ""
        return None
    endif
    int fid = otherId as Int
    return Game.GetFormEx(fid) as Actor
EndFunction

Function PushCascade(int root)
    ; Lowercase keys — Skyrim string pool remaps name/label/options casing.
    String json = SkyrimNet_SexLab_Utilities.ObjectToLowerCaseKeyJson(root)
    JValue.release(root)
    if json == "" || json == "null" || json == "{}"
        Trace("PushCascade", "empty json")
        return
    endif
    Trace("PushCascade", "json length="+StringUtil.GetLength(json))
    SkyrimNet_SexLab_WebUI.WebUI_PushCascadeChoices(json)
EndFunction

int Function ChoicePapyrus(String label, String execFn, Bool closeLeaves)
    int opt = JMap.object()
    JMap.setStr(opt, "type", "papyrus")
    JMap.setStr(opt, "label", label)
    JMap.setStr(opt, "plugin", "SkyrimNet_DOM.esp")
    JMap.setStr(opt, "questFormId", "0x800")
    JMap.setStr(opt, "scriptName", "SkyrimNet_DOM_Menu")
    JMap.setStr(opt, "executionFunctionName", execFn)
    JMap.setInt(opt, "closeWebUI", closeLeaves as Int)
    int maps = JArray.object()
    JMap.setObj(opt, "parameterMapping", maps)
    int m1 = JMap.object()
    JMap.setStr(m1, "type", "speaker")
    JMap.setStr(m1, "name", "speaker")
    JArray.addObj(maps, m1)
    int m2 = JMap.object()
    JMap.setStr(m2, "type", "target")
    JMap.setStr(m2, "name", "target")
    JArray.addObj(maps, m2)
    return opt
EndFunction

Function ChoiceStatic(int opt, String name, String value)
    int maps = JMap.getObj(opt, "parameterMapping")
    int m = JMap.object()
    JMap.setStr(m, "type", "static")
    JMap.setStr(m, "name", name)
    JMap.setStr(m, "value", value)
    JArray.addObj(maps, m)
EndFunction

Function ChoiceDynamic(int opt, String name)
    int maps = JMap.getObj(opt, "parameterMapping")
    int m = JMap.object()
    JMap.setStr(m, "type", "dynamic")
    JMap.setStr(m, "name", name)
    JArray.addObj(maps, m)
EndFunction

; Choice entry for panel: fields (pool-safe keys; avoid name/label/value/options).
int Function FieldOption(String value, String label)
    int o = JMap.object()
    JMap.setStr(o, "val", value)
    JMap.setStr(o, "caption", label)
    return o
EndFunction

int Function MappingST()
    int maps = JArray.object()
    int m1 = JMap.object()
    JMap.setStr(m1, "type", "speaker")
    JMap.setStr(m1, "name", "speaker")
    JArray.addObj(maps, m1)
    int m2 = JMap.object()
    JMap.setStr(m2, "type", "target")
    JMap.setStr(m2, "name", "target")
    JArray.addObj(maps, m2)
    return maps
EndFunction

String Function YesNo(Bool v)
    if v
        return "yes"
    endif
    return "no"
EndFunction

String Function OnOff(Bool v)
    if v
        return "on"
    endif
    return "off"
EndFunction

Function AddField(int fields, String id, String label, String value)
    int f = JMap.object()
    JMap.setStr(f, "id", id)
    JMap.setStr(f, "label", label)
    JMap.setStr(f, "value", value)
    JArray.addObj(fields, f)
EndFunction

Function AddToggle(int controls, String id, String label, Bool on)
    int c = JMap.object()
    JMap.setStr(c, "id", id)
    JMap.setStr(c, "label", label)
    JMap.setStr(c, "widget", "toggle")
    JMap.setInt(c, "value", on as Int)
    JArray.addObj(controls, c)
EndFunction

Function AddSelect(int controls, String id, String label, String value, int options)
    int c = JMap.object()
    JMap.setStr(c, "id", id)
    JMap.setStr(c, "label", label)
    JMap.setStr(c, "widget", "select")
    JMap.setStr(c, "value", value)
    JMap.setObj(c, "options", options)
    JArray.addObj(controls, c)
EndFunction

Function AddButton(int controls, String id, String label, String value)
    int c = JMap.object()
    JMap.setStr(c, "id", id)
    JMap.setStr(c, "label", label)
    JMap.setStr(c, "widget", "button")
    JMap.setStr(c, "value", value)
    JArray.addObj(controls, c)
EndFunction

int Function SelectOption(String id, String label)
    int o = JMap.object()
    JMap.setStr(o, "id", id)
    JMap.setStr(o, "label", label)
    return o
EndFunction

String Function NestedStr(int obj, String mapName, String sub)
    int nested = JMap.getObj(obj, mapName)
    if nested == 0
        return ""
    endif
    return JMap.getStr(nested, sub, "")
EndFunction

String Function NestedIntStr(int obj, String mapName, String sub)
    int nested = JMap.getObj(obj, mapName)
    if nested == 0
        return ""
    endif
    return JMap.getInt(nested, sub, 0) as String
EndFunction

String Function NestedFltStr(int obj, String mapName, String sub)
    int nested = JMap.getObj(obj, mapName)
    if nested == 0
        return ""
    endif
    return JMap.getFlt(nested, sub, 0.0) as String
EndFunction

String Function TrainerLabel(DOM_Actor slave)
    if !slave
        return ""
    endif
    if slave.is_trainer
        return "trainer"
    endif
    DOM_Actor trainer = slave.GetTrainer()
    if trainer
        Actor tref = trainer.akRef
        if tref
            return tref.GetDisplayName()
        endif
        return trainer.getName()
    endif
    return ""
EndFunction

String Function DutyLabel(DOM_Actor slave)
    if !slave
        return ""
    endif
    if slave.is_jailed
        return "jailed"
    endif
    String duty = slave.GetOnDutyTitle()
    if duty != ""
        return duty
    endif
    return ""
EndFunction

String Function RestrainedLabel(DOM_Actor slave)
    if !slave
        return ""
    endif
    if slave.is_jailed
        return "jailed"
    endif
    if slave.is_restrained || slave.is_bounded
        return "restrained"
    endif
    return ""
EndFunction

String Function PunishmentLabel(DOM_Actor slave, DOM_Core core)
    if !slave || !slave.mind
        return ""
    endif
    DOM_Mind mind = slave.mind
    String current = mind.current_punishment_reason_name
    if current != "" && current != "no reason"
        return current
    endif
    if core
        int idx = mind.GetNextPunishmentReasonByIndex()
        return core.GetJSONPunishmentReasonNameByIndex(idx, slave.actorSex)
    endif
    return ""
EndFunction

DOM_Actor Function SlaveOf(Actor akActor)
    DOM_API api = GetApi()
    if api && akActor
        return api.GetDOMActor(akActor)
    endif
    return None
EndFunction

Bool Function IsFleeingActor(Actor akActor)
    DOM_Core core = GetCore()
    if core && akActor
        return core.IsFleeing(akActor)
    endif
    return false
EndFunction

int Function FurnitureIndex(String flag)
    if flag == "random" || flag == ""
        return Utility.RandomInt(0, 6)
    endif
    return flag as Int
EndFunction

Bool Function ReasonListed(DOM_Mind mind, int n, String reason)
    if !mind || reason == ""
        return false
    endif
    int i = 0
    while i < n
        if mind.GetNextPunishmentReason(i) == reason
            return true
        endif
        i += 1
    endwhile
    return false
EndFunction

Bool Function PraiseListed(DOM_Mind mind, int n, String reason)
    if !mind || reason == ""
        return false
    endif
    int i = 0
    while i < n
        if mind.GetNextPraiseReason(i) == reason
            return true
        endif
        i += 1
    endwhile
    return false
EndFunction

Function TM_ModeOpened()
    Trace("TM_ModeOpened", "--- DOM ControlPanel mode")
EndFunction

Function TM_ModeClosed()
    Trace("TM_ModeClosed", "--- left DOM ControlPanel mode")
EndFunction

Function TM_StatusPanelClose()
    Trace("TM_StatusPanelClose", "---")
EndFunction

Function TM_SlavesPanelClose()
    Trace("TM_SlavesPanelClose", "---")
EndFunction

Function TM_StatusPanelOpen()
    if wheel_dispatching
        return
    endif
    if IsAllSlaves()
        PushJson(TM_BuildGroupStatusJson())
        return
    endif
    Actor target = FocusActor()
    if !target
        Trace("TM_StatusPanelOpen", "no focus actor")
        return
    endif
    PushJson(TM_BuildSlaveStatusJson(target))
EndFunction

Function TM_SlavesPanelOpen()
    PushJson(TM_BuildSlavesTableJson())
EndFunction

; MainPanels 0850_dom_info.json openFunction (also re-run by SexLab on a ControlPanel target change).
Function WebUI_DomInfoOpen()
    SkyrimNet_DOM_Events events = (self as Quest) as SkyrimNet_DOM_Events
    SkyrimNet_DOM_Main main = (self as Quest) as SkyrimNet_DOM_Main
    Bool showEnjoyment = main && main.show_enjoyment
    PushJson(SkyrimNet_DOM_InfoPanel.BuildPanelJson(GetCore(), events, FocusActor(), showEnjoyment))
EndFunction

; MainPanels 0860_dom_slave_debug.json openFunction (DOMSlaveDebug, only listed when dom.debug.enabled).
Function WebUI_DomDebugOpen()
    SkyrimNet_DOM_Main main = GetMain()
    Bool enabled = main && main.debug_mode
    PushJson(SkyrimNet_DOM_DebugPanel.BuildJson(GetCore(), FocusActor(), enabled))
EndFunction

; actor_form Save: value = JSON object of the changed field ids. SexLab closes the overlay (closeWebUI).
Function WebUI_DomDebugSave(Actor speaker, Actor target, String control, String value)
    SkyrimNet_DOM_Main main = GetMain()
    if !(main && main.debug_mode)
        Trace("WebUI_DomDebugSave", "debug mode is off; ignored")
        return
    endif
    if target == None
        target = FocusActor()
    endif
    SkyrimNet_DOM_DebugPanel.Apply(GetCore(), target, value)
    if SkyrimNet_SexLab_WebUI.WebUI_IsOverlayVisible()
        SkyrimNet_SexLab_WebUI.WebUI_CloseOverlay()
    endif
EndFunction

String Function TM_BuildGroupStatusJson()
    int owned = 0
    int nearby = 0
    int on_duty = 0
    int restrained = 0
    DOM_SlaveManager mgr = GetSlaveManager()
    Actor player = Game.GetPlayer()
    if mgr && mgr.actorAliases
        int n = mgr.GetMaxActorCount()
        int i = 0
        while i < n
            DOM_Actor slave = mgr.actorAliases[i] as DOM_Actor
            Actor akRef = None
            if slave
                akRef = slave.GetActorRef()
            endif
            if akRef && akRef != player
                owned += 1
                if akRef.Is3DLoaded()
                    nearby += 1
                endif
                if slave.GetOnDutyTitle() != ""
                    on_duty += 1
                endif
                if slave.is_restrained || slave.is_jailed || slave.is_bounded
                    restrained += 1
                endif
            endif
            i += 1
        endwhile
    endif

    int root = JMap.object()
    JMap.setStr(root, "panel", "actor_detail")
    JMap.setStr(root, "id", "status")
    JMap.setStr(root, "label", "All Slaves")
    JMap.setStr(root, "plugin", "SkyrimNet_DOM.esp")
    JMap.setStr(root, "questFormId", "0x800")
    JMap.setStr(root, "scriptName", "SkyrimNet_DOM_Menu")
    JMap.setStr(root, "applyFunction", "TM_StatusApply")
    int fields = JArray.object()
    JMap.setObj(root, "fields", fields)
    AddField(fields, "owned", "Owned", owned as String)
    AddField(fields, "nearby", "Nearby", nearby as String)
    AddField(fields, "on_duty", "On duty", on_duty as String)
    AddField(fields, "restrained", "Restrained", restrained as String)
    int controls = JArray.object()
    JMap.setObj(root, "controls", controls)
    AddButton(controls, "respectful", "Respectful", "1")
    AddButton(controls, "silent", "Silent", "1")
    AddButton(controls, "fight", "Fight for me", "1")
    AddButton(controls, "orgasm", "Free orgasm", "1")
    AddButton(controls, "noorgasm", "No orgasm", "1")
    int options = JArray.object()
    JArray.addObj(options, SelectOption("maid", "maid"))
    JArray.addObj(options, SelectOption("work:1", "mine"))
    JArray.addObj(options, SelectOption("work:2", "cut wood"))
    JArray.addObj(options, SelectOption("work:3", "cook"))
    JArray.addObj(options, SelectOption("work:4", "forage"))
    JArray.addObj(options, SelectOption("work:5", "harvest"))
    JArray.addObj(options, SelectOption("work:6", "create"))
    JArray.addObj(options, SelectOption("jail:1", "jail standstill"))
    JArray.addObj(options, SelectOption("jail:2", "jail wait"))
    JArray.addObj(options, SelectOption("jail:3", "jail tied"))
    JArray.addObj(options, SelectOption("jail:4", "jail cuffs back"))
    JArray.addObj(options, SelectOption("jail:5", "jail cuffs front"))
    JArray.addObj(options, SelectOption("jail:6", "jail cuffs crossed"))
    JArray.addObj(options, SelectOption("jail:7", "jail cuffed"))
    AddSelect(controls, "task", "Task", "", options)
    String json = SkyrimNet_SexLab_Utilities.ObjectToLowerCaseKeyJson(root)
    JValue.release(root)
    return json
EndFunction

String Function TM_BuildSlaveStatusJson(Actor akActor)
    int root = JMap.object()
    JMap.setStr(root, "panel", "actor_detail")
    JMap.setStr(root, "id", "status")
    JMap.setStr(root, "plugin", "SkyrimNet_DOM.esp")
    JMap.setStr(root, "questFormId", "0x800")
    JMap.setStr(root, "scriptName", "SkyrimNet_DOM_Menu")
    JMap.setStr(root, "applyFunction", "TM_StatusApply")
    int fields = JArray.object()
    JMap.setObj(root, "fields", fields)
    int controls = JArray.object()
    JMap.setObj(root, "controls", controls)

    String name = ""
    if akActor
        name = akActor.GetDisplayName()
    endif
    JMap.setStr(root, "label", name)

    String info = SkyrimNet_DOM_Decorators.Get_Actor_Info(akActor)
    int src = 0
    if info != ""
        src = JValue.objectFromPrototype(info)
    endif

    AddField(fields, "name", "Name", name)
    if src != 0
        AddField(fields, "title", "Title", JMap.getStr(src, "title", ""))
        AddField(fields, "owner", "Owner", JMap.getStr(src, "owner", ""))
        AddField(fields, "faction", "Faction", JMap.getStr(src, "dom_faction", ""))
        AddField(fields, "behaviour", "Standing order", JMap.getStr(src, "behaviour", ""))
        AddField(fields, "mood", "Mood", JMap.getStr(src, "mood_sentence", ""))
        AddField(fields, "obedient", "Obedient", YesNo(JMap.getInt(src, "is_obedient", 0) != 0))
        AddField(fields, "submission", "Submission", NestedIntStr(src, "training_mind", "submission"))
        AddField(fields, "resignation", "Resignation", NestedIntStr(src, "training_mind", "resignation"))
        AddField(fields, "humiliation", "Humiliation", NestedIntStr(src, "training_mind", "humiliation"))
        AddField(fields, "fear", "Fear", NestedIntStr(src, "training_mind", "fear"))
        AddField(fields, "respect", "Respect", NestedIntStr(src, "training_mind", "respect"))
        AddField(fields, "vaginal", "Vaginal", NestedFltStr(src, "training_sex", "vaginal"))
        AddField(fields, "anal", "Anal", NestedFltStr(src, "training_sex", "anal"))
        AddField(fields, "oral", "Oral", NestedFltStr(src, "training_sex", "oral"))
        AddField(fields, "next_punishment", "Next punishment", NestedStr(src, "punishment", "next_reason"))
        AddField(fields, "current_punishment", "Current punishment", NestedStr(src, "punishment", "current_reason_name"))
        AddField(fields, "restrained", "Restrained", YesNo(JMap.getInt(src, "is_restrained", 0) != 0))
        AddField(fields, "bound", "Bound", YesNo(JMap.getInt(src, "is_bound", 0) != 0))
        AddField(fields, "jailed", "Jailed", YesNo(JMap.getInt(src, "is_jailed", 0) != 0))
        AddField(fields, "respectful_order", "Respectful order", YesNo(NestedIntStr(src, "orders", "should_be_respectful") == "1"))
        AddField(fields, "silent_order", "Silent order", YesNo(NestedIntStr(src, "orders", "should_be_silent") == "1"))
        AddField(fields, "no_orgasm", "No orgasm", YesNo(NestedIntStr(src, "orders", "should_be_no_orgasm") == "1"))
        AddField(fields, "arousal", "Arousal", JMap.getFlt(src, "arousal_factor", 0.0) as String)
        AddField(fields, "promise", "Promise", JMap.getStr(src, "promise_oath", ""))
        AddField(fields, "love_desire", "Desire", NestedFltStr(src, "love", "desire"))
        AddField(fields, "loyal_devotion", "Devotion", NestedFltStr(src, "loyal", "devotion"))
    endif

    DOM_API api = GetApi()
    DOM_Actor slave = None
    if api && akActor
        slave = api.GetDOMActor(akActor)
    endif
    AddField(fields, "trainer", "Trainer", TrainerLabel(slave))
    AddField(fields, "duty", "Duty", DutyLabel(slave))

    DOM_Core core = GetCore()
    if core && akActor
        AddField(fields, "stats", "Stats", core.NPCStatsMessage(akActor))
        AddField(fields, "mood_long", "Mood text", core.NPCMoodMessage(akActor))
        AddField(fields, "traits", "Traits", core.DOMTraitsMessage(akActor))
        AddField(fields, "feelings", "Feelings", core.NPCFeelingsMessage(akActor))
    endif

    DOM_Mind mind = None
    if slave
        mind = slave.mind
    endif
    Bool isSlave = false
    if src != 0
        isSlave = JMap.getInt(src, "is_slave", 0) != 0
    endif
    if isSlave && mind
        AddToggle(controls, "respectful", "Respectful", mind.should_be_respectful)
        AddToggle(controls, "silent", "Silent", mind.should_be_silent)
        AddToggle(controls, "fight", "Fight for me", mind.should_fight_for_player)
        AddToggle(controls, "orgasm", "Orgasm allowed", !mind.should_be_noorgasm)

        int options = JArray.object()
        JArray.addObj(options, SelectOption("maid", "maid"))
        JArray.addObj(options, SelectOption("work:1", "mine"))
        JArray.addObj(options, SelectOption("work:2", "cut wood"))
        JArray.addObj(options, SelectOption("work:3", "cook"))
        JArray.addObj(options, SelectOption("work:4", "forage"))
        JArray.addObj(options, SelectOption("work:5", "harvest"))
        JArray.addObj(options, SelectOption("work:6", "create"))
        JArray.addObj(options, SelectOption("jail:1", "jail standstill"))
        JArray.addObj(options, SelectOption("jail:2", "jail wait"))
        JArray.addObj(options, SelectOption("jail:3", "jail tied"))
        JArray.addObj(options, SelectOption("jail:4", "jail cuffs back"))
        JArray.addObj(options, SelectOption("jail:5", "jail cuffs front"))
        JArray.addObj(options, SelectOption("jail:6", "jail cuffs crossed"))
        JArray.addObj(options, SelectOption("jail:7", "jail cuffed"))
        AddSelect(controls, "task", "Task", "", options)
    endif

    String json = SkyrimNet_SexLab_Utilities.ObjectToLowerCaseKeyJson(root)
    JValue.release(root)
    if src != 0
        JValue.release(src)
    endif
    return json
EndFunction

String Function TM_BuildSlavesTableJson()
    int root = JMap.object()
    JMap.setStr(root, "panel", "data_table")
    JMap.setStr(root, "id", "slaves")
    JMap.setStr(root, "label", "Slaves")
    int columns = JArray.object()
    JMap.setObj(root, "columns", columns)
    AddField(columns, "name", "Name", "")
    AddField(columns, "trainer", "Trainer", "")
    AddField(columns, "order", "Standing order", "")
    AddField(columns, "duty", "Duty", "")
    AddField(columns, "respectful", "Respectful", "")
    AddField(columns, "silent", "Silent", "")
    AddField(columns, "fight", "Fight", "")
    AddField(columns, "orgasm", "Orgasm", "")
    AddField(columns, "restrained", "Restrained/jailed", "")
    AddField(columns, "punishment", "Next punishment", "")

    int rows = JArray.object()
    JMap.setObj(root, "rows", rows)
    Bool truncated = false
    int added = 0
    DOM_SlaveManager mgr = GetSlaveManager()
    DOM_Core core = GetCore()
    Actor player = Game.GetPlayer()
    if mgr && mgr.actorAliases
        int n = mgr.GetMaxActorCount()
        int i = 0
        while i < n
            DOM_Actor slave = mgr.actorAliases[i] as DOM_Actor
            Actor akRef = None
            if slave
                akRef = slave.GetActorRef()
            endif
            if akRef && akRef != player
                if added >= SLAVES_ROW_CAP
                    truncated = true
                else
                    DOM_Mind mind = slave.mind
                    int row = JMap.object()
                    JMap.setInt(row, "formId", akRef.GetFormID())
                    int cells = JArray.object()
                    JMap.setObj(row, "cells", cells)
                    JArray.addStr(cells, akRef.GetDisplayName())
                    JArray.addStr(cells, TrainerLabel(slave))
                    JArray.addStr(cells, slave.GetBehaviourTitle())
                    JArray.addStr(cells, DutyLabel(slave))
                    if mind
                        JArray.addStr(cells, OnOff(mind.should_be_respectful))
                        JArray.addStr(cells, OnOff(mind.should_be_silent))
                        JArray.addStr(cells, OnOff(mind.should_fight_for_player))
                        JArray.addStr(cells, OnOff(!mind.should_be_noorgasm))
                    else
                        JArray.addStr(cells, "")
                        JArray.addStr(cells, "")
                        JArray.addStr(cells, "")
                        JArray.addStr(cells, "")
                    endif
                    JArray.addStr(cells, RestrainedLabel(slave))
                    JArray.addStr(cells, PunishmentLabel(slave, core))
                    JArray.addObj(rows, row)
                    added += 1
                endif
            endif
            i += 1
        endwhile
    endif
    JMap.setInt(root, "truncated", truncated as Int)

    String json = SkyrimNet_SexLab_Utilities.ObjectToLowerCaseKeyJson(root)
    JValue.release(root)
    return json
EndFunction

Function TM_StatusApply(Actor speaker, Actor target, String control, String value)
    DOM_Keys keys = GetKeys()
    if !keys
        Trace("TM_StatusApply", "d_keys is None")
        return
    endif
    Bool group = IsAllSlaves()
    if !group && !target
        target = FocusActor()
    endif
    if group
        TM_StatusApplyGroup(speaker, keys, control, value)
        TM_StatusPanelOpen()
        return
    endif
    if !target
        Trace("TM_StatusApply", "no target")
        return
    endif
    if IsFleeingActor(target)
        Trace("TM_StatusApply", "fleeing")
        return
    endif
    Bool wantOn = value == "1" || value == "true" || value == "on"
    DOM_Actor slave = SlaveOf(target)
    DOM_Mind mind = None
    if slave
        mind = slave.mind
    endif

    String orderDesc = control
    String kind = control
    ; The DN says which way the toggle goes ("... to stop acting respectful. Mary obeys.").
    if control == "respectful"
        orderDesc = "be respectful"
        if !wantOn
            orderDesc = "stop acting respectful"
        endif
    elseif control == "silent"
        orderDesc = "stay silent"
        if !wantOn
            orderDesc = "speak freely again"
        endif
    elseif control == "fight"
        orderDesc = "fight for "+SpeakerName(speaker)
        if !wantOn
            orderDesc = "stop fighting for "+SpeakerName(speaker)
        endif
    elseif control == "orgasm"
        orderDesc = "orgasm freely"
        if !wantOn
            orderDesc = "go without any orgasm"
        endif
    elseif control == "noorgasm"
        kind = "orgasm"
        orderDesc = "deny orgasm"
    elseif control == "task"
        if value == "maid"
            kind = "maid"
            orderDesc = "clean the mess"
        elseif value == "jail" || StringUtil.Find(value, "jail:") == 0
            kind = "jail"
            orderDesc = "go to jail"
        elseif StringUtil.Find(value, "work:") == 0
            kind = "work"
            orderDesc = "work"
        else
            kind = ""
        endif
    else
        Trace("TM_StatusApply", "unknown control "+control)
        TM_StatusPanelOpen()
        return
    endif
    Int gate = GateOrder(speaker, target, kind, orderDesc)
    if gate == 0
        TM_StatusPanelOpen()
        return
    endif
    if control == "respectful"
        if mind && mind.should_be_respectful != wantOn
            keys.DOMDoBeRespectful(target)
        endif
    elseif control == "silent"
        if mind && mind.should_be_silent != wantOn
            keys.DOMDoBeSilent(target)
        endif
    elseif control == "fight"
        if mind && mind.should_fight_for_player != wantOn
            keys.DOMDoFightForMe(target)
        endif
    elseif control == "orgasm"
        Bool deny = !wantOn
        if mind && mind.should_be_noorgasm != deny
            keys.DOMDoSetOrgasmStatus(target)
        endif
    elseif control == "noorgasm"
        if mind && !mind.should_be_noorgasm
            keys.DOMDoSetOrgasmStatus(target)
        endif
    elseif control == "task"
        if value == "maid"
            keys.DOMDoCleanTheMess(target)
        elseif value == "jail"
            if slave
                slave.EnterJailTravel(1)
            endif
        elseif StringUtil.Find(value, "jail:") == 0
            int mode = StringUtil.Substring(value, 5) as Int
            if slave && mode > 0
                slave.EnterJailTravel(mode)
            endif
        elseif StringUtil.Find(value, "work:") == 0
            int workType = StringUtil.Substring(value, 5) as Int
            if workType > 0
                keys.DOMDoWork(target, workType)
            endif
        endif
    endif
    FinishOrder(speaker, target, orderDesc, gate)
    TM_StatusPanelOpen()
EndFunction

Function TM_StatusApplyGroup(Actor speaker, DOM_Keys keys, String control, String value)
    String orderDesc = control
    String kind = control
    String eventName = ""
    Bool slavers = false
    String type = ""
    if control == "respectful"
        eventName = "BeRespectful"
        orderDesc = "be respectful"
    elseif control == "silent"
        eventName = "BeSilent"
        orderDesc = "be silent"
    elseif control == "fight"
        eventName = "FightForMe"
        slavers = true
        orderDesc = "fight for me"
    elseif control == "orgasm"
        eventName = "FreeOrgasm"
        orderDesc = "have free orgasm"
    elseif control == "noorgasm"
        eventName = "NoOrgasm"
        kind = "orgasm"
        orderDesc = "deny orgasm"
    elseif control == "task"
        if value == "maid"
            kind = "maid"
            orderDesc = "clean the mess"
            TM_MaidAllGated(speaker, keys)
            return
        elseif value == "jail" || StringUtil.Find(value, "jail:") == 0
            int mode = 1
            if StringUtil.Find(value, "jail:") == 0
                mode = StringUtil.Substring(value, 5) as Int
            endif
            if mode < 1
                mode = 1
            endif
            TM_JailAllGated(speaker, mode)
            return
        elseif StringUtil.Find(value, "work:") == 0
            int workType = StringUtil.Substring(value, 5) as Int
            eventName = "Work"
            type = workType as String
            kind = "work"
            orderDesc = "work"
        else
            Trace("TM_StatusApplyGroup", "unknown task "+value)
            return
        endif
    else
        Trace("TM_StatusApplyGroup", "unknown control "+control)
        return
    endif
    GateOrderGroup(speaker, keys, kind, orderDesc, eventName, type, slavers)
EndFunction

Function TM_MaidAll(DOM_Keys keys)
    TM_MaidAllGated(None, keys)
EndFunction

Function TM_MaidAllGated(Actor speaker, DOM_Keys keys)
    GroupTask(speaker, keys, "maid", 0)
EndFunction

Function TM_JailAll(int mode)
    TM_JailAllGated(None, mode)
EndFunction

Function TM_JailAllGated(Actor speaker, int mode)
    GroupTask(speaker, GetKeys(), "jail", mode)
EndFunction

; task "maid" (DOMDoCleanTheMess) or "jail" (EnterJailTravel(mode)) for every slave. speaker None: no roll and no
; narration (old callers). Otherwise one combined DN.
Function GroupTask(Actor speaker, DOM_Keys keys, String task, int mode)
    DOM_SlaveManager mgr = GetSlaveManager()
    Actor player = Game.GetPlayer()
    if !mgr || !mgr.actorAliases || !keys
        return
    endif
    String desc = "clean up as maids"
    if task == "jail"
        desc = "go to jail"
    endif
    int obeyed = JValue.retain(JArray.object())
    int refused = JValue.retain(JArray.object())
    Actor first = None
    int n = mgr.GetMaxActorCount()
    int i = 0
    while i < n
        DOM_Actor slave = mgr.actorAliases[i] as DOM_Actor
        Actor akRef = None
        if slave
            akRef = slave.GetActorRef()
        endif
        if slave && akRef && akRef != player && !IsFleeingActor(akRef)
            Int r = -1
            if speaker
                r = SkyrimNet_DOM_Obedience.TryOrderQuiet(speaker, akRef, task, desc)
            endif
            if !first
                first = akRef
            endif
            if r == 0
                JArray.addStr(refused, akRef.GetDisplayName())
            else
                if task == "jail"
                    slave.EnterJailTravel(mode)
                else
                    keys.DOMDoCleanTheMess(akRef)
                endif
                JArray.addStr(obeyed, akRef.GetDisplayName())
            endif
        endif
        i += 1
    endwhile
    if !speaker || JArray.count(obeyed) + JArray.count(refused) == 0
        JValue.release(obeyed)
        JValue.release(refused)
        return
    endif
    GroupNarration(speaker, desc, obeyed, refused, first, false)
EndFunction

Function TM_DoOrder(Actor speaker, Actor target, String eventName, String type, String flag)
    DOM_Keys keys = GetKeys()
    if !keys
        Trace("TM_DoOrder", "d_keys is None")
        return
    endif
    Bool group = IsAllSlaves() || !target || flag == "slaves" || flag == "slavers" || flag == "bags" || flag == "all"
    if group
        if flag == "bags"
            keys.DOMAllOrderBags(eventName, type, false)
            String bagDesc = GroupOrderDesc(speaker, eventName, type)
            if bagDesc == ""
                bagDesc = eventName
            endif
            OrderNarration(speaker, None, bagDesc)
            return
        endif
        Bool slavers = flag == "slavers"
        String kind = OrderEventKind(eventName)
        String actionDesc = eventName
        GateOrderGroup(speaker, keys, kind, actionDesc, eventName, type, slavers)
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    Bool theFlag = flag == "1" || flag == "true"
    if eventName == "Promise"
        SpeakAsPlayer(speaker, target, SpeakerName(speaker)+" promises "+TargetName(target)+" "+type+".")
        keys.DOMDoActionActor(target, eventName, type, theFlag)
        return
    endif
    String kind = OrderEventKind(eventName)
    Int gate = -1
    if kind != ""
        gate = GateOrder(speaker, target, kind, eventName)
        if gate == 0
            return
        endif
    endif
    keys.DOMDoActionActor(target, eventName, type, theFlag)
    if kind != ""
        FinishOrder(speaker, target, eventName, gate)
    else
        OrderNarration(speaker, target, eventName)
    endif
EndFunction

Function TM_DoNamed(Actor speaker, Actor target, String fn, String type)
    String tgt = "None"
    if target
        tgt = target.GetDisplayName()
    endif
    Trace("TM_DoNamed", "fn="+fn+" type="+type+" target="+tgt)
    DOM_Keys keys = GetKeys()
    if !keys
        Trace("TM_DoNamed", "d_keys is None")
        return
    endif
    Bool group = type == "all" || IsAllSlaves() || !target
    if group
        String groupType = type
        if groupType == "all"
            groupType = ""
        endif
        TM_DoNamedGroup(speaker, keys, fn, groupType)
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    DOM_Actor slave = SlaveOf(target)
    String kind = NamedOrderKind(fn)
    String orderDesc = fn
    if fn == "inventory"
        orderDesc = "open inventory"
    elseif fn == "follow"
        TM_DoFollow(speaker, target, "start", "")
        return
    elseif fn == "stand"
        orderDesc = "stand still"
    elseif fn == "wait"
        orderDesc = "wait here"
    elseif fn == "favor"
        orderDesc = "do a favor"
    elseif fn == "bag"
        orderDesc = "get in the bag"
    elseif fn == "display"
        orderDesc = "display"
    elseif fn == "kneel"
        orderDesc = "kneel"
    elseif fn == "salute"
        orderDesc = "salute"
    elseif fn == "attention"
        orderDesc = "stand at attention"
    elseif fn == "naked"
        orderDesc = "be naked"
    elseif fn == "drink"
        orderDesc = "drink"
    elseif fn == "shower"
        orderDesc = "shower"
    elseif fn == "bath_me"
        orderDesc = "bathe me"
    elseif fn == "bath_you"
        orderDesc = "bathe"
    elseif fn == "look"
        orderDesc = "look at me"
    elseif fn == "turn"
        orderDesc = "turn around"
    elseif fn == "come"
        orderDesc = "come here"
    elseif fn == "follow_actor"
        orderDesc = "follow someone"
    elseif fn == "noweapons"
        orderDesc = "hold no weapons"
    elseif fn == "weapons"
        orderDesc = "hold weapons"
    elseif fn == "noarmor"
        orderDesc = "wear no armor"
    elseif fn == "armor"
        orderDesc = "wear armor"
    endif

    Int gate = -1
    if kind != ""
        if fn == "shower"
            ; DOM's StartBathing makes this same roll and handles the refusal, so only narrate the order here.
            if !SkyrimNet_DOM_Bath.CanSelfWash(GetCore(), target, slave)
                return
            endif
            gate = SkyrimNet_DOM_Obedience.TryOrder(speaker, target, kind, orderDesc, false)
        else
            gate = GateOrder(speaker, target, kind, orderDesc)
        endif
        if gate == 0
            return
        endif
    endif

    if fn == "inventory"
        keys.DOMDoOpenInventory(target)
        orderDesc = "open inventory"
    elseif fn == "stand"
        keys.DOMDoStandStill(target)
    elseif fn == "wait"
        keys.DOMDoWaitSandbox(target)
    elseif fn == "favor"
        keys.DOMDoFavor(target)
    elseif fn == "bag"
        keys.DOMDoPutInBag(target)
    elseif fn == "display"
        keys.DOMDoDisplay(target)
    elseif fn == "praise"
        keys.DOMDoPraise(target)
        orderDesc = "accept praise"
    elseif fn == "scold"
        keys.DOMDoScold(target)
        orderDesc = "be scolded"
    elseif fn == "flatter"
        SpeakAsPlayer(speaker, target, SpeakerName(speaker)+" flatters "+TargetName(target)+": "+type+".")
        keys.DOMDoFlatter(target, type)
        return
    elseif fn == "insult"
        SpeakAsPlayer(speaker, target, SpeakerName(speaker)+" insults "+TargetName(target)+": "+type+".")
        keys.DOMDoInsult(target, type)
        return
    elseif fn == "kneel"
        keys.DOMDoKneel(target)
    elseif fn == "salute"
        keys.DOMDoSalute(target)
    elseif fn == "attention"
        keys.DOMDoAttention(target)
    elseif fn == "strip"
        keys.DOMDoStrip(target)
        orderDesc = "strip"
    elseif fn == "stripall"
        keys.DOMDoStripAll(target)
        orderDesc = "strip everything"
    elseif fn == "naked"
        keys.DOMDoBeNaked(target)
    elseif fn == "inspect"
        String grabType = type
        if grabType == ""
            grabType = "Front"
        endif
        keys.DOMDoGrab(target, grabType)
        orderDesc = "be inspected"
    elseif fn == "pose"
        TM_DoPose(speaker, target, slave, type)
        return
    elseif fn == "threaten"
        SpeakAsPlayer(speaker, target, SpeakerName(speaker)+" threatens "+TargetName(target)+" about "+type+".")
        if slave
            slave.StartThreatening(speaker, type)
        endif
        return
    elseif fn == "comfort"
        SpeakAsPlayer(speaker, target, SpeakerName(speaker)+" comforts "+TargetName(target)+" about "+type+".")
        if slave
            slave.StartComfortingWith(speaker, type)
        else
            keys.DOMDoNPCPlayerHug(target)
        endif
        return
    elseif fn == "kiss"
        if type == "Vampire"
            keys.DOMDoVampireKiss(target)
            orderDesc = "receive a vampire kiss"
        else
            keys.DOMDoKiss(target, type)
            orderDesc = "be kissed"
        endif
    elseif fn == "drink"
        keys.DOMDoDrink(target, type)
    elseif fn == "shower"
        if slave
            slave.Interact_Bathing(speaker)
        else
            keys.DOMDoNPCShower(target)
        endif
    elseif fn == "bath_me" || fn == "bath_you"
        ; Drive blocks for the whole bath, so the order narration has to go first.
        FinishOrder(speaker, target, orderDesc, gate)
        SkyrimNet_DOM_Bath.Drive(GetCore(), target, speaker, fn == "bath_you")
        return
    elseif fn == "look"
        if slave
            slave.Interact_LookAtMe(speaker)
        endif
    elseif fn == "turn"
        if slave
            slave.Interact_TurnAround(speaker)
        endif
    elseif fn == "come"
        if slave
            slave.Interact_ComeHere(speaker)
        endif
    elseif fn == "follow_actor"
        Actor other = ActorFromId(type)
        if slave && other
            slave.EnterFollowTarget(other)
        endif
    elseif fn == "mark"
        if slave
            if slave.HasMark()
                slave.Interact_Unmark()
                orderDesc = "remove mark"
            else
                slave.Interact_Mark(speaker)
                orderDesc = "be marked"
            endif
        endif
    elseif fn == "brand"
        if slave
            if slave.HasBrand()
                slave.Interact_unbrand()
                orderDesc = "remove brand"
            else
                slave.Interact_Brand(speaker)
                orderDesc = "be branded"
            endif
        endif
    elseif fn == "rip"
        keys.DOMDoRipOff(target)
        orderDesc = "have clothes ripped off"
    elseif fn == "ripall"
        if slave
            slave.Interact_UndressAll(speaker)
        else
            keys.DOMDoRipOff(target)
        endif
        orderDesc = "have everything ripped off"
    elseif fn == "equip"
        if slave
            slave.SendOrderEquipInventory(true)
        endif
        orderDesc = "re-equip inventory"
    elseif fn == "noweapons"
        if slave
            slave.HoldNoWeapons()
        endif
    elseif fn == "weapons"
        if slave
            slave.HoldWeapons(speaker)
        endif
    elseif fn == "noarmor"
        if slave
            slave.WearNoArmor()
        endif
    elseif fn == "armor"
        if slave
            slave.WearArmor(speaker)
        endif
    elseif fn == "feed"
        keys.DOMDoVampireKiss(target)
        orderDesc = "feed"
    else
        Trace("TM_DoNamed", "unknown fn "+fn)
        return
    endif
    if kind != ""
        FinishOrder(speaker, target, orderDesc, gate)
    else
        OrderNarration(speaker, target, orderDesc)
    endif
EndFunction

Function TM_DoNamedGroup(Actor speaker, DOM_Keys keys, String fn, String type = "")
    ; Upkeeping / clothes / gag group rows DOM sends as plain group orders (DOMAllUpkeepingMenu, DOMAllClothesMenu,
    ; DOMAllGagAndBlindfoldMenu).
    String plain = ""
    if fn == "shower"
        plain = "Shower"
    elseif fn == "look"
        plain = "LookAtMe"
    elseif fn == "turn"
        plain = "TurnAround"
    elseif fn == "come"
        plain = "ComeHere"
    elseif fn == "drink"
        plain = "DrinkThis"
        if type != "alcohol"
            type = "potion"
        endif
    elseif fn == "mark"
        plain = "MarkMe"
    elseif fn == "brand"
        plain = "BrandMe"
    elseif fn == "wearall"
        plain = "WearAll"
    elseif fn == "gag"
        plain = "AddGag"
    elseif fn == "blindfold"
        plain = "AddBlindfold"
    elseif fn == "gagblind"
        plain = "AddGagAndBlindfold"
    elseif fn == "ungag"
        plain = "RemoveGag"
    elseif fn == "unblindfold"
        plain = "RemoveBlindfold"
    elseif fn == "ungagblind"
        plain = "RemoveGagAndBlindfold"
    endif
    if plain != ""
        GateOrderGroup(speaker, keys, OrderEventKind(plain), plain, plain, type, false)
        return
    endif
    if fn == "comfort"
        ; DOM has no group comfort (DOMAllAbuseMenu leaves index 5 empty): comfort each slave; DOM narrates each.
        GroupComfort(speaker, type)
        return
    endif
    String order = fn
    Bool slavers = false
    if fn == "follow"
        order = "Follow"
        slavers = true
    elseif fn == "stand"
        order = "StandStill"
        slavers = true
    elseif fn == "wait"
        order = "WaitHere"
        slavers = true
    elseif fn == "praise"
        order = "Praise"
        slavers = true
    elseif fn == "scold"
        order = "Scold"
    elseif fn == "insult"
        order = "Insult"
    elseif fn == "flatter"
        order = "Flatter"
    elseif fn == "threaten"
        order = "Threaten"
    elseif fn == "display" || fn == "pose"
        order = "Display"
    elseif fn == "attention"
        order = "Attention"
    elseif fn == "kneel"
        order = "Kneel"
    elseif fn == "salute"
        order = "Salute"
    elseif fn == "masturbate"
        order = "Masturbate"
    elseif fn == "naked"
        order = "BeNaked"
    elseif fn == "clothed"
        order = "DontBeNaked"
    elseif fn == "strip"
        order = "Strip"
    elseif fn == "stripall"
        order = "StripAll"
    elseif fn == "equip"
        order = "EquipInventoryForced"
        slavers = true
    elseif fn == "noweapons"
        order = "StripWeapons"
    elseif fn == "noarmor"
        order = "StripArmor"
    endif
    if slavers
        String slaverKind = OrderEventKind(order)
        if fn == "praise" || fn == "equip"
            slaverKind = ""
        endif
        GateOrderGroup(speaker, keys, slaverKind, order, order, "", true)
        return
    endif
    String kind = NamedOrderKind(fn)
    if kind == ""
        if fn == "display" || fn == "pose"
            kind = "display"
        elseif fn == "attention"
            kind = "attention"
        elseif fn == "kneel"
            kind = "kneel"
        elseif fn == "salute"
            kind = "salute"
        elseif fn == "masturbate"
            kind = "masturbate"
        elseif fn == "naked" || fn == "clothed"
            kind = "naked"
        endif
    endif
    if fn == "strip" || fn == "stripall" || fn == "equip" || fn == "praise" || fn == "scold" || fn == "insult" || fn == "flatter" || fn == "threaten" || fn == "noweapons" || fn == "noarmor"
        kind = ""
    endif
    GateOrderGroup(speaker, keys, kind, order, order, type, false)
EndFunction

Function GroupComfort(Actor speaker, String type)
    if type == ""
        type = "care"
    endif
    if !speaker
        speaker = Game.GetPlayer()
    endif
    DOM_SlaveManager mgr = GetSlaveManager()
    Actor player = Game.GetPlayer()
    if !mgr || !mgr.actorAliases
        return
    endif
    int n = mgr.GetMaxActorCount()
    int i = 0
    while i < n
        DOM_Actor slave = mgr.actorAliases[i] as DOM_Actor
        Actor akRef = None
        if slave
            akRef = slave.GetActorRef()
        endif
        if akRef && akRef != player && !IsFleeingActor(akRef)
            slave.StartComfortingWith(speaker, type)
        endif
        i += 1
    endwhile
EndFunction

Function TM_DoPose(Actor speaker, Actor target, DOM_Actor slave, String typ)
    if !slave
        return
    endif
    String orderDesc = typ
    String kind = typ
    if typ == "chair"
        orderDesc = "pose on a chair"
    elseif typ == "light"
        orderDesc = "hold a light"
    elseif typ == "flowers"
        orderDesc = "hold flowers"
    elseif typ == "drinks"
        orderDesc = "serve drinks"
    elseif typ == "cute"
        orderDesc = "pose cute"
    elseif typ == "dance"
        orderDesc = "dance"
    elseif typ == "music"
        orderDesc = "play music"
    elseif typ == "submissive"
        orderDesc = "pose submissive"
    elseif typ == "ass"
        orderDesc = "present ass"
    elseif typ == "breasts"
        orderDesc = "present breasts"
    elseif typ == "pussy"
        orderDesc = "present pussy"
    else
        kind = "display"
        orderDesc = "display"
    endif
    Int gate = GateOrder(speaker, target, kind, orderDesc)
    if gate == 0
        return
    endif
    if typ == "chair"
        slave.DoChair(speaker)
    elseif typ == "light"
        slave.DoLight(speaker)
    elseif typ == "flowers"
        slave.DoFlowers(speaker)
    elseif typ == "drinks"
        slave.DoDrinks(speaker)
    elseif typ == "cute"
        slave.DoCute(speaker)
    elseif typ == "dance"
        slave.DoDance(speaker)
    elseif typ == "music"
        slave.DoMusic(speaker)
    elseif typ == "submissive"
        slave.DoSubmissive(speaker)
    elseif typ == "ass"
        slave.DoAssPresentation(speaker)
    elseif typ == "breasts"
        slave.DoBreastPresentation(speaker)
    elseif typ == "pussy"
        slave.DoPussyPresentation(speaker)
    else
        DOM_Keys keys = GetKeys()
        if keys
            keys.DOMDoDisplay(target)
        endif
    endif
    FinishOrder(speaker, target, orderDesc, gate)
EndFunction

Function ApplyWalkFour(Actor speaker, DOM_Actor sl_alias, String walk4)
    if !sl_alias || !sl_alias.mind
        return
    endif
    Bool wantFour = walk4 == "1" || walk4 == "on"
    if wantFour
        if !sl_alias.mind.should_walk_on_four
            sl_alias.SetShouldWalkOnFour(speaker)
        endif
    else
        if sl_alias.mind.should_walk_on_four
            sl_alias.UnsetShouldWalkOnFour(speaker)
        endif
    endif
EndFunction

Int Function FollowDistanceMode(String distance)
    if distance == "0" || distance == "tight"
        return 0
    elseif distance == "1" || distance == "close"
        return 1
    elseif distance == "2" || distance == "short" || distance == "near"
        return 2
    elseif distance == "3" || distance == "long"
        return 3
    elseif distance == "4" || distance == "far"
        return 3
    elseif distance == "5" || distance == "very far"
        return 3
    endif
    Int n = distance as Int
    if n < 0
        return 2
    elseif n > 3
        return 3
    endif
    return n
EndFunction

String Function FollowDistanceOrderDesc(Int mode)
    if mode == 0
        return "follow tightly"
    elseif mode == 1
        return "follow closely"
    elseif mode == 2
        return "follow from a short distance"
    endif
    return "follow from afar"
EndFunction

; Order → Follow distance pick (0–3). Does not change walk-on-four.
Function TM_DoFollowDistance(Actor speaker, Actor target, String distance)
    if !target
        Trace("TM_DoFollowDistance", "missing target")
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    DOM_Keys keys = GetKeys()
    if !keys
        Trace("TM_DoFollowDistance", "d_keys is None")
        return
    endif
    Int mode = FollowDistanceMode(distance)
    String orderDesc = FollowDistanceOrderDesc(mode)
    Int gate = GateOrder(speaker, target, "follow", orderDesc)
    if gate == 0
        return
    endif
    DOM_Actor sl_alias = SlaveOf(target)
    if sl_alias
        if sl_alias.behaviour != "follow_player"
            sl_alias.EnterFollowPlayer()
        endif
        sl_alias.SetFollowMode(mode)
    else
        keys.DOMDoFollowMe(target)
    endif
    FinishOrder(speaker, target, orderDesc, gate)
EndFunction

Function TM_DoFollowApply(Actor speaker, Actor target, String distance, String walk4)
    if !target
        Trace("TM_DoFollowApply", "missing target")
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    DOM_Keys keys = GetKeys()
    if !keys
        Trace("TM_DoFollowApply", "d_keys is None")
        return
    endif
    DOM_Actor sl_alias = SlaveOf(target)
    String orderDesc = "follow"
    if walk4 == "1" || walk4 == "on"
        orderDesc = "follow on four"
    endif
    Int gate = GateOrder(speaker, target, "follow", orderDesc)
    if gate == 0
        return
    endif
    if sl_alias
        if sl_alias.behaviour != "follow_player"
            sl_alias.EnterFollowPlayer()
        endif
        sl_alias.SetFollowMode(FollowDistanceMode(distance))
    else
        keys.DOMDoFollowMe(target)
    endif
    ApplyWalkFour(speaker, sl_alias, walk4)
    FinishOrder(speaker, target, orderDesc, gate)
EndFunction

Function TM_DoWalkingApply(Actor speaker, Actor target, String walkType)
    if !target
        Trace("TM_DoWalkingApply", "missing target")
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    DOM_Actor sl_alias = SlaveOf(target)
    Bool crawl = walkType == "four" || walkType == "knees" || walkType == "1" || walkType == "on"
    String orderDesc = "walk"
    if walkType == "four"
        orderDesc = "follow on four"
    elseif walkType == "knees"
        orderDesc = "follow on hands and knees"
    endif
    Int gate = GateOrder(speaker, target, "walk4", orderDesc)
    if gate == 0
        return
    endif
    if crawl
        ApplyWalkFour(speaker, sl_alias, "1")
    else
        ApplyWalkFour(speaker, sl_alias, "0")
    endif
    FinishOrder(speaker, target, orderDesc, gate)
EndFunction

Function TM_DoStandApply(Actor speaker, Actor target, String walk4)
    if !target
        Trace("TM_DoStandApply", "missing target")
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    DOM_Keys keys = GetKeys()
    if !keys
        Trace("TM_DoStandApply", "d_keys is None")
        return
    endif
    String orderDesc = "stand still"
    if walk4 == "1" || walk4 == "on"
        orderDesc = "stand still on four"
    endif
    Int gate = GateOrder(speaker, target, "stand", orderDesc)
    if gate == 0
        return
    endif
    keys.DOMDoStandStill(target)
    ApplyWalkFour(speaker, SlaveOf(target), walk4)
    FinishOrder(speaker, target, orderDesc, gate)
EndFunction

Function TM_DoFollow(Actor speaker, Actor target, String kind, String type)
    String tgt = "None"
    if target
        tgt = target.GetDisplayName()
    endif
    Trace("TM_DoFollow", "kind="+kind+" type="+type+" target="+tgt)
    if !target
        Trace("TM_DoFollow", "missing target")
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    DOM_Keys keys = GetKeys()
    if !keys
        Trace("TM_DoFollow", "d_keys is None")
        return
    endif
    DOM_Actor sl_alias = SlaveOf(target)
    String orderDesc = kind
    String gateKind = "follow"
    if kind == "start"
        orderDesc = "follow"
    elseif kind == "distance"
        orderDesc = "follow at distance"
    elseif kind == "wait_distance"
        orderDesc = "wait at distance"
        gateKind = "wait"
    elseif kind == "cuff" || kind == "uncuff"
        gateKind = ""
        if kind == "cuff"
            orderDesc = "wear cuffs"
        else
            orderDesc = "remove cuffs"
        endif
    elseif kind == "walk4" || kind == "follow_walk4"
        gateKind = "walk4"
        if type == "1" || type == "on"
            orderDesc = "walk on four"
        else
            orderDesc = "walk standing"
        endif
    else
        Trace("TM_DoFollow", "unknown kind "+kind)
        return
    endif
    Int gate = -1
    if gateKind != ""
        gate = GateOrder(speaker, target, gateKind, orderDesc)
        if gate == 0
            return
        endif
    endif
    Bool startFollow = kind == "distance" || kind == "follow_walk4" || kind == "start"
    if startFollow
        if sl_alias
            if sl_alias.behaviour != "follow_player"
                sl_alias.EnterFollowPlayer()
            endif
        else
            keys.DOMDoFollowMe(target)
        endif
    endif
    if kind == "distance"
        if sl_alias
            sl_alias.SetFollowMode(type as Int)
        endif
    elseif kind == "wait_distance"
        keys.DOMDoWaitSandbox(target)
        if sl_alias
            sl_alias.SetWaitMode(type as Int)
        endif
    elseif kind == "cuff"
        keys.DOMDoWearCuffs(target, type as Int)
    elseif kind == "uncuff"
        keys.DOMDoUnCuff(target)
    elseif kind == "walk4" || kind == "follow_walk4"
        ApplyWalkFour(speaker, sl_alias, type)
    endif
    if gateKind != ""
        FinishOrder(speaker, target, orderDesc, gate)
    else
        OrderNarration(speaker, target, orderDesc)
    endif
EndFunction

Function TM_DoRestrain(Actor speaker, Actor target, String kind, String flag)
    TM_DoRestrainEx(speaker, target, kind, flag, false, false)
EndFunction

; Variant setter (hotkey wheel): tie and furniture kinds may also gag and / or blindfold (DOM<Kind>ByIndex).
Function TM_DoRestrainEx(Actor speaker, Actor target, String kind, String flag, Bool doGag, Bool doBlind)
    DOM_Keys keys = GetKeys()
    if !keys
        Trace("TM_DoRestrain", "d_keys is None")
        return
    endif
    Bool group = flag == "all" || IsAllSlaves() || !target
    if group
        String ev = "TieUp"
        if kind == "chains"
            ev = "Chain"
        elseif kind == "post"
            ev = "Post"
        elseif kind == "cage"
            ev = "Cage"
        elseif kind == "cross"
            ev = "Cross"
        elseif kind == "pillory"
            ev = "Pillory"
        elseif kind == "wheel"
            ev = "Wheel"
        elseif kind == "untie"
            ev = "Untie"
        endif
        keys.DOMAllOrderSlaves(ev, "", false)
        OrderNarration(speaker, None, GroupOrderDesc(speaker, ev, ""))
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    int idx = FurnitureIndex(flag)
    String orderDesc = kind
    if kind == "untie"
        ; flag: the Untie ring's item CSV (tie,gag,blind,cuffs,plugA,plugV); "" = every item the slave has.
        TM_DoUntieItems(speaker, target, flag)
        return
    elseif kind == "tie"
        keys.DOMTiedUpByIndex(target, idx, doGag, doBlind)
        orderDesc = "be tied"
    elseif kind == "chains"
        keys.DOMChainsByIndex(target, idx, doGag, doBlind)
        orderDesc = "be chained"
    elseif kind == "post"
        keys.DOMPostByIndex(target, idx, doGag, doBlind)
        orderDesc = "be put on a post"
    elseif kind == "cage"
        keys.DOMCageByIndex(target, idx, doGag, doBlind)
        orderDesc = "enter a cage"
    elseif kind == "cross"
        keys.DOMCrossByIndex(target, idx, doGag, doBlind)
        orderDesc = "be put on a cross"
    elseif kind == "pillory"
        keys.DOMPilloryByIndex(target, idx, doGag, doBlind)
        orderDesc = "be put in a pillory"
    elseif kind == "wheel"
        keys.DOMWheelByIndex(target, idx, doGag, doBlind)
        orderDesc = "be put on a wheel"
    elseif kind == "gag"
        Form gag = None
        if keys.DOMZaz
            if flag == "ball"
                gag = keys.DOMZaz.GetGagBall()
            elseif flag == "ring"
                gag = keys.DOMZaz.GetGagRing()
            elseif flag == "log"
                gag = keys.DOMZaz.GetGagLog()
            else
                gag = keys.DOMZaz.GetGagCloth()
            endif
        endif
        keys.DOMDoGag(target, gag)
        orderDesc = "be gagged"
    elseif kind == "plug"
        keys.DOMDoPlug(target, flag == "vaginal")
        orderDesc = "be plugged"
    elseif kind == "blindfold"
        if flag == "remove"
            keys.DOMDoRemoveBlindfold(target)
            orderDesc = "remove blindfold"
        else
            Form bf = None
            int bidx = 1
            if flag == "random"
                bidx = Utility.RandomInt(1, 6)
            else
                bidx = (flag as Int) + 1
            endif
            if keys.DOMZaz
                bf = keys.DOMZaz.GetBlindfold(bidx)
            endif
            keys.DOMDoEquipBlindfold(target, bf)
            orderDesc = "be blindfolded"
        endif
    elseif kind == "cuff"
        keys.DOMDoWearCuffs(target, flag as Int)
        orderDesc = "wear cuffs"
    elseif kind == "uncuff"
        keys.DOMDoUnCuff(target)
        orderDesc = "remove cuffs"
    else
        keys.DOMTiedUpByIndex(target, idx, doGag, doBlind)
        orderDesc = "be restrained"
    endif
    if doGag && doBlind
        orderDesc += ", gagged and blindfolded"
    elseif doGag
        orderDesc += " and gagged"
    elseif doBlind
        orderDesc += " and blindfolded"
    endif
    OrderNarration(speaker, target, orderDesc)
EndFunction

; Items Untie can take off this slave, as a CSV in removal order: tie, gag, blind, cuffs, plugA, plugV.
; DOM's flags plus the worn ZaZ items (a gag or cuffs left by a tie-up whose MCM remove toggle was off).
String Function UntieGear(Actor target, DOM_Actor da)
    if !da || !target
        return ""
    endif
    DOM_Keys keys = GetKeys()
    DOM_ZAZ zaz = None
    if keys
        zaz = keys.DOMZaz
    endif
    String s = ""
    if da.is_restrained || da.IsTied()
        s += ",tie"
    endif
    if da.has_mouth_gag || (zaz && zaz.GetEquippedGag(target))
        s += ",gag"
    endif
    if da.has_blindfold || (zaz && zaz.GetEquippedBlindfold(target))
        s += ",blind"
    endif
    if da.IsCuffed() || (zaz && zaz.GetEquippedCuffs(target))
        s += ",cuffs"
    endif
    if da.has_plug_anal
        s += ",plugA"
    endif
    if da.has_plug_vaginal
        s += ",plugV"
    endif
    if s == ""
        return ""
    endif
    return StringUtil.Substring(s, 1)
EndFunction

String Function UntieItemLabel(String id) global
    if id == "tie"
        return "restraints"
    elseif id == "gag"
        return "gag"
    elseif id == "blind"
        return "blindfold"
    elseif id == "cuffs"
        return "cuffs"
    elseif id == "plugA"
        return "anal plug"
    elseif id == "plugV"
        return "vaginal plug"
    endif
    return id
EndFunction

Bool Function CsvHas(String csv, String id) global
    return StringUtil.Find("," + csv + ",", "," + id + ",") >= 0
EndFunction

; Untie ring (and the single Untie button): take off each picked item the slave still has. items: CSV of
; tie,gag,blind,cuffs,plugA,plugV; "" = all. Each step re-checks its item, so ExitTieUp's own MCM removals
; (removeGagToggle / removeBlindfoldToggle / removeCuffsToggle) never cause a second removal.
Function TM_DoUntieItems(Actor speaker, Actor target, String items)
    DOM_Actor da = SlaveOf(target)
    if !da
        GetKeys().DOMDoUntie(target)
        OrderNarration(speaker, target, "be untied")
        return
    endif
    Actor player = Game.GetPlayer()
    String have = UntieGear(target, da)
    if items == "" || items == "all"
        items = have
    endif
    ; A tie-up's arm rope is DOM's equipped_cuffs. Taking it off while DOM still has the slave "tied" makes
    ; DOM's tied loop (DOM_Actor tied.OnBehaviourUpdateGameTime "tied but has no cuffs") EnterWait, and the
    ; behaviour change (SetPrevPoseState keep-cuffs -> Anim_IdleReset -> Anim_BoundStartBack) re-ropes the
    ; arms with Wrist Rope. So cuffs on a tied slave take the tie with them (the loop exits the tie first).
    if CsvHas(items, "cuffs") && !CsvHas(items, "tie") && da.IsTied()
        items = "tie," + items
        Trace("TM_DoUntieItems", TargetName(target) + " cuffs implies tie (DOM re-ropes a tied slave without cuffs)")
    endif
    Trace("TM_DoUntieItems", TargetName(target) + " picked=" + items + " has=" + have + " body=" + WornBodyName(target))
    String done = ""
    String[] order = StringUtil.Split("tie,gag,blind,cuffs,plugA,plugV", ",")
    Int i = 0
    while i < order.Length
        String id = order[i]
        if CsvHas(items, id) && CsvHas(UntieGear(target, da), id)
            if id == "tie"
                ; ExitTieUpIfTied does nothing for an on-duty slave; is_restrained clears through DOM's behaviour
                ; state change, so it isn't read back here (the left= trace shows what stayed on).
                da.ExitTieUpIfTied(player)
            elseif id == "gag"
                da.ExitGagged(player)
            elseif id == "blind"
                da.ExitBlindfolded(player)
            elseif id == "cuffs"
                da.ExitCuffed(player)
                da.RemoveCuffs(player)
            elseif id == "plugA"
                da.ExitPlugged(player, false)
            elseif id == "plugV"
                da.ExitPlugged(player, true)
            endif
            done += "," + id
        endif
        i += 1
    endwhile
    Trace("TM_DoUntieItems", TargetName(target) + " removed=" + done + " left=" + UntieGear(target, da) + " body=" + WornBodyName(target))
    if done == ""
        return
    endif
    String[] ids = StringUtil.Split(StringUtil.Substring(done, 1), ",")
    String desc = ""
    i = 0
    while i < ids.Length
        if i > 0
            if i == ids.Length - 1
                desc += " and "
            else
                desc += ", "
            endif
        endif
        desc += "the " + UntieItemLabel(ids[i])
        i += 1
    endwhile
    OrderNarration(speaker, target, "have " + desc + " removed")
    ; Late check: DOM's behaviour loop / other mods (DD, VRTE) act seconds after our removals. Shows whether
    ; anything re-cuffs or strips the slave once Untie is done.
    Utility.Wait(8.0)
    Form cuffsNow = None
    DOM_Keys keys = GetKeys()
    if keys && keys.DOMZaz
        cuffsNow = keys.DOMZaz.GetEquippedCuffs(target)
    endif
    String cuffsName = "none"
    if cuffsNow
        cuffsName = cuffsNow.GetName()
    endif
    Trace("TM_DoUntieItems", TargetName(target) + " late left=" + UntieGear(target, da) + " body=" + WornBodyName(target) + " cuffs=" + cuffsName)
EndFunction

; Name of the slave's worn body (slot 32) item, or "none". Untie traces use it to time any stripping.
String Function WornBodyName(Actor target) global
    if !target
        return "none"
    endif
    Form body = target.GetWornForm(0x00000004)
    if !body
        return "none"
    endif
    return body.GetName()
EndFunction

Function TM_DoSex(Actor speaker, Actor target)
    SkyrimNet_DOM_Actions act = GetActions()
    if !act || !target
        Trace("TM_DoSex", "missing actions or target")
        return
    endif
    act.StartScene_Consensual_Two("have sex", target, speaker, speaker, "", "fucking", "", "")
EndFunction

Function TM_DoRape(Actor speaker, Actor target)
    SkyrimNet_DOM_Actions act = GetActions()
    if !act || !target
        Trace("TM_DoRape", "missing actions or target")
        return
    endif
    act.StartScene_Nonconsensual_Two("punish", target, speaker, speaker, target, "", "", "punish_pleasure_pain_rape")
EndFunction

Function TM_DoMasturbate(Actor speaker, Actor target, String kind)
    if !target
        Trace("TM_DoMasturbate", "missing target")
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    SkyrimNet_DOM_Actions act = GetActions()
    if !act
        Trace("TM_DoMasturbate", "missing actions")
        return
    endif
    if kind == "stop"
        act.StopScene_Masturbate("", target, speaker, true, true)
        return
    elseif kind == "harder"
        String orderDesc = "masturbate harder"
        Int gate = GateOrder(speaker, target, "masturbate_harder", orderDesc)
        if gate == 0
            return
        endif
        DOM_Actor slave = SlaveOf(target)
        if slave
            slave.MasturbateHarder(speaker)
        endif
        FinishOrder(speaker, target, orderDesc, gate)
        return
    endif
    act.StartScene_masturbate("", target, speaker, kind, true)
EndFunction

Function TM_DoPunish(Actor speaker, Actor target, String reason, String type)
    TM_DoPunishEx(speaker, target, reason, type, "")
EndFunction

; custom: wheel reason-ring message; replaces the reason in the narration only (DOM still gets reason).
Function TM_DoPunishEx(Actor speaker, Actor target, String reason, String type, String customMsg)
    if !target
        Trace("TM_DoPunish", "missing target")
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    DOM_Actor slave = SlaveOf(target)
    if !slave
        Trace("TM_DoPunish", "no DOM actor")
        return
    endif
    if type == ""
        type = "pain"
    endif
    ; Rape uses TM_PunishRapeRecord + SexLab scene_start (JS); never Anim_Sexlab here.
    if type == "rape"
        Trace("TM_DoPunish", "rape must use TM_PunishRapeRecord path")
        return
    endif
    ; Bare sentinel must never reach StartPunishing (JS opens text panel).
    if reason == "custom" || reason == ""
        reason = "being a bad slave"
    endif
    DOM_Mind mind = slave.mind
    if reason == "no reason"
        ; GetAnyPunishmentReason("no reason") remaps index 0; force index 0.
        if type == "pain" && mind
            mind.StartPunishingByIndex(speaker, 0, type)
        else
            slave.StartPunishing(speaker, reason, type)
            if mind
                mind.whipping_reason = 0
                mind.whipping_reason_name = "no reason"
                mind.current_punishment_reason = 0
                mind.current_punishment_reason_name = "no reason"
            endif
        endif
        ReasonNarration(speaker, target, "be punished for no reason", "punishes", customMsg)
        return
    endif
    slave.StartPunishing(speaker, reason, type)
    ; Custom free-text: DOM may remap the index; keep the player string on the name fields.
    if mind && reason != "no reason" && reason != "being a bad slave"
        DOM_Core core = GetCore()
        int known = 0
        if core
            known = core.GetJSONPunishmentReasonIndexByName(reason)
        endif
        if known <= 0
            mind.whipping_reason_name = reason
            mind.current_punishment_reason_name = reason
        endif
    endif
    ReasonNarration(speaker, target, "be punished for "+reason, "punishes", customMsg)
EndFunction

; Mind-only rape punish record (no Interact_Punish / Anim_Sexlab). JS then starts SexLab scene.
Function TM_PunishRapeRecord(Actor speaker, Actor target, String reason)
    TM_PunishRapeRecordEx(speaker, target, reason, "")
EndFunction

Function TM_PunishRapeRecordEx(Actor speaker, Actor target, String reason, String customMsg)
    if !target
        Trace("TM_PunishRapeRecord", "missing target")
        return
    endif
    ; The overlay picked the reason already: the scene it starts next must not ask again (Events.StartRapeReason).
    StorageUtil.SetFloatValue(target, RapeRecordKey(), Utility.GetCurrentRealTime())
    if IsFleeingActor(target)
        return
    endif
    DOM_Actor slave = SlaveOf(target)
    if !slave
        Trace("TM_PunishRapeRecord", "no DOM actor")
        return
    endif
    DOM_Mind mind = slave.mind
    if !mind
        Trace("TM_PunishRapeRecord", "no DOM mind")
        return
    endif
    if reason == "custom" || reason == ""
        reason = "being a bad slave"
    endif
    if reason == "no reason"
        mind.StartPunishingByIndex(speaker, 0, "rape")
        mind.current_punishment_reason = 0
        mind.current_punishment_reason_name = "no reason"
        ReasonNarration(speaker, target, "be punished for no reason", "punishes", customMsg)
        return
    endif
    mind.StartPunishing(speaker, reason, "rape")
    if reason != "being a bad slave"
        DOM_Core core = GetCore()
        int known = 0
        if core
            known = core.GetJSONPunishmentReasonIndexByName(reason)
        endif
        if known <= 0
            mind.current_punishment_reason_name = reason
            mind.whipping_reason_name = reason
        endif
    endif
    ReasonNarration(speaker, target, "be punished for "+reason, "punishes", customMsg)
EndFunction

Function TM_DoPraise(Actor speaker, Actor target, String reason, String type)
    TM_DoPraiseEx(speaker, target, reason, type, "")
EndFunction

Function TM_DoPraiseEx(Actor speaker, Actor target, String reason, String type, String customMsg)
    if !target
        Trace("TM_DoPraise", "missing target")
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    DOM_Actor slave = SlaveOf(target)
    if !slave
        Trace("TM_DoPraise", "no DOM actor")
        return
    endif
    if type == ""
        type = "tell"
    endif
    slave.StartPraising(speaker, reason, type)
    ReasonNarration(speaker, target, "accept praise for "+reason, "praises", customMsg)
EndFunction

; Wheel reason ring Scold. DOM scolds with a punishment-reason name (DOM_Mind.StartScolding);
; "no reason" passes "" so DOM picks one. Ungated, like TM_DoNamed scold (NamedOrderKind "").
Function TM_DoScold(Actor speaker, Actor target, String reason, String customMsg)
    if !target
        Trace("TM_DoScold", "missing target")
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    if !speaker
        speaker = Game.GetPlayer()
    endif
    String r = reason
    if r == "no reason" || r == "custom"
        r = ""
    endif
    Trace("TM_DoScold", "reason=" + reason + " custom=" + (customMsg != "") + " target=" + target.GetDisplayName())
    DOM_Actor slave = SlaveOf(target)
    if slave
        slave.StartScolding(speaker, r)
    else
        ; PAH slaves: DOM_Keys handles them, without a reason.
        DOM_Keys keys = GetKeys()
        if keys
            keys.DOMDoScold(target)
        endif
    endif
    String desc = "be scolded"
    if r != ""
        desc = "be scolded for " + r
    endif
    ReasonNarration(speaker, target, desc, "scolds", customMsg)
EndFunction

Function AddReasonChoice(int opts, String reason)
    if reason == ""
        return
    endif
    JArray.addObj(opts, FieldOption(reason, reason))
EndFunction

Function TM_PunishPanelOpen(Actor speaker, Actor target)
    if !target
        target = FocusActor()
    endif
    if !target
        Trace("TM_PunishPanelOpen", "no target")
        return
    endif
    DOM_Actor sl_alias = SlaveOf(target)
    DOM_Mind sl_mind = None
    if sl_alias
        sl_mind = sl_alias.mind
    endif
    int reasonOpts = JArray.object()
    int n = 0
    if sl_mind
        n = sl_mind.GetNumberOfNextPunishmentReasons()
    endif
    int i = 0
    while i < n
        AddReasonChoice(reasonOpts, sl_mind.GetNextPunishmentReason(i))
        i += 1
    endwhile
    DOM_Core core = GetCore()
    if core && sl_mind
        if core.cryingPunishmentToggle && sl_mind.IsCrying()
            if !ReasonListed(sl_mind, n, "crying")
                AddReasonChoice(reasonOpts, "crying")
            endif
        endif
        if sl_mind.IsAngry()
            if !ReasonListed(sl_mind, n, "being angry")
                AddReasonChoice(reasonOpts, "being angry")
            endif
        endif
        if (sl_alias.is_behaviour_pose && sl_mind.pose_training < 100.0) || (sl_alias.IsTied() && sl_mind.IsDevoted() && sl_mind.pose_training < 100.0)
            AddReasonChoice(reasonOpts, "posture correction")
        endif
    endif
    if JArray.count(reasonOpts) <= 0
        AddReasonChoice(reasonOpts, "being a bad slave")
    endif
    ; Always available: custom (opens text panel) + no reason (DOM index 0).
    int customOpt = FieldOption("custom", "custom")
    JMap.setInt(customOpt, "opensText", 1)
    JArray.addObj(reasonOpts, customOpt)
    AddReasonChoice(reasonOpts, "no reason")
    int methodOpts = JArray.object()
    int mn = 0
    if core
        mn = core.GetJSONNumberOfPunishmentTypes()
    endif
    i = 0
    while i < mn
        String typ = core.GetJSONPunishmentTypeNameByIndex(i)
        if typ != ""
            JArray.addObj(methodOpts, FieldOption(typ, typ))
        endif
        i += 1
    endwhile
    if JArray.count(methodOpts) <= 0
        JArray.addObj(methodOpts, FieldOption("pain", "pain"))
    endif
    String defReason = JMap.getStr(JArray.getObj(reasonOpts, 0), "val")
    if defReason == "custom"
        defReason = "no reason"
    endif
    String defType = JMap.getStr(JArray.getObj(methodOpts, 0), "val")
    int reasonField = JMap.object()
    JMap.setStr(reasonField, "fieldId", "reason")
    JMap.setStr(reasonField, "caption", "reason")
    JMap.setStr(reasonField, "widget", "select")
    JMap.setObj(reasonField, "choices", reasonOpts)
    int methodField = JMap.object()
    JMap.setStr(methodField, "fieldId", "type")
    JMap.setStr(methodField, "caption", "method")
    JMap.setStr(methodField, "widget", "select")
    JMap.setObj(methodField, "choices", methodOpts)
    int fields = JArray.object()
    JArray.addObj(fields, reasonField)
    JArray.addObj(fields, methodField)
    int defaults = JMap.object()
    JMap.setStr(defaults, "reason", defReason)
    JMap.setStr(defaults, "type", defType)
    int maps = MappingST()
    int md1 = JMap.object()
    JMap.setStr(md1, "type", "dynamic")
    JMap.setStr(md1, "name", "reason")
    JArray.addObj(maps, md1)
    int md2 = JMap.object()
    JMap.setStr(md2, "type", "dynamic")
    JMap.setStr(md2, "name", "type")
    JArray.addObj(maps, md2)
    int root = JMap.object()
    JMap.setStr(root, "panel", "fields")
    JMap.setStr(root, "label", "punish")
    JMap.setStr(root, "source", "dom")
    JMap.setStr(root, "plugin", "SkyrimNet_DOM.esp")
    JMap.setStr(root, "questFormId", "0x800")
    JMap.setStr(root, "scriptName", "SkyrimNet_DOM_Menu")
    JMap.setStr(root, "executionFunctionName", "TM_DoPunish")
    JMap.setInt(root, "closeWebUI", 1)
    JMap.setObj(root, "parameterMapping", maps)
    JMap.setObj(root, "panelFields", fields)
    JMap.setObj(root, "panelDefaults", defaults)
    Trace("TM_PunishPanelOpen", "reasons="+JArray.count(reasonOpts)+" methods="+JArray.count(methodOpts))
    PushCascade(root)
EndFunction

Function TM_ListPunishReasons(Actor speaker, Actor target)
    if !target
        target = FocusActor()
    endif
    if !target
        Trace("TM_ListPunishReasons", "no target")
        return
    endif
    DOM_Actor sl_alias = SlaveOf(target)
    DOM_Mind sl_mind = None
    if sl_alias
        sl_mind = sl_alias.mind
    endif
    int root = JMap.object()
    JMap.setStr(root, "title", "punish reason")
    int options = JArray.object()
    JMap.setObj(root, "options", options)
    int n = 0
    if sl_mind
        n = sl_mind.GetNumberOfNextPunishmentReasons()
    endif
    int i = 0
    while i < n
        String reason = sl_mind.GetNextPunishmentReason(i)
        int opt = ChoicePapyrus(reason, "TM_DoPunish", true)
        ChoiceStatic(opt, "reason", reason)
        JArray.addObj(options, opt)
        i += 1
    endwhile
    DOM_Core core = GetCore()
    if core && sl_mind
        if core.cryingPunishmentToggle && sl_mind.IsCrying()
            if !ReasonListed(sl_mind, n, "crying")
                int opt = ChoicePapyrus("crying", "TM_DoPunish", true)
                ChoiceStatic(opt, "reason", "crying")
                JArray.addObj(options, opt)
            endif
        endif
        if sl_mind.IsAngry()
            if !ReasonListed(sl_mind, n, "being angry")
                int opt = ChoicePapyrus("being angry", "TM_DoPunish", true)
                ChoiceStatic(opt, "reason", "being angry")
                JArray.addObj(options, opt)
            endif
        endif
        if (sl_alias.is_behaviour_pose && sl_mind.pose_training < 100.0) || (sl_alias.IsTied() && sl_mind.IsDevoted() && sl_mind.pose_training < 100.0)
            int opt = ChoicePapyrus("posture correction", "TM_DoPunish", true)
            ChoiceStatic(opt, "reason", "posture correction")
            JArray.addObj(options, opt)
        endif
    endif
    if JArray.count(options) <= 0
        int opt = ChoicePapyrus("being a bad slave", "TM_DoPunish", true)
        ChoiceStatic(opt, "reason", "being a bad slave")
        JArray.addObj(options, opt)
    endif
    PushCascade(root)
EndFunction

Function TM_ListPraiseReasons(Actor speaker, Actor target)
    if !target
        target = FocusActor()
    endif
    if !target
        Trace("TM_ListPraiseReasons", "no target")
        return
    endif
    DOM_Actor sl_alias = SlaveOf(target)
    DOM_Mind sl_mind = None
    if sl_alias
        sl_mind = sl_alias.mind
    endif
    int root = JMap.object()
    JMap.setStr(root, "title", "praise reason")
    int options = JArray.object()
    JMap.setObj(root, "options", options)
    int reasons = PraiseReasonList(sl_mind)
    int i = 0
    while i < JArray.count(reasons)
        String reason = JArray.getStr(reasons, i)
        int opt = ChoicePapyrus(reason, "TM_ListPraiseTypes", false)
        ChoiceStatic(opt, "reason", reason)
        JArray.addObj(options, opt)
        i += 1
    endwhile
    JValue.release(reasons)
    PushCascade(root)
EndFunction

; The praise reason used when none is picked: "being a good slave" (or "being a good slaver").
String Function DefaultPraiseReason(DOM_Mind sl_mind) global
    if sl_mind && !sl_mind.is_slave
        return "being a good slaver"
    endif
    return "being a good slave"
EndFunction

; Praise reasons for a mind (JArray of strings, caller releases): the default (DefaultPraiseReason) first, then
; DOM's queued reasons, then crying (DOM toggle).
int Function PraiseReasonList(DOM_Mind sl_mind)
    int reasons = JValue.retain(JArray.object())
    String fallback = DefaultPraiseReason(sl_mind)
    JArray.addStr(reasons, fallback)
    int n = 0
    if sl_mind
        n = sl_mind.GetNumberOfNextPraiseReasons()
    endif
    int i = 0
    while i < n
        String reason = sl_mind.GetNextPraiseReason(i)
        ; DOM's PraisingReasons.json placeholders ("undefined006") have no name to show
        if StringUtil.Find(reason, "undefined") == 0
            Trace("PraiseReasonList", "skipping DOM placeholder reason " + reason)
        elseif reason != fallback
            JArray.addStr(reasons, reason)
        endif
        i += 1
    endwhile
    DOM_Core core = GetCore()
    if core && sl_mind && core.cryingPraiseToggle && sl_mind.IsCrying()
        if !PraiseListed(sl_mind, n, "crying")
            JArray.addStr(reasons, "crying")
        endif
    endif
    return reasons
EndFunction

Function TM_ListPraiseTypes(Actor speaker, Actor target, String reason)
    DOM_Core core = GetCore()
    int n = 0
    if core
        n = core.GetJSONNumberOfPraisingTypes()
    endif
    int root = JMap.object()
    JMap.setStr(root, "title", "praise type")
    int options = JArray.object()
    JMap.setObj(root, "options", options)
    if n <= 1
        int opt = ChoicePapyrus("tell", "TM_DoPraise", true)
        ChoiceStatic(opt, "reason", reason)
        ChoiceStatic(opt, "type", "tell")
        JArray.addObj(options, opt)
        PushCascade(root)
        return
    endif
    int i = 0
    while i < n
        String typ = core.GetJSONPraisingTypeNameByIndex(i)
        if typ == ""
            typ = "tell"
        endif
        int opt = ChoicePapyrus(typ, "TM_DoPraise", true)
        ChoiceStatic(opt, "reason", reason)
        ChoiceStatic(opt, "type", typ)
        JArray.addObj(options, opt)
        i += 1
    endwhile
    PushCascade(root)
EndFunction

; Scene abuse → comfort → pain: mid-scene gesture list (*narrative* TransformDialogue).
Function TM_ListComfortPainActions(Actor speaker, Actor target)
    if !target
        target = FocusActor()
    endif
    if !target
        Trace("TM_ListComfortPainActions", "no target")
        return
    endif
    int root = JMap.object()
    JMap.setStr(root, "title", "comfort by")
    int options = JArray.object()
    JMap.setObj(root, "options", options)
    int     opt = ChoicePapyrus("slap face", "TM_DoComfortByPain", true)
    ChoiceStatic(opt, "painAction", "slap face")
    JArray.addObj(options, opt)
    opt = ChoicePapyrus("slap ass", "TM_DoComfortByPain", true)
    ChoiceStatic(opt, "painAction", "slap ass")
    JArray.addObj(options, opt)
    opt = ChoicePapyrus("twist nipple", "TM_DoComfortByPain", true)
    ChoiceStatic(opt, "painAction", "twist nipple")
    JArray.addObj(options, opt)
    opt = ChoicePapyrus("slap breasts", "TM_DoComfortByPain", true)
    ChoiceStatic(opt, "painAction", "slap breasts")
    JArray.addObj(options, opt)
    int customOpt = ChoicePapyrus("custom", "TM_DoComfortByPain", true)
    ChoiceDynamic(customOpt, "painAction")
    JMap.setInt(customOpt, "opensText", 1)
    JArray.addObj(options, customOpt)
    PushCascade(root)
EndFunction

; Injury Engine torture by the player (SkyrimNet_DOM_Events.StartTortureReason): random, "being a bad slave" and
; "didnt obey" (always: they cover what the LLM missed), the slave's other open reasons, custom, no reason, as a
; scrollable solo list (SkyrimNet_SexLab Choice_Open). The pick names the running punishment (TM_DoTortureReason).
; JSON is built as a string: the JContainers serializer dropped the options array when called from this hit event
; (Choice_Open options=0).
; The DOM wheel's Reason ring comes first (WheelOpenReason). This list is the fallback when the wheel cannot open.
Function OpenTortureReasonList(Actor torturer, Actor slave, String[] reasons)
    if WheelOpenReason(slave, "torture", "punish " + TargetName(slave) + " for")
        return
    endif
    String slaveId = slave.GetFormID() as String
    String badSlave = SkyrimNet_DOM_API.REASON_BAD_SLAVE()
    String disobey = SkyrimNet_DOM_API.REASON_DISOBEY()
    String opts = TortureReasonChoice("random", slaveId)
    opts += "," + TortureReasonChoice(badSlave, slaveId)
    opts += "," + TortureReasonChoice(disobey, slaveId)
    int i = 0
    while i < reasons.Length
        if reasons[i] != badSlave && reasons[i] != disobey
            opts += "," + TortureReasonChoice(reasons[i], slaveId)
        endif
        i += 1
    endwhile
    opts += "," + TortureReasonChoice("custom", slaveId)
    opts += "," + TortureReasonChoice("no reason", slaveId)
    String json = "{\"title\":" + SkyrimNet_SexLab_Utilities.JsonQuote("punish " + TargetName(slave) + " for") \
        + ",\"options\":[" + opts + "]}"
    Trace("OpenTortureReasonList", TargetName(slave) + " reasons=" + reasons.Length + " json(" \
        + StringUtil.GetLength(json) + ")=" + StringUtil.Substring(json, 0, 200))
    SkyrimNet_SexLab_WebUI.Choice_Open(json)
EndFunction

String Function RapeRecordKey() global
    return "SkyrimNet_DOM_rape_record_time"
EndFunction

; Rape of a slave by the player that DOM did not start (SkyrimNet_DOM_Events.StartRapeReason): same list as the torture
; one (random, bad slave, didnt obey, open reasons, custom, no reason). Close keeps DOM's own end-of-scene pick.
; The DOM wheel's Reason ring comes first (WheelOpenReason). This list is the fallback when the wheel cannot open.
Function OpenRapeReasonList(Actor rapist, Actor slave, String[] reasons)
    if WheelOpenReason(slave, "rape", "rape " + TargetName(slave) + " for")
        return
    endif
    String slaveId = slave.GetFormID() as String
    String badSlave = SkyrimNet_DOM_API.REASON_BAD_SLAVE()
    String disobey = SkyrimNet_DOM_API.REASON_DISOBEY()
    String opts = RapeReasonChoice("random", slaveId)
    opts += "," + RapeReasonChoice(badSlave, slaveId)
    opts += "," + RapeReasonChoice(disobey, slaveId)
    int i = 0
    while i < reasons.Length
        if reasons[i] != badSlave && reasons[i] != disobey
            opts += "," + RapeReasonChoice(reasons[i], slaveId)
        endif
        i += 1
    endwhile
    opts += "," + RapeReasonChoice("custom", slaveId)
    opts += "," + RapeReasonChoice("no reason", slaveId)
    String json = "{\"title\":" + SkyrimNet_SexLab_Utilities.JsonQuote("rape " + TargetName(slave) + " for") \
        + ",\"options\":[" + opts + "]}"
    Trace("OpenRapeReasonList", TargetName(slave) + " reasons=" + reasons.Length + " json(" \
        + StringUtil.GetLength(json) + ")=" + StringUtil.Substring(json, 0, 200))
    SkyrimNet_SexLab_WebUI.Choice_Open(json)
EndFunction

String Function RapeReasonChoice(String reason, String slaveId)
    return "{\"type\":\"papyrus\",\"label\":" + SkyrimNet_SexLab_Utilities.JsonQuote(reason) \
        + ",\"plugin\":\"SkyrimNet_DOM.esp\",\"questFormId\":\"0x800\",\"scriptName\":\"SkyrimNet_DOM_Menu\"" \
        + ",\"executionFunctionName\":\"TM_DoRapeReason\",\"closeWebUI\":1,\"parameterMapping\":[" \
        + "{\"type\":\"speaker\",\"name\":\"speaker\"}" \
        + ",{\"type\":\"static\",\"name\":\"reason\",\"value\":" + SkyrimNet_SexLab_Utilities.JsonQuote(reason) + "}" \
        + ",{\"type\":\"static\",\"name\":\"slaveId\",\"value\":" + SkyrimNet_SexLab_Utilities.JsonQuote(slaveId) + "}]}"
EndFunction

; custom: UIExtensions text box; empty / cancelled leaves the reason to DOM.
Function TM_DoRapeReason(Actor speaker, String reason, String slaveId)
    Actor slave = Game.GetFormEx(slaveId as Int) as Actor
    if !slave
        Trace("TM_DoRapeReason", "no slave for id " + slaveId)
        return
    endif
    if !speaker
        speaker = Game.GetPlayer()
    endif
    if reason == "custom"
        UIExtensions.OpenMenu("UITextEntryMenu")
        reason = UIExtensions.GetMenuResultString("UITextEntryMenu")
        Trace("TM_DoRapeReason", "custom: '" + reason + "'")
        if reason == ""
            return
        endif
    elseif reason == "random" || reason == ""
        reason = SkyrimNet_DOM_API.RandomOpenReason(slave)
    endif
    SkyrimNet_DOM_API.ApplyRapeReason(speaker, slave, reason)
EndFunction

; One papyrus option as JSON: speaker (the player) + static reason / slaveId; the list has no focus target.
String Function TortureReasonChoice(String reason, String slaveId)
    return "{\"type\":\"papyrus\",\"label\":" + SkyrimNet_SexLab_Utilities.JsonQuote(reason) \
        + ",\"plugin\":\"SkyrimNet_DOM.esp\",\"questFormId\":\"0x800\",\"scriptName\":\"SkyrimNet_DOM_Menu\"" \
        + ",\"executionFunctionName\":\"TM_DoTortureReason\",\"closeWebUI\":1,\"parameterMapping\":[" \
        + "{\"type\":\"speaker\",\"name\":\"speaker\"}" \
        + ",{\"type\":\"static\",\"name\":\"reason\",\"value\":" + SkyrimNet_SexLab_Utilities.JsonQuote(reason) + "}" \
        + ",{\"type\":\"static\",\"name\":\"slaveId\",\"value\":" + SkyrimNet_SexLab_Utilities.JsonQuote(slaveId) + "}]}"
EndFunction

; custom: UIExtensions text box; empty / cancelled keeps the provisional reason (no event, like Esc).
Function TM_DoTortureReason(Actor speaker, String reason, String slaveId)
    Actor slave = Game.GetFormEx(slaveId as Int) as Actor
    if !slave
        Trace("TM_DoTortureReason", "no slave for id " + slaveId)
        return
    endif
    if !speaker
        speaker = Game.GetPlayer()
    endif
    if reason == "custom"
        UIExtensions.OpenMenu("UITextEntryMenu")
        reason = UIExtensions.GetMenuResultString("UITextEntryMenu")
        Trace("TM_DoTortureReason", "custom: '" + reason + "'")
        if reason == ""
            return
        endif
    elseif reason == "random" || reason == ""
        reason = SkyrimNet_DOM_API.RandomOpenReason(slave)
    endif
    SkyrimNet_DOM_API.ApplyTortureReason(speaker, slave, reason)
EndFunction

; Healing Hands / SexLab Aid by the player (SkyrimNet_DOM_Events.HealSlave, dom.praise.heal_choose_reason): "being a
; good slave" (always), the slave's other praise reasons, custom, as a solo list (SkyrimNet_SexLab Choice_Open). Close
; sends nothing: no praise. JSON is built as a string, like OpenTortureReasonList: the JContainers serializer dropped
; the options array when called from the Aid / heal event (empty list).
; The DOM wheel's Reason ring comes first (WheelOpenReason). This list is the fallback when the wheel cannot open.
Function OpenHealPraiseList(Actor healer, Actor slave)
    if WheelOpenReason(slave, "heal", "praise " + TargetName(slave) + " for")
        return
    endif
    DOM_Actor sl_alias = SlaveOf(slave)
    DOM_Mind sl_mind = None
    if sl_alias
        sl_mind = sl_alias.mind
    endif
    String slaveId = slave.GetFormID() as String
    String opts = HealPraiseChoice(DefaultPraiseReason(sl_mind), slaveId, false)
    int count = 0
    if sl_mind
        int reasons = PraiseReasonList(sl_mind)
        count = JArray.count(reasons)
        int i = 1 ; 0 is the default, already listed
        while i < count
            opts += "," + HealPraiseChoice(JArray.getStr(reasons, i), slaveId, false)
            i += 1
        endwhile
        JValue.release(reasons)
    endif
    opts += "," + HealPraiseChoice("custom", slaveId, true)
    String json = "{\"title\":" + SkyrimNet_SexLab_Utilities.JsonQuote("praise " + TargetName(slave) + " for") \
        + ",\"options\":[" + opts + "]}"
    Trace("OpenHealPraiseList", TargetName(slave) + " reasons=" + count + " json(" \
        + StringUtil.GetLength(json) + ")=" + StringUtil.Substring(json, 0, 200))
    SkyrimNet_SexLab_WebUI.Choice_Open(json)
EndFunction

; One papyrus option as JSON: speaker (the player) + static slaveId + reason (static; custom: dynamic text box).
; Mapping order matches TM_DoHealPraise(speaker, slaveId, reason).
String Function HealPraiseChoice(String reason, String slaveId, bool isCustom)
    String reasonMap = "{\"type\":\"static\",\"name\":\"reason\",\"value\":" + SkyrimNet_SexLab_Utilities.JsonQuote(reason) + "}"
    String extra = ""
    if isCustom
        reasonMap = "{\"type\":\"dynamic\",\"name\":\"reason\"}"
        extra = ",\"opensText\":1"
    endif
    return "{\"type\":\"papyrus\",\"label\":" + SkyrimNet_SexLab_Utilities.JsonQuote(reason) + extra \
        + ",\"plugin\":\"SkyrimNet_DOM.esp\",\"questFormId\":\"0x800\",\"scriptName\":\"SkyrimNet_DOM_Menu\"" \
        + ",\"executionFunctionName\":\"TM_DoHealPraise\",\"closeWebUI\":1,\"parameterMapping\":[" \
        + "{\"type\":\"speaker\",\"name\":\"speaker\"}" \
        + ",{\"type\":\"static\",\"name\":\"slaveId\",\"value\":" + SkyrimNet_SexLab_Utilities.JsonQuote(slaveId) + "}" \
        + "," + reasonMap + "]}"
EndFunction

Function TM_DoHealPraise(Actor speaker, String slaveId, String reason)
    Actor slave = Game.GetFormEx(slaveId as Int) as Actor
    DOM_Actor sl_alias = None
    if slave
        sl_alias = SlaveOf(slave)
    endif
    if !sl_alias
        Trace("TM_DoHealPraise", "no slave for id " + slaveId)
        return
    endif
    if reason == "" || reason == "custom"
        reason = DefaultPraiseReason(sl_alias.mind)
    endif
    if !speaker
        speaker = Game.GetPlayer()
    endif
    sl_alias.StartPraising(speaker, reason, "tell")
    Trace("TM_DoHealPraise", TargetName(slave) + " praised for " + reason)
EndFunction

Function TM_DoComfortByPain(Actor speaker, Actor target, String painAction)
    if !target
        target = FocusActor()
    endif
    if !target
        Trace("TM_DoComfortByPain", "missing target")
        return
    endif
    if painAction == ""
        Trace("TM_DoComfortByPain", "empty painAction")
        return
    endif
    if !speaker
        speaker = Game.GetPlayer()
    endif
    String line = "*" + SpeakerName(speaker) + " comforts " + TargetName(target) + " by " + painAction + "*"
    SkyrimNetApi.TransformDialogue(line)
    Obey(speaker, target, line)
    DOM_Actor slave = SlaveOf(target)
    if slave
        slave.StartComfortingWith(speaker, "pain")
    endif
EndFunction

Function TM_DoDress(Actor speaker, Actor target)
    SkyrimNet_DOM_Actions act = GetActions()
    if !act || !target
        Trace("TM_DoDress", "missing actions or target")
        return
    endif
    act.Dress_Execute(target, speaker)
EndFunction

Function TM_DoTrainer(Actor speaker, Actor target, String kind, String otherId)
    if !target
        Trace("TM_DoTrainer", "missing target")
        return
    endif
    if IsFleeingActor(target)
        return
    endif
    DOM_Keys keys = GetKeys()
    if !keys
        Trace("TM_DoTrainer", "d_keys is None")
        return
    endif
    DOM_Actor trainer = SlaveOf(target)
    Actor other = ActorFromId(otherId)
    DOM_Actor trainee = SlaveOf(other)
    String orderDesc = kind
    if kind == "list"
        keys.DOMDoListTrainees(target)
        orderDesc = "list trainees"
    elseif kind == "camp"
        keys.DOMDoSetCamp(target)
        orderDesc = "set camp"
    elseif kind == "travel"
        keys.DOMDoGoToCamp(target)
        orderDesc = "go to camp"
    elseif kind == "guard"
        keys.DOMDoGuard(target)
        orderDesc = "guard here"
    elseif kind == "gather"
        keys.DOMDoGatherTrainees(target)
        orderDesc = "gather trainees"
    elseif kind == "add"
        if trainee && trainer
            trainee.SetTrainer(trainer)
        endif
        orderDesc = "add a trainee"
    elseif kind == "unload_one"
        if trainee
            trainee.SeparateFromTrainer()
        endif
        orderDesc = "remove a trainee"
    elseif kind == "promote"
        ; DOM's dialogue fragment DOMThugSlavePromote is the only other caller; slaves only.
        if !trainer || !trainer.mind || !trainer.mind.is_slave
            Trace("TM_DoTrainer", "promote: not a DOM slave")
            return
        endif
        trainer.PromoteToSlaveMaster()
        Trace("TM_DoTrainer", "promote " + target.GetDisplayName() + " is_trainer=" + trainer.is_trainer)
        orderDesc = "become a slave trainer"
    elseif kind == "demote"
        if !trainer || !trainer.mind || !trainer.mind.is_slave
            Trace("TM_DoTrainer", "demote: not a DOM slave")
            return
        endif
        trainer.DemoteFromSlaveMaster()
        Trace("TM_DoTrainer", "demote " + target.GetDisplayName() + " is_trainer=" + trainer.is_trainer)
        orderDesc = "stop being a slave trainer"
    elseif kind == "unload_all"
        keys.DOMDoUnloadTrainees(target)
        orderDesc = "unload all trainees"
    elseif kind == "display"
        keys.DOMDoDisplayTrainees(target)
        orderDesc = "display trainees"
    elseif kind == "tie"
        keys.DOMDoTieupTrainees(target)
        orderDesc = "tie up trainees"
    elseif kind == "chain"
        keys.DOMDoChainTrainees(target)
        orderDesc = "chain trainees"
    elseif kind == "restrain"
        keys.DOMDoRestrainTrainees(target)
        orderDesc = "restrain trainees"
    elseif kind == "masturbate"
        keys.DOMDoMasturbateTrainees(target)
        orderDesc = "have trainees masturbate"
    elseif kind == "punish"
        keys.DOMDoPunishTrainees(target)
        orderDesc = "punish trainees"
    elseif kind == "rape"
        keys.DOMDoRapeTrainees(target)
        orderDesc = "rape trainees"
    elseif kind == "orgy"
        keys.DOMDoOrgyTrainees(target)
        orderDesc = "start an orgy"
    else
        Trace("TM_DoTrainer", "unknown kind "+kind)
        return
    endif
    OrderNarration(speaker, target, orderDesc)
EndFunction

Function TM_ListRestrainVariants(Actor speaker, Actor target, String kind)
    int variantOpts = JArray.object()
    int arr = JValue.readFromFile("Data/SKSE/Plugins/SkyrimNet_DOM/restrains/"+kind+".json")
    int n = 0
    if arr
        n = JArray.count(arr)
    endif
    int i = 0
    if n > 0
        while i < n
            String lab = JArray.getStr(arr, i)
            if lab == ""
                lab = "variant "+(i as String)
            endif
            JArray.addObj(variantOpts, FieldOption(i as String, lab))
            i += 1
        endwhile
    else
        while i < 7
            String lab = "variant "+(i as String)
            JArray.addObj(variantOpts, FieldOption(i as String, lab))
            i += 1
        endwhile
    endif
    JArray.addObj(variantOpts, FieldOption("random", "random"))
    String defFlag = JMap.getStr(JArray.getObj(variantOpts, 0), "val")
    int flagField = JMap.object()
    JMap.setStr(flagField, "fieldId", "flag")
    JMap.setStr(flagField, "caption", kind)
    JMap.setStr(flagField, "widget", "select")
    JMap.setObj(flagField, "choices", variantOpts)
    int fields = JArray.object()
    JArray.addObj(fields, flagField)
    int defaults = JMap.object()
    JMap.setStr(defaults, "flag", defFlag)
    int maps = MappingST()
    int mk = JMap.object()
    JMap.setStr(mk, "type", "static")
    JMap.setStr(mk, "name", "kind")
    JMap.setStr(mk, "value", kind)
    JArray.addObj(maps, mk)
    int md = JMap.object()
    JMap.setStr(md, "type", "dynamic")
    JMap.setStr(md, "name", "flag")
    JArray.addObj(maps, md)
    int root = JMap.object()
    JMap.setStr(root, "panel", "fields")
    JMap.setStr(root, "label", kind)
    JMap.setStr(root, "source", "dom")
    JMap.setStr(root, "plugin", "SkyrimNet_DOM.esp")
    JMap.setStr(root, "questFormId", "0x800")
    JMap.setStr(root, "scriptName", "SkyrimNet_DOM_Menu")
    JMap.setStr(root, "executionFunctionName", "TM_DoRestrain")
    JMap.setInt(root, "closeWebUI", 1)
    JMap.setObj(root, "parameterMapping", maps)
    JMap.setObj(root, "panelFields", fields)
    JMap.setObj(root, "panelDefaults", defaults)
    PushCascade(root)
EndFunction

DOM_BurlapSack Function ResolveSack(Actor target)
    DOM_Actor sl = SlaveOf(target)
    if sl && sl.the_bag_iam_in
        return sl.the_bag_iam_in
    endif
    DOM_Keys keys = GetKeys()
    if keys
        return keys.GetCurrentCrosshairBurlapSack()
    endif
    return None
EndFunction

Bool Function SlaveInBag(Actor target)
    DOM_Actor sl = SlaveOf(target)
    if !sl
        return false
    endif
    if sl.behaviour == "wait_in_bag"
        return true
    endif
    if sl.the_bag_iam_in
        return true
    endif
    return false
EndFunction

Function TM_ListSackOptions(Actor speaker, Actor target)
    if !target
        target = FocusActor()
    endif
    DOM_Actor sl = SlaveOf(target)
    DOM_BurlapSack sack = ResolveSack(target)
    Actor victim = None
    if sack
        victim = sack.GetVictim()
    endif
    int root = JMap.object()
    JMap.setStr(root, "title", "sack")
    int options = JArray.object()
    JMap.setObj(root, "options", options)
    Bool bagged = SlaveInBag(target)
    if !bagged && victim && target && victim == target
        bagged = true
    endif
    if bagged || (sack && victim && !sl)
        int o1 = ChoicePapyrus("open sack", "TM_DoSack", true)
        ChoiceStatic(o1, "kind", "open")
        JArray.addObj(options, o1)
        int o2 = ChoicePapyrus("open and tie-up", "TM_DoSack", true)
        ChoiceStatic(o2, "kind", "tie")
        JArray.addObj(options, o2)
        int o3 = ChoicePapyrus("take sack", "TM_DoSack", true)
        ChoiceStatic(o3, "kind", "take")
        JArray.addObj(options, o3)
    elseif sl
        int o = ChoicePapyrus("put in bag", "TM_DoNamed", true)
        ChoiceStatic(o, "fn", "bag")
        ChoiceStatic(o, "type", "")
        JArray.addObj(options, o)
    elseif sack && victim
        int o1 = ChoicePapyrus("open sack", "TM_DoSack", true)
        ChoiceStatic(o1, "kind", "open")
        JArray.addObj(options, o1)
        int o2 = ChoicePapyrus("open and tie-up", "TM_DoSack", true)
        ChoiceStatic(o2, "kind", "tie")
        JArray.addObj(options, o2)
        int o3 = ChoicePapyrus("take sack", "TM_DoSack", true)
        ChoiceStatic(o3, "kind", "take")
        JArray.addObj(options, o3)
    endif
    if JArray.count(options) <= 0
        int o = ChoicePapyrus("no sack", "TM_DoSack", true)
        ChoiceStatic(o, "kind", "open")
        JArray.addObj(options, o)
    endif
    PushCascade(root)
EndFunction

Function TM_DoSack(Actor speaker, Actor target, String kind)
    DOM_Keys keys = GetKeys()
    if !keys
        Trace("TM_DoSack", "d_keys is None")
        return
    endif
    DOM_BurlapSack sack = ResolveSack(target)
    if !sack
        Trace("TM_DoSack", "no nearby sack")
        return
    endif
    if !speaker
        speaker = Game.GetPlayer()
    endif
    String orderDesc = "open the sack"
    if kind == "tie"
        keys.DOMDoTakeOutOfBag(speaker, sack, true)
        orderDesc = "open the sack and tie"
    elseif kind == "take"
        keys.DOMPickUpBag(speaker, sack)
        orderDesc = "take the sack"
    else
        keys.DOMDoTakeOutOfBag(speaker, sack, false)
    endif
    OrderNarration(speaker, target, orderDesc)
EndFunction

;------------------------------------
; DOM hotkey wheel (Magelight UI view "wheel"; logic in SkyrimNet_DOM_Wheel)
;------------------------------------

String Property WHEEL_MOD_ID = "SkyrimNet_DOM" AutoReadOnly
String Property WHEEL_VIEW_NAME = "wheel" AutoReadOnly

Bool wheel_enabled = false
Int wheel_dx = 0
Int wheel_vk = 220
Bool wheel_shift = true
Int wheel_view = 0
Bool wheel_open = false
Actor wheel_open_target = None
String wheel_open_scope = "" ; "slaves" | "trainers" | "" (one actor or the sack)
String wheel_reason_mode = "" ; WheelOpenReason: rape | torture | heal | panel ("" = the normal wheel)
Actor wheel_reason_slave = None ; WheelOpenReason's slave (drops a duplicate open for the same slave and mode)
; Reason rings asked for while the wheel is busy (two slaves whipped at once): opened in turn by WheelDequeueReason.
Actor[] wheel_q_slave
String[] wheel_q_mode
String[] wheel_q_title
Float[] wheel_q_time
Int wheel_q_count = 0

; Main.ApplyPluginConfig, on every load and dashboard save. Magelight keeps nothing in the save: redo it all.
Function WheelSetup(Bool enabled, Int vk, Bool shift)
    if wheel_dx > 0
        UnregisterForKey(wheel_dx)
    endif
    wheel_dx = 0
    wheel_enabled = false
    wheel_shift = shift
    if !enabled
        Trace("WheelSetup", "wheel off (dom.wheel.enabled)")
        return
    endif
    if Magelight.GetVersion() <= 0
        Trace("WheelSetup", "Magelight UI not installed; DOM wheel off")
        return
    endif
    if !Magelight.RegisterMod(WHEEL_MOD_ID, "SkyrimNet DOM")
        Trace("WheelSetup", "Magelight RegisterMod refused: "+Magelight.GetLastError(WHEEL_MOD_ID))
        return
    endif
    wheel_view = Magelight.FindView(WHEEL_MOD_ID, WHEEL_VIEW_NAME)
    if wheel_view == 0
        wheel_view = Magelight.CreateView(WHEEL_MOD_ID, WHEEL_VIEW_NAME, "views/wheel/index.html", 0, 0, 0, 0, "popup", "top-left", false, false)
    endif
    if wheel_view == 0
        Trace("WheelSetup", "CreateView failed (Data/Magelight/SkyrimNet_DOM/views/wheel/index.html?): "+Magelight.GetLastError(WHEEL_MOD_ID))
        return
    endif
    Magelight.RegisterListener(wheel_view, "domWheelPick")
    Magelight.SetHibernate(wheel_view, 120000)
    RegisterForModEvent("Magelight_JS_domWheelPick", "OnDomWheelPick")
    RegisterForModEvent("Magelight_UIModeExited", "OnDomWheelUIModeExited")
    RegisterForModEvent(PUNISH_REASON_PICK_EVENT, "OnPunishReasonPick")
    if vk < 1 || vk > 255
        vk = 220
    endif
    wheel_vk = vk
    wheel_dx = SkyrimNet_SexLab_Utilities.VkToDxScanCode(vk)
    if wheel_dx <= 0
        wheel_dx = 43 ; DIK_BACKSLASH
    endif
    RegisterForKey(wheel_dx)
    wheel_enabled = true
    wheel_open = false
    wheel_reason_mode = ""
    wheel_reason_slave = None
    WheelQueueClear()
    Trace("WheelSetup", "view="+wheel_view+" vk="+vk+" dx="+wheel_dx+" shift="+shift)
EndFunction

; SkyrimNet_SexLab Punish panel reason button (SkyrimNet_SexLab_OrgasmEngine.SetReasonPicker, set by
; SkyrimNet_DOM_API.PanelPunishReasons while the wheel works).
String Property PUNISH_REASON_PICK_EVENT = "SkyrimNet_DOM_PunishReasonPick" AutoReadOnly

Bool Function WheelReady()
    return wheel_enabled && wheel_view != 0
EndFunction

; The Punish panel hid itself for this slave's reason: the Reason ring picks it (WheelOpenReason "panel"), and
; SkyrimNet_DOM_API.PanelReasonPicked / WheelClose reopen the panel. Nothing to open: reopen it unchanged.
Event OnPunishReasonPick(String eventName, String strArg, Float numArg, Form sender)
    Actor slave = sender as Actor
    if !slave
        slave = Game.GetFormEx(strArg as Int) as Actor
    endif
    WLog("OnPunishReasonPick " + SkyrimNet_SexLab_Utilities.GetDisplayName(slave))
    if !slave || !WheelOpenReason(slave, "panel", "punish " + TargetName(slave) + " for")
        SkyrimNet_SexLab_WebUI.Punish_Reopen("")
    endif
EndEvent

; Windows VK of the wheel key: the page closes on it (Ultralight keyCode is the VK).
Int Function WheelVk()
    return wheel_vk
EndFunction

Event OnKeyDown(Int keyCode)
    if !wheel_enabled || keyCode != wheel_dx
        return
    endif
    Bool shiftHeld = Input.IsKeyPressed(42) || Input.IsKeyPressed(54)
    if wheel_shift && !shiftHeld
        return
    endif
    if wheel_open
        ; The page normally takes the key while it holds UI mode; this covers a key that still reaches Papyrus.
        WLog("key while open")
        WheelClose("key")
        return
    endif
    if Utility.IsInMenuMode() || UI.IsTextInputEnabled() || UI.IsMenuOpen("Crafting Menu")
        WLog("key ignored: menu mode / text input")
        return
    endif
    if Magelight.IsUIModeActive()
        WLog("key ignored: Magelight UI mode held by view " + Magelight.GetUIModeView())
        return
    endif
    WheelOpen()
EndEvent

; Wheel open/close diagnostics into SkyrimNet_DOM.log (flushed per line): checkpoints/2026-11-19-wheel checkpoint-06,
; the wheel that stayed open with no ring and ignored Esc.
Function WLog(String msg)
    SkyrimNet_DOM_Native.Log("Wheel " + msg)
EndFunction

Function WheelOpen()
    ObjectReference ref = Game.GetCurrentCrosshairRef()
    String refInfo = "none"
    if ref
        refInfo = "" + ref.GetFormID() + " base=" + ref.GetBaseObject().GetFormID() + " type=" + ref.GetBaseObject().GetType() + " name=" + ref.GetDisplayName()
    endif
    WLog("open key ref=" + refInfo)
    WheelOpenFor(ref)
EndFunction

; SexLab TargetMenu "DOM options" (0800_dom_options.json, closeWebUI): open the wheel on the overlay's actor, or the
; all-slaves ring when the overlay was on all slaves. SexLab queues this call and then hides its overlay, so wait
; for the overlay to give up Magelight UI mode before asking for it.
Function TM_OpenWheel(Actor speaker, Actor target)
    if !wheel_enabled || wheel_view == 0
        Trace("TM_OpenWheel", "DOM wheel off (Magelight missing?)", true)
        return
    endif
    if wheel_open
        WLog("TM_OpenWheel: already open")
        return
    endif
    String role = ""
    if IsAllSlaves()
        target = None
        role = "allslaves"
    elseif !target
        target = FocusActor()
    endif
    Int tries = 0
    while Magelight.IsUIModeActive() && tries < 30
        Utility.WaitMenuMode(0.1)
        tries += 1
    endwhile
    WLog("TM_OpenWheel target=" + SkyrimNet_SexLab_Utilities.GetDisplayName(target) + " waited=" + tries + " uiModeView=" + Magelight.GetUIModeView())
    WheelOpenFor(target, role)
EndFunction

; ref: the crosshair ref (an actor, a burlap sack) or None for All Slaves. role: "" = from the actor (the pulldown's
; preselected cell), else slave | trainer | npc | allslaves | alltrainers (SkyrimNet_DOM_Wheel.ResolveRole).
; startJson: a JSON object the page opens on instead of the root ring (WheelOpenReason). True when the wheel opened.
Bool Function WheelOpenFor(ObjectReference ref, String role = "", String startJson = "")
    Actor player = Game.GetPlayer()
    Actor target = ref as Actor
    if target == player || (target && target.IsDead())
        target = None
    endif
    role = SkyrimNet_DOM_Wheel.ResolveRole(self, target, ref, role)
    if role == ""
        return false
    endif
    if SkyrimNet_DOM_Wheel.IsGroupRole(role)
        target = None
    endif
    String json = SkyrimNet_DOM_Wheel.BuildOpenJson(self, target, ref, role, true)
    if json == ""
        return false
    endif
    if startJson != ""
        json = StringUtil.Substring(json, 0, StringUtil.GetLength(json) - 1) + ",\"start\":" + startJson + "}"
    endif
    WLog("json built len=" + StringUtil.GetLength(json) + " target=" + SkyrimNet_SexLab_Utilities.GetDisplayName(target) + " role=" + role)
    wheel_open_target = target
    wheel_open_scope = SkyrimNet_DOM_Wheel.ScopeOfRole(role)
    WLog("ShowView(true) before view=" + wheel_view)
    Magelight.ShowView(wheel_view, true)
    WLog("ShowView(true) after visible=" + Magelight.IsVisible(wheel_view))
    Bool granted = Magelight.RequestUIMode(wheel_view, true)
    WLog("RequestUIMode=" + granted + " uiModeView=" + Magelight.GetUIModeView())
    if !granted
        Trace("WheelOpen", "UI mode refused: "+Magelight.GetLastError(WHEEL_MOD_ID))
        Magelight.ShowView(wheel_view, false)
        return false
    endif
    wheel_open = true
    WLog("Call domWheelOpen before scope=" + wheel_open_scope)
    Magelight.Call(wheel_view, "domWheelOpen", json)
    WLog("Call domWheelOpen after visible=" + Magelight.IsVisible(wheel_view) + " uiModeView=" + Magelight.GetUIModeView())
    Magelight.PlaySound(wheel_view, "open")
    return true
EndFunction

; Every reason pick for a DOM slave (rape / torture / heal lists, the SkyrimNet_SexLab Punish panel) opens the wheel on its
; Reason ring. mode: rape | torture | heal (praise reasons) | panel. False when the wheel is off, already open or UI mode
; is refused: the caller falls back to its old list. Esc dispatches nothing, the same as closing the old list.
Bool Function WheelOpenReason(Actor slave, String mode, String title)
    if !wheel_enabled || wheel_view == 0 || !slave
        Trace("WheelOpenReason", mode + ": wheel off or no slave")
        return false
    endif
    ; Check and claim before the first latent call: two heal events (Injury Engine heal start / end) both passed a plain
    ; wheel_open check, because WheelOpenFor sets it only after its waits. A repeat for the same slave and mode is
    ; dropped (true: no fallback list either).
    if wheel_open || wheel_reason_mode != ""
        if wheel_reason_mode == mode && wheel_reason_slave == slave
            WLog("WheelOpenReason " + mode + " " + SkyrimNet_SexLab_Utilities.GetDisplayName(slave) + ": duplicate")
            return true
        endif
        ; Another slave or mode holds the ring: queue this one (opened when the ring closes), no old list. The panel
        ; keeps its own fallback (Punish_Reopen): the player is looking at it.
        if mode != "panel" && WheelEnqueueReason(slave, mode, title)
            return true
        endif
        WLog("WheelOpenReason " + mode + ": already open (" + wheel_reason_mode + ")")
        return false
    endif
    wheel_reason_mode = mode
    wheel_reason_slave = slave
    String kind = "punish"
    if mode == "heal"
        kind = "praise"
    endif
    String start = "{\"ring\":\"reason\",\"kind\":" + SkyrimNet_DOM_Wheel.Q(kind) + ",\"mode\":" + SkyrimNet_DOM_Wheel.Q(mode)         + ",\"title\":" + SkyrimNet_DOM_Wheel.Q(title) + "}"
    ; Another Magelight view (SkyrimNet chat, the SexLab overlay) can hold UI mode, or take it between the check and
    ; RequestUIMode: checkpoints/2026-11-19-wheel checkpoint-20, chat opened 0.1 s before the heal ring asked and the
    ; old list popped instead. Keep the claim and wait for the holder to let go (up to 60 s, the queue's age limit),
    ; then retry; only a refusal with UI mode free, or the timeout, falls back to the old list.
    Int tries = 0
    Int attempts = 0
    Bool ok = false
    Bool stop = false
    while !ok && !stop
        while Magelight.IsUIModeActive() && tries < 600
            Utility.WaitMenuMode(0.1)
            tries += 1
        endwhile
        if tries >= 600 || !slave || slave.IsDead() || !slave.Is3DLoaded()
            stop = true
        else
            ok = WheelOpenFor(slave, "slave", start)
            attempts += 1
            if !ok
                if Magelight.IsUIModeActive() && Magelight.GetUIModeView() != wheel_view
                    WLog("WheelOpenReason " + mode + ": UI mode taken by view " + Magelight.GetUIModeView() + ", waiting")
                else
                    stop = true
                endif
            endif
        endif
    endwhile
    WLog("WheelOpenReason " + mode + " " + SkyrimNet_SexLab_Utilities.GetDisplayName(slave) + " waited=" + tries + " attempts=" + attempts + " ok=" + ok)
    if !ok
        wheel_reason_mode = ""
        wheel_reason_slave = None
    endif
    return ok
EndFunction

Function WheelClose(String why)
    WLog("close begin why=" + why)
    if wheel_view != 0
        Magelight.ReleaseUIMode(WHEEL_MOD_ID)
        Magelight.ShowView(wheel_view, false)
    endif
    wheel_open = false
    String reasonMode = wheel_reason_mode
    wheel_reason_mode = ""
    wheel_reason_slave = None
    ; The SkyrimNet_SexLab Punish panel hid for this pick: a close without one reopens it as it was.
    if reasonMode == "panel" && StringUtil.Find(why, "run") != 0
        SkyrimNet_SexLab_WebUI.Punish_Reopen("")
    endif
    Trace("WheelClose", why)
    WLog("close end uiModeView=" + Magelight.GetUIModeView())
    ; A pick dequeues after its dispatch (OnDomWheelPick run); any other close opens the next queued ring now.
    if StringUtil.Find(why, "run") != 0
        WheelDequeueReason()
    endif
EndFunction

Int Function WHEEL_Q_MAX() global
    return 6
EndFunction

Function WheelQueueClear()
    wheel_q_slave = new Actor[6]
    wheel_q_mode = new String[6]
    wheel_q_title = new String[6]
    wheel_q_time = new Float[6]
    wheel_q_count = 0
EndFunction

; True when (slave, mode) is queued or already was. False when the queue is full.
Bool Function WheelEnqueueReason(Actor slave, String mode, String title)
    if !wheel_q_slave
        WheelQueueClear()
    endif
    Int i = 0
    while i < wheel_q_count
        if wheel_q_slave[i] == slave && wheel_q_mode[i] == mode
            WLog("WheelOpenReason " + mode + " " + SkyrimNet_SexLab_Utilities.GetDisplayName(slave) + ": already queued")
            return true
        endif
        i += 1
    endwhile
    if wheel_q_count >= WHEEL_Q_MAX()
        WLog("WheelOpenReason " + mode + ": queue full")
        return false
    endif
    wheel_q_slave[wheel_q_count] = slave
    wheel_q_mode[wheel_q_count] = mode
    wheel_q_title[wheel_q_count] = title
    wheel_q_time[wheel_q_count] = Utility.GetCurrentRealTime()
    wheel_q_count += 1
    WLog("WheelOpenReason " + mode + " " + SkyrimNet_SexLab_Utilities.GetDisplayName(slave) + ": queued (" + wheel_q_count \
        + ") behind " + wheel_reason_mode)
    return true
EndFunction

; Open the oldest queued reason ring whose slave is still loaded and alive and that waited under 60 s.
Function WheelDequeueReason()
    if wheel_q_count <= 0 || !wheel_q_slave || wheel_open || wheel_reason_mode != ""
        return
    endif
    Float now = Utility.GetCurrentRealTime()
    while wheel_q_count > 0
        Actor slave = wheel_q_slave[0]
        String mode = wheel_q_mode[0]
        String title = wheel_q_title[0]
        Float age = now - wheel_q_time[0]
        Int i = 1
        while i < wheel_q_count
            wheel_q_slave[i - 1] = wheel_q_slave[i]
            wheel_q_mode[i - 1] = wheel_q_mode[i]
            wheel_q_title[i - 1] = wheel_q_title[i]
            wheel_q_time[i - 1] = wheel_q_time[i]
            i += 1
        endwhile
        wheel_q_count -= 1
        wheel_q_slave[wheel_q_count] = None
        if !slave || slave.IsDead() || !slave.Is3DLoaded() || age > 60.0
            WLog("dequeued " + mode + " " + SkyrimNet_SexLab_Utilities.GetDisplayName(slave) + ": dropped (age=" + (age as Int) + ")")
        else
            WLog("dequeued " + mode + " " + SkyrimNet_SexLab_Utilities.GetDisplayName(slave) + " age=" + (age as Int) \
                + " left=" + wheel_q_count)
            if WheelOpenReason(slave, mode, title)
                return
            endif
        endif
    endwhile
EndFunction

Event OnDomWheelUIModeExited(String eventName, String strArg, Float numArg, Form sender)
    WLog("UIModeExited strArg=" + strArg + " view=" + (numArg as Int) + " wheel_open=" + wheel_open)
    if wheel_open && (numArg as Int) == wheel_view
        WheelClose("ui mode exited")
    endif
EndEvent

; Page payloads (pipe-separated): close | list|<id>|<arg> | sel|<formId>|<role> (pulldown) | run|<op>|<args...> |
; dbg|<text> (diagnostics)
Event OnDomWheelPick(String eventName, String strArg, Float numArg, Form sender)
    WLog("pick view=" + (numArg as Int) + " payload=" + strArg)
    if (numArg as Int) != wheel_view
        return
    endif
    String[] parts = StringUtil.Split(strArg, "|")
    if !parts || parts.Length == 0
        return
    endif
    String cmd = parts[0]
    if cmd == "dbg"
        return
    elseif cmd == "close"
        Magelight.PlaySound(wheel_view, "close")
        WheelClose("page")
        return
    elseif cmd == "list"
        ; Arg() decodes the page's "~" (empty). The reply's arg must equal the page's request key (id|arg), or the
        ; page never stores it and the ring stays "loading..." (Parse / Punish reasons, 2026-11-27).
        ; The page's cache key ignores case: a reply id can come back pool-recased ("trainees" -> "Trainees").
        String listId = SkyrimNet_DOM_Wheel.Arg(parts, 1)
        String arg = SkyrimNet_DOM_Wheel.Arg(parts, 2)
        String listJson = SkyrimNet_DOM_Wheel.BuildListJson(self, wheel_open_target, listId, arg)
        WLog("list " + listId + " len=" + StringUtil.GetLength(listJson))
        Magelight.Call(wheel_view, "domWheelList", listJson)
        return
    elseif cmd == "sel"
        WheelSelect(SkyrimNet_DOM_Wheel.Arg(parts, 1), SkyrimNet_DOM_Wheel.Arg(parts, 2))
        return
    elseif cmd == "run" || cmd == "rung"
        ; rung: a pick inside a group ring (All Slaves / All Trainers).
        String scope = wheel_open_scope
        if cmd == "rung" && scope == ""
            scope = "slaves"
        endif
        Bool group = scope != ""
        Actor target = wheel_open_target
        if group
            target = None
        endif
        Magelight.PlaySound(wheel_view, "ok")
        WheelClose(strArg)
        WheelBeginDispatch(target, group, scope)
        SkyrimNet_DOM_Wheel.Dispatch(self, target, group, parts)
        WheelEndDispatch()
        WheelDequeueReason()
        return
    endif
    Trace("OnDomWheelPick", "unknown payload "+strArg)
EndEvent

; Pulldown pick (sel|<formId or ~>|<role>): retarget the open wheel without closing it. The actor list is not rescanned.
Function WheelSelect(String id, String role)
    if !wheel_open
        return
    endif
    ; role may arrive pool-recased ("Slave"); Papyrus == is case-insensitive.
    Actor target = None
    if id != "" && !SkyrimNet_DOM_Wheel.IsGroupRole(role)
        target = Game.GetFormEx(id as Int) as Actor
    endif
    String resolved = SkyrimNet_DOM_Wheel.ResolveRole(self, target, target, role)
    WLog("sel id=" + id + " role=" + role + " -> " + resolved + " target=" + SkyrimNet_SexLab_Utilities.GetDisplayName(target))
    if resolved == ""
        return
    endif
    if SkyrimNet_DOM_Wheel.IsGroupRole(resolved)
        target = None
    endif
    wheel_open_target = target
    wheel_open_scope = SkyrimNet_DOM_Wheel.ScopeOfRole(resolved)
    Magelight.Call(wheel_view, "domWheelRetarget", SkyrimNet_DOM_Wheel.BuildOpenJson(self, target, target, resolved, false))
EndFunction
