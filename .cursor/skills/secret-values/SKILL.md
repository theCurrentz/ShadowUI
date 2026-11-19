---
name: secret-values
description: >-
  Look up whether a Blizzard API return is a secret value before addon Lua
  uses it, and never taint a path that compares or calculates that value.
  Use when writing or reviewing WoW addon Lua, hooks, wrappers, unit frames,
  cooldowns, auras, health, power, names, StatusBar, SetCooldown,
  issecretvalue, SecretReturns, or any taint error.
---

# Secret values, never taint

Memory and this file are not the list. Fetch the live pages before addon Lua reads a value that Blizzard can protect. If a fetched page and this file disagree, follow the fetched page and say so.

Read root `CONTEXT.md` first when the change is in this repo.

## Look up

Do this for every new read of a unit, cooldown, aura, cast, power, name, size, color, texture, or widget getter.

1. Fetch [Secret values](https://warcraft.wiki.gg/wiki/Secret_Values).
2. Fetch that function's API page. Read `SecretReturns`, `ConditionalSecret`, `SecretArguments`, and any `SecretWhen*` predicate.
   The wiki page is `https://warcraft.wiki.gg/wiki/API_<Name>`.
3. If that page does not show the markup, fetch the generated docs on the Forever branch:
   [Blizzard_APIDocumentationGenerated](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/).
4. Fetch [Forever pitfalls](https://wowforeverguides.com/addons/pitfalls) when the call is health, a name, or a protected action.

Treat the return as secret when the fetched docs mark `SecretReturns`, `ConditionalSecret`, or a `SecretWhen*` predicate that can be active. `type()` still returns `"number"` or `"string"`. That does not make arithmetic safe.

`SecretArguments` means:

- `AllowedWhenTainted` — a tainted caller may pass the secret in.
- `AllowedWhenUntainted` — only an untainted caller may pass it in.
- `NotAllowed` — nobody may pass it in.

## Never taint

Tainted code may store a secret in a variable or a table field. It may pass that secret only into an API the fetched docs mark `AllowedWhenTainted`.

Tainted code may not do arithmetic on a secret, compare it, branch on a secret boolean, print it, use `#`, use it as a table key, index it, or call it.

Do not hook, wrap, or replace a Blizzard function that then compares or calculates a secret. The addon stays on the stack. `securecallfunction` does not clear that taint. `pcall` does not make the call safe, and it can still open `ADDON_ACTION_FORBIDDEN`.

Leave these Blizzard functions in place. ShadowUI already learned that a wrapper here errors:

- `ActionButton_UpdateCooldown`
- `UnitFrameHealthBar_Update`
- the unit-frame mana update
- `CompactUnitFrame_UpdateHealPrediction` and the compact health updates
- `RefreshPartyFrames`, `RefreshRaidFrames`, `ResetPartyFrames`, and `ResetRaidFrames`
- `EDIT_MODE_LAYOUTS_UPDATED` (synchronous; a handler taints the compact `OnUpdate` that later compares secret health)
- `TargetFrameSpellBar:AdjustPosition`

Do not write `icon`, `HotKey`, or `Count` on a default action host. Blizzard `Update` reads those keys. That taint stops `ACTIONBAR_SHOWGRID` from showing empty slots.

## Pass the secret through

- Health and max health go to `StatusBar:SetMinMaxValues` and `StatusBar:SetValue`.
- Cooldown start and duration go to `Cooldown:SetCooldown`. Do not read them back and compare them.
- Call `issecretvalue` before a compare, a branch, or a print. If it returns true, skip that operation.
- Call `issecrettable` before you index a table the docs mark secret. Fetch the page before you use `canaccessvalue` or `canaccesstable`.
- Skip backdrop math when width or height is secret.

## Check

Before addon Lua is done, confirm each new read was looked up, and confirm no new hook sits above a secret compare.
