# DOM hotkey wheels: draft tree

Status: draft for review, revision 2 (2026-11-20). It does not cover implementation. Revision 2 applies the §10 answers from [checkpoint-01.md](checkpoint-01.md) review: Magelight UI rings, the target title, the Scene Creator for casts over 2, and a Type and Narration column on every table (§3).

Sources:
- Diary of Mine wheels: [DOM_Keys.psc](DOM_Keys.psc)
- DOM overlay menus: `SKSE/Plugins/SkyrimNet_SexLab/webui/TargetMenu/Actor/options/0800–0880_dom_*.json`
- SkyrimNet_SexLab scene start and bondage:
  - `../SkyrimNet_SexLab/SKSE/Plugins/SkyrimNet_SexLab/webui/TargetMenu/Actor/options/*.json`
  - `../SkyrimNet_SexLab/PrismaUI/views/SkyrimNet_SexLab/index.html` (`SS_INTENTS` L6279, `SS_*_LEAVES` L6250, `BONDAGE_GROUP_ORDER` L5006)
- Layout: [option-location-font-size.png](option-location-font-size.png) (SkyrimNet F12 ring)
- Renderer: Magelight UI 1.7.1 (`c:\Skyrim\dev\mods\Magelight UI\Source\Scripts\Magelight.psc`; Nexus 193303)
- Narration: `Scripts/Source/SkyrimNet_DOM_Obedience.psc` (`TryOrder`), `SkyrimNet_DOM_Events.psc` L1370–1620, `SKSE_Source/src/Obedience/DomObedience.cpp` L150–165

---

## 1. Hotkey

| Setting | Path | Type | Default |
|---|---|---|---|
| DOM wheel enabled | `dom.wheel.enabled` | `bool`, category "Wheel" | **on** |
| DOM wheel key | `dom.wheel.key` | `hotkey` (Windows VK, 1–255) | **220** (`\`) |
| Needs Shift | `dom.wheel.key_shift` | `bool` | **on**, so the default is **`\|`** (Shift + `\`) |

- **Hotkey field:** SkyrimNet's dashboard already has `type: "hotkey"`. SkyrimNet_SexLab uses it for `sexlab.editor.hotkey` (`manifest.yaml` L156, default VK 220), and its Papyrus converts the value with `VkToDxScanCode`. DOM adds the same field to `SKSE/Plugins/SkyrimNet/config/plugins/SkyrimNet_DOM/manifest.yaml`. The field stores a bare VK with no modifier, so Shift is the separate bool `dom.wheel.key_shift`.
- **Who reads the key:** `SkyrimNet_DOM.dll` reads it, through an SKSE input sink that checks for LShift or RShift. Magelight's `BindHotkey` takes a bare DX scancode with no modifier, so it can't tell `|` from `\`.
- **SexLab side (sibling repo change):** SkyrimNet_SexLab's C++ KeyHandler (`SKSE_Source/src/WebUI.cpp`) ignores its overlay key while either Shift is held. A bare `\` still opens the overlay.
- The wheel ignores the key in menu mode, during text input, in the crafting menu, and while another Magelight page holds UI mode. These are the same guards as `DOM_Keys.OnKeyDown` (L465–470), plus `Magelight.IsUIModeActive()`.
- SkyrimNet_SexLab and **Magelight UI** are required. Without Magelight (`Magelight.GetVersion() == 0`) the wheel turns itself off and logs one line.

## 2. Ring layout and renderer

### Renderer: Magelight UI
- **View:** `Data/Magelight/SkyrimNet_DOM/manifest.json` defines view `wheel` (`views/wheel/index.html`, layer `popup`, fullscreen `w = h = 0`, no manifest hotkey).
  - The folder name must equal the `modId` (Injury_Engine KB "Magelight view path").
  - The view can't be on the `hud` layer, because the host refuses UI mode to HUD views.
- **Open:** `ShowView` then `RequestUIMode(view, pauseGame = true)`, so **the game pauses while the wheel is open**. **Close:** `ReleaseUIMode` and `ShowView(false)`.
  - Escape goes back one ring (the page takes Escape).
  - Page Up (the host toggle) always closes.
- **Data in:** Papyrus builds one ring JSON (labels with state, kinds, the title) and sends it with `Magelight.Call(view, "domWheelRing", json)`.
- **Clicks out:** the page calls `window.domWheelPick({ring, slot, values})` (`RegisterListener`), which raises the ModEvent `Magelight_JS_domWheelPick`. Papyrus then dispatches onto `TM_*` (§3).
- **Sounds:** `Magelight.PlaySound(view, "hover" / "ok" / "cancel" / "open" / "close")`. A page can't play sound on its own.
- **Host quirks to respect** (Injury_Engine KB L117):
  - Hidden pages stop CSS transitions, so use timers, not `transitionend`.
  - Set `SetHibernate` so the wheel frees its texture while closed.
  - Don't call SKSE `AddTask` from DOM-ready.

### Positions (from the screenshot)
Only the **panel positions and font size** are taken from the F12 ring. Nothing else is copied: no emblem, connector lines or colour scheme.

There are 16 panel positions, plus a **title** where the F12 ring has its title bar and a centre hub:

```
                     « slave Mary »          ← title
                        [ T ]
             [ L1 ]                [ R1 ]
          [ L2 ]                      [ R2 ]
       [ L3 ]                            [ R3 ]
     [ L4 ]             ( HUB )            [ R4 ]
       [ L5 ]                            [ R5 ]
          [ L6 ]                      [ R6 ]
             [ L7 ]                [ R7 ]
                        [ B ]
```

The screenshot is 2154×1231. Measurements are given as a share of screen height (vh) so they hold at any resolution, ±5%:

| Item | Value |
|---|---|
| Hub centre | screen centre (x 50%, y 50%) |
| Title | centred above T, same place as the F12 title bar (measure from the screenshot when building the page) |
| T / B centre | 0 / ∓34.8vh, ±35.2vh from hub |
| Row pitch (L/R rows) | 8.8vh |
| Row Y offsets L1…L7 / R1…R7 | −26.3, −17.5, −8.7, 0, +8.9, +17.8, +26.6 vh |
| Inner panel edge distance from hub (row 1…7) | 11.9, 16.4, 20.8, 25.0, 20.8, 16.4, 12.0 vh (a diamond: row 4 is farthest out) |
| Panel height | 6.2vh |
| Panel width | about 36vh. Left panels grow leftward from the inner edge, right panels grow rightward |
| Label font size | about 2.4vh (≈26 px at 1080p), one line, centred |

Slot index order for code: `0 = T, 1–7 = L1–L7, 8–14 = R1–R7, 15 = B`. An empty slot is not drawn. The F12 ring leaves L7 empty, for example.

### Title (actor pulldown, checkpoint-09)
The title shows **who the ring acts on** and is the same on every nested ring. It is a pulldown (`#picker`, a custom div grid) laid out in DOM's own model:

```
All Slaves      All Trainers
Slave Carolyn   Trainer Carolyn     slave with is_trainer (both cells)
Slave Mary                          slave only
                Trainer Bob         hired slaver (DOM_Keys.DOM01)
Lydia                               neither (spans both columns)
```

- Rows sort slave+trainer, slave, trainer, others, nearest first (`d` = `GetDistance`). Only loaded, living, non-fleeing, non-child actors are listed. Others come from `ScanCellNPCs(3000)`.
- The crosshair actor is preselected (a slave who is also a trainer opens as Slave). With nothing in the crosshair it opens on All Slaves. On a sack the title reads `Sack`.
- A pick sends `sel|<formId>|<role>`, and Papyrus `WheelSelect` answers `domWheelRetarget` (new kind / title / state, same actor list). The ring resets to the root.
- Keys: Up from T, or with nothing hot, focuses the title. Enter opens the pulldown and arrows move between cells. Enter picks and Esc closes the pulldown only.

### Hub
- **Back ring** (normal ring): the hub goes back to the parent ring. On a root ring it closes the wheel.
- **Setter ring** (a ring whose slots only *set* values): the hub is **▶ Start** and runs the action with the values chosen. Esc goes back without starting.

### Slot kinds (meaning only, no styling implied)

| Mark | Kind | Click |
|---|---|---|
| `»` | opens a sub-ring | push ring |
| `▶` | action | runs it and closes the wheel |
| `◆` | toggle | flips it and closes the wheel. **The label always shows the current state**, for example `Respectful: ON` |
| `✎` | field (setter rings only) | opens a pick ring or cycles. **The label shows the current value**, for example `Intent: sexual assault` |
| `○` / `●` | radio choice in a setter ring | sets it. `●` marks the current choice |
| `𖦏` | acts on the actor in the crosshair | |
| `👥` | acts on all your slaves (group) | |

**State-in-label rule:** any option that has a current state writes it into its own label, for example `Follow: tight`, `Untie (tied: post)`, `Masturbating: stop`, `Gag: ball gag (red)` or `Punish (3 reasons)`. DOM's own wheels already do this in places (`Following`, `Waiting`, `Standing`, `txt_naked` …). The wheel does it everywhere.

**Dispatch:** each leaf calls `SkyrimNet_DOM_Menu` `TM_*` (quest `0x800`, `SkyrimNet_DOM.esp`), the same entry points the overlay JSONs use. Missing group branches are added to `SkyrimNet_DOM_Menu` (§11 Q7 decision), so the wheel never calls DOM directly. Scene starts call `SkyrimNet_SexLab_Actions` with the same parameters as SexLab's `scene_start` panel. `fn,type` below means `TM_DoNamed(speaker, target, fn, type)`.

---

## 3. Telling the LLM (Type and Narration columns)

### Two ways to give an order
- **Chat:** the player talks, and the LLM picks a DOM YAML action. The LLM has already decided how the slave behaves (`TryOrder(rollObedience = false, narrate = false)`).
- **Hotkey wheel:** DOM's obedience gate decides (`TryOrder`, which uses `DOM_Mind.WillObey`). The LLM is then **told what happened** in **one** narration that combines the order and the outcome:
  - Obeys: `Bob orders Mary to stay silent. Mary obeys.`
  - Refuses: `Bob orders Mary to stay silent. Mary refuses.`

### Type codes

| Code | Call | Use in the wheel |
|---|---|---|
| **DN** | `DirectNarration` | Orders and things done to a slave. One line, order plus outcome; the slave answers now |
| **O** | `DirectNarration_Optional` | DOM or SexLab already narrate the result through their own event (`SkyrimNet_DOM_Events` L1370–1620). The wheel adds nothing; the line is shown so the table is complete |
| **E** | `RegisterEvent` | Lasting facts that need no reply (sex scene orders: obedience mode 2; SexLab owns the scene's DN) |
| **S** | `RegisterShortLivedEvent` | Small adjustments the slave should know for a while but needn't answer: follow and wait distance, Walking style. `obey_command` (S) is also attached after every obeyed DN by `RegisterObeyCommand` |
| **—** | none | Navigation (`»`), setter fields (`✎`, `○`), and info or UI-only slots (Status, Diary, Inventory window) |

### Rules
1. **One line per press.** A setter ring narrates only at **▶ Start**. Opening a ring, picking a field and Esc say nothing.
2. **Order plus outcome in one DN.** `MakeObeyNarration` (DomObedience.cpp L163) today returns only `Bob orders Mary to <action>.`. It gains the slave's outcome, the same as DOM's own events (`OnUndress`: "… Mary submits and undresses."). The obey sentence comes from the leaf's **obeyDesc** (third person: `kneels`, `stays silent`), the same idea as YAML `selfDesc`. With no obeyDesc it falls back to `Mary obeys.` `MakeRefuseNarration` keeps `Mary refuses Bob's command to <action>.`
3. **👥 group: one combined DN.** `GateOrderGroup` (`SkyrimNet_DOM_Menu.psc` L174) today sends one DN per slave. Instead it rolls every slave quietly, collects the outcomes, and sends one line:
   `Bob orders his slaves to kneel. Mary kneels. Sue refuses to kneel.`
   Each obeying slave still gets its own `obey_command` (S). `TryOrder` needs a quiet mode that returns obeyed or refused without its own DN (its `narrate = false` path also swaps in the self-action event, so it can't be reused as is).
4. **No echo from YAML actions (`dom_slave_just_reacted`).** After a wheel DN, the LLM must not pick the same DOM YAML action again for that slave (for example DN "Mary kneels" then the LLM firing `DOMSlave_Kneel`).
   - `TryOrder` already arms a 4 s window per slave (`ArmSkip`, Obedience.psc L55; `Obedience::ShouldSkip`).
   - `SkyrimNet_DOM.dll` exposes that window as the decorator **`dom_slave_just_reacted(actor)`** through SkyrimNet `PublicRegisterDecorator` (PublicAPI.h L466, API v5+; add the devkit `CppAPI` include as AGENTS.md describes).
   - **Every** `goodprovider.dom/actions/*.yaml` gets `decoratorName: dom_slave_just_reacted`, `comparisonOperator: ==`, `expectedValue: false` in its eligibility rules.
   - Group DNs arm every named slave. The window may need to be longer than 4 s to cover the LLM's reply time (§11 new Q-N2).
5. **No double narration.** Where DOM or SexLab narrate the result already (O, or DN from SexLab), the wheel sends nothing of its own. Where the wheel's DN covers a result DOM also narrates (pose, brand, salute), the armed window suppresses DOM's event (`ShouldSkipEventNarration`, Events L81 and L859). Check that each listed DOM event goes through that guard (§11 new Q-N3).

Examples use **Bob** (player), **Mary** and **Sue** (slaves), **Lydia** (slaver) and **Ulfric** (other NPC). They mostly repeat names instead of using pronouns, so the LLM can't confuse who did what. Only the obeying form is shown for DN; the refusing form follows rule 2.

---

## 4. Root: one ring per pulldown cell (checkpoint-09)

Each root ring holds only the activities for its scope, and each mirrors DOM's call menu for that role. The `All slaves »` link at T is gone because the pulldown replaced it.

| Pulldown cell | kind | Opens | DOM menu mirrored |
|---|---|---|---|
| Slave X | `slave` | [R-Slave](#r-slave): T Follow, B Task (or the duty label) | `DOMDoCallMenu` slave |
| Trainer X (hired slaver or slave trainer) | `trainer` | [R-Trainer](#r-trainer): slave trainer = trainer slots only; hired slaver = full layout with Dismiss | `ShowCallSlaverMenu` / `ShowCallTrainerMenu` (Management, Trainees) |
| Name (neither) | `npc` | [R-NPC](#r-npc): T Abduction, Training → `npc_train` | `ShowCallNPCMenu`, `DOMDoNPCTrainingMenu` |
| All Slaves | `gslaves` | [G-Slaves](#g-slaves), scope `slaves` (slaves only) | `DOMAllOrderSlaves` |
| All Trainers | `gtrainers` | G-Trainers: follow, stand, wait, fight for me, praise, re-equip; gather / display / unload trainees | `DOMAllOrderSlavers` + slave trainers (`TrainersGroupOrder`) |
| (crosshair on sack) | `sack` | [R-Sack](#r-sack) | |

The tables below predate checkpoint-09 unless noted. R-Trainer is current (checkpoint-12).

### R-Slave
Follows the checkpoint-00 example: abuse on top, slaves on the left, train on the right.

```
                       « slave Mary »
                         👥 Slaves »
            Abuse 𖦏 »                 Praise (2 reasons) 𖦏 »
         Status 𖦏 »                         Scold 𖦏 »
       Order 𖦏 »                                Punish (3 reasons) 𖦏 »
      Pose 𖦏 »               ( Back )               Train 𖦏 »
       Restrain 𖦏 »                            Inventory 𖦏 ▶
         Clothes 𖦏 »                       Put in bag 𖦏 ▶
            Sex 𖦏 »                     Diary 𖦏 ▶
                    Follow me 𖦏 ▶  /  Follow: tight »
```

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | 👥 Slaves | » | [G-Slaves](#g-slaves) | — | |
| L1 | Abuse | » | [Abuse](#abuse) | — | |
| L2 | Status | » | [Status](#status) | — | |
| L3 | Order | » | [Order](#order) | — | |
| L4 | Pose (`Posing: dance` when posing) | » | [Pose](#pose) | — | |
| L5 | Restrain (`Restrained: post` when restrained) | » | [Restrain](#restrain) | — | |
| L6 | Clothes | » | [Clothes](#clothes) | — | |
| L7 | Sex | » | [Sex](#sex-setter) with the *sex* preset | — | |
| R1 | Praise (`n reasons`) | » | [Reason ring](#reason-ring-scold--punish--praise) | — | |
| R2 | Scold | » | [Reason ring](#reason-ring-scold--punish--praise) | O | Bob scolds Mary. Mary accepts the scolding. (DOM) |
| R3 | Punish (`n reasons`) | » | [Reason ring](#reason-ring-scold--punish--praise) | — | |
| R4 | Train | » | [Train](#train) | — | |
| R5 | Inventory | ▶ | `inventory,` | — | (trade window) |
| R6 | Put in bag / Untie (state) | ▶ / » | `bag,` or, when tied, [Untie ring](#untie-ring) (one item: `Remove <item>` ▶) | DN | Bob orders Mary into the burlap sack. Mary crawls into the sack. / Bob unties Mary. |
| R7 | Diary | ▶ | DOM `DOMDoOpenDiary` | — | |
| B | Follow me, or `Follow: <distance>` when already following | ▶ / » | `follow,`, or [Follow](#follow) when following | DN | Bob orders Mary to follow. Mary follows Bob. |

On duty (`DOMActionOnDuty`): B shows the duty title (`sl_alias.GetBehaviourTitle()`) and is disabled. Order shows only Order-to and Put in bag. This mirrors `ShowDOMOrderMenu` L1278–1296.

### R-Trainer
`r_trainer` mirrors `ShowCallSlaverMenu` L979 (Status / Order / Speech / Physical / Management / Trainees). A **slave trainer** (`!state.hired`) gets only the trainer slots marked ★, because the rest is already on the same actor's Slave cell. A **hired slaver** gets every row. Praise and Comfort are on [NPC-Status](#npc-status) R2/R3.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | Follow me / `Follow: following` | ▶ / » | as R-Slave | DN | Bob orders Lydia to follow. Lydia follows Bob. |
| L1 | Speech | » | [NPC-Abuse](#npc-abuse) | — | |
| L2 | Status | » | [NPC-Status](#npc-status) | — | |
| L3 | Order | » | [Order](#order) | — | |
| L4 ★ | Management | » | [Management](#management) | — | |
| L5 ★ | Trainees | » | [Trainees](#trainees) | — | |
| L6 | Clothes | » | [Clothes](#clothes) | — | |
| L7 | Sex | » | [Sex](#sex-setter) | — | |
| R1 ★ | Add trainee | » | [Pick slave (not trainee)](#pickers) → `TM_DoTrainer add,<id>` | DN | Bob orders Lydia to add a trainee. |
| R2 ★ | Remove trainee | » | [Pick trainee](#pickers) → `TM_DoTrainer unload_one,<id>` | DN | Bob orders Lydia to remove a trainee. |
| R3 | Flatter | » | [Flatter](#flatter) | — | |
| R4 | Physical | » | [Train](#train) | — | |
| R5 | Inventory | ▶ | `inventory,` | — | (trade window) |
| R6 ★ | Dismiss slaver (hired slaver) / Demote trainer (slave trainer) | ▶ | DOM `DOMDoDismiss` / `TM_DoTrainer demote` → `DOM_Actor.DemoteFromSlaveMaster` | DN | Bob dismisses Lydia from service as a slaver. / Bob orders Mary to stop being a slave trainer. |
| R7 | Diary | ▶ | `DOMDoOpenDiary` | — | |

### R-NPC
Mirrors `ShowCallNPCMenu` L1040: Status / Services / Abuse / Training / Restrain / Clothes / Abduction.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | 👥 Slaves | » | [G-Slaves](#g-slaves) | — | |
| L1 | Abuse | » | [NPC-Abuse](#npc-abuse) | — | |
| L2 | Status | » | [NPC-Status](#npc-status) | — | |
| L3 | Services | » | [Services](#services) | — | |
| L4 | Abduction | ▶ | DOM `DOMActorAbduction` | DN | Bob seizes Ulfric to take Ulfric as a slave. |
| L5 | Restrain | » | [Restrain](#restrain) | — | |
| L6 | Clothes | » | [Clothes](#clothes) | — | |
| L7 | Sex | » | [Sex](#sex-setter) | — | |
| R1 | Recruit slaver | ▶ | DOM `DOMDoRecruit` | O | Bob recruits a willing Ulfric as a slave trainer. (DOM `OnRecruited`) |
| R2 | Ransom slave (only when the NPC holds one) | ▶ | DOM `DOMRansomManage` | DN | Bob offers Ulfric gold to ransom Mary. |
| R3 | Hug | ▶ | SexLab `TM_Hug` | DN | Bob hugs Ulfric. (SexLab) |
| R4 | Training | » | [Train](#train) (NPC variant, `DOMDoNPCTrainingMenu`) | — | |
| R5 | Inventory | ▶ | `DOMDoOpenInventory` | — | (trade window) |
| R6 | Feed | ▶ | `feed,` | DN | Bob feeds Ulfric. Ulfric eats. |
| R7 | Walk on 4 / Walk normal (state) | ◆ | `TM_DoFollow walk4,1/0` | DN | Bob orders Ulfric to walk on all fours. Ulfric drops to all fours. |
| B | — | | | | |

### R-Sack
Mirrors `ShowDOMSackMenu` L3432. Normal ring.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | Open sack | ▶ | `TM_DoSack ""` (default kind) | DN | Bob opens the burlap sack and lets Mary out. |
| L4 | Open and tie up | ▶ | `TM_DoSack tie` | DN | Bob lets Mary out of the burlap sack and ties Mary up. |
| R4 | Take sack | ▶ | `TM_DoSack take` | E | Bob picks up the burlap sack with Mary inside. |

---

## 5. 👥 Group rings

All 👥 DNs follow §3 rule 3: one line, the order then each slave's outcome.

### G-Slaves
Orders for all slaves. This is also what opens when nothing is in the crosshair.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | All follow me | ▶ | `TM_DoOrder Follow,,slavers` (the follow key's `SNGroup("Follow")`) | DN | Bob orders his slaves to follow. Mary follows. Sue follows. |
| L1 | Status | » | [G-Status](#g-status) | — | |
| L2 | Abuse | » | [G-Abuse](#g-abuse) | — | |
| L3 | Training | » | [G-Training](#g-training) | — | |
| L4 | Pose | » | [Pose](#pose) in 👥 mode (`pose,all` + type) | — | |
| L5 | Restrain | » | [Restrain](#restrain) in 👥 mode | — | |
| L6 | Clothes | » | [G-Clothes](#g-clothes) | — | |
| L7 | Upkeeping | » | [G-Upkeeping](#g-upkeeping) | — | |
| R1 | All stand still | ▶ | `stand,all` | DN | Bob orders his slaves to stand still. Mary stands still. Sue refuses to stand still. |
| R2 | All wait here | ▶ | `wait,all` | DN | Bob orders his slaves to wait here. Mary waits. Sue waits. |
| R3 | All kneel | ▶ | `kneel,all` | DN | Bob orders his slaves to kneel. Mary kneels. Sue refuses to kneel. |
| R4 | All attention | ▶ | `attention,all` | DN | Bob orders his slaves to stand at attention. Mary puts her hands behind her head. Sue does too. |
| R5 | All put in bag | ▶ | `TM_DoOrder InBag,,slaves` | DN | Bob orders his slaves into burlap sacks. Mary and Sue crawl into the sacks. |
| R6 | All out of bag | ▶ | `TM_DoOrder OutBag,,bags` | DN | Bob lets his slaves out of their burlap sacks. |
| R7 | Gather bags | ▶ | `TM_DoOrder GatherBag,,bags` | E | Bob gathers the burlap sacks holding Mary and Sue. |
| B | All follow if posing | ▶ | `TM_DoOrder FollowIfPosing,,slavers` | DN | Bob orders his posing slaves to follow. Mary stops posing and follows. |

### G-Status
Merges `ShowDOMMenuGroupStatus` L2081. Each toggle's label shows the group state: `ON`, `OFF`, or `mixed` when slaves differ.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| L1 | All orgasm: denied / free | ◆ | `TM_StatusApplyGroup orgasm` | DN | Bob forbids his slaves to orgasm. Mary obeys. Sue obeys. |
| L2 | All fight for me: ON/OFF | ◆ | `TM_StatusApplyGroup fight` | DN | Bob orders his slaves to fight for Bob. Mary obeys. Sue refuses. |
| L3 | All respectful: ON/OFF | ◆ | `TM_StatusApplyGroup respectful` | DN | Bob orders his slaves to be respectful. Mary obeys. Sue obeys. |
| L4 | All silent: ON/OFF | ◆ | `TM_StatusApplyGroup silent` | DN | Bob orders his slaves to stay silent. Mary obeys. Sue refuses. |
| R1 | All task | » | [Task](#task) in 👥 mode | — | |
| R2 | All maid | ▶ | `TM_MaidAllGated` | DN | Bob orders his slaves to clean up as maids. Mary starts cleaning. Sue starts cleaning. |
| R3 | All jail | » | [Jail](#jail) in 👥 mode (`TM_JailAllGated`) | — | |

### G-Abuse
Merges `ShowDOMMenuGroupAbuse` L2232 and `ShowDOMAllAttentionMenu` L2446.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | All praise | ▶ | `praise,all` | O | Bob praised Mary with words for good behaviour. Mary shows gratitude for the praise. (DOM `OnPraised`, per slave) |
| L1 | All scold | ▶ | `scold,all` | O | Bob scolds his slaves. (DOM) |
| L2 | All insult | ▶ | `insult,all` | O | Bob insults Mary with degrading words. Mary shows acceptance of Bob's cruel words. (DOM `OnInsulted`) |
| L3 | All threaten | ▶ | `threaten,all` | O | Bob threatens Mary for running away. Mary accepts Bob's warning. (DOM `OnThreatened`) |
| L4 | All comfort | ▶ | new `TM_DoNamedGroup comfort` branch (DOM `DOMAllAbuseMenu` idx 5) | O | Bob tries to comfort Mary with a warm hug. Mary is comforted. (DOM `OnComforted`) |
| L5 | All flatter | ▶ | `flatter,all` | O | Bob flattered Mary with sexy talk. Mary is flattered. (DOM `OnFlattered`) |
| L6 | All promise (freedom) | ▶ | `TM_DoOrder Promise,freedom,slaves` | O | Bob promises Mary freedom. Mary believes Bob's promise. (DOM `OnPromised`) |
| R1 | All display | ▶ | `display,all` | DN | Bob orders his slaves to display themselves. Mary displays herself. Sue does too. |
| R2 | All hands behind head | ▶ | `attention,all` | DN | Bob orders his slaves to put their hands behind their heads. Mary and Sue obey. |
| R3 | All kneel | ▶ | `kneel,all` | DN | Bob orders his slaves to kneel. Mary kneels. Sue kneels. |
| R4 | All stand | ▶ | `stand,all` | DN | Bob orders his slaves to stand. Mary stands. Sue stands. |
| R5 | All gag & blindfold | » | [G-GagBlind](#g-gagblind) | — | |

Open: for the O rows, DOM fires one event per slave. That gives up to one line per slave, against §3 rule 3 (§11 new Q-N4).

### G-Training
`ShowDOMMenuGroupTraining` L2290.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| L1 | All clothes | » | [G-Clothes](#g-clothes) | — | |
| L2 | All attention | ▶ | `attention,all` | DN | as G-Slaves R4 |
| L3 | All tie up | » | [Restrain](#restrain) in 👥 mode | — | |
| L4 | All gag / blindfold | » | [G-GagBlind](#g-gagblind) | — | |
| R1 | All masturbate | ▶ | `masturbate,all` | E | Bob orders his slaves to masturbate. Mary and Sue begin. (sex kind: mode 2; SexLab narrates the scenes) |
| R2 | All promise | ▶ | `TM_DoOrder Promise,freedom,slaves` | O | as G-Abuse L6 |
| R3 | All threaten | ▶ | `threaten,all` | O | as G-Abuse L3 |

### G-Upkeeping
`ShowDOMAllUpkeepingMenu` L2485. Each slot gets a new `TM_DoNamedGroup` branch in `SkyrimNet_DOM_Menu` (decision, §11 Q7). Today it accepts only attention, clothed, display, equip, flatter, follow, insult, kneel, masturbate, naked, noarmor, noweapons, pose, praise, salute, scold, stand, strip, stripall, threaten and wait. The new branches dispatch like `DOMAllUpkeepingMenu` (L2374).

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| L1 | Shower | ▶ | `shower,all` | DN | Bob orders his slaves to wash themselves. Mary washes. Sue refuses to wash. |
| L2 | Look at me | ▶ | `look,all` | DN | Bob orders his slaves to look at Bob. Mary and Sue look up at Bob. |
| L3 | Turn around | ▶ | `turn,all` | DN | Bob orders his slaves to turn around. Mary turns. Sue turns. |
| L4 | Come here | ▶ | `come,all` | DN | Bob orders his slaves to come to Bob. Mary comes. Sue comes. |
| R1 | Drink potion | ▶ | `drink,all` | DN | Bob orders his slaves to drink a potion. Mary drinks. Sue refuses to drink. |
| R2 | Drink alcohol | ▶ | `drink,alcohol` 👥 | DN | Bob orders his slaves to drink alcohol. Mary drinks. Sue drinks. |
| R3 | Mark slaves | ▶ | `mark,all` | DN | Bob marks his slaves with his mark. Mary submits. Sue submits. |
| R4 | Brand slaves | ▶ | `brand,all` | DN | Bob burns his brand into his slaves' flesh. Mary submits to the branding. Sue struggles and resists. |

### G-Clothes
`ShowDOMAllClothesMenu` L3209 and the overlay's "… all" rows.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| L1 | Order to strip | ▶ | `strip,all` | O | Bob ordered Mary to undress (strip). Mary submits and undresses. (DOM `OnUndress`) |
| L2 | Strip entirely | ▶ | `stripall,all` | O | Bob ordered Mary to undress (everything). Mary submits and undresses. (DOM `OnUndress`) |
| L3 | Always be naked | ▶ | `naked,all` | DN | Bob orders his slaves to stay naked. Mary obeys. Sue obeys. |
| L4 | Wear clothes | ▶ | `clothed,all` | DN | Bob orders his slaves to get dressed. Mary dresses. Sue dresses. |
| R1 | Re-equip inventory | ▶ | `equip,all` | S | Bob tells his slaves to put their gear back on. |
| R2 | Wear all | ▶ | new `TM_DoNamedGroup wearall` branch (DOM `DOMAllClothesMenu` idx 5) | DN | Bob orders his slaves to wear everything they carry. Mary obeys. Sue obeys. |
| R3 | No weapons | ▶ | `noweapons,all` | DN | Bob orders his slaves to put away their weapons. Mary and Sue obey. |
| R4 | No armor | ▶ | `noarmor,all` | DN | Bob orders his slaves to take off their armor. Mary obeys. Sue refuses. |

### G-GagBlind
`ShowDoDOMMenuGagAndBlindfold` L2411. `TM_DoRestrain`'s group branch only handles tie and furniture events today. It gains gag, blindfold and both, in and out (decision, §11 Q7), dispatching like `DOMAllGagAndBlindfoldMenu` (L9202).

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| L1 | All wear gag | ▶ | `TM_DoRestrain gag,all` | DN | Bob gags his slaves. Mary opens wide for the gag. Sue struggles against it. |
| L2 | All wear blindfold | ▶ | `TM_DoRestrain blindfold,all` | DN | Bob blindfolds his slaves. Mary and Sue are left in darkness. |
| L3 | All wear both | ▶ | both | DN | Bob gags and blindfolds his slaves. |
| R1 | All remove gag | ▶ | `TM_DoRestrain ungag,all` (new) | DN | Bob removes his slaves' gags. |
| R2 | All remove blindfold | ▶ | `TM_DoRestrain unblindfold,all` (new) | DN | Bob removes his slaves' blindfolds. |
| R3 | All remove both | ▶ | both (new) | DN | Bob removes his slaves' gags and blindfolds. |

---

## 6. 𖦏 Single-target rings

### Order
Merges `ShowDOMOrderMenu` L1249 with overlay `0800_dom_order` and DOM upkeeping orders.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | Follow me / `Follow: <distance>` | ▶ / » | `follow,` / [Follow](#follow) | DN | Bob orders Mary to follow. Mary follows Bob. |
| L1 | Stand still / `Standing` | ▶ / » | `stand,` / [Stand](#stand) | DN | Bob orders Mary to stand still. Mary stands still. |
| L2 | Wait here / `Waiting: <distance>` | ▶ / » | `wait,` / [Wait](#wait) | DN | Bob orders Mary to wait here. Mary waits. |
| L3 | Order to (favor) | ▶ | `favor,` | DN | Bob orders Mary to do something for Bob. Mary obeys. (then vanilla favor targeting) |
| L4 | Inventory | ▶ | `inventory,` | — | (trade window) |
| L5 | Put in bag / Untie (state) | ▶ / » | `bag,` / [Untie ring](#untie-ring) | DN | Bob orders Mary into the burlap sack. Mary crawls into the sack. / Bob unties Mary. |
| L6 | Tie up | » | [Restrain](#restrain) | — | |
| L7 | Pose for me | » | [Pose](#pose) | — | |
| R1 | Come here | ▶ | `come,` | DN | Bob orders Mary to come to Bob. Mary comes. |
| R2 | Look at me | ▶ | `look,` | DN | Bob orders Mary to look at Bob. Mary looks up at Bob. |
| R3 | Turn around | ▶ | `turn,` | DN | Bob orders Mary to turn around. Mary turns around. |
| R4 | `Walking: walking / on four / knees` | » | [Walking](#walking) | — | |
| R5 | Follow actor | » | [Pick actor](#pickers) → `TM_DoFollow` target slave (`DOMDoFollowTarget`) | DN | Bob orders Mary to follow Sue. Mary follows Sue. |
| R6 | Cuffing (`Cuffed: back` when cuffed) | » | [Gear](#gear) cuffs half | — | |
| R7 | Drink this | » | [Drink](#drink) | — | |
| B | Task (`Task: mining` when on one) | » | [Task](#task) | — | |

### Follow
Merges `ShowDOMFollowingMenu` L7343 and `…Menu2` L7417. The current distance is marked `●`. Leash is left out because SkyrimNet_Leashed owns leash rows (manifest/DOM.md "Do not").

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | Follow me (when not following) | ▶ | `follow,` | DN | Bob orders Mary to follow. Mary follows Bob. |
| L1 | Tight | ○ | `TM_DoFollow distance,<mode>` | S | Bob tells Mary to follow tightly at Bob's heel. |
| L2 | Close | ○ | 〃 | S | Bob tells Mary to follow close. |
| L3 | Near | ○ | 〃 | S | Bob tells Mary to stay near. |
| L4 | Long | ○ | 〃 | S | Bob tells Mary to follow at a distance. |
| L5 | Far | ○ | 〃 | S | Bob tells Mary to follow far behind. |
| L6 | Very far | ○ | 〃 | S | Bob tells Mary to follow very far behind. |
| R1 | Cuffs back | ▶ | `TM_DoFollow cuff,0` | DN | Bob puts Mary's arms in cuffs behind Mary's back. |
| R2 | Cuffs front | ▶ | `cuff,1` | DN | Bob cuffs Mary's wrists in front of Mary. |
| R3 | Cuffs crossed | ▶ | `cuff,2` | DN | Bob cuffs Mary's arms crossed behind Mary's back. |
| R4 | Cuffs boxtied | ▶ | `cuff,3` | DN | Bob box-ties Mary's arms behind Mary's back. |
| R5 | Uncuff | ▶ | `TM_DoFollow uncuff` | DN | Bob takes the cuffs off Mary. |
| R6 | `Walking: <type>` | » | [Walking](#walking) | — | |

`<mode>` is DOM's `SetFollowMode` index as used by `DOMDoFollowMenu` / `DOMDoFollowMenu2` (L7760, L7810), still to be checked. The distance radios apply at once, so this is a normal ring, not a setter.

### Stand
`ShowDOMStandingMenu` L7491.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | Stand still | ▶ | `stand,` | DN | Bob orders Mary to stand still. Mary stands still. |
| R1–R5 | Cuffs back / front / crossed / boxtied / Uncuff | ▶ | as [Follow](#follow) | DN | as [Follow](#follow) R1–R5 |
| R6 | `Walking: <type>` | » | [Walking](#walking) | — | |

### Wait
Merges `ShowDOMWaitingMenu` L7531 and `…Menu2` L7605. Same layout as [Follow](#follow), with T = Wait here (`wait,`; DN: `Bob orders Mary to wait here. Mary waits.`) and the radios using `TM_DoFollow wait_distance,<mode>` (S: `Bob tells Mary to wait close by.` … `to wait far away.`).

### Walking
| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| L4 | Walking | ○ | `TM_DoWalkingApply walking` | S | Bob lets Mary walk upright again. |
| T | Follow on four | ○ | `TM_DoWalkingApply four` | S | Bob makes Mary follow on all fours. |
| R4 | Follow on hands and knees | ○ | `TM_DoWalkingApply knees` | S | Bob makes Mary follow on hands and knees. |

### Task
`ShowDOMTaskMenu` L1749 and `DOMDoWork`. Each label shows `●` on the current task.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| L1 | Sweeping | ▶ | `TM_StatusApply task,work:0` (→ `DOMDoWork`) | DN | Bob orders Mary to sweep the floor. Mary starts sweeping. |
| L2 | Mining | ▶ | `task,work:1` | DN | Bob orders Mary to mine ore. Mary starts mining. |
| L3 | Cut wood | ▶ | `task,work:2` | DN | Bob orders Mary to chop wood. Mary starts chopping. |
| L4 | Cook | ▶ | `task,work:3` | DN | Bob orders Mary to cook. Mary starts cooking. |
| R1 | Forage | ▶ | `task,work:4` | DN | Bob orders Mary to forage. Mary goes foraging. |
| R2 | Harvest | ▶ | `task,work:5` | DN | Bob orders Mary to harvest crops. Mary starts harvesting. |
| R3 | Create | ▶ | `task,work:6` | DN | Bob orders Mary to craft. Mary starts working. |
| T | Clean the mess (maid) | ▶ | `task,maid` (👥: `TM_MaidAllGated`) | DN | Bob orders Mary to clean up as a maid. Mary starts cleaning. |
| B | Go to jail | » | [Jail](#jail) | — | |

The work indexes 0–6 assume the order of `ShowDOMTaskMenu`. This still needs checking against `DOMDoWork` (DOM_Keys L8611).

### Jail
`ShowJailMenu` L7679.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| L1 | Standstill | ▶ | `TM_StatusApply task,jail:0` (👥: `TM_JailAllGated 0`) | DN | Bob sends Mary to jail to stand still. Mary goes. |
| L2 | Wait around | ▶ | `task,jail:1` | DN | Bob sends Mary to jail to wait. Mary goes. |
| L3 | Tied up | ▶ | `task,jail:2` | DN | Bob sends Mary to jail, tied up. |
| R1 | Cuffed back | ▶ | `task,jail:3` | DN | Bob sends Mary to jail with Mary's arms cuffed behind Mary's back. |
| R2 | Cuffed front | ▶ | `task,jail:4` | DN | Bob sends Mary to jail with Mary's wrists cuffed in front. |
| R3 | Cuffed crossed | ▶ | `task,jail:5` | DN | Bob sends Mary to jail with Mary's arms cuffed crossed. |

### Abuse
Merges `ShowDOMAbuseMenu` L1474 with overlay `0810_dom_abuse`. When the slave is busy, Praise shows `Busy` and is disabled (DOM L1474 logic).

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | Punish (`n reasons`) | » | [Reason ring](#reason-ring-scold--punish--praise) | — | |
| L1 | Insult | » | [Insult](#insult) | — | |
| L2 | Threaten | » | [Threaten](#threaten) | — | |
| L3 | Scold | » | [Reason ring](#reason-ring-scold--punish--praise) | O | Bob scolds Mary. Mary accepts the scolding. (DOM) |
| L4 | Upkeeping | » | [Upkeeping](#upkeeping) | — | |
| L5 | Mark slave / Unmark (state) | ◆ | `mark,` | DN | Bob marks Mary as Bob's property. Mary submits. / Bob removes Bob's mark from Mary. |
| L6 | Brand slave / Unbrand (state) | ◆ | `brand,` | DN | Bob burns Bob's brand into Mary's flesh. Mary submits to the branding. (suppresses DOM `OnBranded`) |
| L7 | Walk on 4 / Walk normal (state) | ◆ | `TM_DoFollow walk4,1/0` | DN | Bob orders Mary to walk on all fours. Mary drops to all fours. |
| R1 | Praise (`n reasons`) | » | [Reason ring](#reason-ring-scold--punish--praise) | — | |
| R2 | Comfort | » | [Comfort](#comfort) | — | |
| R3 | Flatter | » | [Flatter](#flatter) | — | |
| R4 | Promise | » | [Promise](#promise) | — | |
| R5 | Hug | ▶ | SexLab `TM_Hug` | DN | Bob hugs Mary. (SexLab) |
| R6 | Feed | ▶ | `feed,` | DN | Bob feeds Mary. Mary eats. |
| R7 | Drink | » | [Drink](#drink) | — | |
| B | Bathing | » | [Bathing](#bathing) | — | |

### Reason ring (Scold / Punish / Praise)
z-plan 2026-11-30. Every option that needs a reason opens this ring first. There is no **▶ Start**: the last pick runs the action and closes the wheel.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| L1–L7, R1–R7, T | reasons: `punish_reasons` for Scold and Punish (the slave's open punishment reasons, crying / being angry, being a bad slave, didn't obey, no reason), `praise_reasons` for Praise. 15 per page | ▶ / » | Scold: runs `scold\|reason\|custom`. Punish / Praise: opens the [Method ring](#method-ring). Praise with one type runs `praise\|reason\|type\|custom` | O | see below |
| B | `More (n/m)` | ✎ | next page of reasons | — | |
| **HUB** | `custom` / `message` (`custom ✓` once set) | ✎ | opens the **custom message** dialog: text field, Accept, Reject. Accept keeps the text and goes back to this ring (empty Accept clears it). Reject / Esc keeps the old text | — | |

Scold uses DOM's punishment reasons because `DOM_Mind.StartScolding` resolves the name with `GetJSONPunishmentReasonIndexByName`. `TM_DoScold` calls `DOM_Actor.StartScolding(speaker, reason)` (`no reason` → `""`, DOM picks one), with the `DOMDoScold` fallback for PAH slaves. It is ungated, like the old `named|scold`.

**Custom message:** DOM still gets the picked reason. The message only replaces the reason in the narration (`ReasonNarration`): `Bob scolds Mary: "i told you not to cry"`, cropped to 150 characters with `..` (`CUSTOM_MAX`). With no message the narration is the usual `OrderNarration` (`Bob orders Mary to be scolded for crying.`).

Dialog keys: the text field owns typing (letters, Backspace, Left / Right, the wheel hotkey). Enter = Accept, Esc = Reject, Down moves to the buttons, where Left / Right / Enter work.

#### Pick mode (checkpoint-13)
Every other place that asks for a DOM slave's reason opens the wheel straight on this ring (`SkyrimNet_DOM_Menu.WheelOpenReason`, open JSON `start`). The title is the question (`rape Mary for`), with no pulldown. Back / Esc closes the wheel and sends nothing.

| Mode | Opened by | Reasons | Pick runs |
|---|---|---|---|
| `rape` | `Events.StartRapeReason` → `OpenRapeReasonList` | `punish_reasons` + `random` | `TM_DoRapeReason` |
| `torture` | `Events.StartTortureReason` → `OpenTortureReasonList` | `punish_reasons` + `random` | `TM_DoTortureReason` |
| `heal` | `Events.HealSlave` → `OpenHealPraiseList` | `praise_reasons` | `TM_DoHealPraise` |
| `panel` | SkyrimNet_SexLab Punish panel: the reason pulldown's **custom** entry (`OnPunishReasonPick`, checkpoint-14) | `punish_reasons` + `random` | `SkyrimNet_DOM_API.PanelReasonPicked` → `SkyrimNet_SexLab_WebUI.Punish_Reopen` |

- Payload: `reason|mode|reason|custom`. The hub reads `custom reason`, and its text replaces the picked reason. With text set and one page, **B** `▶ <text>` runs it alone.
- The old SexLab `Choice_Open` list is the fallback when the wheel is off, already open or refused UI mode.
- `panel`: a close without a pick reopens the Punish panel unchanged (`WheelClose`).
- Clicks (checkpoint-14): ignored for 400 ms after the open (`freshClick`), so a game click still in flight neither picks nor closes. A click beside the ring (`#veil`) does nothing in pick mode; Esc / B / right-click cancel.
- A second `WheelOpenReason` for the same slave and mode while one is open (or opening) is dropped as `duplicate`.
- Labels: DOM's placeholder reason names (`undefined020`) show `punishment_reason.json`'s name (`ReasonLabel`); the value stays DOM's.

### Method ring
| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | `reason: <reason>` | ✎ | back to the reason ring | — | |
| L1–L7, R1–R7 | punishment types (`GetJSONPunishmentTypeNameByIndex`; `pain` only for DOM slaves; `rape` always) or praise types (`GetJSONPraisingTypeNameByIndex`) | ▶ | Punish: `TM_DoPunishEx(speaker, target, reason, type, custom)`. Type `rape` → `TM_PunishRapeRecordEx` + SexLab scene with intent `sexual assault` (as `SNPunish` L12000). Praise: `TM_DoPraiseEx` | O | Bob punished Mary for not obeying with a whipping, leaving red angry welts across Mary's body. (DOM `OnPunished`) / Bob praised Mary with a headpat for good behaviour. (DOM `OnPraised`) |

### Insult
`ShowDOMInsultMenu` L6220 and overlay. All rows are O, narrated by DOM `OnInsulted`: `Bob insults Mary with <type> words. Mary shows acceptance of Bob's cruel words.`

| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| L1 | Degrading ▶ | `insult,degrading` | O | Bob insults Mary with degrading words. Mary shows acceptance of Bob's cruel words. |
| L2 | Dominating ▶ | `insult,dominating` | O | Bob insults Mary with dominating words. … |
| L3 | Useless ▶ | `insult,useless` | O | Bob insults Mary with useless words. … |
| R1 | Demeaning ▶ | `insult,demeaning` | O | Bob insults Mary with demeaning words. … |
| R2 | Disgrace ▶ | `insult,disgrace` | O | Bob insults Mary with disgrace words. Mary rejects Bob's cruel words. |
| R3 | Worthless ▶ | `insult,worthless` | O | Bob insults Mary with worthless words. … |

### Threaten
`ShowDOMDoThreatenMenu` L2914 and overlay. All rows are O, narrated by DOM `OnThreatened`.

| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| L1 | Running away ▶ | `threaten,running away` | O | Bob threatens Mary for running away. Mary accepts Bob's warning. |
| L2 | Being angry ▶ | `threaten,being angry` | O | Bob threatens Mary for being angry. … |
| L3 | Being disrespectful ▶ | `threaten,being disrespectful` | O | Bob threatens Mary for being disrespectful. … |
| L4 | Crying ▶ | `threaten,crying` | O | Bob threatens Mary for crying. Mary refuses to accept Bob's warning. |
| R1 | Didn't fight ▶ | `threaten,didnt fight` | O | Bob threatens Mary for not fighting. … |
| R2 | Didn't pose ▶ | `threaten,didnt pose` | O | Bob threatens Mary for not posing. … |
| R3 | Refusing to masturbate ▶ | `threaten,refusing to masturbate` | O | Bob threatens Mary for refusing to masturbate. … |
| R4 | Covering self ▶ | `threaten,covering self` | O | Bob threatens Mary for covering herself. … |

### Comfort
`ShowDOMDoComfortMenu` L5972 and overlay. Rows L1–R1 are O, narrated by DOM `OnComforted`.

| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| L1 | Care ▶ | `comfort,care` | O | Bob tries to comfort Mary with care. Mary is comforted. |
| L2 | Guilt ▶ | `comfort,guilt` | O | Bob pretends to comfort Mary with guilt, but Mary isn't fooled and rejects it! |
| L3 | Threat ▶ | `comfort,threat` | O | Bob pretends to comfort Mary with a threat. Mary tries to be comforted. |
| L4 | Insult ▶ | `comfort,insult` | O | Bob pretends to comfort Mary with an insult, but Mary rejects it! |
| R1 | Pain » | pick from `TM_ListComfortPainActions` → `TM_DoComfortByPain` | O | Bob comforts Mary by healing Mary's wounds. Mary is comforted. |
| R2 | Sex » | [Sex](#sex-setter), intent `comfort`, preset from `WebUI_StartScene_Comfort_Sex` | — | (narrated at the Sex setter's Start) |
| R3 | Rape » | [Sex](#sex-setter), intent `sexual assault`, preset from `WebUI_StartScene_Comfort_Rape` | — | (narrated at the Sex setter's Start) |

### Flatter
All rows are O, narrated by DOM `OnFlattered`.

| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| L1 | Sexy talk ▶ | `flatter,sexy` | O | Bob flattered Mary with sexy talk. Mary is flattered and shows gratitude for Bob's words. |
| L2 | Dirty talk ▶ | `flatter,dirty` | O | Bob flattered Mary with dirty talk. … |
| R1 | Friendly talk ▶ | `flatter,praise` | O | Bob flattered Mary with friendly talk. … |
| R2 | Romance ▶ | `flatter,romance` | O | Bob flattered Mary with romance. Mary refused to listen to Bob. |

### Promise
All rows are O, narrated by DOM `OnPromised`.

| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| L1 | Pain ▶ | `TM_DoOrder Promise,pain,` | O | Bob promises Mary pain. Mary believes Bob's promise. |
| L2 | Rapture ▶ | `Promise,rapture` | O | Bob promises Mary rapture. … |
| L3 | Sacrifice ▶ | `Promise,to be sacrificed` | O | Bob promises Mary to be sacrificed. … |
| R1 | Money ▶ | `Promise,money` | O | Bob promises Mary money. … |
| R2 | Freedom ▶ | `Promise,freedom` | O | Bob promises Mary freedom. Mary refuses to believe Bob's promise. |
| R3 | Be gentle ▶ | `Promise,to be gentle` | O | Bob promises Mary to be gentle. … |

### Upkeeping
`ShowDOMUpkeepingMenu` L6304.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| L1 | Bathing | » | [Bathing](#bathing) | — | |
| L2 | Look at me | ▶ | `look,` | DN | Bob orders Mary to look at Bob. Mary looks up at Bob. |
| L3 | Turn around | ▶ | `turn,` | DN | Bob orders Mary to turn around. Mary turns around. |
| L4 | Come here | ▶ | `come,` | DN | Bob orders Mary to come to Bob. Mary comes. |
| R1 | Follow actor | » | [Pick actor](#pickers) | DN | Bob orders Mary to follow Sue. Mary follows Sue. |
| R2 | Drink this | » | [Drink](#drink) | — | |
| R3 | Mark / Unmark (state) | ◆ | `mark,` | DN | as [Abuse](#abuse) L5 |
| R4 | Brand / Unbrand (state) | ◆ | `brand,` | DN | as [Abuse](#abuse) L6 |

### Bathing
| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| L4 | Shower ▶ | `shower,` | DN | Bob orders Mary to wash herself. Mary submits and washes Mary's body. (suppresses DOM `OnWashSelf`) |
| T | Bath actor ▶ | `bath_you,` | DN | Bob orders Mary to bathe Bob. Mary starts washing Bob. |
| R4 | Bath me ▶ | `bath_me,` | DN | Bob bathes Mary. Mary lets Bob wash Mary. |

### Drink
`ShowDOMDrinkMenu` L6416.

| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| L1 | Skooma ▶ | `drink,narcotic` | DN | Bob orders Mary to drink skooma. Mary drinks it. |
| L2 | Alcohol ▶ | `drink,alcohol` | DN | Bob orders Mary to drink alcohol. Mary drinks it. |
| L3 | Love potion ▶ | `drink,love` | DN | Bob orders Mary to drink a love potion. Mary drinks it. |
| R1 | Lust potion ▶ | `drink,lust` | DN | Bob orders Mary to drink a lust potion. Mary drinks it. |
| R2 | Lash potion ▶ | `drink,lash` | DN | Bob orders Mary to drink a lash potion. Mary refuses to drink it. |
| R3 | Mind-breaking potion ▶ | `drink,mind` | DN | Bob orders Mary to drink a mind-breaking potion. Mary drinks it. |

### Train
Merges `ShowDOMTrainingMenu` L1952 and overlay `0820_dom_training`. Sex options go through SkyrimNet_SexLab's intent (see [Sex](#sex-setter)).

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | Attention (stand) | ▶ | `attention,` | DN | Bob orders Mary to stand at attention. Mary puts Mary's hands behind Mary's head. |
| L1 | Inspect | » | [Inspect](#inspect) | — | |
| L2 | Kiss | » | [Kiss](#kiss) | — | |
| L3 | Masturbate / `Masturbating` | » | [Masturbate](#masturbate) | — | |
| L4 | Clothes | » | [Clothes](#clothes) | — | |
| L5 | `Orgasm: allowed / denied` | ◆ | `TM_StatusApply orgasm` (`DOMDoSetOrgasmStatus`) | DN | Bob forbids Mary to orgasm. Mary obeys. |
| L6 | Allow orgasm now | ▶ | DOM `DOMDoAllowOrgasm` | DN | Bob allows Mary to orgasm. |
| L7 | Choke | ▶ | DOM `DOMDoChoke` | DN | Bob grabs Mary by the throat and chokes Mary. Mary struggles to breathe. |
| R1 | Sex | » | [Sex](#sex-setter), preset **sex** | — | |
| R2 | Rape | » | [Sex](#sex-setter), preset **rape** | — | |
| R3 | Affection | » | [Sex](#sex-setter), preset **affection** | — | |
| R4 | Pose | » | [Pose](#pose) | — | |
| R5 | Kneel | ▶ | `kneel,` | DN | Bob orders Mary to kneel. Mary kneels. |
| R6 | Salute | ▶ | `salute,` | DN | Bob orders Mary to salute while kneeling. Mary submits. (suppresses DOM `OnSalute`) |
| R7 | Display | ▶ | `display,` | DN | Bob orders Mary to display herself. Mary displays herself. |
| B | Set an example | ▶ | DOM `DOMSetExample` | DN | Bob makes an example of Mary in front of the other slaves. |

### Inspect
| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| L4 | Front ▶ | `inspect,Front` | DN | Bob inspects Mary's body from the front. (DOM `body inspection` O suppressed) |
| T | Back ▶ | `inspect,Back` | DN | Bob orders Mary to turn and inspects Mary from behind. |
| R4 | Floor ▶ | `inspect,Floor` | DN | Bob orders Mary onto the floor and inspects Mary. |
| B | Display ▶ | `display,` | DN | Bob orders Mary to display herself. Mary displays herself. |

### Kiss
DOM narrates kisses as O (`kissed`, Events L1200). The wheel's DN replaces it, and the window suppresses DOM's event.

| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| L1 | Short ▶ | `kiss,Short` | DN | Bob gives Mary a short kiss. |
| L2 | Loving ▶ | `kiss,Love` | DN | Bob kisses Mary lovingly. |
| L3 | Long ▶ | `kiss,Long` | DN | Bob kisses Mary long and deep. |
| L4 | Forced ▶ | `kiss,Forced` | DN | Bob forces a kiss on Mary. |
| R1 | Dominant ▶ | `kiss,Dominant` | DN | Bob kisses Mary dominantly, holding Mary's head. |
| R2 | Side ▶ | `kiss,Side` | DN | Bob kisses Mary on the side of the neck. |
| R3 | Feed (vampire) ▶ | `kiss,Vampire` | DN | Bob sinks Bob's fangs into Mary's neck and feeds. |

### Masturbate
Masturbate is a sex kind (obedience mode 2), so the order is **E** and SkyrimNet_SexLab narrates the scene itself.

| State | Slot | Label | Does | Type | Narration |
|---|---|---|---|---|---|
| not masturbating | L4 | Standing ▶ | `TM_DoMasturbate standing` | E | Bob orders Mary to masturbate standing. |
| 〃 | T | Kneeling ▶ | `TM_DoMasturbate kneeling` | E | Bob orders Mary to masturbate on Mary's knees. |
| 〃 | R4 | Laying ▶ | `TM_DoMasturbate laying` | E | Bob orders Mary to lie down and masturbate. |
| masturbating (title slot `Masturbating: <pose>`) | L4 | Stop ▶ | `TM_DoMasturbate stop` | DN | Bob orders Mary to stop masturbating. Mary stops. |
| 〃 | R4 | Harder ▶ | `TM_DoMasturbate harder` | DN | Bob orders Mary to go harder. Mary obeys. |

### Pose
Merges `ShowDOMPoseMenu` L2986 and `ShowDOMSexyPoseMenu` L3025. DOM's two 8-slot rings fit in one 16-slot ring, so the "Others" swap goes away. In 👥 mode every leaf uses `pose,all` (overlay `pose all`) / `DOMAllPoseMenu`, and the narration follows §3 rule 3 (`Bob orders his slaves to pose with flowers. Mary poses. Sue refuses.`). The wheel's DN suppresses DOM's own `dom_pose` O (Events L340).

| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| T | `Posing: <pose>` → Stop posing ▶ (only while posing) | `stand,` | DN | Bob orders Mary to stop posing. Mary stands. |
| L1 | Chair ▶ | `pose,chair` | DN | Bob orders Mary to pose on a chair. Mary poses. |
| L2 | Light ▶ | `pose,light` | DN | Bob orders Mary to hold up a light. Mary holds it up. |
| L3 | Flowers ▶ | `pose,flowers` | DN | Bob orders Mary to pose with flowers. Mary poses. |
| L4 | Drinks ▶ | `pose,drinks` | DN | Bob orders Mary to serve drinks. Mary serves drinks. |
| L5 | Cute ▶ | `pose,cute` | DN | Bob orders Mary to pose cutely. Mary poses. |
| L6 | Dance ▶ | `pose,dance` | DN | Bob orders Mary to dance. Mary dances. |
| L7 | Music ▶ | `pose,music` | DN | Bob orders Mary to play music. Mary plays. |
| R1 | Submissive ▶ | `pose,submissive` | DN | Bob orders Mary into a submissive pose. Mary submits. |
| R2 | Ass ▶ | `pose,ass` | DN | Bob orders Mary to present Mary's ass. Mary presents it. |
| R3 | Breasts ▶ | `pose,breasts` | DN | Bob orders Mary to present Mary's breasts. Mary presents them. |
| R4 | Pussy ▶ | `pose,pussy` | DN | Bob orders Mary to present Mary's pussy. Mary refuses. |
| R5 | Display ▶ | `display,` | DN | Bob orders Mary to display herself. Mary displays herself. |
| R6 | Kneel ▶ | `kneel,` | DN | Bob orders Mary to kneel. Mary kneels. |
| R7 | Stand at attention ▶ | `attention,` | DN | Bob orders Mary to stand at attention. Mary obeys. |

### Restrain
Merges `ShowDOMTieUpMenu` L3501, `ShowDOMRestrainMenu` L3540 and overlay `0830_dom_restrain`. Gag/plug, blindfold and cuffs are replaced by SkyrimNet_SexLab's bondage, turned into a wheel ([Bondage](#bondage-setter)).

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | Tie up | » | [Variant](#variant-setter) `tie` | — | |
| L1 | Chains | » | [Variant](#variant-setter) `chains` | — | |
| L2 | Post | » | [Variant](#variant-setter) `post` | — | |
| L3 | Cage | » | [Variant](#variant-setter) `cage` | — | |
| L4 | Cross | » | [Variant](#variant-setter) `cross` | — | |
| L5 | Pillory | » | [Variant](#variant-setter) `pillory` | — | |
| L6 | Wheel | » | [Variant](#variant-setter) `wheel` | — | |
| L7 | Untie (`tied: <kind>`; when restrained or wearing gear) | ▶ / » | [Untie ring](#untie-ring) | DN | Bob frees Mary from the post. |
| R1 | Bondage (`3 devices worn`) | » | [Bondage](#bondage-setter) | — | |
| R2 | DOM gear (only when Devious Devices is missing) | » | [Gear](#gear) | — | |
| R3 | Jail | » | [Jail](#jail) | — | |
| R4 | Put in bag | ▶ | `bag,` | DN | Bob orders Mary into the burlap sack. Mary crawls into the sack. |

In 👥 mode, T and L1–L6 send `TM_DoRestrain <kind>,all`, and R1 is hidden (bondage is per actor). Group narration: `Bob ties his slaves up. Mary is tied kneeling. Sue is tied standing.`

### Variant (setter)
One ring per kind (tie / chains / post / cage / cross / pillory / wheel). Variant names come from DOM's `Show*ChoiceMenu` (L8173–8436) / `TM_ListRestrainVariants`.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | `Variant: <name>` | | shows the current choice | — | |
| L1–L7, R1–R5 | variants. Tie: kneeling, standing, laying, hogtied, struggle rope, hands behind back, head down. Furniture: DOM's `the_desc` list | ○ | sets the variant | — | |
| R6 | `Gag: OFF` | ◆ | do_gag (stays in the ring) | — | |
| R7 | `Blindfold: OFF` | ◆ | do_blindfold (stays in the ring) | — | |
| B | Random | ○ | variant = random | — | |
| **HUB** | **▶ Start** | | `TM_DoRestrain(kind, variant, do_gag, do_blindfold)` → `DOM<Kind>ByIndex(target, idx, do_gag, do_blindfold)` | DN | Bob ties Mary up hogtied, gags Mary and blindfolds Mary. / Bob locks Mary in the pillory. |

Change: `TM_DoRestrain` passes `false, false` for gag and blindfold today (`SkyrimNet_DOM_Menu.psc` L1805–1823). It gains the `do_gag` and `do_blindfold` parameters. In the Variant setter, R6 and R7 set a value and stay in the ring, unlike a normal `◆`.

### Bondage (setter)
This is SkyrimNet_SexLab's bondage panel (`0600_sexlab_bondage.json`, `SkyrimNet_SexLab_Handler_UDNG`) as a wheel. The 14 device groups (`BONDAGE_GROUP_ORDER`) fill L1–L7 and R1–R7 exactly. It needs Devious Devices; when DD is missing, the Restrain ring shows [Gear](#gear) instead.

| Slot | Label (shows the worn or pending device) | Kind | Type | Narration |
|---|---|---|---|---|
| T | `Style: normally` | ✎ cycles forcefully / normally / gently | — | |
| L1 | `Blindfold: <device or none>` | ✎ » device ring | — | |
| L2 | `Gag: …` | ✎ » | — | |
| L3 | `Hood: …` | ✎ » | — | |
| L4 | `Collar: …` | ✎ » | — | |
| L5 | `Piercing nipple: …` | ✎ » | — | |
| L6 | `Body: …` | ✎ » | — | |
| L7 | `Arms: …` | ✎ » | — | |
| R1 | `Belt: …` | ✎ » | — | |
| R2 | `Piercing vaginal: …` | ✎ » | — | |
| R3 | `Plug vaginal: …` | ✎ » | — | |
| R4 | `Plug anal: …` | ✎ » | — | |
| R5 | `Legs: …` | ✎ » | — | |
| R6 | `Boots: …` | ✎ » | — | |
| R7 | `Suit: …` | ✎ » | — | |
| B | Reset to worn | ▶ (drops pending picks, stays in ring) | — | |
| **HUB** | **▶ Start** — `TM_BondageFinish(speaker, target, style, currentJson)` | | DN | Bob forcefully locks a red ball gag in Mary's mouth and an iron collar around Mary's neck. (SexLab, `Handler_UDNG` L548) |

- **Opening** the ring calls `TM_BondageRefresh(target)` to seed what is worn. **Esc** without Start calls `TM_BondageOnWebUIClosed` (release).
- **Device ring** (one per group): slot T is `None` (unequip), and L1–L7 / R1–R7 / B hold up to 15 devices. The worn device is `●` and the pending one is `◐`.
- When a group has more than 15 devices, the ring branches like SexLab's `bondageDeviceTree` (index.html L8104): by material, then colour, then the first other word, then alphabetical chunks. Each branch is a sub-ring capped at 15, not 20.

### Gear
DOM's own gag, plug, blindfold and cuffs, used only when DD is missing. This merges `ShowDOMCuffsMenu`, `ShowDOMPlugsMenu` and `ShowDOMBlindfoldMenu`. A worn item shows `●`, and clicking it again removes it.

| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| T | Blindfold (`Blindfold: leather`) » | ring: leather, dd, black, cloth, hood, db, remove, random → `TM_DoRestrain blindfold,<n>` | DN | Bob ties a leather blindfold over Mary's eyes. / Bob removes Mary's blindfold. |
| L1 | Cuffs back ▶ | `TM_DoRestrain cuff,0` | DN | Bob puts Mary's arms in cuffs behind Mary's back. |
| L2 | Cuffs front ▶ | `cuff,1` | DN | Bob cuffs Mary's wrists in front of Mary. |
| L3 | Cuffs crossed ▶ | `cuff,2` | DN | Bob cuffs Mary's arms crossed behind Mary's back. |
| L4 | Cuffs boxtied ▶ | `cuff,3` | DN | Bob box-ties Mary's arms behind Mary's back. |
| L5 | Yoke ▶ | `cuff,4` | DN | Bob locks Mary's neck and wrists into a yoke. |
| L6 | Armbinder ▶ | `cuff,5` | DN | Bob laces Mary's arms into an armbinder. |
| L7 | Uncuff ▶ | `uncuff` | DN | Bob takes the cuffs off Mary. |
| R1 | Gag cloth ▶ | `gag,cloth` | DN | Bob stuffs a cloth gag in Mary's mouth. |
| R2 | Ball gag ▶ | `gag,ball` | DN | Bob straps a ball gag into Mary's mouth. |
| R3 | Ring gag ▶ | `gag,ring` | DN | Bob forces a ring gag into Mary's mouth, holding Mary's mouth open. |
| R4 | Log bit ▶ | `gag,log` | DN | Bob straps a wooden bit between Mary's teeth. |
| R5 | Vaginal plug ▶ | `plug,vaginal` | DN | Bob pushes a plug into Mary's pussy. |
| R6 | Anal plug ▶ | `plug,anal` | DN | Bob pushes a plug into Mary's ass. |
| R7 | Remove gag / plugs ▶ | DOM `DOMDoRemovePlug` / gag remove | DN | Bob removes Mary's gag and plugs. |

### Clothes
Merges `ShowDOMClothesMenu` L3126, overlay `0840_dom_clothes` and SexLab outfit and clean cum. While restrained, strip slots show `Restrained…` and are disabled (DOM L3126).

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | Order to strip | ▶ | `strip,` | O | Bob ordered Mary to undress (strip). Mary submits and undresses. (DOM `OnUndress`) |
| L1 | Rip off | ▶ | `rip,` | DN | Bob rips the clothes off Mary's body. |
| L2 | Rip off everything | ▶ | `ripall,` | DN | Bob rips off everything Mary is wearing. |
| L3 | Strip entirely | ▶ | `stripall,` | O | Bob ordered Mary to undress (everything). Mary submits and undresses. (DOM `OnUndress`) |
| L4 | `Naked: ON/OFF` | ◆ | `naked,` | DN | Bob orders Mary to stay naked. Mary obeys. / Bob allows Mary to wear clothes again. |
| L5 | `Weapons: hold / none` | ◆ | `weapons,` / `noweapons,` | DN | Bob orders Mary to put away Mary's weapons. Mary obeys. |
| L6 | `Armor: wear / none` | ◆ | `armor,` / `noarmor,` | DN | Bob orders Mary to take off Mary's armor. Mary obeys. |
| L7 | Re-equip inventory | ▶ | `equip,` | S | Bob tells Mary to put Mary's gear back on. |
| R1 | Order to dress | ▶ | `TM_DoDress` | DN | Bob orders Mary to get dressed. Mary dresses. |
| R2 | Undress… | » | SexLab outfit panel as a setter ring (`TM_Outfit`) — **postponed** (§11 Q5) | — | |
| R3 | Dress… | » | 〃 — **postponed** | — | |
| R4 | Clean cum | ▶ | SexLab `TM_CleanCum` | DN | Bob wipes the cum off Mary. (SexLab: DN, or E when the style is silent) |
| R5 | Inventory | ▶ | `inventory,` | — | (trade window) |

### Status
Merges `ShowDOMStatusMenu` L1676 and the status hotkeys.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | Status | ▶ | DOM `DOMDoStatus` | — | (message box) |
| L1 | Personality | ▶ | `DOMDoNPCTraitsVerbose` | — | |
| L2 | Feelings | ▶ | `DOMDoNPCFeelingsVerbose` | — | |
| L3 | Mood | ▶ | `DOMDOMood` | — | |
| L4 | `Respectful: ON/OFF` | ◆ | `TM_StatusApply respectful` | DN | Bob orders Mary to be respectful. Mary obeys. |
| L5 | `Silent: ON/OFF` | ◆ | `TM_StatusApply silent` | DN | Bob orders Mary to stay silent. Mary obeys. / Bob allows Mary to speak again. |
| L6 | `Fight for me: ON/OFF` | ◆ | `TM_StatusApply fight` | DN | Bob orders Mary to fight for Bob. Mary obeys. |
| L7 | `Orgasm: allowed / denied` | ◆ | `TM_StatusApply orgasm` | DN | Bob forbids Mary to orgasm. Mary obeys. |
| R1 | `Task: <task or none>` | » | [Task](#task) | — | |
| R2 | Jail | » | [Jail](#jail) | — | |
| R3 | DOM Info | ▶ | opens the SexLab overlay on the DOM Info view (`0850_dom_info`) | — | |
| R4 | DOM Debug | ▶ | opens the SexLab overlay on the DOM Debug view | — | |
| R5 | Diary | ▶ | `DOMDoOpenDiary` | — | |
| R6 | Fix me | ▶ | `DOMDoFixMe` | — | |
| R7 | `Trainer: ON/OFF` | ◆ | `TM_DoTrainer promote / demote` → `DOM_Actor.PromoteToSlaveMaster` / `DemoteFromSlaveMaster` | DN | Bob orders Mary to become a slave trainer. |

(Revision 1 had DOM Info and DOM Debug both on R3. Debug, Diary and Fix me now move down one slot each.)

### Management
Trainers and slavers. `ShowDOMTrainerManagementMenu` L9484 and overlay `0850_dom_management`.

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| T | List trainees | ▶ | `TM_DoTrainer list` | — | (message box) |
| L1 | Set base camp | ▶ | `TM_DoTrainer camp` | E | Bob makes this place Lydia's base camp. |
| L2 | Go to base camp / `Travelling` | ▶ / » | `TM_DoTrainer travel` / Travel ring: wait, punish, guard, sex, escort (`ShowDOMTravelMenu` L7724) | DN | Bob orders Lydia to go to base camp. Lydia sets off. |
| L3 | Guard here / `Guarding` | ◆ | `TM_DoTrainer guard` | DN | Bob orders Lydia to guard this place. Lydia takes up guard. |
| R1 | Gather trainees | ▶ | `TM_DoTrainer gather` | DN | Bob orders Lydia to gather the trainees. Lydia rounds them up. |
| R4 | Unload all trainees | ▶ | `TM_DoTrainer unload_all` | DN | Bob takes all trainees back from Lydia. |

### Trainees
`ShowDOMTrainerAbuseMenu` L9544 and overlay `0860_dom_trainees`. The trainer carries out each order, so the line names the trainer.

| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| L1 | Display trainees ▶ | `TM_DoTrainer display` | DN | Bob orders Lydia to have the trainees display themselves. Lydia obeys. |
| L2 | Tie up trainees ▶ | `TM_DoTrainer tie` | DN | Bob orders Lydia to tie up the trainees. Lydia ties them up. |
| L3 | Chain trainees ▶ | `TM_DoTrainer chain` | DN | Bob orders Lydia to chain the trainees. Lydia chains them. |
| L4 | Restrain trainees ▶ | `TM_DoTrainer restrain` | DN | Bob orders Lydia to restrain the trainees. Lydia restrains them. |
| R1 | Dance trainees / Masturbate trainees (state) ▶ | `TM_DoTrainer masturbate` | E | Bob orders Lydia to make the trainees masturbate. (sex kind; SexLab narrates) |
| R2 | Punish trainees ▶ | `TM_DoTrainer punish` | O | Lydia punished Mary for being a bad slave with a spanking. (DOM `OnPunished`) |
| R3 | Rape trainees ▶ | `TM_DoTrainer rape` | E | Bob orders Lydia to rape the trainees. (SexLab narrates the scenes) |
| R4 | Orgy ▶ | `TM_DoTrainer orgy` | E | Bob orders an orgy with the trainees. (SexLab narrates) |

### NPC-Status
`ShowDOMNPCMenu` L3301.

| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| L1 | Personality ▶ | `DOMDoNPCTraitsVerbose` | — | |
| L2 | Feelings ▶ | `DOMDoNPCFeelingsVerbose` | — | |
| L3 | Mood ▶ | `DOMDOMood` | — | |
| L4 | Status ▶ | `DOMDoStatus` | — | |
| R1 | Open inventory ▶ | `DOMDoOpenInventory` | — | |
| R2 | Praise » | [Reason ring](#reason-ring-scold--punish--praise) | — | |
| R3 | Comfort / Flatter » | [Comfort](#comfort) / [Flatter](#flatter) | — | |
| R4 | Dismiss slaver (slaver) ▶, or Ransom slave / Abduction / Recruit slaver (NPC) ▶ | as R-Trainer R6 / R-NPC R2, L4, R1 | DN / O | as those rows |

### NPC-Abuse
`ShowDOMNPCAbuseMenu` L1420.

| Slot | Label | Does | Type | Narration |
|---|---|---|---|---|
| L1 | Punish » | [Reason ring](#reason-ring-scold--punish--praise) | — | |
| L2 | Upkeeping » | [Upkeeping](#upkeeping) | — | |
| L3 | Insult » | [Insult](#insult) | — | |
| L4 | Feed ▶ | `feed,` | DN | Bob feeds Ulfric. Ulfric eats. |
| R1 | Praise » | [Reason ring](#reason-ring-scold--punish--praise) | — | |
| R2 | Hug ▶ | SexLab `TM_Hug` | DN | Bob hugs Ulfric. (SexLab) |
| R3 | Flatter » | [Flatter](#flatter) | — | |
| R4 | `Walk on 4 / Walk normal` ◆ | `TM_DoFollow walk4,1/0` | DN | Bob orders Ulfric to walk on all fours. Ulfric drops to all fours. |

### Services
`ShowDOMNPCSlaveMenu` L3387 and overlay `0870_dom_services`. Two-actor slots open [Sex](#sex-setter) with the cast preset. **Casts of more than 2 open SkyrimNet_SexLab's Scene Creator** (§11 Q6).

| Slot | Label | Kind | Does | Type | Narration |
|---|---|---|---|---|---|
| L1 | Rape slave | » | Sex: intent `sexual assault`, victim = slave | — | (at Start) |
| L2 | Sex with | » | Sex: With = [picked actor](#pickers) | — | (at Start) |
| L3 | Player 3some | ▶ | SexLab Scene Creator, cast seeded with player + slave | — | (SexLab narrates the scene) |
| L4 | Threesome | ▶ | Scene Creator, cast seeded with slave | — | 〃 |
| R1 | Player 4some | ▶ | Scene Creator, cast seeded with player + slave | — | 〃 |
| R2 | Foursome | ▶ | Scene Creator, cast seeded with slave | — | 〃 |
| R3 | Re-equip inventory | ▶ | `equip,` | S | Bob tells Ulfric's slave to put the gear back on. |
| R4 | Equip no clothes | ▶ | `naked,` | DN | Bob orders the slave to stay naked. The slave obeys. |

---

## 7. Sex (setter): SkyrimNet_SexLab intent

All 2-actor sex, rape, affection, comfort-sex and punish-scene slots open this ring. It replaces DOM's own sex, kinky and rape wheels (`ShowDOMSexMenu`, `ShowDOMKinkyMenu`, `ShowDOMKinkyJobsMenu`, `DOMDoRapeMenu`), so every scene goes through SkyrimNet_SexLab's **intent** like the overlay's `scene_start` panel.

**More than 2 actors:** the ring has only one partner field (With). For 3 or more actors, **More actors…** hands off to SkyrimNet_SexLab's **Scene Creator** (overlay panel type `scene_creator`, `0100_custom.json`). The wheel closes, then the SexLab overlay opens on that panel with the cast so far and the intent seeded.

| Slot | Label (current value) | Kind | Choices | Type | Narration |
|---|---|---|---|---|---|
| T | `Intent: sexual activities` | ✎ » | show affection, comfort, sexual activities, sexual assault, punish, custom… (`SS_INTENTS`; `custom` opens text entry) | — | |
| L1 | `With: player` | ✎ » | [Pick actor](#pickers) or none (participant2) | — | |
| L2 | More actors… | ▶ | Scene Creator, cast = target + With | — | (SexLab) |
| L3 | `Victim: none` | ✎ » | none / target / with | — | |
| L4 | `Method: sexual` | ✎ » | sexual · affection » (kissing, headpat, hugging, cuddling, spooning, sitting, laying, standing) · punish » (spanking, whip, slapping, pussyslap) · milking (`SS_*_LEAVES`) | — | |
| L5 | `Direction: random` | ✎ » | giving / receiving / random | — | |
| L6 | `Style: normally` | ✎ » | forcefully / normally / gently | — | |
| L7 | `Setting: consensual` | ✎ » | the 14 `SS_SETTINGS` names | — | |
| R1 | Preset: Sex | ▶ set | `0110_sex` defaults (intent sexual activities, method sexual, style normally, setting consensual) | — | |
| R2 | Preset: Affection | ▶ set | `0150_affection` defaults | — | |
| R3 | Preset: Rape | ▶ set | `0420_rapes` defaults (intent sexual assault, victim target, style forcefully, setting `punish_pleasure_pain_rape`) | — | |
| R4 | Preset: Punish | ▶ set | `0300_punish` defaults | — | |
| R5 | Preset: Masturbation | ▶ set | `0400_masturbation` defaults (With: none) | — | |
| R6 | Sex with… | ✎ » | shortcut: pick actor → With (DOM "Sex with") | — | |
| R7 | Player 3some | ▶ | Scene Creator, cast = player + target | — | (SexLab) |
| B | `Tags: none` | ✎ » | DOM kink tags (`FillKnownKinkTags` L5387): doggy, cowgirl/cowboy, standing, holding, rough, bound, handjob, boobjob, creampie, facial, in mouth, footjob, fisting. Multi-select, sent as `tags` | — | |
| **HUB** | **▶ Start** | | `SkyrimNet_SexLab_Actions`: `StartScene_Nonconsensual_Two_TargetVictim` when a victim is set, `StartScene_Consensual_One` when With = none, otherwise `StartScene_Consensual_Two`. Args (intent, speaker, target, style, tags = method wire + Tags, direction wire, setting_name), the same mapping as the `scene_start` panel (`ssWireMethod` / `ssWireDirection`). DOM slaves keep DOM's consent and refusal through SkyrimNet_SexLab's DOM handler | E (+ SexLab DN) | E: `Bob orders Mary to have sex with Bob.` (obedience mode 2, `MakeSexOrderEvent`). SexLab then narrates the scene itself. Refusal: DN `Mary refuses Bob's command to have sex.` |

- A preset only fills the fields; nothing starts until the hub is clicked.
- A setter ring opened from a preset slot elsewhere opens already filled. Clicking **Start** right away gives the one-click behaviour of the old rings.
- Revision 1's `And` field (participant3) is gone; 3+ casts use the Scene Creator.

---

## 8. Pickers

These are dynamic lists in ring form: actors, slaves, trainees, slaves not yet trainees, punish and praise reasons, comfort-pain actions and bondage devices. Picking says nothing (—); the action the picker feeds narrates.

- Up to **15 entries** per page, in L1–L7, R1–R7 and T.
- **B = `More (2/3)` »** turns to the next page. DOM pages at 7 + "More" (`ShowDOMSlaveSelectMenu*`, L9594–10397).
- Picked entries in multi-select pickers show `●`.
- A setter-ring picker returns to its setter ring when you pick. An action picker runs the action.

---

## 9. Input: keyboard, gamepad, VR

VR and gamepad support is built in but **untested; players test it**. Nothing here is assumed to behave like SE.

| Input | Open | Pick | Back | Close |
|---|---|---|---|---|
| Mouse + keyboard (SE/AE) | `dom.wheel.key` (+ Shift) | click a slot or hub | Esc / right-click | key again, or Page Up (host) |
| Gamepad (SE/AE) | none by default (see Q-N5) | left stick points at the nearest slot by angle, A picks | B | Start |
| VR (SteamVR / OpenComposite) | keyboard key if one is bound; controller chord through Magelight (format to confirm, Q-N5) | controller laser + trigger (Magelight) | B or Y (Magelight default; the page keeps them) | the open chord again |

- **Gamepad:** Ultralight pages don't read gamepads; Magelight says it's up to the mod. `SkyrimNet_DOM.dll`'s input sink forwards stick angle and A/B to the page with `Call(view, "domWheelPad", …)` while the wheel holds UI mode.
- **Stick to slot:** the angle maps to the nearest of the 16 slot centres (T at 90°, B at 270°, L and R rows by their real offsets from §2), with a dead zone near the centre that selects the hub.
- **VR placement:** Magelight shows each page as an OpenVR overlay. Use head-locked placement, so the 16 panels stay inside the view; the vh layout already scales.
- **VR key handling:** SE ≠ VR. The VR input sink and Shift detection must be checked separately, because VR has no physical keyboard in most setups.

---

## 10. Coverage

| Source | Covered by |
|---|---|
| `ShowCallSlaveMenu` / `…Trainer` / `…Slaver` / `…NPC` / `…Group` | R-Slave / R-Trainer / R-Trainer / R-NPC / G-Slaves |
| `ShowDOMOrderMenu`, Following 1/2, Standing, Waiting 1/2 | Order, Follow, Stand, Wait, Walking |
| `ShowDOMAbuseMenu`, `ShowDOMNPCAbuseMenu` | Abuse, NPC-Abuse |
| `ShowDOMPunishmentTypeMenu` / `ShowDOMPunishmentMenu` | Reason ring → Method ring |
| `ShowDOMPraiseTypeMenu` / `ShowDOMPraiseKissMenu` / `ShowDOMPraiseMenu` | Reason ring → Method ring |
| `ShowDOMInsultMenu`, `…Threaten…`, `…Comfort…`, `…Flatter…`, `…Promise…` | Insult, Threaten, Comfort, Flatter, Promise |
| `ShowDOMUpkeepingMenu`, `ShowDOMBathingMenu`, `ShowDOMDrinkMenu` | Upkeeping, Bathing, Drink |
| `ShowDOMStatusMenu`, `ShowDOMTaskMenu`, `ShowJailMenu` | Status, Task, Jail |
| `ShowDOMTrainingMenu`, Inspect, Kiss, Masturbate | Train, Inspect, Kiss, Masturbate |
| `ShowDOMSexMenu`, Kinky, KinkyJobs, `DOMDoRapeMenu`, `ShowDOMNPCSlaveMenu` | Sex setter (SexLab intent), Scene Creator for 3+, Services |
| `ShowDOMPoseMenu` + `ShowDOMSexyPoseMenu` | Pose (merged) |
| `ShowDOMTieUpMenu`, `ShowDOMRestrainMenu`, the 7 `Show*ChoiceMenu` | Restrain, Variant setter |
| `ShowDOMCuffsMenu`, `ShowDOMPlugsMenu`, `ShowDOMBlindfoldMenu` | Bondage setter (DD); Gear when DD is missing |
| `ShowDOMClothesMenu` | Clothes |
| `ShowDOMTrainerManagementMenu`, `ShowDOMTravelMenu`, `ShowDOMTrainerAbuseMenu` | Management, Trainees |
| `ShowDOMNPCMenu` | NPC-Status |
| `ShowDOMSackMenu` | R-Sack |
| `ShowDOMMenuGroup*`, `ShowDOMAll*` (status, order, abuse, training, attention, upkeeping, clothes, tie-up, restrain, cuffs, plugs, blindfold, gag+blindfold) | G-* rings, Restrain / Pose in 👥 mode |
| Slave / trainee / actor select menus | Pickers |
| Overlay `0800`–`0880` + `Scene/0810` | the matching single-target rings |
| SexLab `0110` sex, `0150` affection, `0300` punish, `0400` masturbation, `0420` rapes | Sex setter presets |
| SexLab `0100_custom` (Scene Creator) | Sex setter More actors… / Player 3some, Services 3some and 4some |
| SexLab `0155` hug, `0510` clean cum, `0600` bondage | Abuse/R-NPC Hug, Clothes, Bondage setter |
| SexLab `0500`/`0501` outfit | Clothes Undress… / Dress… (postponed) |

**Left out on purpose:**
- Leash: `ShowDOMLeashMenu`, `…Placement`, and every Leash slot, because SkyrimNet_Leashed owns leash (manifest/DOM.md "Do not").
- `moveKey` bone and morph tooling, test pose, free camera (debug).
- SexLab `0120_ostim` (OStim).
- SexLab `Scene/*` live-scene rows, because the wheel is for out-of-scene use.

---

## 11. Open questions

### Answered (revision 1 questions)

| # | Question | Answer | Where applied |
|---|---|---|---|
| Q1 | Key collision with the SexLab `\` overlay | SexLab ignores `\` while Shift is held | §1 |
| Q2 | Title | In the place of the F12 title: the target's name (`slave Mary`, `all slaves`) | §2 Title |
| Q3 | Ring tech | Magelight UI | §2 Renderer |
| Q4 | Hotkey field type | Add it. SkyrimNet already has `type: "hotkey"` (VK); DOM adds the field plus a Shift bool | §1 |
| Q5 | SexLab outfit fields | Postponed | Clothes R2/R3 |
| Q6 | 4-actor scenes | Casts over 2 open SexLab's Scene Creator | §7, Services |
| Q7 | Missing `TM_*` coverage, and how to tell the LLM | Review every hotkey for Type and Narration (§3 and every table). Missing branches are added to `SkyrimNet_DOM_Menu` (decision taken here so the wheel and overlay share one path) | §3, §5, Variant |
| Q8 | VR | Add support; players test it | §9 |
| — | Pause while open | Pause (`RequestUIMode(view, true)`) | §2 |
| — | Group narration | One combined line, order plus each slave's outcome; `dom_slave_just_reacted` stops YAML echoes | §3 rules 3–4 |
| — | Toggles | One DN combining the order and the obedience result | §3 rule 2, Status |

### New

- **Q-N1 · S for small adjustments:** follow and wait distance, Walking style and Re-equip are **S**, so the slave knows but doesn't answer. Should any of them be DN instead?
- **Q-N2 · Echo window length:** `ArmSkip` is 4 s. A slave's LLM reply to a wheel DN can take longer, and the LLM might then pick the same YAML action. Should `dom_slave_just_reacted` use a longer window (for example 15 s), or stay true until that slave's next spoken line?
- **Q-N3 · Suppressed DOM events:** check that DOM's `OnBranded`, `OnSalute`, `OnWashSelf`, `kissed`, `body inspection` and `dom_pose` all go through `ShouldSkipEventNarration`. Any that don't would narrate twice.
- **Q-N4 · Group O rows:** All praise, insult, threaten, comfort, flatter and promise fire one DOM event per slave. Should they be folded into one combined line like the DN group rows (needs a collect step in DOM's event handlers), or left as one O line per slave?
- **Q-N5 · Gamepad and VR open:** what should open the wheel on a gamepad (a chord such as LB + RB?) and in VR (a Magelight controller chord)? The Magelight manifest's chord format still needs reading in its docs (`github.com/Severause/MagelightUI`).
- **Q-N6 · Scene Creator entry point:** SkyrimNet_SexLab needs a call that opens its overlay on the `scene_creator` panel with a seeded cast and intent, the way the wheel opens DOM Info. Check whether one exists in `SkyrimNet_SexLab_WebUI`, or add one.
- **Q-N7 · Indexes still unchecked** (carried over): `SetFollowMode` / `SetWaitMode` modes (`DOMDoFollowMenu` L7760, `…2` L7810) and the `DOMDoWork` order (L8611).

### Untie ring

Opened by Untie when the slave wears more than one item (`state.gear`, `SkyrimNet_DOM_Menu.UntieGear`). With one item, Untie is `Remove <item>` and runs at once.

| Slot | Label | Kind | Runs |
|------|-------|------|------|
| T | `Remove: gag, cuffs` | — | what Remove takes off |
| L2 / L3 / L4 | Restraints / Gag / Blindfold `: ON/OFF` | toggle | |
| R2 / R3 / R4 | Cuffs / Anal plug / Vaginal plug `: ON/OFF` | toggle | |
| hub | ▶ Remove | ▶ | `restrain\|untie\|<csv>` → `TM_DoUntieItems` → "Bob orders Mary to have the gag and the cuffs removed." |
