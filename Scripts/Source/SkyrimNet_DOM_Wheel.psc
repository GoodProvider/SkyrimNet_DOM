Scriptname SkyrimNet_DOM_Wheel Hidden

;/
DOM hotkey wheel: the Papyrus side of Data/Magelight/SkyrimNet_DOM/views/wheel/index.html.
The page owns the ring tree (checkpoints/2026-11-19-wheel/wheels.md). Papyrus sends the target's state when the wheel
opens (BuildOpenJson), answers dynamic lists (BuildListJson) and runs the picked leaf (Dispatch) through the same
SkyrimNet_DOM_Menu TM_* entry points the SkyrimNet_SexLab overlay uses, so narration is the same on both paths.
Event handlers (hotkey, Magelight ModEvents) live on SkyrimNet_DOM_Menu, which is attached to quest 0x800.
/;

Function Trace(String func, String msg, Bool Notification = false) global
    SkyrimNet_DOM_API.Trace_Helper("SkyrimNet_DOM_Wheel", func, msg, Notification)
EndFunction

String Function Q(String s) global
    return SkyrimNet_SexLab_Utilities.JsonQuote(s)
EndFunction

String Function B(Bool v) global
    if v
        return "1"
    endif
    return "0"
EndFunction

; The page sends "~" for an empty field: StringUtil.Split drops empty tokens.
String Function Arg(String[] parts, int i) global
    if !parts || i >= parts.Length
        return ""
    endif
    if parts[i] == "~"
        return ""
    endif
    return parts[i]
EndFunction

; Never return a bare word literal: the case-insensitive string pool handed "null" back as "NULL", JSON.parse
; failed and the wheel trapped input (KNOWLEDGEBASE "Pool recases values", 2026-11-29). "{}" has no letters.
String Function ActorJson(Actor a) global
    if !a
        return "{}"
    endif
    return "{\"id\":\"" + (a.GetFormID() as String) + "\",\"name\":" + Q(a.GetDisplayName()) + "}"
EndFunction

;------------------------------------
; Open
;------------------------------------

; Pulldown roles (checkpoint-09): DOM's own model, a slave can also be a trainer (DOM_Actor.is_trainer) and a hired
; slaver (DOM_Keys.DOM01) is a trainer only: DOM_Keys.isADOMTrainer.
Bool Function IsHiredSlaver(DOM_Actor da) global
    return da && da.mind && !da.mind.is_slave
EndFunction

Bool Function IsSlaveRole(DOM_Actor da) global
    return da && !IsHiredSlaver(da)
EndFunction

Bool Function IsTrainerRole(DOM_Actor da) global
    return IsHiredSlaver(da) || (da && da.is_trainer)
EndFunction

Bool Function IsGroupRole(String role) global
    return role == "allslaves" || role == "alltrainers"
EndFunction

; "slaves" | "trainers" | "" : SkyrimNet_DOM_Menu.wheel_open_scope / WheelBeginDispatch.
String Function ScopeOfRole(String role) global
    if role == "allslaves"
        return "slaves"
    elseif role == "alltrainers"
        return "trainers"
    endif
    return ""
EndFunction

; role "" = from the actor: a slave opens as Slave (also when a trainer), a hired slaver as Trainer, anyone else as
; npc; no actor = allslaves (sack = sack). A role the actor doesn't have falls back to the actor's own role.
; Returns "" when the wheel must not open (the actor is fleeing).
String Function ResolveRole(SkyrimNet_DOM_Menu menu, Actor target, ObjectReference ref, String role) global
    if IsGroupRole(role)
        if role == "allslaves"
            return "allslaves"
        endif
        return "alltrainers"
    endif
    if !target
        if ref as DOM_BurlapSack
            return "sack"
        endif
        return "allslaves"
    endif
    if menu.IsFleeingActor(target)
        Debug.Notification(target.GetDisplayName() + " is running away")
        return ""
    endif
    DOM_Actor da = menu.SlaveOf(target)
    if role == "trainer" && IsTrainerRole(da)
        return "trainer"
    endif
    if role == "slave" && IsSlaveRole(da)
        return "slave"
    endif
    if IsSlaveRole(da)
        return "slave"
    elseif IsTrainerRole(da)
        return "trainer"
    endif
    return "npc"
EndFunction

; role: a ResolveRole result. kind: slave | trainer | npc | gslaves | gtrainers | sack. withActors: the pulldown's
; actor matrix (only on open; a pulldown pick keeps the page's list).
String Function BuildOpenJson(SkyrimNet_DOM_Menu menu, Actor target, ObjectReference ref, String role, Bool withActors) global
    Actor player = Game.GetPlayer()
    String kind = "gslaves"
    String title = "All Slaves"
    DOM_Actor da = None
    if role == "alltrainers"
        kind = "gtrainers"
        title = "All Trainers"
    elseif role == "sack"
        kind = "sack"
        title = "Sack"
    elseif target && role != "allslaves"
        da = menu.SlaveOf(target)
        if role == "trainer"
            kind = "trainer"
            title = "Trainer " + target.GetDisplayName()
        elseif role == "slave"
            kind = "slave"
            title = "Slave " + target.GetDisplayName()
        else
            kind = "npc"
            title = target.GetDisplayName()
        endif
    endif
    if kind == "gslaves" || kind == "gtrainers" || kind == "sack"
        target = None
    endif
    String selId = ""
    if target
        selId = target.GetFormID() as String
    endif
    String s = "\"kind\":" + Q(kind)
    s += ",\"title\":" + Q(title)
    s += ",\"sel\":{\"id\":" + Q(selId) + ",\"role\":" + Q(role) + "}"
    s += ",\"vk\":" + menu.WheelVk()
    s += ",\"player\":" + ActorJson(player)
    if target
        s += ",\"target\":" + ActorJson(target)
    endif
    SkyrimNet_DOM_Main main = menu.GetMain()
    s += ",\"dd\":" + B(main && main.devices_group != None)
    s += ",\"state\":" + StateJson(menu, target, da)
    if withActors
        s += ",\"actors\":" + ActorsJson(menu)
    endif
    Trace("BuildOpenJson", kind + " " + title)
    return "{" + s + "}"
EndFunction

; Pulldown matrix rows [{id,name,s,t,d}]: s = slave, t = trainer (DOM's isADOMTrainer), d = distance in units.
; The page sorts (slave+trainer, slave, trainer, others; then nearest). Only loaded, living, not fleeing actors.
String Function ActorsJson(SkyrimNet_DOM_Menu menu) global
    Actor player = Game.GetPlayer()
    String rows = ""
    DOM_SlaveManager mgr = menu.GetSlaveManager()
    if mgr && mgr.actorAliases
        int n = mgr.GetMaxActorCount()
        int i = 0
        while i < n
            DOM_Actor sl = mgr.actorAliases[i] as DOM_Actor
            if sl
                rows = AddRow(menu, rows, player, sl.GetActorRef(), true, sl.is_trainer)
            endif
            i += 1
        endwhile
    endif
    DOM_Keys keys = menu.GetKeys()
    if keys && keys.DOM01
        int n = keys.DOM01.actorCounter
        int i = 0
        while i < n
            DOM_Actor sv = keys.DOM01.GetActorByIndex(i)
            if sv
                rows = AddRow(menu, rows, player, sv.GetActorRef(), false, true)
            endif
            i += 1
        endwhile
    endif
    Actor[] found = MiscUtil.ScanCellNPCs(player, 3000.0, None, true)
    int j = 0
    while found && j < found.Length
        Actor a = found[j]
        ; DOM actors are listed above; children are never wheel targets.
        if a && !a.IsChild() && !menu.SlaveOf(a)
            rows = AddRow(menu, rows, player, a, false, false)
        endif
        j += 1
    endwhile
    return "[" + rows + "]"
EndFunction

String Function AddRow(SkyrimNet_DOM_Menu menu, String rows, Actor player, Actor a, Bool slave, Bool trainer) global
    if !a || a == player || a.IsDead() || !a.Is3DLoaded() || menu.IsFleeingActor(a)
        return rows
    endif
    if rows != ""
        rows += ","
    endif
    return rows + "{\"id\":\"" + (a.GetFormID() as String) + "\",\"name\":" + Q(a.GetDisplayName()) + ",\"s\":" + B(slave) + ",\"t\":" + B(trainer) + ",\"d\":" + (player.GetDistance(a) as Int) + "}"
EndFunction

; Everything a label shows ("Respectful: ON", "Posing: dance", "Punish (3 reasons)").
String Function StateJson(SkyrimNet_DOM_Menu menu, Actor target, DOM_Actor da) global
    if !da || !da.mind
        String npc = "{\"naked\":0"
        if target
            npc += ",\"walk4\":" + B(false)
        endif
        return npc + "}"
    endif
    DOM_Mind mind = da.mind
    String s = "\"hired\":" + B(IsHiredSlaver(da))
    s += ",\"respectful\":" + B(mind.should_be_respectful)
    s += ",\"silent\":" + B(mind.should_be_silent)
    s += ",\"fight\":" + B(mind.should_fight_for_player)
    s += ",\"orgDenied\":" + B(mind.should_be_noorgasm)
    s += ",\"naked\":" + B(mind.should_be_naked)
    s += ",\"weapons\":" + B(mind.should_hold_weapons)
    s += ",\"armor\":" + B(mind.should_wear_armor)
    s += ",\"walk4\":" + B(mind.should_walk_on_four)
    s += ",\"behaviour\":" + Q(da.behaviour)
    ; DOM poseId (SetPose rank, 20 = serve drinks); GetPose() is an anim event name, not a label.
    Int poseId = -1
    if da.is_behaviour_pose
        poseId = da.poseId
    endif
    s += ",\"poseId\":" + poseId
    ; Pose types whose DOM idles are all missing from this slave's behavior graph (greyed out on the wheel).
    s += ",\"poseOff\":" + SkyrimNet_DOM_PoseIdles.PoseOffJson(target, da)
    s += ",\"masturbating\":" + B(da.is_behaviour_masturbate)
    s += ",\"restrained\":" + Q(menu.RestrainedLabel(da))
    s += ",\"tied\":" + B(da.IsTied())
    s += ",\"inBag\":" + B(menu.SlaveInBag(target))
    s += ",\"duty\":" + Q(menu.DutyLabel(da))
    s += ",\"marked\":" + B(da.HasMark())
    s += ",\"branded\":" + B(da.HasBrand())
    String cuffs = ""
    if da.has_cuffs_back
        cuffs = "back"
    elseif da.has_cuffs_front
        cuffs = "front"
    elseif da.has_cuffs_crossed
        cuffs = "crossed"
    elseif da.has_cuffs_boxtied
        cuffs = "boxtied"
    elseif da.has_cuffs
        cuffs = "on"
    endif
    s += ",\"cuffs\":" + Q(cuffs)
    ; Items Untie can take off (SkyrimNet_DOM_Menu.UntieGear): the Untie ring lists them as toggles.
    String gear = ""
    String gearCsv = menu.UntieGear(target, da)
    if gearCsv != ""
        String[] gearIds = StringUtil.Split(gearCsv, ",")
        Int gi = 0
        while gi < gearIds.Length
            if gear != ""
                gear += ","
            endif
            gear += Q(gearIds[gi])
            gi += 1
        endwhile
    endif
    s += ",\"gear\":[" + gear + "]"
    s += ",\"punishN\":" + mind.GetNumberOfNextPunishmentReasons()
    s += ",\"praiseN\":" + mind.GetNumberOfNextPraiseReasons()
    s += ",\"trainer\":" + Q(menu.TrainerLabel(da))
    s += ",\"isTrainer\":" + B(da.is_trainer)
    return "{" + s + "}"
EndFunction

;------------------------------------
; Dynamic lists: {"id":..., "items":[{"v":value,"l":label}]}
;------------------------------------

String Function Item(String v, String l) global
    return "{\"v\":" + Q(v) + ",\"l\":" + Q(l) + "}"
EndFunction

String Function AddItem(String items, String v, String l) global
    if items != ""
        items += ","
    endif
    return items + Item(v, l)
EndFunction

String Function BuildListJson(SkyrimNet_DOM_Menu menu, Actor target, String listId, String arg) global
    String items = ""
    DOM_Actor da = None
    DOM_Mind mind = None
    if target
        da = menu.SlaveOf(target)
        if da
            mind = da.mind
        endif
    endif
    DOM_Core core = menu.GetCore()
    if listId == "punish_reasons"
        ; arg "pick" (WheelOpenReason rape / torture / panel): "random" first, like the old SexLab list.
        if arg == "pick"
            items = AddItem(items, "random", "random")
        endif
        int n = 0
        if mind
            n = mind.GetNumberOfNextPunishmentReasons()
        endif
        int i = 0
        while i < n
            String r = mind.GetNextPunishmentReason(i)
            ; DOM placeholder names ("undefined020") show their punishment_reason.json name; the value stays DOM's
            String label = SkyrimNet_DOM_API.ReasonLabel(r)
            if r != "" && label != ""
                items = AddItem(items, r, label)
            endif
            i += 1
        endwhile
        if core && mind
            if core.cryingPunishmentToggle && mind.IsCrying() && !menu.ReasonListed(mind, n, "crying")
                items = AddItem(items, "crying", "crying")
            endif
            if mind.IsAngry() && !menu.ReasonListed(mind, n, "being angry")
                items = AddItem(items, "being angry", "being angry")
            endif
        endif
        String bad = SkyrimNet_DOM_API.REASON_BAD_SLAVE()
        if mind == None || !menu.ReasonListed(mind, n, bad)
            items = AddItem(items, bad, bad)
        endif
        String disobey = SkyrimNet_DOM_API.REASON_DISOBEY()
        if mind == None || !menu.ReasonListed(mind, n, disobey)
            items = AddItem(items, disobey, disobey)
        endif
        items = AddItem(items, "no reason", "no reason")
    elseif listId == "punish_types"
        int mn = 0
        if core
            mn = core.GetJSONNumberOfPunishmentTypes()
        endif
        Bool hasRape = false
        int i = 0
        while i < mn
            String typ = core.GetJSONPunishmentTypeNameByIndex(i)
            if typ != ""
                if typ == "rape"
                    hasRape = true
                endif
                ; pain is DOM's slave-only punishment
                if typ != "pain" || (mind && mind.is_slave)
                    items = AddItem(items, typ, typ)
                endif
            endif
            i += 1
        endwhile
        if items == ""
            items = AddItem(items, "pain", "pain")
        endif
        if !hasRape
            items = AddItem(items, "rape", "rape")
        endif
    elseif listId == "praise_reasons"
        int reasons = menu.PraiseReasonList(mind)
        int i = 0
        while i < JArray.count(reasons)
            String r = JArray.getStr(reasons, i)
            items = AddItem(items, r, r)
            i += 1
        endwhile
        JValue.release(reasons)
    elseif listId == "praise_types"
        int n = 0
        if core
            n = core.GetJSONNumberOfPraisingTypes()
        endif
        int i = 0
        while i < n
            String typ = core.GetJSONPraisingTypeNameByIndex(i)
            if typ != ""
                items = AddItem(items, typ, typ)
            endif
            i += 1
        endwhile
        if items == ""
            items = AddItem(items, "tell", "tell")
        endif
    elseif listId == "variants"
        int arr = JValue.readFromFile("Data/SKSE/Plugins/SkyrimNet_DOM/restrains/" + arg + ".json")
        int n = 0
        if arr
            n = JArray.count(arr)
        endif
        int i = 0
        while i < n && i < 14
            String lab = JArray.getStr(arr, i)
            if lab == ""
                lab = "variant " + (i as String)
            endif
            items = AddItem(items, i as String, lab)
            i += 1
        endwhile
        if n <= 0
            while i < 7
                items = AddItem(items, i as String, "variant " + (i as String))
                i += 1
            endwhile
        endif
    elseif listId == "actors"
        Actor player = Game.GetPlayer()
        items = AddItem(items, player.GetFormID() as String, player.GetDisplayName())
        Actor[] found = MiscUtil.ScanCellNPCs(player, 3000.0, None, true)
        int i = 0
        while found && i < found.Length
            Actor a = found[i]
            if a && a != player && a != target
                items = AddItem(items, a.GetFormID() as String, a.GetDisplayName())
            endif
            i += 1
        endwhile
    elseif listId == "slaves" || listId == "trainees" || listId == "nontrainees"
        DOM_SlaveManager mgr = menu.GetSlaveManager()
        Actor player = Game.GetPlayer()
        if mgr && mgr.actorAliases
            int n = mgr.GetMaxActorCount()
            int i = 0
            while i < n
                DOM_Actor sl = mgr.actorAliases[i] as DOM_Actor
                Actor a = None
                if sl
                    a = sl.GetActorRef()
                endif
                if a && a != player && a != target
                    Bool keep = true
                    if listId == "trainees"
                        keep = da && sl.GetTrainer() == da
                    elseif listId == "nontrainees"
                        keep = !sl.is_trainer && sl.GetTrainer() == None
                    endif
                    if keep
                        items = AddItem(items, a.GetFormID() as String, a.GetDisplayName())
                    endif
                endif
                i += 1
            endwhile
        endif
    else
        Trace("BuildListJson", "unknown list " + listId)
    endif
    return "{\"id\":" + Q(listId) + ",\"arg\":" + Q(arg) + ",\"items\":[" + items + "]}"
EndFunction

;------------------------------------
; Dispatch: parts = run|<op>|<args...>
;------------------------------------

Function Dispatch(SkyrimNet_DOM_Menu menu, Actor target, Bool group, String[] parts) global
    Actor player = Game.GetPlayer()
    String op = Arg(parts, 1)
    String a2 = Arg(parts, 2)
    String a3 = Arg(parts, 3)
    String a4 = Arg(parts, 4)
    String a5 = Arg(parts, 5)
    Trace("Dispatch", op + " " + a2 + " " + a3 + " " + a4 + " " + a5 + " target=" + SkyrimNet_SexLab_Utilities.GetDisplayName(target) + " group=" + group)
    DOM_Keys keys = menu.GetKeys()
    if op == "named"
        menu.TM_DoNamed(player, target, a2, a3)
    elseif op == "order"
        menu.TM_DoOrder(player, target, a2, a3, a4)
    elseif op == "status"
        menu.TM_StatusApply(player, target, a2, a3)
    elseif op == "follow"
        menu.TM_DoFollow(player, target, a2, a3)
    elseif op == "walking"
        menu.TM_DoWalkingApply(player, target, a2)
    elseif op == "restrain"
        Actor rt = target
        String flag = a3
        if group
            rt = None
            flag = "all"
        endif
        menu.TM_DoRestrainEx(player, rt, a2, flag, a4 == "1", a5 == "1")
    elseif op == "masturbate"
        menu.TM_DoMasturbate(player, target, a2)
    elseif op == "punish"
        ; punish|reason|type|custom (reason ring -> method ring)
        if a3 == "rape"
            menu.TM_PunishRapeRecordEx(player, target, a2, a4)
            StartSex(menu, target, "sexual assault", player, "target", "sexual", "giving", "forcefully", "punish_pleasure_pain_rape", "", false)
        else
            menu.TM_DoPunishEx(player, target, a2, a3, a4)
        endif
    elseif op == "praise"
        ; praise|reason|type|custom
        menu.TM_DoPraiseEx(player, target, a2, a3, a4)
    elseif op == "scold"
        ; scold|reason|custom
        menu.TM_DoScold(player, target, a2, a3)
    elseif op == "reason"
        ; reason|mode|reason|custom (WheelOpenReason): custom text replaces the picked reason.
        String why = a3
        if a4 != ""
            why = a4
        endif
        if !target
            Trace("Dispatch", "reason " + a2 + ": no target")
        elseif a2 == "rape"
            menu.TM_DoRapeReason(player, why, target.GetFormID() as String)
        elseif a2 == "torture"
            menu.TM_DoTortureReason(player, why, target.GetFormID() as String)
        elseif a2 == "heal"
            menu.TM_DoHealPraise(player, target.GetFormID() as String, why)
        elseif a2 == "panel"
            SkyrimNet_DOM_API.PanelReasonPicked(target, a3, a4)
        else
            Trace("Dispatch", "unknown reason mode " + a2)
        endif
    elseif op == "comfortpain"
        menu.TM_DoComfortByPain(player, target, a2)
    elseif op == "dress"
        menu.TM_DoDress(player, target)
    elseif op == "trainer"
        menu.TM_DoTrainer(player, target, a2, a3)
    elseif op == "sack"
        menu.TM_DoSack(player, target, a2)
    elseif op == "trainersall"
        menu.TM_TrainersAll(player, a2)
    elseif op == "maidall"
        menu.TM_MaidAllGated(player, keys)
    elseif op == "jailall"
        menu.TM_JailAllGated(player, a2 as Int)
    elseif op == "group"
        menu.TM_DoNamedGroup(player, keys, a2, a3)
    elseif op == "dom"
        DomDirect(menu, keys, target, a2)
    elseif op == "sexlab"
        SexLabDirect(player, target, a2)
    elseif op == "overlay"
        OpenOverlay(target)
    elseif op == "sex"
        ; sex|intent|withId|victim|method|direction|style|setting|tags
        Actor partner = None
        if a3 != "" && a3 != "none"
            partner = Game.GetFormEx(a3 as Int) as Actor
        endif
        StartSex(menu, target, a2, partner, a4, a5, Arg(parts, 6), Arg(parts, 7), Arg(parts, 8), Arg(parts, 9), true)
    else
        Trace("Dispatch", "unknown op " + op)
    endif
EndFunction

; DOM_Keys entry points with no TM_* wrapper (status boxes, diary, management of NPCs).
Function DomDirect(SkyrimNet_DOM_Menu menu, DOM_Keys keys, Actor target, String fn) global
    if !keys || !target
        Trace("DomDirect", "no keys or target for " + fn)
        return
    endif
    Actor player = Game.GetPlayer()
    if fn == "diary"
        keys.DOMDoOpenDiary(target)
    elseif fn == "status"
        keys.DOMDoStatus(target)
    elseif fn == "traits"
        keys.DOMDoNPCTraitsVerbose(target)
    elseif fn == "feelings"
        keys.DOMDoNPCFeelingsVerbose(target)
    elseif fn == "mood"
        keys.DOMDOMood(target)
    elseif fn == "fixme"
        keys.DOMDoFixMe(target)
    elseif fn == "inventory"
        keys.DOMDoOpenInventory(target)
    elseif fn == "dismiss"
        keys.DOMDoDismiss(target)
        Narrate(player, target, player.GetDisplayName() + " dismisses " + target.GetDisplayName() + " from service as a slaver.")
    elseif fn == "recruit"
        ; DOM narrates OnRecruited
        keys.DOMDoRecruit(target)
    elseif fn == "abduct"
        Narrate(player, target, player.GetDisplayName() + " seizes " + target.GetDisplayName() + " to take " + target.GetDisplayName() + " as a slave.")
        keys.DOMActorAbduction(target)
    elseif fn == "ransom"
        keys.DOMRansomManage(target)
    elseif fn == "choke"
        keys.DOMDoChoke(target)
        Narrate(player, target, player.GetDisplayName() + " grabs " + target.GetDisplayName() + " by the throat and chokes " + target.GetDisplayName() + ".")
    elseif fn == "alloworgasm"
        keys.DOMDoAllowOrgasm(target)
        Narrate(player, target, player.GetDisplayName() + " allows " + target.GetDisplayName() + " to orgasm.")
    elseif fn == "example"
        keys.DOMSetExample(target)
        Narrate(player, target, player.GetDisplayName() + " makes an example of " + target.GetDisplayName() + " in front of the other slaves.")
    elseif fn == "removeplugs"
        keys.DOMDoRemovePlug(target, true)
        keys.DOMDoRemovePlug(target, false)
        Narrate(player, target, player.GetDisplayName() + " removes " + target.GetDisplayName() + "'s plugs.")
    else
        Trace("DomDirect", "unknown fn " + fn)
    endif
EndFunction

Function Narrate(Actor speaker, Actor target, String msg) global
    SkyrimNet_SexLab_Utilities.DirectNarration(msg, speaker, target)
    if target && SkyrimNet_DOM_Obedience.NativeReady()
        SkyrimNet_DOM_Native.ArmReacted(target, SkyrimNet_DOM_Obedience.REACTED_MS())
    endif
EndFunction

; SkyrimNet_SexLab overlay actions (they narrate themselves).
Function SexLabDirect(Actor player, Actor target, String fn) global
    SkyrimNet_SexLab_Actions sl = Game.GetFormFromFile(0x800, "SkyrimNet_SexLab.esp") as SkyrimNet_SexLab_Actions
    if !sl || !target
        Trace("SexLabDirect", "no SkyrimNet_SexLab_Actions or target for " + fn)
        return
    endif
    if fn == "hug"
        sl.TM_Hug(player, target)
    elseif fn == "cleancum"
        sl.TM_CleanCum(player, target, "all", "normally")
    else
        Trace("SexLabDirect", "unknown fn " + fn)
    endif
EndFunction

; Hands off to the SkyrimNet_SexLab overlay on the crosshair actor (Bondage, Scene Creator, DOM Info / Debug).
Function OpenOverlay(Actor target) global
    SkyrimNet_SexLab_Menu slMenu = Game.GetFormFromFile(0x800, "SkyrimNet_SexLab.esp") as SkyrimNet_SexLab_Menu
    if !slMenu
        Debug.Notification("Open the SkyrimNet_SexLab overlay on " + SkyrimNet_SexLab_Utilities.GetDisplayName(target))
        Trace("OpenOverlay", "SkyrimNet_SexLab_Menu not found on SkyrimNet_SexLab.esp 0x800")
        return
    endif
    slMenu.ProcessHotkey(0)
EndFunction

; Sex setter Start (wheels.md section 7). DOM slaves keep DOM's consent: the order is rolled first (TryOrder kind sex:
; obedience mode 2 = order RegisterEvent, SexLab narrates the scene). victim: none | target | with. partner None and
; victim none = solo scene.
Function StartSex(SkyrimNet_DOM_Menu menu, Actor target, String intent, Actor partner, String victim, String method, String direction, String style, String setting, String tags, Bool gate) global
    if !target
        Trace("StartSex", "no target")
        return
    endif
    SkyrimNet_SexLab_Actions sl = Game.GetFormFromFile(0x800, "SkyrimNet_SexLab.esp") as SkyrimNet_SexLab_Actions
    if !sl
        Trace("StartSex", "SkyrimNet_SexLab_Actions not found")
        return
    endif
    Actor player = Game.GetPlayer()
    if intent == ""
        intent = "sexual activities"
    elseif intent == "show affection"
        intent = "showing affection"
    elseif intent == "comfort"
        intent = "comforting"
    endif
    if style == ""
        style = "normally"
    endif
    String wire = WireDirection(direction, method)
    String tagStr = method
    if tags != ""
        if tagStr != ""
            tagStr += ","
        endif
        tagStr += tags
    endif
    if gate && SkyrimNet_DOM_API.IsDOMSlave(target)
        String desc = SkyrimNet_DOM_Obedience.FormatSexCommand(method, partner)
        Int r = SkyrimNet_DOM_Obedience.TryOrder(player, target, "sex", desc)
        if r == 0
            return
        endif
    endif
    Trace("StartSex", "intent=" + intent + " target=" + target.GetDisplayName() + " partner=" + SkyrimNet_SexLab_Utilities.GetDisplayName(partner) + " victim=" + victim + " tags=" + tagStr + " dir=" + wire + " style=" + style + " setting=" + setting)
    if !partner
        sl.StartScene_Consensual_One(intent, target, style, tagStr, setting)
    elseif victim == "target"
        sl.StartScene_Nonconsensual_Two(intent, target, partner, target, style, tagStr, wire, setting)
    elseif victim == "with"
        sl.StartScene_Nonconsensual_Two(intent, target, partner, partner, style, tagStr, wire, setting)
    else
        sl.StartScene_Consensual_Two(intent, target, partner, style, tagStr, wire, setting)
    endif
EndFunction

; SkyrimNet_SexLab scene_start ssWireDirection: sexual uses fucking / fucked in, every other method giving / getting.
String Function WireDirection(String direction, String method) global
    Bool sexual = method == "" || method == "sexual"
    if direction == "random" || direction == ""
        if Utility.RandomInt(0, 1) == 0
            direction = "giving"
        else
            direction = "receiving"
        endif
    endif
    if sexual
        if direction == "receiving"
            return "fucked in"
        endif
        return "fucking"
    endif
    if direction == "receiving"
        return "getting"
    endif
    return "giving"
EndFunction
