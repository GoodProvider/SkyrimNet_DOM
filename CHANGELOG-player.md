https://github.com/GoodProvider/SkyrimNet_DOM/releases/tag/0.4.0

Requires SkyrimNet 0.25.0+ (Beta 25; the punishment judge needs Beta 26+), SkyrimNet_SexLab 0.37.11+ and Magelight UI 1.6.0+. Torture and heal features need Injury Engine (0.3.1+ recommended).

## 0.4.0
### DOM wheel
- Press **Shift + \** (the `|` key) for a wheel with every slave option; the game pauses
- It opens on the actor in your crosshair, or on all your slaves when nothing is there
- The title at the top picks who it acts on: all slaves, all trainers, or anyone nearby
- Each option shows its current state, like "Respectful: ON" or "Posing: dance"
- **Untie** also takes off the gag, blindfold, cuffs and plugs; pick which ones come off
- Make a slave a trainer: Slave > Status > **Trainer**, then add or remove their trainees
- Sex, rape and punishment scenes use SkyrimNet_SexLab's intent, like its own scene menu
- Scenes with over 2 actors, devious bondage and DOM Info open the SexLab overlay instead
- Turn it off, change the key or drop the Shift in the dashboard, under Wheel
- Known issue: clothes can come off after you remove restraints; the cause is not confirmed
- Gamepad and Skyrim VR support are built in (untested)

### Reason ring
- The wheel asks for your reason when you scold, punish, praise, torture, rape or heal a slave
- Raping a slave outside a DOM scene now asks for a punishment reason too
- The **custom** entry on SexLab's Punish panel opens the ring; your pick goes back to the panel
- Punish several slaves at once and each gets a ring, one after the other
- The centre button takes your own words (untested when you rape, torture or heal)
- While the SkyrimNet chat box is open, the heal ring waits until you close it (untested)
- With the wheel off or Magelight UI missing, you get the old lists (untested)
- Fixed: whipping a slave could make DOM order them to masturbate or pose before you chose a reason

### Punishment judge
- SkyrimNet's decision model now reads what slaves say and adds DOM punishment reasons
- It needs SkyrimNet Beta 26+ with a decisions provider; without one, speech adds no reasons
- After a punishment it judges the reply: learned earns praise, defiant a new reason (untested)
- If the provider is down or out of credit, it tries again every 2 minutes (untested)
- Turn either part off in the dashboard, under Events

### Slave profiles
- Slaves now grow through profiles: Rebel, Cowed, Hollowed, Assented, Professional
- Fully trained slaves become a Consecrated Vessel, Steadfast Sentinel or Adoring Relic
- These replace The Devoted, The Professional and The Hollowed
- Training, love, loyalty and sex skills are described in more detail, from the very start

### Slaves and your title
- Tell a slave "call me Teacher" and they use that title; Master or Mistress is the fallback
- How often they say it depends on their respect training

### Cuddles comfort slaves
- A SexLab cuddle, comfort, affection or hug scene comforts each slave in it, once per scene
- The slave can still reject it. Turn it off with "Cuddles comfort slaves" (dashboard, Praise)

### Clean and prepare
- "Clean my cock" or "prepare her pussy" starts a short oral scene, not normal sex (untested)

### Narration
- A menu order is now one line with its outcome: "Bob orders Mary to kneel. Mary obeys."
- Orders to all slaves are one line too, instead of one per slave
- After a menu order, the AI no longer has the slave repeat the same action
- When a slave acts on their own, the line says what they did, not "Bob orders" (untested)
- The AI is told how a slave is being punished: whipping, slapping, fire and so on
- Injury Engine's first torture line gives your punishment reason (untested)

### Bug Fixes
- Fixed: during sex, a slave could keep promising to be respectful instead of reacting to the scene
- Fixed: a slave's mood was sometimes left out of the AI's instructions
- Fixed: a slave who could not orgasm yet was described as aroused
- Fixed: a slave masturbating for DOM could get a SexLab masturbation scene on top
- Fixed: the reason "undefined020" now reads "refusing to masturbate"
- Fixed: slaves stood still in a pose when its animation pack is not installed (untested)
- Fixed: slaves kept the flower basket or drink tray after they stopped posing (untested)
- Fixed: your own orgasm was narrated as your brain melting (untested)

### WebUI
- The nine DOM menus in the SexLab overlay are now one **DOM options** button that opens the wheel
- New **DOMSlaveDebug** view to see and edit every DOM value; turn on Debug mode in the dashboard

### Install
- Needs SkyrimNet_SexLab 0.37.11 or later
- Needs Magelight UI 1.6.0 or later for the wheel
- Torture and heal features need Injury Engine; use 0.3.1 or later
- Replace the old version, don't merge over it, or the old DOM menus stay in the overlay

## 0.3.0
### Obedience
- The AI now knows how obedient a slave is, from trained to defiant, and how each mood feels
- Well-trained slaves can show as The Devoted, The Professional or The Hollowed
- When the AI has a slave obey, the order goes through. Menu orders can still be refused
- A slave who starts running away keeps running, even if the AI had just agreed to a sex order

### Baths
- Bath me and bath you are now described as they happen, with a different description at each stage
- From the WebUI, the bath waits for the current line to finish before moving to the next stage
- Baths started from DOM's own menu are described too, for slaves only
- The end of a finished bath is now described
- A slave washing themselves is now described at start and stop, from the WebUI or DOM's spell
- The WebUI shower is no longer refused more often than DOM's spell
- A slave busy with an animation now shows a message instead of being ordered to wash
- Fixed: during bath me and bath you, AI orders could move the slave out of position
- Fixed: the slave could stay in the washing animation after a bath
- Fixed: the player stayed undressed after bath me
- The AI can now have a slave wash themselves or their master

### Diary of Mine 8.5.6d
- Now requires Diary of Mine 8.5.6d or later
- Fixed: shower, bath me, bath you, and Pose > Breasts did nothing in the WebUI
- Showering only works in water; out of water the slave dries off instead, as in DOM's own menu
- Fixed: wash narration was lost with the extended DOM events option on
- Punishment reasons match DOM's again; new: refusing a kiss or body check, useless trainer
- The AI now knows when a slave is bathing or restrained on duty or in jail

### Skyrim VR (untested)
- DOM's menus open on VR with SexLab's controller button (Grip + A by default; SexLab 0.37.2+)

### Bug Fixes
- Fixed: the AI's "stand here", "follow me" and "display yourself" actions failed to load
- Fixed: `SkyrimNet_DOM.dll` failed to load (Error 126) on PCs without Visual Studio
- Fixed: healing a slave in shock praised them instead of comforting them

### Install
- Needs SkyrimNet_SexLab 0.37.2 or later
- Needs Magelight UI 0.30.1 or later, which hosts the SexLab menus DOM uses

## 0.2.1

### Items
- Diary of Mine item names and descriptions now come with the DOM plugin
- DOM Training Info no longer shows in what NPCs are carrying, so the AI won't mention it

### Bug Fixes
- Fixed: a just-captured slave fought a SkyrimNet_Leashed leash and could not be talked to

### Install
- Needs the matching SkyrimNet_Leashed update for the leash fix
- Delete old `SkyrimNet/config/items/diaryofmine_*.yaml` if still there
- Also delete `SkyrimNet/overlay/items/diaryofmine-esm_*.yaml`; old copies override the new ones
- Smaller download: debug symbols (`.pdb`) are no longer included

## 0.2.0

### Poses and gestures
- The AI now sees and narrates what slaves are visibly doing: kneeling, bowing, gestures
- Tune it in the dashboard: `dom.events.poses`, `gestures`, `gesture_cooldown`

### Torture counts as punishment
- Torturing a slave with Injury Engine (whip, hands, spells, Punish panel) trains them like DOM
- A list of the slave's open punishment reasons appears; pick one, random, none or your own
- With "When player tortures let player choose" off, a reason is picked at random
- SkyrimNet hears why: "Bob is punishing Nina because she refused to comply..."
- The SexLab Punish panel lists the slave's DOM reasons

### Healing counts as praise
- Healing Hands or SexLab Aid on a slave praises them; a slave in shock is comforted instead
- A list of praise reasons appears when you heal; "Being a good slave" is always first
- Turn it off with "Ask player praise reason when healing"

### Bug Fixes
- Fixed: a slave the AI agreed to have sex (or follow an order) kept refusing
- Fixed: a whipping that stopped partway left the punishment stuck with no reason list
- Fixed: Healing Hands no longer triggers comfort narration

### WebUI
- New DOM entries in the SexLab menus: orders, abuse, training, restraints, clothes, management
- New **DOM Info** panel with a slave's profile
- Optional dashboard setting `dom.info.show_enjoyment` shows the slave's enjoyment details
