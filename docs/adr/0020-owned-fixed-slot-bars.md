# Owned bars keep a fixed action slot

Warrior, Rogue, and Druid stance pages swap the Blizzard main bar. ShadowUI cannot retarget that bar. `SetAttribute` there runs the button update while this addon is tainted, and Forever opens the forbidden-action dialog.

ShadowUI may create its own secure buttons for those slot ranges, and for action bars 9–12 (slots 97–144). Each button stores one plain slot number. A stance change does not move it. The client paints the icon through `C_ActionBar.RegisterActionUIButton`. They do not Hide, move, or retarget a Blizzard action host. The Blizzard main bar still follows the current stance.

`/shadowui` Static class bars and Action bars 9 to 12 turn these hosts on. Select one in Layout Edit Mode for the same settings as a Forever Edit Mode action bar: orientation, rows or columns, icon count, icon size, icon padding, visibility, and always show buttons. Always show defaults off, so an empty slot stays hidden until the player is placing an ability or the slot already has one. A drag onto the slot calls `PlaceAction` for that slot number. `C_ActionBar.HasAction` on that plain number says whether the slot is filled. The return is not a secret. These buttons still do not call `GetActionInfo`. A visibility of In Combat or Out of Combat uses a state driver on the ShadowUI bar only.

Status: accepted. Narrows [ADR 0011](0011-forever-skins-blizzard-bars.md) for these hosts only.
