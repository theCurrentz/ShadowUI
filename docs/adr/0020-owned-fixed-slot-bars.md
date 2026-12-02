# Owned bars keep a fixed action slot

Warrior, Rogue, and Druid stance pages swap the Blizzard main bar. ShadowUI cannot retarget that bar. `SetAttribute` there runs the button update while this addon is tainted, and Forever opens the forbidden-action dialog.

ShadowUI may create its own secure buttons for those slot ranges, and for action bars 9–12 (slots 97–144). Each button stores one plain slot number. A stance change does not move it. The client paints the icon through `C_ActionBar.RegisterActionUIButton`. These buttons do not call `HasAction` or `GetActionInfo`. They do not Hide, move, or retarget a Blizzard action host. The Blizzard main bar still follows the current stance.

`/shadowui` Static class bars and Action bars 9 to 12 turn these hosts on. Place, rows, and columns stay on the Layout and in Layout Edit Mode.

Status: accepted. Narrows [ADR 0011](0011-forever-skins-blizzard-bars.md) for these hosts only.
