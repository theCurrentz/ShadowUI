---
name: wow-ui-inspect
description: >-
  Inspect the live World of Warcraft Forever UI with Computer Use screenshots
  only. Never click, type, key, scroll, or drag in the game. Use when verifying
  Chrome, Layout, bars, frames, Fade, Edit Mode, /shadowui, or any in-game UI
  after an addon change, and when the user asks to look at WoW, take a
  screenshot of the client, or confirm what the player sees.
---

# WoW UI inspect (look, never touch)

Use the `cursor-computer-use` tools to **see** the Forever client. Do not play the game. Do not drive the UI. Do not send chat or slash commands.

Read root `CONTEXT.md` so names match the glossary (Chrome, Layout, Bar, Action Slot, Fade).

## Allowed tools

Call Computer Use tools **one at a time** (not in parallel).

1. `computer_resolve_app` with a query such as `World of Warcraft`, or `computer_apps` and pick that client. Keep `pid` and `target_id`.
2. `computer_screenshot` with that **app** target (`scope: app`). Inspect the image. Screenshot again after the user says they changed the view.
3. `computer_wait` only to let a reload the **user** already ran finish, then screenshot again.
4. `computer_check_permissions` only if a screenshot is refused for Screen Recording.

Optional: `computer_app_state` is read-only. Use it only if a screenshot is not enough and you need the macOS window tree. Do not act on any element id.

## Forbidden

Never call these on World of Warcraft (or on the display while the game is the target):

- `computer_click`, `computer_move`, `computer_drag`, `computer_scroll`
- `computer_type`, `computer_key`, `computer_set_value`, `computer_app_action`
- `computer_start_control` (do not take the Mac or move the real cursor)

Do not click through Accessibility. Do not type `/reload`, movement, abilities, chat, or options. Do not open menus. Do not change characters, camera, or keybinds.

If the work needs a different camera, a panel open, combat, Edit Mode, or a slash command: **ask the user** to do it, then screenshot.

## `/reload`

The agent must not enter `/reload`. When the UI needs a reload, tell the user to type `/reload` in the game chat box and to say when it is done. Then take a new screenshot.

Same rule for other slash commands (`/shadowui`, `/console`, and so on): the user types them.

## If the client is missing

If `computer_apps` / `computer_resolve_app` does not list World of Warcraft, stop. Ask the user to open the Forever client and to put the UI to inspect on screen. Do not launch the game.

If Screen Recording is off, quote the refusal and wait for the user to grant it. Do not work around with display takeover.

## Report

After each screenshot, state what is visible in glossary terms (which Bar, Chrome, frame, Fade idle vs full). Note crop/scale of the 1280×800 canvas. Do not claim a click or key was sent.
