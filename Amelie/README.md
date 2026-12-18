# Amelie — File Layout & Architecture

The original single `Amelie.lua` (7,198 lines) was split into 34 modular files.  
Load order is defined in `Amelie.toc` and **must not be reordered**: later files import functions and values exported by earlier ones.

| # | File | Contents | Original lines | Lines now |
| - | - | - | - | - |
| 1 | `Core.lua` | Namespace, saved-variable defaults, and Midnight spec API helpers | 1-71 | 74 |
| 2 | `Vendor.lua` | Auto-repair, auto-sell, session-marked sell items, instant delete confirmation | 72-208 | 143 |
| 3 | `MiscUI.lua` | Boss/loot toast suppression and draggable FPS & world latency display | 209-253 | 49 |
| 4 | `DmToggle.lua` | `/dmtoggle` — Faded-glass Damage Meter, Bars, Cooldown Manager, PvP tab-target, and Quest tracker toggles | 254-410 | ~115 |
| 5 | `SpecSwap.lua` | `/specswap` — specialization, talent loadout, and equipment set switcher | 411-819 | 419 |
| 6 | `LoginCVars.lua` | Login CVars, saved UI visibility restore, DynamicCam tweaks, and `/rl` | 820-869 | 58 |
| 7 | `ProfileShare.lua` | Lightweight `AmelieDB` Export / Import pop-up (`!AMELIE1!` serializer) and built-in default profile auto-loader for fresh installs | New | ~265 |
| 8 | `ActionBarsCore.lua` | Action bar, Unit Frame, Party/Raid, Map, Damage Meter, & Castbar config, shared helpers, button skinning, resize, hotkey text, drag/fade handlers | 870-1353 | ~517 |
| 9 | `MicroBars.lua` | Bag/Menu/Pet/Stance bar visibility and combat-safe movers, Extra Action Button, and LFG anchors | 1354-1689 | ~360 |
| 10 | `CooldownViewer.lua` | Cooldown viewer scale (`Size 1`), icon zoom (`Size 2`), padding/rows, centered buff clumping, live `Preview Buffs` mode, and viewer movers | 1690-2145 | ~360 |
| 11 | `UIWidgets.lua` | Shared blue panel button widgets used by `/ui`, `/kb`, `/options`, `/frames`, and War Crate window | 2146-2216 | 76 |
| 12 | `PositionPanel.lua` | `/ui` position panel (`CreatePositionPanel`) with bar, CD viewer (`Size 1` / `Size 2` / `Preview Buffs` / `Reset Pos`), Castbar, Unit Frame, Party & Raid, Minimap, Damage Meter, and Profile Export/Import controls | 2217-2969 | ~975 |
| 13 | `BarBuilder.lua` | Bar 4 page driver, Midnight secret-safe button cooldown sweeps, coalesced state updates, and `CreateAmelieBar` | 2970-3307 | ~340 |
| 14 | `Keybinds.lua` | Hover keybind system (`/kb`) for keyboard, mouse buttons, mouse wheel, account-wide binding sync, and explicit `SetUIUnlocked` state guard | 3308-3546 | ~290 |
| 15 | `BarsInit.lua` | `/ui` and `/kb` slash commands, bar initialization, pet battle handling, secure Bar 4 binder | 3547-3763 | 255 |
| 16 | `Automation.lua` | Cinematics, quests/gossip, and group utilities (summon, combat rez, ready/role checks, tag-along re-queue) | 3764-4018 | 258 |
| 17 | `ChatLoot.lua` | Faster auto-loot and copyable chat window (`/copychat`, `/cc`) | 4019-4125 | 112 |
| 18 | `CombatBanner.lua` | Combat leave banner (`LEFT COMBAT`) | 4126-4176 | 54 |
| 19 | `Absorbs.lua` | Custom glowing Energy-Deflector absorb shields (unit, party/raid & nameplates), nameplate aura scale, and combat cursor ring | 4177-4437 | 295 |
| 20 | `BagIndicator.lua` | Auto-sell bag slot indicator, vendor auto-sell (`MERCHANT_SHOW`), fast `LOOT_READY` auto-loot, hide talking heads/quick join/status bar, anchors | 4438-4697 | ~315 |
| 21 | `Castbar.lua` | Faded-glass Player & Target Castbars, icon/timer, non-interruptible overlay, channel ticks, latency safe zone, and `/ui` movers | 4698-4897 | ~565 |
| 22 | `UnitFrames.lua` | Faded-glass Player (with warm beech resource strip) & Target (full-height health bar) Unit Frames, Energy-Deflector absorbs, and glowing round class orbs | New | ~445 |
| 23 | `RaidFrames.lua` | Independent Faded-glass Party & Raid Frames (compact no-resource layout), Tank/Healer role icons (DPS hidden), Energy-Deflector absorbs, shared dispellable-only debuff filter, class-color toggle & test previews | New | ~505 |
| 23 | `ArenaFrames.lua` | Arena Frames /ui and test view.
| 24 | `Maps.lua` | Clean rimless Minimap with unified white N/E/S/W compass letters & clock, zone header, coordinate cleanup, and `/ui` mover | New | ~175 |
| 25 | `DamageMeter.lua` | Lightweight single-window faded-glass Damage Meter with secret-value-safe live names & bar widths, Current/Overall toggle (`M`), reset (`R`), pinned player row, auto-reset on reload, and `/ui` mover | New | ~315 |
| 26 | `Nameplates.lua` | Nameplate enhancements: target/mouseover glow, execute highlight, enemy pet/minion hiding, quest/rare markers | 4898-5165 | ~295 |
| 27 | `ChatLinks.lua` | Clickable chat URLs, spell/quest IDs on tooltips, shift-click group invite | 5166-5235 | 76 |
| 28 | `AutoThank.lua` | Auto-thank for outside buffs | 5236-5328 | 97 |
| 29 | `Options.lua` | `/options` (`/op`) faded-glass panel, dimmed inactive toggles, error speech & combat error text suppression, auto-accept friend/guild invites & trades, potato/anti-stutter presets, and quick-action buttons | 5329-5699 | ~455 |
| 30 | `WarCrateCore.lua` | War Supply Crate tracker: zones, DB, map pins, zone-safe shard detection, and drop coordinates | 5700-6000 | ~320 |
| 31 | `WarCrateEvents.lua` | War Supply Crate tracker: announce/broadcast, shard calibration, minimap vignette scanner, events | 6001-6490 | ~513 |
| 32 | `WarCrateUI.lua` | War Supply Crate tracker: countdown state, tracker window, refresh, slash commands (`/wc`, `/warcrate`) | 6491-7117 | 646 |
| 33 | `ChatHistory.lua` | Up/Down arrow chat history recall (persistent across reloads) | 7118-7199 | 86 |
| 34 | `Frames.lua` | `/frames` faded-glass panel: custom unit & party/raid frame toggles, combat-safe guardian visibility, shared dispellable debuffs filter, party/raid class colors, numeric health, absorb shields, and nameplate highlights | 7200-7425 | ~340 |

---

## How Files Share Code

Every file (except `Core.lua`, which initializes it) starts with:

`local addonName, ns = ...`

`ns` is the shared table WoW passes to every file listed in `Amelie.toc`.

* **Functions, tables, and constants** used by other files are exported right after they are defined (`ns.Name = Name`) and imported at the top of the files that need them (`local Name = ns.Name`). The import block sits under the `-- Shared from earlier files` comment.
* **Values that get reassigned** (for example `uiUnlocked`, `keybindMode`, `selectedBarID`, `posPanel`, `buffPreviewMode`, `castbarTestMode`, `targetCastbarTestMode`, `unitFrameTestMode`, `partyFrameTestMode`, `raidFrameTestMode`, `dmTestMode`, `activeCratePinZone`) cannot be copied into a local, so every file reads and writes them as `ns.Name`. Each file lists the ones it touches in a comment under its imports.
* **Globals** (`AmelieDB`, slash command tables, `Amelie_*` functions) work across files as before.

## Default Profile & Adding or Moving Code

1. **Single-Source Default Profile (`ProfileShare.lua`):** Fresh installs with no `AmelieDB` automatically import `ns.DEFAULT_AMELIE_PROFILE` (`!AMELIE1!...`) on `ADDON_LOADED`, and clicking **Reset Pos** in `/ui` restores coordinates directly from that string—so individual bar/viewer modules only need `{ "CENTER", "UIParent", "CENTER", 0, 0 }` fallbacks.
2. Put new code in the file that matches its feature.
3. If another file needs it, export it with `ns.Name = Name` and add `local Name = ns.Name` to the consumer (the consumer must be listed **after** the file that defines it in `Amelie.toc`).
4. If it is reassigned later, store it only as `ns.Name` and use `ns.Name` everywhere.
5. Each file has its own limit of 200 local variables, so adding a new file is cheap if one gets crowded—just register it in `Amelie.toc` in the proper load order.

## Notes

* `Core.lua` contains the main header comment from the original single-file addon.
* The `Media` folder (sounds, textures) stays in the addon folder with unchanged paths.
* Code from the former nameplate-to-options and War Crate sections retains its original indentation from the single-file split.
