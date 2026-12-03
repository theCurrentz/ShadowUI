# The Missing box lists prep, not a combat scan

ShadowUI shows one Missing box for prep the player can forget: food and the Cozy Sleeping Bag below level 60, warlock stones, water for a mana class, and ammo for a bow, gun, crossbow, or thrown weapon. The sleeping-bag lines name the Cozy Sleeping Bag. The box uses the Chat face at 12px and sits a little wider than the text. Layout Edit Mode moves it. The place is an account setting.

Food is spell 1243969 (Well Fed XP Boost). Well-Rested is spell 429959. Soulstone Resurrection uses the classic buff spell ids. Those reads go through `C_UnitAuras.GetPlayerAuraBySpellID` only when `C_Secrets.ShouldAurasBeSecret` is false. A secret or combat read keeps the last plain result. The box does not walk the aura list, and it does not register the combat log.

A timer is low at 3 minutes for food and 10 minutes for Well-Rested. Well-Rested also shows when it has fewer than 3 stacks. Water is low below 10. Ammo is low below 200. The sleeping-bag line appears only when that item is in the bags.

## Considered Options

- Walk every player aura — rejected. That is the aura scan this addon does not do, and aura fields are secret in combat.
- Compare expiration with no secret check — rejected. A secret number cannot be subtracted.
- Put the box on the Profile layout — rejected. It is not a Bar. The account stores the anchor.

Status: accepted.
