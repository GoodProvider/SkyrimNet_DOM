# Checkpoint 01: slave keeps saying "bastard", ignores the title from conversation

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM`, branch `dom-slave-state`, baseline `b7de3fd` (uncommitted wheel work is also in the tree).
Logs: [logs/2026-12-06-16-54/](logs/2026-12-06-16-54/) ([MANIFEST.txt](logs/2026-12-06-16-54/MANIFEST.txt)).

**Status: verified in game (user, 2026-12-06).** Nia keeps the title from conversation; no stock "bastard".

## Goal

Report: Nia kept calling the player "bastard" long after it made sense, and called him "teacher" only on the turn right after he said it.
User decision: the title should come from the conversation. The prompt should set how willing the slave is to use it, and should not hard-code the word.

## Findings (before)

- Our prompt dictated the word. Rendered `0551` on every Nia turn, [SkyrimNet.log:8305](logs/2026-12-06-16-54/SkyrimNet.log#L8305): *"MUST NOT sincerely call them "master". Nia The Nerd uses their name or an insult such as "bastard"…"*. `"bastard"` is `owner_address.bad_name` (DOM `GetOwnerBadName`, male owner).
- [Nia The Nerd.json](logs/2026-12-06-16-54/Nia%20The%20Nerd.json): `owner_address {title "master", bad_name "bastard", level "rarely", respect_pct 12}`, `respect 11`, `fear 56`, `resignation 58`, `obedience.mood "Angry"`.
- Bob said "teacher" at [38263](logs/2026-12-06-16-54/SkyrimNet.log#L38263), and the next reply was "yes, teacher" ([38554](logs/2026-12-06-16-54/SkyrimNet.log#L38554)). On later turns the instruction won again ("bastard").
- "call him teacher" is only in Bob's bio Background ([22263](logs/2026-12-06-16-54/SkyrimNet.log#L22263)), which appears only in Bob's own prompt. NPCs see only his Summary and Appearance.
- The judge flagged "teacher, I am doing as bid" as `being disrespectful` (session `SkyrimNet_DOM.log` 16:54:01, overwritten by the relaunch). The criterion said "(Master or Mistress)".
- `mood "Angry"` (pool-recased) failed the `== "angry"` check in `0551`, so the mood line was dropped without any error.

## Changes (prompt-only)

- `0551_dom_instructions.prompt`: the address tiers use `dom_title_hint` = "the title <owner> has told them to use (or '<DOM title>' if <owner> never named one)". The `rarely` tier no longer prints `bad_name`: the slave uses the owner's name or no form of address, uses the title grudgingly or sarcastically, and does not repeat the same name or insult. `addr_level`, `dom_mood` and `dom_level` go through `lower()` in every comparison.
- `decisions/dom/slave_misbehaved.prompt`: `being_disrespectful` refers to the demanded title, and a respectful title other than Master/Mistress is never disrespect on its own.
- Docs: `docs/authors/punishment.md:61`, `docs/authors/prompts.md:76`. Also KNOWLEDGEBASE ("Owner title: sample insult and the player bio") and both CHANGELOGs.
- Deploy: the repo is the enabled MO2 mod `SkyrimNet_DOM` (profile "SkyrimNet DOM" `+SkyrimNet_DOM`), and no copies in overwrite override it. Nothing to compile.

## Not yet tested

- That inja renders `lower()` on `obedience.mood` / `owner_address.level` and the concatenated hint. SexLab prompts already use `lower(`, and `+` concat is used at `0551:27`.
- How the LLM behaves.

## Next

1. Restart the game (it was relaunched at 16:59, before these edits). Tell Nia "call me teacher", then keep talking and punishing over several turns.
2. Agent snapshots the logs, then checks: the rendered 0551 for Nia has no "bastard" and does have the title hint; the "hot-tempered and hostile" line renders; Nia keeps "teacher" (or her name / no address) several turns later; no `PunishDecision … -> being disrespectful` on a "teacher" line; the "bastard" count against this snapshot.
3. If a render error shows up (`SkyrimNet.log` template error on 0551), fall back to a literal `{% if %}` without `lower()`.
