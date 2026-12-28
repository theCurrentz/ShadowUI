# The Missing box lists prep, not a combat scan

ShadowUI shows one Missing box for prep the player can forget: food and the Cozy Sleeping Bag below level 60, warlock stones and soul shards (< 5), mage level-appropriate mana gem, Paladin Righteous Fury when Protection or assigned Tank, water for a mana class, ammo for a bow, gun, crossbow, or thrown weapon, Magical Awareness when the Elemental Attractor is in the bags, and an Argent Dawn trinket in Stratholme or Scholomance. The sleeping-bag lines name the Cozy Sleeping Bag. The box uses the Chat face at 12px with tight padding. Layout Edit Mode moves and scales it. The place and scale are account settings.

Food checks the visible "Well Fed" aura via `C_UnitAuras.GetAuraDataBySpellName("player", "Well Fed", "HELPFUL")` with spell 1243969 (Well Fed XP Boost) as fallback, because 1243969 is hidden while eating grants per-food "Well Fed" spell ids. Righteous Fury checks spell 25780 (falling back to `"Righteous Fury"`), gated to Paladins who know the spell and either have Protection (tree 2) as their dominant talent tree via `C_ClassTalents`/`C_Traits` (falling back to horizontal `posX` thirds) or the `TANK` role via `UnitGroupRolesAssigned`. Well-Rested is spell 429959. Magical Awareness is spell 1297774. Soulstone Resurrection uses the classic buff spell ids. Those reads run only when `C_Secrets.ShouldAurasBeSecret` is false. A secret or combat read keeps the last plain result. The box does not walk the aura list, and it does not register the combat log.

A timer is low at 3 minutes for food and Righteous Fury, and 10 minutes for Well-Rested. Well-Rested also shows when it has fewer than 3 stacks. Soul shards (item 6265) are low below 5 for warlocks. Mage mana gems check the highest known conjure spell (Mana Ruby, Citrine, Jade, Agate) and list it when missing. Water is low below 10. Ammo is low below 200. The sleeping-bag line appears only when that item is in the bags. Magical Awareness appears only when the Elemental Attractor (item 281371) is in the bags and the buff is absent.

Stratholme (instance 329) and Scholomance (instance 289) also list an Argent Dawn trinket. Argent Dawn Commission (12846), Seal of the Dawn (13209), and Rune of the Dawn (19812) each satisfy the check. One of those in the bags asks the player to equip it. None of them lists the trinket as missing. The instance name comes from `GetInstanceInfo`. A secret name is ignored. The instance id still matches.

## Considered Options

- Walk every player aura — rejected. That is the aura scan this addon does not do, and aura fields are secret in combat.
- Compare expiration with no secret check — rejected. A secret number cannot be subtracted.
- Put the box on the Profile layout — rejected. It is not a Bar. The account stores the anchor.

Status: accepted.
