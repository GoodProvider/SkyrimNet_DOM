# Requirements

## Required

- Diary of Mine (`DiaryOfMine.esm`) **8.5.6d or later**. Older versions don't have the bath, shower and breast-pose functions this mod calls. 8.5.6d is the only version tested against.
- SkyrimNet **0.25.0+** (Beta 25). This mod ships LLM content as plugin `goodprovider.dom` under `Data/SKSE/Plugins/SkyrimNet/external/`. Older SkyrimNet builds that only read `prompts/` and `config/actions/` will not load those files.
- SkyrimNet_SexLab **0.37.11+**
- Magelight UI **1.6.0+**, the UI host for the DOM wheel and SkyrimNet_SexLab's overlay

## Skyrim VR

DOM's menus live in SkyrimNet_SexLab's overlay, so on VR they open the way SexLab's menu does: with SexLab's hotkey enabled, **Grip + A** opens or closes it (SexLab's **VR menu button** settings). Point with the laser; B / Y closes. `SkyrimNet_DOM.dll` loads on SE, AE and VR. Not yet tested in a headset.

## Optional

- Injury Engine **0.3.1+**: torture counts as punishment, and casting Healing Hands counts as praise.
- SkyrimNet **Beta 26+** with a decisions provider set up: the punishment judge, which adds DOM punishment reasons from what slaves say. Without it, speech adds no reasons.
- SkyrimNetUDNG — device grouping when present

## Notes

- Updating from 0.3.0 or older: replace the old mod folder instead of merging. 0.4.0 removed the old DOM menus from SkyrimNet_SexLab's overlay, and merged leftovers would still show.
- Put load order so Diary of Mine, SkyrimNet, and SkyrimNet_SexLab are available before this mod’s scripts run.
- Sex / punish / masturbate YAML executes through SkyrimNet_SexLab scene helpers — that mod must be working (Actions refresh if needed; see SexLab player FAQ).

## Related

- Player overview: [overview.md](overview.md)
- SexLab requirements (sibling): [../SkyrimNet_SexLab/docs/players/requirements.md](../../../SkyrimNet_SexLab/docs/players/requirements.md)
