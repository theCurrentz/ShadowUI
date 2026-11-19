---
name: wow-api
description: >-
  Fetch live WoW Forever addon API rules, Battle.net Game Data API docs, and
  ForeverDB developer docs before writing addon Lua or game-data calls. Use
  when the task touches a WoW addon, a TOC, Interface 16001, C_Spell, C_Item,
  secret values, SavedVariables, slash commands, the Battle.net game data API,
  OAuth, or ForeverDB items, spells, quests, vendors, or builds.
---

# WoW API discovery

Fetch the live page before you write addon Lua, a TOC, or an HTTP call. Memory and this file are not the API. If the fetched page and this file disagree, follow the fetched page and say so.

Read root `CONTEXT.md` first when the change is in this repo. ShadowUI is stricter than a generic addon guide: no aura scan, no combat log, no threat percent, no target range, and no replacement of `ActionButton_UpdateCooldown`.

## Pick a source

| Question | Fetch |
| --- | --- |
| In-game Lua, TOC, events, secrets, secure frames | [Addon hub](https://wowforeverguides.com/addons/developers), then the child page below |
| Public Blizzard REST (OAuth, `/data/wow/`) | [Game Data APIs](https://community.developer.battle.net/documentation/world-of-warcraft/game-data-apis) |
| Forever client items, spells, quests, vendors, professions, builds | [ForeverDB developers](https://foreverdb.net/developers) |
| Whether a public ForeverDB page exists | [ForeverDB](https://foreverdb.net/) |

These are different APIs. The Game Data API is not the Lua API. ForeverDB is not Blizzard. Do not use Classic Era docs, Classic namespaces, or `world-of-warcraft-classic` pages for Forever.

## Addon guide

Fetch the hub, then only the child page the task needs:

- Patterns: https://wowforeverguides.com/addons/patterns
- API cheat sheet: https://wowforeverguides.com/addons/api-cheatsheet
- Pitfalls: https://wowforeverguides.com/addons/pitfalls
- Templates: https://wowforeverguides.com/addons/code-templates
- Prompts: https://wowforeverguides.com/addons/ai-prompts
- Sample addon: https://wowforeverguides.com/addons/forever-beacon

If a child URL 404s, read the hub again and follow its links. Keep the page's status word (Confirmed, Reported, Retest) when you repeat a claim. Retest claims name the build.

When the hub points at an API signature, fetch that page too. Usual next reads:

- https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes
- https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ProjectConstants/Camelot/ProjectConstants.lua

Obey the hub until a newer fetch replaces it:

1. Forever-only TOC: `## Interface: 16001`. This client also loads `ShadowUI.toc`, `ShadowUI_Forever.toc`, and `ShadowUI_Camelot.toc`. Live addons sit in `World of Warcraft/_forever_/Interface/AddOns/`.
2. Lua 5.1. No `goto`, `//`, bitwise operators, `_ENV`, `require`, `dofile`, `loadfile`, `io`, or `os`. Bitwise work uses `bit`.
3. Each file starts `local addonName, ns = ...`. Read SavedVariables inside `ADDON_LOADED` for this addon.
4. Spell and item lookups use `C_Spell` and `C_Item`. Both can return nil until the record is cached. Request the load and wait for the result event.
5. Do not register `COMBAT_LOG_EVENT_UNFILTERED`. Do not call `CombatLogGetCurrentEventInfo`.
6. Look up secret values before use, and never taint the Blizzard path that compares them. Follow `.cursor/skills/secret-values/SKILL.md`. Guard with `issecretvalue` before compare, branch, or print. Pass health into a StatusBar. Pass secret cooldown start and duration into `SetCooldown`. `pcall` does not make a protected call safe.
7. Do not pick a Classic path from `WOW_PROJECT_ID` alone. Probe `select(4, GetBuildInfo())` and the API you need. The retained probe on build 70338 recorded `WOW_PROJECT_CAMELOT` as 18.
8. Do not write secure attributes onto Blizzard unit frames. Check `InCombatLockdown()` before you show, hide, or move a protected frame.
9. If the fetched pages do not show a function, say it is unconfirmed and show a capability probe. Do not invent a `C_` function.

## Battle.net Game Data API

Fetch https://community.developer.battle.net/documentation/world-of-warcraft/game-data-apis

The portal is a script page. A fetch that is only cookie or tag-manager script is not the API. Then fetch the extracted index and keep sections whose source URL contains `/documentation/world-of-warcraft/`:

https://context7.com/websites/community_developer_battle_net/llms.txt

Fetch a sibling page when the task needs it:

- OAuth client credentials: https://community.developer.battle.net/documentation/guides/using-oauth/client-credentials-flow
- Getting started: https://community.developer.battle.net/documentation/guides/getting-started
- Search: https://community.developer.battle.net/documentation/world-of-warcraft/guides/search
- WoW overview: https://community.developer.battle.net/documentation/world-of-warcraft

Calls go to `https://{region}.api.blizzard.com` with `Authorization: Bearer` and a namespace such as `static-{region}` or `dynamic-{region}`. Copy the path, namespace, and query fields from the fetched page. This API may not contain Forever client data. Use ForeverDB for that.

## ForeverDB

Fetch https://foreverdb.net/developers before you name an endpoint, query field, or limit. Fetch https://foreverdb.net/ only to confirm a public page, not as the API spec.

Rules from the developer page (re-read them; they can change):

- Base path is `https://foreverdb.net/api/v1/`. Responses are JSON with `data` and `meta`.
- Send the key in `X-API-Key` or `Authorization: Bearer`. From a server, send a `User-Agent` that names the app.
- Credit ForeverDB.net with a visible link to https://foreverdb.net wherever the data is shown, unless the fetched page says the paid plan makes credit optional.
- Do not resell the data or present it as your own.
- Do not put a key inside an addon, plugin, or app you give to players. Fetch on a server you run, or bundle a snapshot in the release.
- A website key is for one site. A plugin key or personal key is not for a website.

Do not print a real key. Use the placeholder the docs use (`fdb_…`).

## Answer shape

State which URL you fetched. Quote only the signature or field the task needs. Name the build when the guide ties a claim to one. Separate ShadowUI rules in `CONTEXT.md` from generic addon advice.
