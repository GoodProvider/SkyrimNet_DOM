Scriptname SkyrimNet_DOM_PoseIdles Hidden

;/
DOM pose idles the slave's behavior graph actually has.
DOM picks a pose's idle from Diary Of Mine/Animations.json (DOM_Animator.GetPoseFromArray, indexed by personality, so a
slave always gets the same entry). Entries from an animation pack that is not installed (GS Poses: GS1..GS489) are
refused by the graph and the slave just stands. SkyrimNet_DOM_Native.HasAnimEvents asks the graph's event table.
- PoseOffJson: wheel pose types with no idle at all (greyed out on the wheel).
- FixMissingIdle: swaps a missing quietPose for an available entry of the same DOM list.
- StopOffset: ends an offset-layer idle (flowers basket, drink tray) when the slave leaves Pose.
/;

String Function AnimFile() global
    return "Diary Of Mine/Animations.json"
EndFunction

String Function CheckedKey() global
    return "SkyrimNet_DOM_pose_idle_checked"
EndFunction

Function Trace(String func, String msg) global
    SkyrimNet_DOM_API.Trace_Helper("SkyrimNet_DOM_PoseIdles", func, msg, false)
    SkyrimNet_DOM_Native.Log("PoseIdles." + func + " " + msg)
EndFunction

; Offset idles (OffsetFlowerBasketStart, OffsetCarry*) play on the offset layer and attach their prop. DOM's stand /
; wait sends IdleForceDefaultState, which resets the base idle only: the slave stops posing but keeps the basket
; (2026-11-27). Vanilla ends the layer and drops the prop with OffsetStop. Harmless when no offset runs.
Function StopOffset(Actor a, String why) global
    if a == None
        return
    endif
    int known = SkyrimNet_DOM_Native.HasAnimEvent(a, "OffsetStop")
    if known == 0
        Trace("StopOffset", a.GetDisplayName() + " " + why + ": graph has no OffsetStop")
        return
    endif
    Debug.SendAnimationEvent(a, "OffsetStop")
    Trace("StopOffset", a.GetDisplayName() + " " + why + " known=" + known)
EndFunction

; DOM convention (DOM_Animator.GetCutePose & co.): actorSex % 2 == 0 is male.
Bool Function IsMale(DOM_Actor da) global
    return (da.actorSex % 2) == 0
EndFunction

String Function Sx(Bool male) global
    if male
        return "Male"
    endif
    return "Female"
EndFunction

; Wheel pose type (index.html POSES) -> DOM JSON key (DOM_Actor DoX -> DOM_Animator.GetXPose).
; "" = no idle list: light holds a torch (DoLight: SetPose("", 99)).
String Function KeyForType(String type, Bool male) global
    if type == "chair"
        return "DOMPoseChair"
    elseif type == "flowers"
        return "DOMPoseFlowers"
    elseif type == "drinks"
        return "DOMPoseDrinks"
    elseif type == "dance"
        return "DOMPoseDance"
    elseif type == "music"
        return "DOMPoseMusic"
    elseif type == "cute"
        return "DOMPose" + Sx(male) + "Cute"
    elseif type == "submissive"
        return "DOMPose" + Sx(male) + "Submissive"
    elseif type == "ass"
        return "DOMPose" + Sx(male) + "Ass"
    elseif type == "breasts"
        return "DOMPose" + Sx(male) + "Breast"
    elseif type == "pussy"
        return "DOMPose" + Sx(male) + "Front"
    endif
    return ""
EndFunction

; DOM poseId (SetPose rank, DOM_Actor.SetPose comment) -> JSON keys, comma-joined.
; 113 is both DoSubmissive and DOM's "sexy pose"; 104 is cleaning or the broom.
String Function KeysForPoseId(Int poseId, Bool male) global
    String sx = Sx(male)
    if poseId == 20
        return "DOMPoseDrinks"
    elseif poseId == 21
        return "DOMPoseFlowers"
    elseif poseId == 30
        return "DOMPoseChair"
    elseif poseId == 100
        return "DOMPoseDance"
    elseif poseId == 101
        return "DOMPoseMusic"
    elseif poseId == 102
        return "DOMPose" + sx + "Cute"
    elseif poseId == 103
        return "DOMPose" + sx + "Exercise"
    elseif poseId == 104
        return "DOMPose" + sx + "Cleaning,DOMPose" + sx + "Broom"
    elseif poseId == 110
        return "DOMPose" + sx + "Breast"
    elseif poseId == 111
        return "DOMPose" + sx + "Ass"
    elseif poseId == 112
        return "DOMPose" + sx + "Front"
    elseif poseId == 113
        return "DOMPose" + sx + "Submissive,DOMPose" + sx + "Sexy"
    endif
    return ""
EndFunction

String[] Function Candidates(String jsonKey) global
    if jsonKey == ""
        return Utility.CreateStringArray(0)
    endif
    return JsonUtil.PathStringElements(AnimFile(), "animationsList." + jsonKey + ".animations1")
EndFunction

; DOM's bare "GS" entry means a random GS Poses idle (DOM_Animator.GetRandomGSPose): probe GS1 for the pack.
String Function ProbeName(String anim) global
    if anim == "GS"
        return "GS1"
    endif
    return anim
EndFunction

Int[] Function Probe(Actor slave, String[] cands) global
    String[] names = Utility.CreateStringArray(cands.Length)
    int i = 0
    while i < cands.Length
        names[i] = ProbeName(cands[i])
        i += 1
    endwhile
    return SkyrimNet_DOM_Native.HasAnimEvents(slave, names)
EndFunction

; JSON array of wheel pose types none of whose idles the graph has, e.g. ["flowers"]. Graph not loaded: nothing.
String Function PoseOffJson(Actor slave, DOM_Actor da) global
    if !slave || !da
        return "[]"
    endif
    Bool male = IsMale(da)
    String name = slave.GetDisplayName()
    String[] types = StringUtil.Split("chair,flowers,drinks,cute,dance,music,submissive,ass,breasts,pussy", ",")
    String out = ""
    int t = 0
    while t < types.Length
        String k = KeyForType(types[t], male)
        String[] cands = Candidates(k)
        if cands && cands.Length > 0
            Int[] have = Probe(slave, cands)
            int ok = 0
            int unknown = 0
            String detail = ""
            int i = 0
            while i < cands.Length
                if have[i] > 0
                    ok += 1
                elseif have[i] < 0
                    unknown += 1
                endif
                detail += " " + cands[i] + "=" + have[i]
                i += 1
            endwhile
            Trace("PoseOffJson", name + " " + types[t] + " " + k + " ok=" + ok + "/" + cands.Length + detail)
            if ok == 0 && unknown == 0
                if out != ""
                    out += ","
                endif
                out += SkyrimNet_SexLab_Utilities.JsonQuote(types[t])
            endif
        else
            Trace("PoseOffJson", name + " " + types[t] + " key=" + k + " no list")
        endif
        t += 1
    endwhile
    return "[" + out + "]"
EndFunction

; First candidate of `cands` the graph has; "" if none.
String Function FirstAvailable(Actor slave, String[] cands) global
    if !cands || cands.Length == 0
        return ""
    endif
    Int[] have = Probe(slave, cands)
    int i = 0
    while i < cands.Length
        if have[i] > 0
            return ProbeName(cands[i])
        endif
        i += 1
    endwhile
    return ""
EndFunction

Bool Function ListHolds(String[] cands, String anim) global
    if !cands
        return false
    endif
    Bool gs = StringUtil.Find(anim, "GS") == 0
    int i = 0
    while i < cands.Length
        if cands[i] == anim || (gs && cands[i] == "GS")
            return true
        endif
        i += 1
    endwhile
    return false
EndFunction

; SkyrimNet_DOM_Events.CheckPoseChange, every capture scan (2 s), for each player slave. Checks each new quietPose once.
Function FixMissingIdle(DOM_Actor da, Actor slave) global
    if !da || !slave || !da.is_behaviour_pose
        return
    endif
    String pose = da.GetPose()
    if pose == "" || StorageUtil.GetStringValue(slave, CheckedKey()) == pose
        return
    endif
    StorageUtil.SetStringValue(slave, CheckedKey(), pose)
    int has = SkyrimNet_DOM_Native.HasAnimEvent(slave, pose)
    if has != 0
        return ; known, or no graph loaded
    endif
    String name = slave.GetDisplayName()
    String[] keys = StringUtil.Split(KeysForPoseId(da.poseId, IsMale(da)), ",")
    if !keys || keys.Length == 0
        Trace("FixMissingIdle", name + " poseId:" + da.poseId + " idle " + pose + " missing; no DOM list for this poseId")
        return
    endif
    ; Prefer the list the missing idle came from (113: submissive vs sexy), then any list of this poseId.
    String alt = ""
    int i = 0
    while i < keys.Length && alt == ""
        String[] cands = Candidates(keys[i])
        if ListHolds(cands, pose)
            alt = FirstAvailable(slave, cands)
        endif
        i += 1
    endwhile
    i = 0
    while i < keys.Length && alt == ""
        alt = FirstAvailable(slave, Candidates(keys[i]))
        i += 1
    endwhile
    if alt == ""
        Trace("FixMissingIdle", name + " poseId:" + da.poseId + " idle " + pose + " missing; no available idle in " + KeysForPoseId(da.poseId, IsMale(da)))
        return
    endif
    Trace("FixMissingIdle", name + " poseId:" + da.poseId + " missing idle " + pose + " -> " + alt)
    StorageUtil.SetStringValue(slave, CheckedKey(), alt)
    da.SetQuietPose(alt)
    da.Anim_IdleReset()
EndFunction
