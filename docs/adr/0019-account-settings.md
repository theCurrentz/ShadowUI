# `/shadowui` settings are account-wide

Hard lock, Darkness, Fade, One Bag, the square minimap, menu and bag borders, and Minimap Icon angles used to live on the Character. Alts then kept a second copy. Those settings now live on the account `global` store in `ShadowUIDB`. Every Character reads that one store.

The first Character that still has those keys in `ShadowUICharDB` copies them once. A later Character does not replace the account store. A change in `/shadowui` marks the copy done, so an older Character save cannot overwrite it.

Status: accepted.
