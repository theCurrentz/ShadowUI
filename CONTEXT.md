# ShadowUI

Opinionated WoW Forever UI. It skins Blizzard action bars and applies one chrome treatment. Layout, Keybinds, and the Action Deck live on one Account Profile.

## Inheritance

**Version**:
Forever. Catalog, Spellbook, live WTF, and the in-game TOC follow this client.
_Avoid_: Era, TBC, expansion, flavor, interface, mode, game version, patch, BCC

**Forever**:
WoW Forever (Camelot). Game 1.60.1. Interface 16001. Client folder `_forever_`. It loads `ShadowUI.toc`, `ShadowUI_Forever.toc`, and `ShadowUI_Camelot.toc`. Live action buttons are Blizzard ActionButtons with ShadowUI Chrome (a 2px icon corner, a black border, and the Lorti drop shadow). Button place stays with the Blizzard bar. ShadowUI does not create LibActionButton Bars.

**Profile**:
The Account store of Layout, Keybinds, and the Action Deck. Every Character uses this one store. Edit Mode writes to it.
_Avoid_: AceDB profile, Layer, Variant, Bartender profile, named Profile, Default Profile

**Class**:
A World of Warcraft class (`WARRIOR`, `MAGE`, and so on).
_Avoid_: Lua class, spec, Layer named Class

**Account**:
The Battle.net account. The Profile and `/shadowui` settings live here so every Character uses the same store.

**Character**:
One toon. It does not store Layout overlays or `/shadowui` settings.
_Avoid_: Bartender character profile, AceDB character profile as the only store

**Effective Config**:
The merged Layout, Keybinds, and Action Deck after shipped Class defaults and the Profile apply.

## Layout and bars

**Layout**:
Positions, scale, grid, and enabled state of Bars, plus Stance Bar place. Chrome, Chat, Details Windows, and Blizzard Player Frame and Target Frame are not Layout.

**Keybind**:
A keyboard or mouse key mapped to a ShadowUI action button. It lives on the same Profile as Layout and the Action Deck. The action fires on key down and on click down. Shipped Class defaults include the physical keys (the current Warrior Action Bar map). The Profile may overlay those keys.
_Avoid_: binding set, SavedBindings (ShadowUI does not write the default bind file)

**Bar**:
A Blizzard action-button row that ShadowUI skins in place. Chrome is the Lorti gloss border, tinted 0.37, 0.30, 0.30, with the Lorti push, flash, a 1px gloss outline, and a 4px sliced drop shadow. The icon size, native mask, and Blizzard cooldown, hover, and checked effects stay native. Button place stays with the Blizzard bar. ShadowUI does not create LibActionButton hosts.
_Avoid_: calling Tracking a Bar

**Action Bar Scroll**:
The main bar page arrows. `/shadowui` Disable action bar scrolling drops pages 2–6 from the page list, so those arrows and the next and previous page keys stay on page 1. It does not Hide the arrows. A stance, form, or stealth swap still changes the Blizzard main bar. Place, rows, and columns for Blizzard bars stay with Forever Edit Mode.

**Static Class Bar**:
A ShadowUI bar whose buttons keep one action slot. Warrior Battle is slots 73–84, Defensive is 85–96, and Berserker is 97–108. Rogue Stealth is 73–84. Druid Cat is 73–84, Prowl is 85–96, and Bear is 97–108. A stance change does not move these buttons. `/shadowui` Static class bars shows them. The Blizzard main bar still follows the current stance. Layout Edit Mode on the selected bar sets orientation, rows or columns, icon count, icon size, icon padding, visibility, and always show buttons. An empty slot stays hidden until the player is placing an ability or the slot has one. A drag onto the slot places the ability.

**Action Bars 9 to 12**:
Four ShadowUI bars for slots 97–108, 109–120, 121–132, and 133–144. `/shadowui` shows them. Layout Edit Mode on the selected bar sets orientation, rows or columns, icon count, icon size, icon padding, visibility, and always show buttons. An empty slot stays hidden until the player is placing an ability or the slot has one. A drag onto the slot places the ability.

**Action Slot**:
A numbered slot on the default 1–120 action grid. A standard Bar normally maps each button to one fixed slot. The Warrior main Bar selects Battle slots 73–84, Defensive slots 85–96, or Berserker slots 97–108. The Druid main Bar selects Caster 1–12, Cat 73–84, Prowl 85–96, or Bear 97–108. The Rogue main Bar selects Open 1–12 or Stealth 73–84.

**Action Deck**:
Macros and spells on Action Slots. It lives on the same Profile as Layout and Keybinds. Macro Cursor writes that overlay. ShadowUI does not place Action Slots in-game. Profile `false` tombstones a slot. Warrior ships an Action Deck. Other classes may overlay one.
_Avoid_: Bartender profile import, injecting macros on login, Decks as a Keybind Layer, `/shadowui deck`

**Action Slot Lock**:
Buttons stay locked. A click uses the action. Shift-drag (the default pickup modifier) moves a spell or item to another Action Slot and does not use the action. Shift+Alt (Option on Mac) drag inserts the action and Keybind; the drop row shifts right; overflow from the end of that row stays on the cursor.

**Shift and Prune**:
An edit that packs Keybinds left and drops gaps with no Keybind. It does not read Action Slots. The pack wraps to the next row of a Bar and continues onto the next Bar. Writes go to the Profile. `/shadowui prune` runs it. Out of combat only.

**Macro Library**:
The shared catalog of macros. Applying an Action Deck loads only its referenced catalog records into the General tab and leaves the character tab empty. Delete in Macro Cursor removes the catalog record and its live cache copy. A macro removed in the game is unloaded only; the catalog record stays.
_Avoid_: overlay store, browser persist, IndexedDB

**Special Bar**:
A Bar gated by class or possess in play: pet or possess. Layout Edit Mode previews every Special Bar for every class.

**Stance Bar**:
The Blizzard shapeshift bar (`StanceBarFrame` / `ShapeshiftBarFrame`). It shows Warrior stances, Paladin auras, Druid forms, Rogue Stealth, Priest Shadowform, and Shaman Ghost Wolf. ShadowUI does not replace it. ParkBlizzardStanceBar does not reparent it. Layout Edit Mode can drag it. Shown buttons use the same Lorti icon chrome as Action Slots. Unused slots stay empty. It is not a Bar and not a Special Bar.
_Avoid_: aura bar, form bar as separate ShadowUI Bars

## Combat meters

Forever shares the Midnight secret-value API. ShadowUI does not scan auras, the combat log, threat percent, or target range. ShadowUI does not replace `ActionButton_UpdateCooldown`. Blizzard's own cooldown update runs untainted, so `SetCooldown` accepts the secret start and duration. Party and raid compact frames compare secret health in `CompactUnitFrame_UpdateHealPrediction`. ShadowUI does not wrap that update, the unit-frame health update, or the mana update. A wrapper stays tainted, and `securecallfunction` does not clear it, so `UnitFrameHealthBar_Update` would fail its secret max compare. Edit Mode enter calls `RefreshPartyFrames`. That path compares `GetStatusBarColor` in `CompactUnitFrame_UpdateHealthColor`. That color is a secret number (`VertexColor` aspect). ShadowUI does not wrap party or raid refresh or reset. `EDIT_MODE_LAYOUTS_UPDATED` is a synchronous event. ShadowUI does not register it. A handler would taint that refresh and the compact frame `OnUpdate`, and `CompactUnitFrame_UpdateHealPrediction` would then fail its secret health compare. Edit Mode reskin runs from post-hooks on Enter, Exit, and Save, after that refresh returns. Remind reads the player's Well Fed aura by name (`C_UnitAuras.GetAuraDataBySpellName`, falling back to spell 1243969), Righteous Fury (spell 25780, falling back to `"Righteous Fury"`), and Well-Rested by spell id only when `C_Secrets.ShouldAurasBeSecret` is false. It does not walk the aura list.

## Chrome

**Chrome**:
The visual treatment of the UI: Darken of Blizzard art, action-icon chrome, Stance Bar buttons, buffs, Chat, minimap, World Layer, Time, Stopwatch, Minimap Icons, the Micro Bar, the Bag Bar, Tracking, the Experience bar, Details Windows, and the `/shadowui` options pane. Action-icon chrome follows Lorti UI Forever. The normal texture is gloss tinted 0.37, 0.30, 0.30. The pushed texture and Flash use the Lorti art. SlotArt stays at 0.2. A gloss outline sits 1px outside the button at 0.35 alpha, and a 4px outer_shadow drop is built from fixed slices. Native masks stay. The ability icon stays at Blizzard size. Cooldown, hover, checked, equipped Border, and spell alerts stay native. Masque owns the buttons when it is loaded. Player buff and debuff icons use a 0.07 zoom. They do not show a border or a Darken ring. A 4px sliced outer_shadow sits outside the icon. `/shadowui` can turn the square minimap off and keep the default Blizzard map. An Action Slot with no spell, macro, or item stays hidden, including its Keybind label and Lorti outline. Forever does not call HasAction on a Blizzard ActionButton; it follows that host's show state, so Edit Mode "not always visible" drops the Lorti outline on empty slots. Chrome does not write keys on a Blizzard ActionButton. That taint would stop a pickup from showing empty slots, and a drop would click through to the world. Keybind Edit Mode still shows empty Action Slots. The hover binder shows the Keybind. Slot Keybind labels stay hidden in that session unless an Action Slot pickup is active. A Shift-drag pickup (ACTIONBAR_SHOWGRID) or a spell, item, or macro on the cursor shows every standard Bar, including a Bar that is off, paints every empty Action Slot with the Lorti outline so it is a drop target, and shows every Keybind. Merchant and money on the cursor do not. Special Bars that are off stay hidden. After the pickup ends, empty Action Slots and disabled Bars hide again. Player BuffFrame and DebuffFrame keep Blizzard Edit Mode place. ShadowUI skins their icons and does not park or snap them. Target Frame, Target of Target, Focus, and party auras stay Blizzard. Action Slots keep the Blizzard hover, pressed, checked, proc, cast, and cooldown feedback. ItemRack worn-item and menu buttons use a 0.05 fill, a 2px inset, a 0.07 icon crop, and an Outer Edge. The Target Frame keeps Blizzard Status Text. Target Frame Art uses a 0.14 Darken so original chrome and elite, rare, rare-elite, and worldboss dragons still show.
_Avoid_: theme, skin pack, user-selectable skin

**Fade**:
`/shadowui` Fade toggles idle alpha for the Stance Bar, the Experience bar, the minimap cluster, player buffs and debuffs, the Player Frame, the Pet Frame, and Details Windows. Idle `fadeIdle` (default 0) is the alpha until hover, combat, or Edit Mode. After the pointer leaves, combat ends, or Edit Mode ends, the frame stays fully opaque for `fadeDelay` seconds (default 0), then fades to idle. Each Fade target shows its own idle slider, delay slider, and a Use global toggle. Use global locks those sliders to `fadeIdle` and `fadeDelay`. Off keeps that element's idle and delay in `fadeElements`. Details Windows start with their own idle and delay, and they default on. Combat does not raise Details. A Bar fades to its Layout `fadeIdle`. The Micro Bar and the Bag Bar fade to the General `microFadeIdle`. Chat, cooldown viewers, party frames, the Target Frame, the Focus Frame, the cast bar, the Extra Action Button, and the objective tracker stay at full alpha. Fade does not call SetAlpha on a Blizzard ActionButton, a cooldown on that button, Main Menu Bar art, or StatusTrackingBarManager. The Experience bar fade uses MainStatusTrackingBarContainer or MainMenuExpBar. Fade does not add a swing timer.
_Avoid_: fading by Hide, SetAlpha on a protected ActionButton

**Darken**:
A chrome lock on Blizzard unit-frame and window art. Empty Action Slot art is dimmed so a drop target still shows. Account `darkness` (default 1) scales the lock. At darkness 1 unit-frame art is 0.05, empty Action Slot art is 0.2, Target Frame Art is 0.14 so original chrome and dragon art still show, and window art is 0.35. The square minimap uses a 20px sliced outer_shadow drop from Lorti UI Forever at 0.7 alpha. It does not add a dark box around the map. The mail border stays hidden on that map. The `/shadowui` options pane uses that fill instead of DialogBox parchment. Unit-frame borders keep their outer shadow. Bar wells do not. Portraits stay native. Debuff type colours stay native.
_Avoid_: Outer Edge, overlay filter

**Outer Edge**:
The Lorti black drop around a chrome host. It sits outside the rim or fill. The square minimap uses a 20px sliced outer_shadow drop at 0.7 alpha. The Experience bar and player buff and debuff icons use a 4px sliced outer_shadow drop. Action icons and Stance Bar buttons use the sliced outer_shadow drop. Backdrop repeat math skips a secret width, which loot can report on a backdrop frame, so the minimap, the Experience bar, those buttons, and those icons do not use a backdrop.
_Avoid_: drop shadow, box-shadow, glow, Darken

**Zone Text**:
The location name on the Forever minimap cluster header. ShadowUI does not move it.
_Avoid_: compass, north tag, relocating Zone Text onto a custom holder

**World Layer**:
The Classic realm shard shown by Nova World Buffs. ShadowUI parks NWB's `MinimapLayerFrame` on the bottom of the square minimap holder so the map mask does not clip it. It does not compute shards itself.
_Avoid_: Layer (that is a Profile)

**Time**:
The Blizzard clock on the Forever minimap cluster header (`TimeManagerClockButton`). It stays where Blizzard put it. Hover shows realm time and local time. A click opens the Stopwatch. GameTimeFrame is the calendar and stays on the header.
_Avoid_: ShadowUIMinimapClock, clock square, parking Time under the map, hiding GameTimeFrame

**Stopwatch**:
The Blizzard timer that Time opens (`StopwatchFrame`). ShadowUI Darkens it. It does not replace StopwatchFrame.
_Avoid_: ShadowUIStopwatch

**Minimap Zoom**:
The mouse wheel zooms the square minimap. After 5 seconds the map zooms out. Forever hover zoom buttons stay. Blizzard still handles clicks, pings, quest blobs, and node hover on the map face. Questie pins and other hooked children stay where their addon put them. ShadowUI does not put a frame over that face, does not SetScript the minimap, and does not mute quest or arch blob rings. Forever `DielFrame` (day/night dial) stays hidden and ignores the mouse so it does not cover the middle of the map.

**Minimap Icon**:
A known button on the square minimap edge. The player can drag it. LibDBIcon, ItemRack, dungeon finder, and buttons whose name contains `MinimapButton` sit on SexyMap's square path, 10px outside the map so the mask does not clip them. Quest pins, blobs, and `MinimapBackdrop` stay put. Cluster header widgets stay: Zone Text, Time, calendar, mail, and tracking. The ItemRack minimap button does not get a second Outer Edge. ItemRack's set menu stays on UIParent so the square map does not clip it.

**Micro Bar**:
The Blizzard micro menu. Place, buttons, tray art, and Flash stay with Blizzard. Shop, Customer Support, Achievement, Professions, and Legacy stay where Blizzard put them. ShadowUI adds an Outer Edge on the bar border. `/shadowui` can turn that shadow off.
_Avoid_: Micro Cluster, docking the menu, icons-only tray

**Bag Bar**:
The Blizzard bag bar (`BagsBar`), including the backpack and extra bag slots. When One Bag is off, place and art stay with Blizzard. ShadowUI adds an Outer Edge on the bar border. `/shadowui` can turn that shadow off.
_Avoid_: parking extra bag slots, moving the bar, Hide on the bag buttons

**One Bag**:
One bag icon in the backpack's place on the Bag Bar. It is on by default. ShadowUI hides `BagsBar` and does not Hide, move, or reparent the bag buttons. The icon uses the backpack picture. When that picture is missing, it uses one bag icon. It does not use the bag bar slot frame. A click opens every bag. The icon keeps the Bag Bar fade. `/shadowui` can turn One Bag off so the Bag Bar shows again.
_Avoid_: a second bag button beside the bar, opening only the backpack

**Tracking**:
The Blizzard reputation meter, parked at the top of the screen. The Experience bar stays with Blizzard in place. The fill, Status Text, rested XP, and gain flashes stay Blizzard. The frame stays Blizzard. ShadowUI gives that bar a 4px sliced outer_shadow drop. It does not desaturate the bar and does not lock it to Darken. When its Fade toggle is on, the Experience bar uses Fade idle alpha. Fade does not call SetAlpha on StatusTrackingBarManager. Not a Bar.

**Chat**:
The General chat window. ShadowUI fills it with a bottom-left corner gradient. `/shadowui` Chat sets fill darkness, gradient, font, font size, outline, input fill, and input edge. Shipped values keep the full gradient, a black fill, the client font at size 16, the client outline, input fill 0.7, and input Outer Edge 0.55. The other face is Atkinson Hyperlegible, shipped in the addon so similar letters stay distinct. Its line box matches the em, and the letters are a fifth narrower than the upstream face, so they stay square and the lines stay close. Links and tabs stay. The fill and the messages stay visible. The fill stops at the window top so the tab row stays above it. The Social button and the tabs share one row. That row starts on the left edge of the chat fill, 12px left of the window, so the Social button lines up with the visible border. General follows the button. The right side stays 4px in so the tab caps stay on screen. When the Social button is hidden, the tabs start on that same left edge. Size stays with Blizzard Chat and Blizzard Edit Mode. ShadowUI does not set or snap Chat size. The visible fill sits in the bottom-left corner. The window is 12px in from the left, so the fill's left edge is the screen edge. Login and a window resize keep that edge. The vertical offset stays with the current anchor. The Edit Mode selection box matches the window on the left and the right. The hidden button column and scrollbar do not inset that box. It is not a Bar and is not in Layout.

**Details Window**:
A Details! damage chart or threat chart. ShadowUI parks those two charts when Details! is loaded. They are not Bars and are not in Layout.

**Remind**:
A Missing box. Below level 60 it lists a short or absent food buff, and a short or absent Well-Rested buff when the Cozy Sleeping Bag is in the bags. Those lines name the Cozy Sleeping Bag. A warlock also sees a missing healthstone, soulstone, spellstone or firestone, and fewer than 5 soul shards. A mage sees a missing level-appropriate mana gem (highest known conjure spell). A paladin with Protection as the main talent tree or the Tank group role sees a missing or short Righteous Fury buff when the spell is learned. A mana class sees missing or low water. A bow, gun, crossbow, or thrown weapon shows missing or low ammo. When the Elemental Attractor is in the bags and Magical Awareness is absent, the box lists that buff. In Stratholme or Scholomance it lists a missing Argent Dawn Commission, Seal of the Dawn, or Rune of the Dawn. A carried trinket asks the player to equip it. The box uses the Chat face at 12px with tight padding. Layout Edit Mode moves and scales it. Account `useReminders` turns it off. The place and scale are saved on the account.
_Avoid_: an aura scan, a combat-log reminder, calling the box a Bar

**Nameplate**:
A Blizzard world unit nameplate. Layout, name text, health, and nameplate cast bars stay default.
_Avoid_: Plater, nameplate replacement

**Enemy Cast Bar**:
The Blizzard target spell bar (`TargetFrameSpellBar`). It stays that Blizzard bar, under the Target Frame. ShadowUI does not move it. The player cast bar and the focus cast bar stay where Blizzard put them. This is not Layout.
_Avoid_: a ShadowUI cast bar, parking the player or target cast bar

**Bags**:
Parked combined inventory and bank (`skin/bags.lua`, `skin/rainbow.lua`). The files stay in the tree. The TOC does not load them. Blizzard bag and bank windows stay. Darken still tints those Blizzard windows.
_Avoid_: Bagnon, Combuctor, AdiBags, shipping ShadowUIInventory in play

**Rainbow Organizer**:
Parked category groups for Bags: hearthstone, mounts, profession fixtures, gear, consumables, profession materials, quest, other, junk, then empty slots. Each filled group would get a coloured glow in addition to item quality chrome. Groups sit on new rows with extra padding. Groups are not bags. Not in play until Bags load again.
_Avoid_: bag break, replacing quality glow

## Edit

**Layout Edit Mode**:
The session where the player drags Bars and the Stance Bar on a snap grid from screen bottom-left. Hold Shift while dragging to skip the snap grid. Persist writes the nearest UIParent point (`BOTTOM`, `BOTTOMRIGHT`, `CENTER`, and the rest) so the host keeps that screen edge when the resolution changes. Magenta guides mark the snap-grid line nearest true screen centre. A host snaps to that midline when it is within one 16.2 cell. While a host is selected, dragged, or resized, a HUD chip follows the pointer and shows the Layout point, x/y, and frame size. The chip sits above the Edit Mode HUD. Every Bar has a resize grip. Resize changes columns and rows so the slot count still fills the grid. Scale does not change. Action Bars snap to 12, 6, 4, 3, 2, or 1 columns. Other Bars snap to grids that fill their slot count. A HUD overlay paints each host in blue. Selecting a ShadowUI action bar opens its slot settings: orientation, rows or columns, icon count, icon size, icon padding, visibility, and always show buttons. Layout Edit Mode previews every Special Bar for every class. Magenta guides mark screen centre. Writes go only to the Profile. The Missing box moves with the Bars. Its place is saved on the account. The Micro Bar, the Bag Bar, Tracking, Chat, and Details Windows do not move on their own.
_Avoid_: Blizzard Edit Mode as the way to place ShadowUI hosts, moving other Chrome

**Keybind Edit Mode**:
The session where the player hovers a button and presses a key. Writes go only to the Profile. It does not write SavedBindings. Layout Edit Mode and Keybind Edit Mode cannot run at the same time.
_Avoid_: LibKeyBound SaveBindings, /kb as the primary command, binding set

**Edit Mode**:
Layout Edit Mode or Keybind Edit Mode. `/shadowui` and `/sui` open options. The same options are a category under Blizzard Options, then AddOns. `/shadowui edit` toggles Layout Edit Mode. `/shadowui binds` toggles Keybind Edit Mode. `/shadowui prune` packs Keybinds left. `/sui` takes the same subcommands.
