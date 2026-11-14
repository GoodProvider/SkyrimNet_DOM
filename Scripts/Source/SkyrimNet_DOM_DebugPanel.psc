Scriptname SkyrimNet_DOM_DebugPanel hidden

; DOMSlaveDebug MainPanel (SkyrimNet_SexLab ControlPanel view, type actor_form).
; Shown only when dom.debug.enabled is on (MainPanel eligibilityRules -> plugin_config_bool).
; BuildJson lists every tracked DOM value for an actor with a DOM mind; Apply receives only the
; ids the player changed (JSON object) and writes them through the DOM property setters.
; GENERATED from a field table: keep BuildJson and Apply ids in sync when editing by hand.

Function Trace(String func, String msg, Bool Notification = false) global
    SkyrimNet_DOM_API.Trace_Helper("SkyrimNet_DOM_DebugPanel", func, msg, Notification)
EndFunction

String Function YesNo(Bool b) global
    if b
        return "yes"
    endif
    return "no"
EndFunction

; ---- JSON helpers ----

int Function Sec(int sections, String title) global
    int s = JMap.object()
    JMap.setStr(s, "title", title)
    int fields = JArray.object()
    JMap.setObj(s, "fields", fields)
    JArray.addObj(sections, s)
    return fields
EndFunction

int Function Field(int fields, String id, String label, String widget) global
    int o = JMap.object()
    JMap.setStr(o, "id", id)
    JMap.setStr(o, "label", label)
    JMap.setStr(o, "widget", widget)
    JArray.addObj(fields, o)
    return o
EndFunction

Function Num(int fields, String id, String label, Float value, Float lo, Float hi, Float stepv, Bool slider) global
    String widget = "number"
    if slider
        widget = "slider"
    endif
    int o = Field(fields, id, label, widget)
    JMap.setFlt(o, "value", value)
    JMap.setFlt(o, "min", lo)
    JMap.setFlt(o, "max", hi)
    JMap.setFlt(o, "step", stepv)
EndFunction

Function NumBlank(int fields, String id, String label, Float lo, Float hi) global
    int o = Field(fields, id, label, "number")
    JMap.setStr(o, "value", "")
    JMap.setFlt(o, "min", lo)
    JMap.setFlt(o, "max", hi)
    JMap.setStr(o, "tip", "Blank = leave unchanged")
EndFunction

Function Tog(int fields, String id, String label, Bool value) global
    int o = Field(fields, id, label, "toggle")
    JMap.setInt(o, "value", value as Int)
EndFunction

Function Ro(int fields, String id, String label, String value) global
    int o = Field(fields, id, label, "readonly")
    JMap.setStr(o, "value", value)
EndFunction

; opts: "val=caption|val=caption"
Function Sel(int fields, String id, String label, String value, String opts) global
    int o = Field(fields, id, label, "select")
    JMap.setStr(o, "value", value)
    int arr = JArray.object()
    JMap.setObj(o, "options", arr)
    String[] parts = StringUtil.Split(opts, "|")
    int n = parts.Length
    int k = 0
    while k < n
        int eq = StringUtil.Find(parts[k], "=")
        int opt = JMap.object()
        if eq > 0
            JMap.setStr(opt, "val", StringUtil.Substring(parts[k], 0, eq))
            JMap.setStr(opt, "caption", StringUtil.Substring(parts[k], eq + 1))
        else
            JMap.setStr(opt, "val", parts[k])
            JMap.setStr(opt, "caption", parts[k])
        endif
        JArray.addObj(arr, opt)
        k += 1
    endwhile
EndFunction

String Function GearList(DOM_Actor slave) global
    String s = ""
    if slave.is_naked
        s += "naked "
    endif
    if slave.has_mouth_gag
        s += "mouth_gag "
    endif
    if slave.has_collar
        s += "collar "
    endif
    if slave.has_cuffs
        s += "cuffs "
    endif
    if slave.has_arms_device
        s += "arms_device "
    endif
    if slave.has_armbinder
        s += "armbinder "
    endif
    if slave.has_yoke
        s += "yoke "
    endif
    if slave.has_blindfold
        s += "blindfold "
    endif
    if slave.has_leash
        s += "leash "
    endif
    if slave.has_plug_anal
        s += "plug_anal "
    endif
    if slave.has_plug_vaginal
        s += "plug_vaginal "
    endif
    if slave.has_lingerie
        s += "lingerie "
    endif
    if slave.has_shame_clothes
        s += "shame_clothes "
    endif
    if slave.has_heels
        s += "heels "
    endif
    if slave.has_petsuit
        s += "petsuit "
    endif
    if slave.has_straitjacket
        s += "straitjacket "
    endif
    if slave.has_dd_suit
        s += "dd_suit "
    endif
    if s == ""
        return "none"
    endif
    return s
EndFunction

String Function QueuedReasons(DOM_Core core, DOM_Mind mind, DOM_Actor slave) global
    int[] slots = mind.next_punishment_reason_slot
    String s = ""
    int n = slots.Length
    int k = 0
    while k < n
        if slots[k] > 0
            if s != ""
                s += ", "
            endif
            s += core.GetJSONPunishmentReasonNameByIndex(slots[k], slave.actorSex)
        endif
        k += 1
    endwhile
    if s == ""
        return "none"
    endif
    return s
EndFunction

String Function ReasonOptions(DOM_Core core, DOM_Actor slave) global
    String s = "-1=(none)"
    int n = core.GetJSONNumberOfPunishmentReasons()
    int k = 1
    while k < n
        s += "|" + k + "=" + core.GetJSONPunishmentReasonNameByIndex(k, slave.actorSex)
        k += 1
    endwhile
    return s
EndFunction

String Function Finish(int root) global
    String json = SkyrimNet_SexLab_Utilities.ObjectToLowerCaseKeyJson(root)
    JValue.release(root)
    return json
EndFunction

; ---- Build ----

String Function BuildJson(DOM_Core core, Actor akActor, Bool enabled) global
    int root = JMap.object()
    JMap.setStr(root, "panel", "actor_form")
    JMap.setStr(root, "id", "dom_slave_debug")
    JMap.setStr(root, "label", "DOMSlaveDebug")
    JMap.setStr(root, "plugin", "SkyrimNet_DOM.esp")
    JMap.setStr(root, "questFormId", "0x800")
    JMap.setStr(root, "scriptName", "SkyrimNet_DOM_Menu")
    JMap.setStr(root, "applyFunction", "WebUI_DomDebugSave")
    if !enabled
        JMap.setStr(root, "empty", "Turn on Debug mode in the SkyrimNet_DOM settings.")
        return Finish(root)
    endif
    if core == None
        JMap.setStr(root, "empty", "Diary of Mine is not loaded.")
        return Finish(root)
    endif
    if akActor == None
        JMap.setStr(root, "empty", "Pick a single slave to edit their DOM values.")
        return Finish(root)
    endif
    DOM_Mind mind = core.GetActorMind(akActor)
    DOM_Actor slave = core.GetActor(akActor)
    if mind == None || slave == None
        JMap.setStr(root, "title", akActor.GetDisplayName())
        JMap.setStr(root, "empty", akActor.GetDisplayName() + " is not one of your DOM slaves.")
        return Finish(root)
    endif
    JMap.setStr(root, "title", akActor.GetDisplayName())
    JMap.setStr(root, "subtitle", SkyrimNet_DOM_InfoPanel.ModeSubtitle(SkyrimNet_DOM_InfoPanel.ResolveMode(core, akActor)))
    int sections = JArray.object()
    JMap.setObj(root, "sections", sections)
    int fl

    fl = Sec(sections, "Status")
    Ro(fl, "status", "Training status", mind.GetTrainingStatusName())
    Ro(fl, "title", "Title", slave.getTitle())
    Ro(fl, "obedient", "Obedient now", YesNo(mind.IsObedient()))
    Ro(fl, "in_love", "In love (mood)", YesNo(mind.IsInLove()))
    Ro(fl, "devoted", "Devoted (mood)", YesNo(mind.IsDevoted()))
    Ro(fl, "ashamed", "Ashamed (mood)", YesNo(mind.IsAshamed()))
    Ro(fl, "restrained", "Restrained / bound / jailed", YesNo(slave.is_restrained) + " / " + YesNo(slave.is_bounded) + " / " + YesNo(slave.is_jailed))
    Ro(fl, "behaviour", "Standing order", StorageUtil.GetStringValue(akActor, "DOM_behaviour_current", ""))
    Ro(fl, "gesture", "Last gesture", StorageUtil.GetStringValue(akActor, "DOM_gesture_last", ""))
    Ro(fl, "pain_method", "Pain method", SkyrimNet_DOM_API.PainMethod(akActor))
    Ro(fl, "gear", "Gear", GearList(slave))

    fl = Sec(sections, "Mind training")
    Num(fl, "submission", "Submission", mind.submission, 0.0, 100.0, 1.0, true)
    Num(fl, "fear", "Fear", mind.fear_training, 0.0, 100.0, 1.0, true)
    Num(fl, "humiliation", "Humiliation", mind.humiliation, 0.0, 100.0, 1.0, true)
    Num(fl, "anger", "Anger", mind.anger_training, 0.0, 100.0, 1.0, true)
    Num(fl, "resignation", "Resignation", mind.resignation, 0.0, 100.0, 1.0, true)
    Num(fl, "respect", "Respect", mind.respect_training, 0.0, 100.0, 1.0, true)

    fl = Sec(sections, "Sex & skill training")
    Num(fl, "vaginal", "Vaginal", mind.vaginal_training, 0.0, 100.0, 1.0, true)
    Num(fl, "anal", "Anal", mind.anal_training, 0.0, 100.0, 1.0, true)
    Num(fl, "oral", "Oral", mind.oral_training, 0.0, 100.0, 1.0, true)
    Ro(fl, "sex", "Sex (average of the three)", (mind.sex_training as Int) as String)
    Num(fl, "pose", "Pose", mind.pose_training, 0.0, 100.0, 1.0, true)
    Num(fl, "house", "House", mind.house_training, 0.0, 100.0, 1.0, true)
    Num(fl, "work", "Work", mind.work_training, 0.0, 100.0, 1.0, true)
    Num(fl, "combat", "Combat (0-127)", mind.combat_training, 0.0, 127.0, 1.0, true)

    fl = Sec(sections, "Love / loyal (0-200)")
    Num(fl, "love_desire", "Desire", mind.love_desire, 0.0, 200.0, 1.0, true)
    Num(fl, "love_fascination", "Fascination", mind.love_fascination, 0.0, 200.0, 1.0, true)
    Num(fl, "love_admiration", "Admiration", mind.love_admiration, 0.0, 200.0, 1.0, true)
    Num(fl, "loyal_worship", "Worship", mind.loyal_worship, 0.0, 200.0, 1.0, true)
    Num(fl, "loyal_absolution", "Absolution", mind.loyal_absolution, 0.0, 200.0, 1.0, true)
    Num(fl, "loyal_devotion", "Devotion", mind.loyal_devotion, 0.0, 200.0, 1.0, true)

    fl = Sec(sections, "Slaver skills")
    Num(fl, "skill_enforcer", "Enforcer", mind.skill_enforcer, 0.0, 100.0, 1.0, true)
    Num(fl, "skill_persuader", "Persuader", mind.skill_persuader, 0.0, 100.0, 1.0, true)
    Num(fl, "skill_depraver", "Depraver", mind.skill_depraver, 0.0, 100.0, 1.0, true)
    Num(fl, "skill_predator", "Predator", mind.skill_predator, 0.0, 100.0, 1.0, true)
    Num(fl, "skill_slaver", "Slaver", mind.skill_slaver, 0.0, 100.0, 1.0, true)
    Num(fl, "skill_deceiver", "Deceiver", mind.skill_deceiver, 0.0, 100.0, 1.0, true)

    fl = Sec(sections, "Personality")
    Num(fl, "trait_0", "Honesty", mind.HEXACO_Honesty, 0.0, 100.0, 1.0, true)
    Num(fl, "trait_1", "Emotionality", mind.HEXACO_Emotionality, 0.0, 100.0, 1.0, true)
    Num(fl, "trait_2", "Extraversion", mind.HEXACO_eXtraversion, 0.0, 100.0, 1.0, true)
    Num(fl, "trait_3", "Agreeableness", mind.HEXACO_Agreeableness, 0.0, 100.0, 1.0, true)
    Num(fl, "trait_4", "Conscientiousness", mind.HEXACO_Conscientiousness, 0.0, 100.0, 1.0, true)
    Num(fl, "trait_5", "Openness", mind.HEXACO_Openness, 0.0, 100.0, 1.0, true)
    Num(fl, "trait_6", "Wilfulness", mind.PRISM_Wilfulness, 0.0, 100.0, 1.0, true)
    Num(fl, "trait_7", "Toughness", mind.PRISM_Toughness, 0.0, 100.0, 1.0, true)
    Num(fl, "trait_8", "Sensuality", mind.PRISM_Sensuality, 0.0, 100.0, 1.0, true)
    Num(fl, "trait_9", "Submissivity", mind.PRISM_Submissivity, 0.0, 100.0, 1.0, true)
    Num(fl, "trait_10", "Boldness", mind.PRISM_Boldness, 0.0, 100.0, 1.0, true)
    Num(fl, "trait_11", "Smartness", mind.PRISM_Smartness, 0.0, 100.0, 1.0, true)

    fl = Sec(sections, "Mood")
    Ro(fl, "mood_name", "Mood (display)", mind.GetMoodName())
    Sel(fl, "mood", "Mood state", mind.mood, "empty_minded=empty minded|just_captured=just captured|angry=angry|afraid=afraid|scared=scared|ashamed=ashamed|sad=sad|shock=shock|broken=broken|neutral=neutral|fine=fine|happy=happy|loyal=loyal|inlove=in love|depressed=depressed|insecure=insecure|jealous=jealous|defiant=defiant|crushed=crushed|proud=proud|charmed=charmed")

    fl = Sec(sections, "Timers")
    Num(fl, "trauma_days", "Trauma (days)", mind.timer_for_broken, 0.0, 1000000.0, 0.1, false)
    Num(fl, "timer_for_enslaved", "Enslaved timer (days)", mind.timer_for_enslaved, 0.0, 1000000.0, 0.1, false)
    NumBlank(fl, "obedient_timer", "Set obedient timer", 0.0, 1000.0)

    fl = Sec(sections, "Orders")
    Tog(fl, "should_be_naked", "Be naked", mind.should_be_naked)
    Tog(fl, "should_wear_armor", "Wear armor", mind.should_wear_armor)
    Tog(fl, "should_hold_weapons", "Hold weapons", mind.should_hold_weapons)
    Tog(fl, "should_be_respectful", "Be respectful", mind.should_be_respectful)
    Tog(fl, "should_be_silent", "Be silent", mind.should_be_silent)
    Tog(fl, "should_be_noorgasm", "No orgasm", mind.should_be_noorgasm)
    Tog(fl, "should_walk_on_four", "Walk on four", mind.should_walk_on_four)
    Tog(fl, "should_fight_for_player", "Fight for player", mind.should_fight_for_player)
    Tog(fl, "is_walking_on_four", "Is walking on four", mind.is_walking_on_four)
    Tog(fl, "was_respectful", "Was respectful", mind.was_respectful)

    fl = Sec(sections, "Arousal & body")
    Num(fl, "arousal_factor", "Arousal factor", mind.arousal_factor, 0.0, 100.0, 1.0, true)
    Num(fl, "is_aroused_for", "Aroused for", mind.is_aroused_for as Float, 0.0, 100000.0, 1.0, false)
    Num(fl, "is_enraptured_for", "Enraptured for", mind.is_enraptured_for as Float, 0.0, 100000.0, 1.0, false)
    Num(fl, "dirty_level", "Dirty level", slave.dirty_level, 0.0, 100.0, 1.0, true)
    Num(fl, "wet_level", "Wet level", slave.wet_level, 0.0, 1.0, 0.01, true)

    fl = Sec(sections, "Experience")
    Num(fl, "number_of_pain", "Pain", mind.number_of_pain as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_bondage", "Bondage", mind.number_of_bondage as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_shame", "Shame", mind.number_of_shame as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_rape", "Rape", mind.number_of_rape as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_sex", "Sex", mind.number_of_sex as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_sexwithothers", "Sex with others", mind.number_of_sexwithothers as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_sexformoney", "Sex for money", mind.number_of_sexformoney as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_orgasm", "Orgasm", mind.number_of_orgasm as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_broken", "Broken", mind.number_of_broken as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_brainwashed", "Brainwashed", mind.number_of_brainwashed as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_shock", "Shock", mind.number_of_shock as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_promise", "Promise", mind.number_of_promise as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_praise", "Praise", mind.number_of_praise as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_comfort", "Comfort", mind.number_of_comfort as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_insult", "Insult", mind.number_of_insult as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_threat", "Threat", mind.number_of_threat as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_toldoff", "Told off", mind.number_of_toldoff as Float, 0.0, 200000000.0, 1.0, false)

    fl = Sec(sections, "Slaver career")
    Num(fl, "number_of_capturedslaves", "Captured slaves", mind.number_of_capturedslaves as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_soldslaves", "Sold slaves", mind.number_of_soldslaves as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_whoredslaves", "Whored slaves", mind.number_of_whoredslaves as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_ransomedslaves", "Ransomed slaves", mind.number_of_ransomedslaves as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_brokenslaves", "Broken slaves", mind.number_of_brokenslaves as Float, 0.0, 200000000.0, 1.0, false)
    Num(fl, "number_of_recruitedslavers", "Recruited slavers", mind.number_of_recruitedslavers as Float, 0.0, 200000000.0, 1.0, false)

    fl = Sec(sections, "Virginity")
    Sel(fl, "virgin_vaginal", "Vaginal", mind.virgin_status_vaginal as String, "0=virgin|1=soon|2=taken by player|3=taken by other|4=long ago")
    Sel(fl, "virgin_oral", "Oral", mind.virgin_status_oral as String, "0=virgin|1=soon|2=taken by player|3=taken by other|4=long ago")
    Sel(fl, "virgin_anal", "Anal", mind.virgin_status_anal as String, "0=virgin|1=soon|2=taken by player|3=taken by other|4=long ago")
    Sel(fl, "virgin_same", "Same sex", mind.virgin_status_same as String, "0=virgin|1=soon|2=taken by player|3=taken by other|4=long ago")
    Sel(fl, "virgin_gang", "Gangbang", mind.virgin_status_gang as String, "0=virgin|1=soon|2=taken by player|3=taken by other|4=long ago")

    fl = Sec(sections, "Misc")
    Sel(fl, "promise_oath", "Promise oath", mind.promiseOath, "nothing=nothing|freedom=freedom|money=money|gentle=gentle|pain=pain|rapture=rapture|sacrificed=sacrificed")
    Tog(fl, "is_love_interest", "Love interest", mind.is_love_interest)

    fl = Sec(sections, "Punishment")
    Ro(fl, "punish_next", "Next reason", core.GetJSONPunishmentReasonNameByIndex(mind.GetNextPunishmentReasonByIndex(), slave.actorSex))
    Ro(fl, "punish_queued", "Queued reasons", QueuedReasons(core, mind, slave))
    Ro(fl, "punish_current", "Current reason", mind.current_punishment_reason_name)
    Sel(fl, "add_reason", "Add reason", "-1", ReasonOptions(core, slave))
    Tog(fl, "clear_reasons", "Clear queued reasons", false)
    return Finish(root)
EndFunction

; ---- Apply ----

Bool Function GetBool(int o, String id) global
    String s = JMap.getStr(o, id)
    if s == "true" || s == "on" || s == "1"
        return true
    endif
    return JMap.getInt(o, id) != 0
EndFunction

Function Log(String id, String oldValue, String newValue) global
    Trace("Apply", "set " + id + " " + oldValue + " -> " + newValue)
EndFunction

; json: {"<id>": value, ...} with only the changed ids (SexLab actor_form Save).
int Function Apply(DOM_Core core, Actor akActor, String json) global
    if core == None || akActor == None || json == ""
        Trace("Apply", "nothing to apply core=" + core + " actor=" + akActor)
        return 0
    endif
    DOM_Mind mind = core.GetActorMind(akActor)
    DOM_Actor slave = core.GetActor(akActor)
    if mind == None || slave == None
        Trace("Apply", akActor.GetDisplayName() + " has no DOM mind")
        return 0
    endif
    int o = JValue.objectFromPrototype(json)
    if o == 0
        Trace("Apply", "bad json: " + json)
        return 0
    endif
    JValue.retain(o)
    Trace("Apply", akActor.GetDisplayName() + " " + json)
    int count = 0
    Float fv
    int iv
    Bool bv
    String sv

    ; Personality: move the base too, otherwise DOM clamps the value to base +/- trait_variation.
    Float[] base = mind.HEXACO_Base
    if JMap.hasKey(o, "trait_0")
        fv = JMap.getFlt(o, "trait_0")
        Log("trait_0", mind.HEXACO_Honesty, fv)
        if base && base.Length > 0
            base[0] = fv
        endif
        mind.SetHEXACOValue(0, fv)
        count += 1
    endif
    if JMap.hasKey(o, "trait_1")
        fv = JMap.getFlt(o, "trait_1")
        Log("trait_1", mind.HEXACO_Emotionality, fv)
        if base && base.Length > 1
            base[1] = fv
        endif
        mind.SetHEXACOValue(1, fv)
        count += 1
    endif
    if JMap.hasKey(o, "trait_2")
        fv = JMap.getFlt(o, "trait_2")
        Log("trait_2", mind.HEXACO_eXtraversion, fv)
        if base && base.Length > 2
            base[2] = fv
        endif
        mind.SetHEXACOValue(2, fv)
        count += 1
    endif
    if JMap.hasKey(o, "trait_3")
        fv = JMap.getFlt(o, "trait_3")
        Log("trait_3", mind.HEXACO_Agreeableness, fv)
        if base && base.Length > 3
            base[3] = fv
        endif
        mind.SetHEXACOValue(3, fv)
        count += 1
    endif
    if JMap.hasKey(o, "trait_4")
        fv = JMap.getFlt(o, "trait_4")
        Log("trait_4", mind.HEXACO_Conscientiousness, fv)
        if base && base.Length > 4
            base[4] = fv
        endif
        mind.SetHEXACOValue(4, fv)
        count += 1
    endif
    if JMap.hasKey(o, "trait_5")
        fv = JMap.getFlt(o, "trait_5")
        Log("trait_5", mind.HEXACO_Openness, fv)
        if base && base.Length > 5
            base[5] = fv
        endif
        mind.SetHEXACOValue(5, fv)
        count += 1
    endif
    if JMap.hasKey(o, "trait_6")
        fv = JMap.getFlt(o, "trait_6")
        Log("trait_6", mind.PRISM_Wilfulness, fv)
        if base && base.Length > 6
            base[6] = fv
        endif
        mind.SetHEXACOValue(6, fv)
        count += 1
    endif
    if JMap.hasKey(o, "trait_7")
        fv = JMap.getFlt(o, "trait_7")
        Log("trait_7", mind.PRISM_Toughness, fv)
        if base && base.Length > 7
            base[7] = fv
        endif
        mind.SetHEXACOValue(7, fv)
        count += 1
    endif
    if JMap.hasKey(o, "trait_8")
        fv = JMap.getFlt(o, "trait_8")
        Log("trait_8", mind.PRISM_Sensuality, fv)
        if base && base.Length > 8
            base[8] = fv
        endif
        mind.SetHEXACOValue(8, fv)
        count += 1
    endif
    if JMap.hasKey(o, "trait_9")
        fv = JMap.getFlt(o, "trait_9")
        Log("trait_9", mind.PRISM_Submissivity, fv)
        if base && base.Length > 9
            base[9] = fv
        endif
        mind.SetHEXACOValue(9, fv)
        count += 1
    endif
    if JMap.hasKey(o, "trait_10")
        fv = JMap.getFlt(o, "trait_10")
        Log("trait_10", mind.PRISM_Boldness, fv)
        if base && base.Length > 10
            base[10] = fv
        endif
        mind.SetHEXACOValue(10, fv)
        count += 1
    endif
    if JMap.hasKey(o, "trait_11")
        fv = JMap.getFlt(o, "trait_11")
        Log("trait_11", mind.PRISM_Smartness, fv)
        if base && base.Length > 11
            base[11] = fv
        endif
        mind.SetHEXACOValue(11, fv)
        count += 1
    endif

    ; Mind training
    if JMap.hasKey(o, "submission")
        fv = JMap.getFlt(o, "submission")
        Log("submission", mind.submission, fv)
        mind.submission = fv
        count += 1
    endif
    if JMap.hasKey(o, "fear")
        fv = JMap.getFlt(o, "fear")
        Log("fear", mind.fear_training, fv)
        mind.fear_training = fv
        count += 1
    endif
    if JMap.hasKey(o, "humiliation")
        fv = JMap.getFlt(o, "humiliation")
        Log("humiliation", mind.humiliation, fv)
        mind.humiliation = fv
        count += 1
    endif
    if JMap.hasKey(o, "anger")
        fv = JMap.getFlt(o, "anger")
        Log("anger", mind.anger_training, fv)
        mind.anger_training = fv
        count += 1
    endif
    if JMap.hasKey(o, "resignation")
        fv = JMap.getFlt(o, "resignation")
        Log("resignation", mind.resignation, fv)
        mind.resignation = fv
        count += 1
    endif
    if JMap.hasKey(o, "respect")
        fv = JMap.getFlt(o, "respect")
        Log("respect", mind.respect_training, fv)
        mind.respect_training = fv
        count += 1
    endif

    ; Sex & skill training
    if JMap.hasKey(o, "vaginal")
        fv = JMap.getFlt(o, "vaginal")
        Log("vaginal", mind.vaginal_training, fv)
        mind.vaginal_training = fv
        count += 1
    endif
    if JMap.hasKey(o, "anal")
        fv = JMap.getFlt(o, "anal")
        Log("anal", mind.anal_training, fv)
        mind.anal_training = fv
        count += 1
    endif
    if JMap.hasKey(o, "oral")
        fv = JMap.getFlt(o, "oral")
        Log("oral", mind.oral_training, fv)
        mind.oral_training = fv
        count += 1
    endif
    if JMap.hasKey(o, "pose")
        fv = JMap.getFlt(o, "pose")
        Log("pose", mind.pose_training, fv)
        mind.pose_training = fv
        count += 1
    endif
    if JMap.hasKey(o, "house")
        fv = JMap.getFlt(o, "house")
        Log("house", mind.house_training, fv)
        mind.house_training = fv
        count += 1
    endif
    if JMap.hasKey(o, "work")
        fv = JMap.getFlt(o, "work")
        Log("work", mind.work_training, fv)
        mind.work_training = fv
        count += 1
    endif
    if JMap.hasKey(o, "combat")
        fv = JMap.getFlt(o, "combat")
        Log("combat", mind.combat_training, fv)
        mind.combat_training = fv
        count += 1
    endif

    ; Love / loyal (0-200)
    if JMap.hasKey(o, "love_desire")
        fv = JMap.getFlt(o, "love_desire")
        Log("love_desire", mind.love_desire, fv)
        mind.love_desire = fv
        count += 1
    endif
    if JMap.hasKey(o, "love_fascination")
        fv = JMap.getFlt(o, "love_fascination")
        Log("love_fascination", mind.love_fascination, fv)
        mind.love_fascination = fv
        count += 1
    endif
    if JMap.hasKey(o, "love_admiration")
        fv = JMap.getFlt(o, "love_admiration")
        Log("love_admiration", mind.love_admiration, fv)
        mind.love_admiration = fv
        count += 1
    endif
    if JMap.hasKey(o, "loyal_worship")
        fv = JMap.getFlt(o, "loyal_worship")
        Log("loyal_worship", mind.loyal_worship, fv)
        mind.loyal_worship = fv
        count += 1
    endif
    if JMap.hasKey(o, "loyal_absolution")
        fv = JMap.getFlt(o, "loyal_absolution")
        Log("loyal_absolution", mind.loyal_absolution, fv)
        mind.loyal_absolution = fv
        count += 1
    endif
    if JMap.hasKey(o, "loyal_devotion")
        fv = JMap.getFlt(o, "loyal_devotion")
        Log("loyal_devotion", mind.loyal_devotion, fv)
        mind.loyal_devotion = fv
        count += 1
    endif

    ; Slaver skills
    if JMap.hasKey(o, "skill_enforcer")
        fv = JMap.getFlt(o, "skill_enforcer")
        Log("skill_enforcer", mind.skill_enforcer, fv)
        mind.skill_enforcer = fv
        count += 1
    endif
    if JMap.hasKey(o, "skill_persuader")
        fv = JMap.getFlt(o, "skill_persuader")
        Log("skill_persuader", mind.skill_persuader, fv)
        mind.skill_persuader = fv
        count += 1
    endif
    if JMap.hasKey(o, "skill_depraver")
        fv = JMap.getFlt(o, "skill_depraver")
        Log("skill_depraver", mind.skill_depraver, fv)
        mind.skill_depraver = fv
        count += 1
    endif
    if JMap.hasKey(o, "skill_predator")
        fv = JMap.getFlt(o, "skill_predator")
        Log("skill_predator", mind.skill_predator, fv)
        mind.skill_predator = fv
        count += 1
    endif
    if JMap.hasKey(o, "skill_slaver")
        fv = JMap.getFlt(o, "skill_slaver")
        Log("skill_slaver", mind.skill_slaver, fv)
        mind.skill_slaver = fv
        count += 1
    endif
    if JMap.hasKey(o, "skill_deceiver")
        fv = JMap.getFlt(o, "skill_deceiver")
        Log("skill_deceiver", mind.skill_deceiver, fv)
        mind.skill_deceiver = fv
        count += 1
    endif

    ; Timers
    if JMap.hasKey(o, "trauma_days")
        fv = JMap.getFlt(o, "trauma_days")
        Log("trauma_days", mind.timer_for_broken, fv)
        mind.timer_for_broken = fv
        count += 1
    endif
    if JMap.hasKey(o, "timer_for_enslaved")
        fv = JMap.getFlt(o, "timer_for_enslaved")
        Log("timer_for_enslaved", mind.timer_for_enslaved, fv)
        mind.timer_for_enslaved = fv
        count += 1
    endif
    if JMap.hasKey(o, "obedient_timer")
        iv = JMap.getFlt(o, "obedient_timer") as Int
        Log("obedient_timer", "?", iv)
        mind.SetObedientTimer(iv)
        count += 1
    endif

    ; Orders
    if JMap.hasKey(o, "should_be_naked")
        bv = GetBool(o, "should_be_naked")
        Log("should_be_naked", mind.should_be_naked, bv)
        mind.should_be_naked = bv
        count += 1
    endif
    if JMap.hasKey(o, "should_wear_armor")
        bv = GetBool(o, "should_wear_armor")
        Log("should_wear_armor", mind.should_wear_armor, bv)
        mind.should_wear_armor = bv
        count += 1
    endif
    if JMap.hasKey(o, "should_hold_weapons")
        bv = GetBool(o, "should_hold_weapons")
        Log("should_hold_weapons", mind.should_hold_weapons, bv)
        mind.should_hold_weapons = bv
        count += 1
    endif
    if JMap.hasKey(o, "should_be_respectful")
        bv = GetBool(o, "should_be_respectful")
        Log("should_be_respectful", mind.should_be_respectful, bv)
        mind.should_be_respectful = bv
        count += 1
    endif
    if JMap.hasKey(o, "should_be_silent")
        bv = GetBool(o, "should_be_silent")
        Log("should_be_silent", mind.should_be_silent, bv)
        mind.should_be_silent = bv
        count += 1
    endif
    if JMap.hasKey(o, "should_be_noorgasm")
        bv = GetBool(o, "should_be_noorgasm")
        Log("should_be_noorgasm", mind.should_be_noorgasm, bv)
        mind.should_be_noorgasm = bv
        count += 1
    endif
    if JMap.hasKey(o, "should_walk_on_four")
        bv = GetBool(o, "should_walk_on_four")
        Log("should_walk_on_four", mind.should_walk_on_four, bv)
        mind.should_walk_on_four = bv
        count += 1
    endif
    if JMap.hasKey(o, "should_fight_for_player")
        bv = GetBool(o, "should_fight_for_player")
        Log("should_fight_for_player", mind.should_fight_for_player, bv)
        mind.should_fight_for_player = bv
        count += 1
    endif
    if JMap.hasKey(o, "is_walking_on_four")
        bv = GetBool(o, "is_walking_on_four")
        Log("is_walking_on_four", mind.is_walking_on_four, bv)
        mind.is_walking_on_four = bv
        count += 1
    endif
    if JMap.hasKey(o, "was_respectful")
        bv = GetBool(o, "was_respectful")
        Log("was_respectful", mind.was_respectful, bv)
        mind.was_respectful = bv
        count += 1
    endif

    ; Arousal & body
    if JMap.hasKey(o, "arousal_factor")
        fv = JMap.getFlt(o, "arousal_factor")
        Log("arousal_factor", mind.arousal_factor, fv)
        mind.arousal_factor = fv
        count += 1
    endif
    if JMap.hasKey(o, "is_aroused_for")
        iv = JMap.getFlt(o, "is_aroused_for") as Int
        Log("is_aroused_for", mind.is_aroused_for, iv)
        mind.is_aroused_for = iv
        count += 1
    endif
    if JMap.hasKey(o, "is_enraptured_for")
        iv = JMap.getFlt(o, "is_enraptured_for") as Int
        Log("is_enraptured_for", mind.is_enraptured_for, iv)
        mind.is_enraptured_for = iv
        count += 1
    endif
    if JMap.hasKey(o, "dirty_level")
        fv = JMap.getFlt(o, "dirty_level")
        Log("dirty_level", slave.dirty_level, fv)
        slave.dirty_level = fv
        count += 1
    endif
    if JMap.hasKey(o, "wet_level")
        fv = JMap.getFlt(o, "wet_level")
        Log("wet_level", slave.wet_level, fv)
        slave.wet_level = fv
        count += 1
    endif

    ; Experience
    if JMap.hasKey(o, "number_of_pain")
        iv = JMap.getFlt(o, "number_of_pain") as Int
        Log("number_of_pain", mind.number_of_pain, iv)
        mind.number_of_pain = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_bondage")
        iv = JMap.getFlt(o, "number_of_bondage") as Int
        Log("number_of_bondage", mind.number_of_bondage, iv)
        mind.number_of_bondage = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_shame")
        iv = JMap.getFlt(o, "number_of_shame") as Int
        Log("number_of_shame", mind.number_of_shame, iv)
        mind.number_of_shame = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_rape")
        iv = JMap.getFlt(o, "number_of_rape") as Int
        Log("number_of_rape", mind.number_of_rape, iv)
        mind.number_of_rape = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_sex")
        iv = JMap.getFlt(o, "number_of_sex") as Int
        Log("number_of_sex", mind.number_of_sex, iv)
        mind.number_of_sex = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_sexwithothers")
        iv = JMap.getFlt(o, "number_of_sexwithothers") as Int
        Log("number_of_sexwithothers", mind.number_of_sexwithothers, iv)
        mind.number_of_sexwithothers = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_sexformoney")
        iv = JMap.getFlt(o, "number_of_sexformoney") as Int
        Log("number_of_sexformoney", mind.number_of_sexformoney, iv)
        mind.number_of_sexformoney = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_orgasm")
        iv = JMap.getFlt(o, "number_of_orgasm") as Int
        Log("number_of_orgasm", mind.number_of_orgasm, iv)
        mind.number_of_orgasm = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_broken")
        iv = JMap.getFlt(o, "number_of_broken") as Int
        Log("number_of_broken", mind.number_of_broken, iv)
        mind.number_of_broken = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_brainwashed")
        iv = JMap.getFlt(o, "number_of_brainwashed") as Int
        Log("number_of_brainwashed", mind.number_of_brainwashed, iv)
        mind.number_of_brainwashed = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_shock")
        iv = JMap.getFlt(o, "number_of_shock") as Int
        Log("number_of_shock", mind.number_of_shock, iv)
        mind.number_of_shock = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_promise")
        iv = JMap.getFlt(o, "number_of_promise") as Int
        Log("number_of_promise", mind.number_of_promise, iv)
        mind.number_of_promise = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_praise")
        iv = JMap.getFlt(o, "number_of_praise") as Int
        Log("number_of_praise", mind.number_of_praise, iv)
        mind.number_of_praise = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_comfort")
        iv = JMap.getFlt(o, "number_of_comfort") as Int
        Log("number_of_comfort", mind.number_of_comfort, iv)
        mind.number_of_comfort = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_insult")
        iv = JMap.getFlt(o, "number_of_insult") as Int
        Log("number_of_insult", mind.number_of_insult, iv)
        mind.number_of_insult = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_threat")
        iv = JMap.getFlt(o, "number_of_threat") as Int
        Log("number_of_threat", mind.number_of_threat, iv)
        mind.number_of_threat = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_toldoff")
        iv = JMap.getFlt(o, "number_of_toldoff") as Int
        Log("number_of_toldoff", mind.number_of_toldoff, iv)
        mind.number_of_toldoff = iv
        count += 1
    endif

    ; Slaver career
    if JMap.hasKey(o, "number_of_capturedslaves")
        iv = JMap.getFlt(o, "number_of_capturedslaves") as Int
        Log("number_of_capturedslaves", mind.number_of_capturedslaves, iv)
        mind.number_of_capturedslaves = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_soldslaves")
        iv = JMap.getFlt(o, "number_of_soldslaves") as Int
        Log("number_of_soldslaves", mind.number_of_soldslaves, iv)
        mind.number_of_soldslaves = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_whoredslaves")
        iv = JMap.getFlt(o, "number_of_whoredslaves") as Int
        Log("number_of_whoredslaves", mind.number_of_whoredslaves, iv)
        mind.number_of_whoredslaves = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_ransomedslaves")
        iv = JMap.getFlt(o, "number_of_ransomedslaves") as Int
        Log("number_of_ransomedslaves", mind.number_of_ransomedslaves, iv)
        mind.number_of_ransomedslaves = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_brokenslaves")
        iv = JMap.getFlt(o, "number_of_brokenslaves") as Int
        Log("number_of_brokenslaves", mind.number_of_brokenslaves, iv)
        mind.number_of_brokenslaves = iv
        count += 1
    endif
    if JMap.hasKey(o, "number_of_recruitedslavers")
        iv = JMap.getFlt(o, "number_of_recruitedslavers") as Int
        Log("number_of_recruitedslavers", mind.number_of_recruitedslavers, iv)
        mind.number_of_recruitedslavers = iv
        count += 1
    endif

    ; Virginity
    if JMap.hasKey(o, "virgin_vaginal")
        iv = JMap.getStr(o, "virgin_vaginal") as Int
        Log("virgin_vaginal", mind.virgin_status_vaginal, iv)
        mind.virgin_status_vaginal = iv
        count += 1
    endif
    if JMap.hasKey(o, "virgin_oral")
        iv = JMap.getStr(o, "virgin_oral") as Int
        Log("virgin_oral", mind.virgin_status_oral, iv)
        mind.virgin_status_oral = iv
        count += 1
    endif
    if JMap.hasKey(o, "virgin_anal")
        iv = JMap.getStr(o, "virgin_anal") as Int
        Log("virgin_anal", mind.virgin_status_anal, iv)
        mind.virgin_status_anal = iv
        count += 1
    endif
    if JMap.hasKey(o, "virgin_same")
        iv = JMap.getStr(o, "virgin_same") as Int
        Log("virgin_same", mind.virgin_status_same, iv)
        mind.virgin_status_same = iv
        count += 1
    endif
    if JMap.hasKey(o, "virgin_gang")
        iv = JMap.getStr(o, "virgin_gang") as Int
        Log("virgin_gang", mind.virgin_status_gang, iv)
        mind.virgin_status_gang = iv
        count += 1
    endif

    ; Misc
    if JMap.hasKey(o, "promise_oath")
        sv = JMap.getStr(o, "promise_oath")
        Log("promise_oath", mind.promiseOath, sv)
        mind.promiseOath = sv
        count += 1
    endif
    if JMap.hasKey(o, "is_love_interest")
        bv = GetBool(o, "is_love_interest")
        Log("is_love_interest", mind.is_love_interest, bv)
        mind.is_love_interest = bv
        count += 1
    endif

    ; Punishment queue
    if JMap.hasKey(o, "clear_reasons") && GetBool(o, "clear_reasons")
        int[] slots = mind.next_punishment_reason_slot
        int k = slots.Length
        while k > 0
            k -= 1
            if slots[k] > 0
                Log("clear_reasons", slots[k], "removed")
                mind.RemoveNextPunishmentReason(slots[k])
            endif
        endwhile
        count += 1
    endif
    if JMap.hasKey(o, "add_reason")
        iv = JMap.getStr(o, "add_reason") as Int
        if iv > 0
            Log("add_reason", "", core.GetJSONPunishmentReasonNameByIndex(iv, slave.actorSex))
            mind.AddNextPunishmentReason(iv)
            count += 1
        endif
    endif

    ; Mood last: training writes recalculate mood chances. The setter ignores changes while
    ; canChangeMood is false (just captured), so force it on for a debug set.
    if JMap.hasKey(o, "mood")
        sv = JMap.getStr(o, "mood")
        Log("mood", mind.mood, sv)
        mind.canChangeMood = true
        mind.mood = sv
        if mind.mood != sv
            Trace("Apply", "mood refused by DOM (busy or passed out): still " + mind.mood)
        endif
        count += 1
    endif

    JValue.release(o)
    Trace("Apply", akActor.GetDisplayName() + ": " + count + " value(s) set")
    return count
EndFunction
