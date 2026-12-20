https://github.com/GoodProvider/SkyrimNet_DOM/releases/tag/0.3.0

Requires SkyrimNet 0.25.0+ (Beta 25), SkyrimNet_SexLab 0.37.2+ and Magelight UI 0.30.1+. Torture and heal features need Injury Engine.

## Unreleased
### Slaves and your title
- Fixed: a slave who hadn't accepted you kept calling you "bastard" in nearly every line, because the AI was told that word. They now use your name or no form of address, with an occasional, varied insult
- The title a slave uses now comes from the conversation. Tell them "call me Teacher" and that title sticks, with Master/Mistress as the fallback. How willing they are to say it still depends on their respect training
- Fixed: calling you by your chosen title (like "Teacher") was punished as disrespect
- Fixed: the slave's mood (angry, proud...) was sometimes left out of the AI's instructions
### Cuddles comfort slaves
- A SkyrimNet_SexLab cuddle, comfort, affection or hug scene with a slave now counts as DOM comfort (care), once per scene. That includes "Cuddle after sex". The slave can still reject it. Setting (dashboard, Praise): "Cuddles comfort slaves"
### DOM wheel (hotkey)
- Fixed: whipping a slave while their Reason ring was still waiting could make Diary of Mine order them to masturbate (or pose, strip, work...) before you picked a reason. Until you pick, the punishment now uses a reason Diary of Mine doesn't turn into an order. Esc keeps that reason
- A slave masturbating for Diary of Mine no longer gets SkyrimNet_SexLab masturbation scenes started on top. Needs the next SkyrimNet_SexLab release
- Make a slave a trainer from the wheel: Slave → Status → **Trainer: ON/OFF**. Then the Trainer ring has **Add trainee** and **Remove trainee**, each with a list of slaves. A slave trainer's Trainer ring shows only trainer options, without repeating their slave options
- Fixed: **Remove trainee** stayed on "loading..." forever
- Every time you pick a reason for a slave, the wheel's Reason ring now opens: when you rape or torture a slave outside a DOM scene, when you heal a slave, and for the reason on SkyrimNet_SexLab's Punish panel. It lists the same reasons, plus "random". The centre button takes your own reason. Esc works like closing the old list (the Punish panel comes back unchanged). Without Magelight UI, or with the wheel turned off, you get the old list. The Punish panel part needs the next SkyrimNet_SexLab release
- SkyrimNet_SexLab's Punish panel keeps its own reason list. Only its **custom** entry opens the wheel's Reason ring, and your pick comes back into the panel
- A click that was already on its way (like attacking with a whip) no longer closes the Reason ring or picks from it as it opens. Clicking beside a Reason ring does nothing; Esc or right-click cancels
- Healing a slave opens the praise ring once, not twice
- Fixed: healing a slave just as the SkyrimNet chat box opened showed the old praise list instead of the praise ring. The ring now waits until the chat closes
- Torture or rape several slaves at once: each slave gets their own Reason ring, one after the other, instead of the old list for the second one
- **Untie** now takes off the gag, blindfold, cuffs and plugs too, not only the rope. A slave with one item gets a **Remove <item>** button. With more, Untie opens a small ring with each item as a toggle (all on) and **Remove** in the centre, so you can leave the gag on. Removing the cuffs from a tied slave unties them too, otherwise Diary of Mine ties the arms again with a wrist rope
- Fixed: the reason "undefined020" now shows as "refusing to masturbate" (Diary of Mine has no name for it)
- New: press **Shift + \\** (the `|` key) to open a DOM wheel on the actor in your crosshair, or on all your slaves when nothing is there. It has every slave option from Diary of Mine, the DOM overlay and SkyrimNet_SexLab, and works without opening the SkyrimNet_SexLab overlay. The game pauses while it is open. Needs Magelight UI
- Each option shows its current state in its label, like "Respectful: ON" or "Posing: dance"
- Each pick tells the AI what happened in one line, with the slave's outcome: "Bob orders Mary to kneel. Mary obeys." An order to all slaves is one line too: "Bob orders his slaves to kneel. Mary and Sue obey."
- Right after a wheel or menu order, the AI no longer makes the slave repeat the same action
- Sex, rape, affection and punishment scenes go through SkyrimNet_SexLab's intent, like its scene menu. Scenes with more than 2 actors, devious bondage and the DOM Info view open the SkyrimNet_SexLab overlay instead
- Settings (dashboard, Wheel): turn it off, change the key, or drop the Shift. Keyboard and mouse come first; gamepad and VR are built in but untested
- Needs the next SkyrimNet_SexLab release, which ignores its own \\ key while Shift is held
### Clean and prepare
- Slaves now understand "prepare my cock" and "prepare her pussy": they clean or prepare it with their mouth (a short oral scene) instead of starting a normal sex scene. They obey the order like any other sex order. Needs the next SkyrimNet_SexLab release (the one with Clean or prepare)
### Narration
- When a slave chooses an action on their own (pose, kneel, dance, ...), it no longer says "Player orders {slave} to ...". It now says what the slave did, like "Elyzanna strikes a cute pose." Menu orders still say "orders"

## 0.3.0
### Obedience
- The AI now knows how obedient a slave is, from trained to defiant, and how each mood feels
- Well-trained slaves can show as The Devoted, The Professional or The Hollowed
- When the AI has a slave obey, the order goes through. Menu orders can still be refused
- A slave who starts running away keeps running, even if the AI had just agreed to a sex order
- Fixed: during sex, a slave could keep promising to be respectful instead of reacting to the scene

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
