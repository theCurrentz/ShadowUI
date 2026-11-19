# One Bag replaces the bag bar

One Bag is on by default. `ApplyOneBag` hides `BagsBar` and shows `ShadowUIOneBag` on the backpack's place. The icon uses the backpack picture. When that picture is missing, it uses one bag icon. It does not use the bag bar slot frame. A click calls `ToggleAllBags`. The Bag Bar fade follows that icon. `/shadowui` can turn One Bag off and show `BagsBar` again.

Hide, SetAlpha, SetScript, and HookScript on the backpack, extra bag slots, and the keyring stay off. Those buttons stay children of `BagsBar`. Hiding the bar hides them. `MicroButtonAndBagsBar` is not hidden or moved. When `BagsBar` is absent, One Bag does nothing.

## Considered Options

- Hide each extra bag slot — rejected. Those Hide calls raise ADDON_ACTION_FORBIDDEN.
- Leave the slots visible and cover them — rejected. Invisible slots would still take clicks.
- Park the icon somewhere else — rejected. The icon stays on the backpack, which is the Bag Bar's place.

Status: accepted.
