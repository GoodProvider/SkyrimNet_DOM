Scriptname SkyrimNet_DOM_Main extends Quest  

DOM_CORE Property d_core Auto
DOM_API Property d_api Auto
DOM_Sexlab Property d_sexlab Auto
DOM_Keys Property d_keys Auto
SkyrimNet_SexLab_Main Property sexlab_main Auto 

Function Trace(String func, String msg, Bool Notification = false) global
    SkyrimNet_DOM_API.Trace_Helper("SkyrimNet_DOM_Main", func, msg, Notification)
EndFunction

; Punishment reason lookup
String PUNISHMENT_DEFAULT_REASON = "no reason"
int punishment_to_index = 0 
int punishment_to_description = 0
int punishment_index_to_label = 0 ; JIntMap index -> punishment_reason.json primary reason (Get_Punishment_Label)
int punishment_default_index = 0

; Optional DD support
Quest Property devices_group = None AUTO

; Plugin_SkyrimNet_DOM dashboard settings (config/plugins/SkyrimNet_DOM/manifest.yaml)
String PLUGIN_CONFIG = "Plugin_SkyrimNet_DOM"
bool Property ext2_enabled = false Auto
int Property notification_ring = 20 Auto
int Property short_lived_ttl = 100000 Auto
; Injury Engine torture by the player: true = WebUI reason list, false = random open reason
bool Property torture_choose_reason = true Auto
; Healing Hands / SexLab Aid by the player on a non-shocked slave: true = WebUI praise reason list, false = DOM picks
bool Property heal_choose_reason = true Auto
; SkyrimNet_SexLab cuddle / comfort / affection / hug scene = DOM care comfort for each slave in it (Events.ComfortSceneSlaves)
bool Property cuddle_comfort = true Auto
; Slave pose / gesture short-lived events (Events.CheckPoseChange, SkyrimNet_DOM_Native.Gesture*)
bool Property pose_events_enabled = true Auto
bool Property gesture_events_enabled = true Auto
int Property gesture_cooldown = 20 Auto
bool Property gesture_debug = false Auto
; DOM Info view: Enjoyment section (Handler_DOM orgasm-meter inputs, chance, score)
bool Property show_enjoyment = false Auto
; dom.debug.enabled: DOMSlaveDebug view (SkyrimNet_SexLab MainPanel 0860_dom_slave_debug.json)
bool Property debug_mode = false Auto
bool Property punish_decision_enabled = true Auto
; After a punishment, judge the slave's reply (learned -> praise reason, defiant -> same punishment reason again)
bool Property punish_followup_enabled = true Auto
; DOM hotkey wheel (SkyrimNet_DOM_Wheel, Magelight UI): dom.wheel.enabled / key (VK) / key_shift
bool Property wheel_enabled = true Auto
int Property wheel_vk = 220 Auto
bool Property wheel_shift = true Auto

Event OnInit()
    ; Register for all SexLab events using the framework's RegisterForAllEvents function
    Setup() 
EndEvent

Function Setup()

;    SkyrimNet_DOM_Actions.Register_Actions() 

    Trace("Setup","starting setup")
    Load_Punishment_To_Index("Data/SKSE/Plugins/StorageUtilData/Diary Of Mine/PunishmentReasons.json")
    Load_Punishment_Reasons("Data/SKSE/Plugins/SkyrimNet_DOM/punishment_reason.json")
    punishment_default_index = JMap.getInt(punishment_to_index, PUNISHMENT_DEFAULT_REASON, 0)

    String err_msg = "" 
    if !MiscUtil.FileExists("Data/DiaryOfMine.esm")
        err_msg = "Data/DiaryOfMine.esm not found"
    endif 
    Quest DOM01 = None 
    Form DOM02 = None
    if err_msg == "" 
        String DOM_FILE = "DiaryOfMine.esm"
        int DOMO1_ID = 0x00000D61
        int DOM02Topic_ID = 0x000ED87C

        DOM01 = Game.GetFormFromFile(DOMO1_ID, "DiaryOfMine.esm") AS Quest 
        if DOM01 == None 
            err_msg = "GetFormFromFile from diaryOfMain.esm failed"
        else 
            d_core = DOM01 as DOM_CORE
            d_api = DOM01 as DOM_API
        endif 

        DOM02 = Game.GetFormFromFile(DOM02Topic_ID,DOM_FILE)
        if DOM02 == None 
            err_msg = "GetFormFromFile for DOM02 from diaryOfMain.esm failed"
        else 
             d_keys = DOM02 as DOM_KEYS
             d_sexlab = DOM02 as DOM_Sexlab 
        endif
    endif 
    if err_msg != ""
        Trace("SetUp", err_msg)
        Debug.MessageBox(err_msg+"\n"+"SkyrimNet_DOM will not work")
        return 
    endif 

    Trace("Setup","DOM01:"+DOM01)
    SkyrimNet_DOM_Decorators.Register_Decorators() 
    ((self as Quest) as SkyrimNet_DOM_Actions).Setup() 
    ((self as Quest) as SkyrimNet_DOM_Events).Setup(DOM01) 

    ; DD Support 
    if MiscUtil.FileExists("Data/SkyrimNetUDNG.esp")
        devices_group = Game.GetFormFromFile(0x800, "SkyrimNetUDNG.esp") as Quest
    else 
        devices_group = None 
    endif

    UnRegisterForModEvent("SkyrimNet_OnPluginConfigSaved")
    RegisterForModEvent("SkyrimNet_OnPluginConfigSaved", "OnPluginConfigSaved")
    ApplyPluginConfig()
EndFunction

Function ApplyPluginConfig()
    ext2_enabled = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.events.ext2", false)

    int ring = SkyrimNetApi.GetConfigInt(PLUGIN_CONFIG, "dom.events.notification_ring", 20)
    if ring < 5
        ring = 5
    elseif ring > 50
        ring = 50
    endif
    notification_ring = ring

    int ttl = SkyrimNetApi.GetConfigInt(PLUGIN_CONFIG, "dom.events.short_lived_ttl", 100000)
    if ttl < 1000
        ttl = 1000
    elseif ttl > 600000
        ttl = 600000
    endif
    short_lived_ttl = ttl

    torture_choose_reason = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.punish.torture_choose_reason", true)
    heal_choose_reason = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.praise.heal_choose_reason", true)
    cuddle_comfort = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.comfort.cuddle", true)

    pose_events_enabled = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.events.poses", true)
    gesture_events_enabled = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.events.gestures", true)
    int cooldown = SkyrimNetApi.GetConfigInt(PLUGIN_CONFIG, "dom.events.gesture_cooldown", 20)
    if cooldown < 5
        cooldown = 5
    elseif cooldown > 300
        cooldown = 300
    endif
    gesture_cooldown = cooldown
    gesture_debug = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.events.gesture_debug", false)
    show_enjoyment = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.info.show_enjoyment", false)
    debug_mode = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.debug.enabled", false)
    punish_decision_enabled = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.events.punish_decision", true)
    punish_followup_enabled = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.events.punish_followup", true)

    wheel_enabled = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.wheel.enabled", true)
    wheel_vk = SkyrimNetApi.GetConfigInt(PLUGIN_CONFIG, "dom.wheel.key", 220)
    wheel_shift = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "dom.wheel.key_shift", true)
    SkyrimNet_DOM_Menu menu = (self as Quest) as SkyrimNet_DOM_Menu
    if menu
        menu.WheelSetup(wheel_enabled, wheel_vk, wheel_shift)
    endif

    SkyrimNet_DOM_Events events = (self as Quest) as SkyrimNet_DOM_Events
    if events
        events.notifications_size = notification_ring
        events.ApplyExt2Events()
        events.ApplyGestureConfig()
        events.ApplyPunishDecisionConfig()
    endif
    Trace("ApplyPluginConfig", "ext2:"+ext2_enabled+" ring:"+notification_ring+" ttl:"+short_lived_ttl+" torture_choose_reason:"+torture_choose_reason+" heal_choose_reason:"+heal_choose_reason+" cuddle_comfort:"+cuddle_comfort+" poses:"+pose_events_enabled+" gestures:"+gesture_events_enabled+" gesture_cooldown:"+gesture_cooldown+" gesture_debug:"+gesture_debug+" show_enjoyment:"+show_enjoyment+" debug_mode:"+debug_mode+" wheel:"+wheel_enabled+" vk:"+wheel_vk+" shift:"+wheel_shift)
EndFunction

Event OnPluginConfigSaved(string eventName, string strArg, float numArg, Form sender)
    Trace("OnPluginConfigSaved", "--- reloading plugin config")
    ApplyPluginConfig()
EndEvent

Function Load_Punishment_To_Index(String fname) 
    if punishment_to_index != 0 
        JValue.release(punishment_to_index) 
    endif 
    punishment_to_index = JMap.object() 
    JValue.retain(punishment_to_index)

    int punishments = JValue.readFromFile(fname)
    int key_obj  = JMap.getObj(punishments, "punishmentsList")
    String str_index = "Punish000"
    int index = 0 
    while JMap.HasKey(key_obj, str_index) 
        String reason = JValue.solveStr(key_obj,"."+str_index+".reason")
        JMap.setInt(punishment_to_index, reason, index)
        index += 1 
        if index < 10 
            str_index = "Punish00"+index
        elseif index < 100
            str_index = "Punish0"+index
        else
            str_index = "Punish"+index
        endif 
    endwhile 
    ;Trace("Load_Punishment_To_Index",index+" punishments loaded from "+fname)
EndFunction 
int Function Get_Punishment_To_Index(String reason)
    int index = JMap.getInt(punishment_to_index, reason, -1)
    if index < 0
        Trace("Get_Punishment_To_Index", "unknown reason token: "+reason)
        return punishment_default_index
    endif
    return index
EndFunction

; True when reason is a loaded punishment token (free text is not).
bool Function Has_Punishment_Reason(String reason)
    return JMap.hasKey(punishment_to_index, reason)
EndFunction

Function Register_Punishment_Reason(String name, int index, String description)
    if name == ""
        return
    endif
    int existing = JMap.getInt(punishment_to_index, name, -1)
    if existing >= 0 && existing != index
        Trace("Register_Punishment_Reason", "index conflict for "+name+": was "+existing+", now "+index)
    endif
    JMap.setInt(punishment_to_index, name, index)
    if description != ""
        JMap.setStr(punishment_to_description, name, description)
    endif
EndFunction

Function Load_Punishment_Reasons(String fname)
    if punishment_to_description != 0
        JValue.release(punishment_to_description)
    endif
    punishment_to_description = JMap.object()
    JValue.retain(punishment_to_description)
    if punishment_index_to_label != 0
        JValue.release(punishment_index_to_label)
    endif
    punishment_index_to_label = JIntMap.object()
    JValue.retain(punishment_index_to_label)

    int punishments = JValue.readFromFile(fname)
    if punishments == 0
        Trace("Load_Punishment_Reasons", "failed to read "+fname)
        return
    endif

    int count = JArray.count(punishments)
    int i = 0
    while i < count
        String reason = JValue.solveStr(punishments, "["+i+"].reason")
        String description = JValue.solveStr(punishments, "["+i+"].description")
        int index = JValue.solveInt(punishments, "["+i+"].index", -1)
        if reason != "" && index >= 0
            Register_Punishment_Reason(reason, index, description)
            if !JIntMap.hasKey(punishment_index_to_label, index)
                JIntMap.setStr(punishment_index_to_label, index, reason)
            endif
            int aliases = JValue.solveObj(punishments, "["+i+"].aliases")
            if aliases != 0
                int acount = JArray.count(aliases)
                int j = 0
                while j < acount
                    String alias_string = JArray.getStr(aliases, j)
                    Register_Punishment_Reason(alias_string, index, description)
                    j += 1
                endwhile
            endif
        endif
        i += 1
    endwhile
EndFunction

; What to show for a DOM reason name. DOM's PunishmentReasons.json has placeholder names ("undefined020" for index 20,
; which DOM's code raises as "refusing to masturbate"): those show punishment_reason.json's name for the index, or ""
; when it has none (callers skip the reason). Other names come back unchanged. The value sent to DOM stays DOM's name.
String Function Get_Punishment_Label(String name)
    if StringUtil.Find(name, "undefined") != 0
        return name
    endif
    int index = JMap.getInt(punishment_to_index, name, -1)
    if index < 0 || punishment_index_to_label == 0
        return ""
    endif
    return JIntMap.getStr(punishment_index_to_label, index, "")
EndFunction

; Description of reason only ("" when punishment_reason.json does not know it; no default fallback)
String Function Get_Punishment_Description_Exact(String reason)
    return JMap.getStr(punishment_to_description, reason, "")
EndFunction

String Function Get_Punishment_To_Description(String reason)
    String description = JMap.getStr(punishment_to_description, reason, "")
    if description == ""
        description = JMap.getStr(punishment_to_description, PUNISHMENT_DEFAULT_REASON, "")
    endif
    return description
EndFunction

;String Function Get_Reason_to_Punishment(String k) 
    ;return JMap.GetStr(reason_to_punishment, k, "") 
;EndFunction
;
;String[] Function Get_PunishmentReasons() 
    ;return JMap.allKeysPArray(reason_to_punishment) 
;EndFunction

bool Function IsDomSlave(ACtor akActor) 
    return d_api.IsDOMSlave(akACtor) 
EndFunction