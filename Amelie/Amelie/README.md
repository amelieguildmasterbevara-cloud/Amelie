# Amelie - file layout

The original single `Amelie.lua` (7,198 lines) was split into 28 smaller files.
Load order is defined in `Amelie.toc` and **must not be reordered**: later files import
functions and values exported by earlier ones.

|#|File|Contents|Original lines|Lines now|
|-|-|-|-|-|
|1|`Core.lua`|Namespace, saved-variable defaults and Midnight spec API helpers|1-71|74|
|2|`Vendor.lua`|Auto-repair, auto-sell, session-marked sell items, instant delete confirmation|72-208|143|
|3|`MiscUI.lua`|Boss/loot toast suppression and draggable FPS \& latency display|209-253|49|
|4|`DmToggle.lua`|/dmtoggle - Damage Meter, Bars, Cooldown Manager and Quest tracker toggles|254-410|163|
|5|`SpecSwap.lua`|/specswap - specialization, talent loadout and equipment set switcher|411-819|419|
|6|`LoginCVars.lua`|Login CVars, saved UI visibility restore, DynamicCam tweaks and /rl|820-869|58|
|7|`ActionBarsCore.lua`|Action bar config, shared helpers, button skinning, resize, hotkey text, drag/fade handlers|870-1353|517|
|8|`MicroBars.lua`|Bag/Menu/Pet bar visibility and movers, Extra Action Button and LFG anchors|1354-1689|358|
|9|`CooldownViewer.lua`|Cooldown viewer scale/padding/rows, end-caps, buff test preview and viewer movers|1690-2145|477|
|10|`UIWidgets.lua`|Shared blue panel button widgets used by /ui, /kb, options and War Crate window|2146-2216|76|
|11|`PositionPanel.lua`|/ui position panel (CreatePositionPanel)|2217-2969|787|
|12|`BarBuilder.lua`|Bar 4 page driver, button cooldown safety and CreateAmelieBar|2970-3307|357|
|13|`Keybinds.lua`|Hover keybind system (/kb) for keyboard, mouse buttons and mouse wheel|3308-3546|258|
|14|`BarsInit.lua`|/ui and /kb slash commands, bar initialization, pet battle handling, secure Bar 4 binder|3547-3763|235|
|15|`Automation.lua`|Cinematics, quests/gossip and group utilities (summon, rez, ready/role checks)|3764-4018|258|
|16|`ChatLoot.lua`|Faster auto-loot and copy chat window (/copychat, /cc)|4019-4125|112|
|17|`CombatBanner.lua`|Combat leave banner ("You can drink now!")|4126-4176|54|
|18|`Absorbs.lua`|Absorb shields, nameplate aura scale and combat cursor ring|4177-4437|265|
|19|`BagIndicator.lua`|Auto-sell bag slot indicator, hide talking heads/quick join/status bar, anchors|4438-4697|268|
|20|`Castbar.lua`|Player castbar channel ticks and latency safe zone|4698-4897|204|
|21|`Nameplates.lua`|Nameplate enhancements: target/mouseover, execute, totems, quest/rare markers|4898-5165|276|
|22|`ChatLinks.lua`|Clickable chat URLs, spell/quest IDs on tooltips, shift-click invite|5166-5235|76|
|23|`AutoThank.lua`|Auto-thank for outside buffs|5236-5328|97|
|24|`Options.lua`|/pq options panel (faded glass) and potato/anti-stutter presets|5329-5699|378|
|25|`WarCrateCore.lua`|War Supply Crate tracker: zones, DB, map pins, shard detection, drop coordinates|5700-6000|316|
|26|`WarCrateEvents.lua`|War Supply Crate tracker: announce/broadcast, shard calibration, minimap vignette scanner, events|6001-6490|510|
|27|`WarCrateUI.lua`|War Supply Crate tracker: countdown state, tracker window, refresh, slash commands|6491-7117|646|
|28|`ChatHistory.lua`|Up/Down arrow chat history recall|7118-7199|86|
|29|`Frames.lua`|`/frames` faded-glass panel: numeric health readouts, friendly NPC/vendor/pet name clutter toggle, glowing absorb shield toggle, and target/mouseover/execute nameplate highlights | 7200-7425 | ~225 |
|30|`maps.lua`|Reveal unexplored World Map areas toggle (`AmelieDB.revealWorldMap`) in `/options`|7426-7535|~110|

## How files share code

Every file (except `Core.lua`, which already has it) starts with:

```lua
local addonName, ns = ...
```

`ns` is the table WoW passes to every file listed in the `.toc`.

* **Functions, tables and constants** used by other files are exported right after they are defined
(`ns.Name = Name`) and imported at the top of the files that need them (`local Name = ns.Name`).
The import block sits under the `-- Shared from earlier files` comment.
* **Values that get reassigned** (for example `uiUnlocked`, `keybindMode`, `selectedBarID`, `posPanel`,
`buffTestCount`, `activeCratePinZone`) cannot be copied into a local, so every file reads and writes them
as `ns.Name`. Each file lists the ones it touches in a comment under its imports.
* **Globals** (`AmelieDB`, slash command tables, `Amelie\\\_\\\*` functions) are unchanged and
work across files as before.

## Adding or moving code

1. Put new code in the file that matches its feature.
2. If another file needs it, export it with `ns.Name = Name` and add `local Name = ns.Name` to the consumer
(the consumer must be listed **after** the file that defines it in the `.toc`).
3. If it is reassigned later, store it only as `ns.Name` and use `ns.Name` everywhere.
4. Each file has its own limit of 200 local variables, so a new file is cheap if one gets crowded. Add it
to the `.toc` in the right position.

## Notes

* `Core.lua` still contains the long description comment from the top of the original file.
* The `Media` folder (end caps, sounds) stays in the addon folder as before; paths are unchanged.
* Code from the former nameplate-to-options and War Crate sections is still indented four spaces because
it used to sit inside a wrapper function.





## HTML Descriptions
--------------------------------------------------------------------------------------------------------------------------------------------------
1.

<div style="color:#3598db">
  <h1>Amelie — Official 1.0 Release</h1>
  <p><strong>Midnight 12.1.7+ Compatible</strong></p>
  <p>A high-FPS foundational UI overhaul that enhances Blizzard's native frames, bars, nameplates, and War Crate tracking without heavy replacement bloat.</p>
  <blockquote>
    <p><strong>Important Note:</strong> You will need to redo your keybinds after installing this release.</p>
  </blockquote>
  <hr>
  <h2>Action Bars &amp; Cooldown Manager</h2>
  <p>Customizable action bars and cooldown tracking with built-in QoL features.</p>
  <ul>
    <li><strong>Modular &amp; Minimalist Layout:</strong> Configure your setup from <strong>1 button up to 15+ buttons</strong> (or expand across all 6 bars)—pair a stripped-down core bar with Blizzard's 1:1 matched Cooldown Manager, flip Bar 5 horizontally, or hide extra bars completely.</li>
    <li><strong>Custom 5-Row Action Bar Stack (60 Buttons):</strong> Full drag-and-drop, stance/form paging (Druid, Rogue, Warrior, Priest), range red tinting, out-of-mana blue tinting, and spell proc / execute glow overlays.</li>
    <li><strong>Essential, Utility &amp; Buff Cooldown Manager (Ess CD / Util CD / Buff CD):</strong> Independent scale, padding, and 1–4 row controls, Bar 5 Horizontal Orientation (Flip 90°), automatic attachment to Bar 1 with mathematical scaling, and live Buff Test Mode (Test 4 / Test 5) inside <strong>/ui</strong>.</li>
    <li><strong>Clean Numeric Keybind Labels &amp; Bar Editor (/ui):</strong> Crisp, readable keybind formatting (mouse buttons, scroll wheel &amp; modifiers) with per-bar scale, padding, rows, and hover-fade controls—plus hides the green "equipped item" border square on action bar buttons.</li>
    <li><strong>Pet Battle, Possess &amp; Vehicle Mirroring:</strong> Automatically hides action bars and Micro Menu during Pet Battles, mirroring Bar 4 (1–6) keybinds to Pet Battle, Possess/Mind Control, and Vehicle actions.</li>
    <li><strong>Movable Blizzard Micro-Frames (/ui):</strong> Unlock, drag, and save positions for Micro Menu, Bag Bar, Pet Bar, and Queue Eye across your account.</li>
  </ul>
  <hr>
  <h2>Performance &amp; Anti-Stutter (/op)</h2>
  <ul>
    <li><strong>Not Just Potato Mode — Real Fast FPS:</strong> Lightweight, throttled event architecture built to run smoother than default without heavy frame bloat.</li>
    <li><strong>Potato / Anti-Stutter Mode:</strong> One-click frame-pacing &amp; low-audio preset (28 sound channels, small audio cache, Bilinear resample &amp; texture filtering, multithreaded rendering enabled, V-Sync off, View Distance 3/10 &amp; Projected Textures kept on for Mythic+ mechanics). Automatically snapshots your exact personal settings and restores them when unchecked.</li>
    <li><strong>Draggable FPS &amp; World Latency Readout:</strong> Clean on-screen performance counter (Shift + Drag to move, toggleable in <strong>/op</strong>).</li>
  </ul>
  <hr>
  <h2>Quality-of-Life &amp; Dungeon/PvP Automation</h2>
  <ul>
    <li><strong>Midnight War Crate Rotation Tracker (/wc / /warcrate):</strong> Auto-sorting faded-glass tracker for <strong>The Coiled Isle, Slayer's Rise, Voidstorm, Eversong Woods, Zul'Aman, and Harandar</strong> with shard-offset rotation prediction, flight-vector landing pins, group timer sync, Shift + Left-Click / drag-and-drop shard swapping, and one-click raid rally map pins.</li>
    <li><strong>Disable Greyscale Ghost Screen Effect (/op):</strong> Optional toggle to remove the washed-out greyscale death screen filter while running back as a ghost.</li>
    <li><strong>PvP Tab-Target Toggle (/dmtoggle):</strong> Ctrl + Click <strong>/dmtoggle</strong> to quickly switch between PvP player-only tab targeting and standard PvE tab targeting.</li>
    <li><strong>Auto-Accept Dungeon "Tag Along" Re-Queue (/op):</strong> Optional toggle to automatically accept group dungeon re-queues when chain-running dungeons.</li>
    <li><strong>Smart Vendor &amp; Gold Tools:</strong> Auto-repair (Guild Bank or personal gold), auto-sell grey junk, and Ctrl + Right-Click items to queue them up for selling.</li>
    <li><strong>Quest &amp; Cinematic Streamlining:</strong> Auto-skip NPC gossip, optional auto-accept for quests (hold Shift at an NPC to pause once), and auto-skip cinematics &amp; movies.</li>
    <li><strong>Group &amp; PvP Ready Utilities:</strong> Auto-accept summons, combat rez, BG spirit release, ready checks, and role checks—plus instant item delete confirmation and faster auto-loot.</li>
    <li><strong>Clutter Removal &amp; Tuning:</strong> Hides Talking Heads, Quick Join button, blinking chat tabs, Raid Frame Manager tab, and XP/Reputation bars, with a smooth cursor ring (combat opacity), clean "LEFT COMBAT" alert, and out-of-the-box PvP &amp; camera tuning.</li>
  </ul>
  <hr>
  <h2>Nameplate &amp; Unit Frame Suite (/frames)</h2>
  <ul>
    <li><strong>Clean Numeric Health Readouts (/frames):</strong> Toggle crisp, secret-safe health numbers on Player, Target, and enemy/neutral nameplates using Blizzard's native nameplate font.</li>
    <li><strong>Hide Friendly NPC, Mount Vendor &amp; Pet Names (/frames):</strong> Optional toggle to declutter cities and hubs by hiding floating names on friendly NPCs, Mammoth/Brutosaur mount vendors, and pets.</li>
    <li><strong>Target &amp; Mouseover Highlights (/frames):</strong> Instant 0ms cyan-blue target glow &amp; chevrons (&gt; &lt;) plus toggleable mouseover outline.</li>
    <li><strong>Live Execute Highlight (/frames):</strong> Syncs nameplate highlights to execute spell procs (Shadow Word: Death, Execute, Kill Shot, Hammer of Wrath, Touch of Death, etc.).</li>
    <li><strong>Quests &amp; Shields (/frames):</strong> Clear quest objective (!), Rare/RareElite markers, toggleable electric cyan-jade absorb shield overlays (on unit, nameplate, party &amp; raid frames), and larger nameplate buffs.</li>
  </ul>
  <hr>
  <h2>Chat, Castbar &amp; Tooltip Utilities</h2>
  <ul>
    <li><strong>Copyable Chat, URLs &amp; Arrow Recall (/copychat / /cc):</strong> Clickable chat URLs that open <strong>/copychat</strong> pre-highlighted for Ctrl + C (or Shift + Click any chat tab), Shift + Left-Click player names in chat for instant group invites, and press <strong>Up / Down Arrow</strong> in an empty chat box to recall your last 50 messages and commands without holding Alt (saved across reloads).</li>
    <li><strong>Castbar &amp; Tooltips:</strong> Player castbar channel ticks &amp; latency safe-zone, plus Spell &amp; Quest IDs displayed on tooltips.</li>
  </ul>
  <hr>
  <h2>Slash Commands</h2>
  <ul>
    <li><strong>/options, /option, /op, /cmab</strong> — Open the Amelie faded-glass options panel.</li>
    <li><strong>/frames</strong> — Open the Unit Frames &amp; Nameplates health number, absorb shield, highlight, and vendor/NPC clutter settings.</li>
    <li><strong>/wc</strong> or <strong>/warcrate</strong> — Toggle the Midnight War Supply Crate rotation tracker window (also toggleable inside <strong>/options</strong>).</li>
    <li><strong>/ui</strong> — Unlock &amp; drag action bars, Pet/Bag/Menu bars &amp; LFG Eye; fine-tune bar width/height, button scale, padding &amp; rows.</li>
    <li><strong>/kb</strong> — Toggle hover keybind mode (supports mousewheel &amp; modifiers).</li>
    <li><strong>/dmtoggle</strong> — Toggle Damage Meter and Details! (Shift: Bars 2–4 | Ctrl: PvP Tab Target | Alt: Quest Tracker).</li>
    <li><strong>/copychat</strong> or <strong>/cc</strong> — Open clean copyable chat log (or Shift + Click any chat tab).</li>
    <li><strong>Up / Down Arrow (in Chat Box)</strong> — Recall your last 50 sent messages and slash commands without holding Alt (persistent across reloads).</li>
    <li><strong>/specswap</strong> — Cycle specialization, talent loadout &amp; equipment set (name equipment sets and talent loadouts the same; toggles between the first two).<br><strong>Example:</strong> <code>/specswap MONK:2-3/1 Druid:2-3/1/4</code> (Shift + Alt click to swap directly, Ctrl + /specswap to sync equipment and talents).</li>
    <li><strong>/rl</strong> — Reload the UI. <em>Pair with <strong>!AmelieBugGrabber</strong> on CurseForge for clean, zero-bloat bug catching!</em></li>
  </ul>
</div>

--------------------------------------------------------------------------------------------------------------------------------------------------
2.

# Amelie — Official 1.0 Release

**Midnight 12.1.7+ Compatible**

A high-FPS foundational UI overhaul that enhances Blizzard's native frames, bars, nameplates, and War Crate tracking without heavy replacement bloat.

> **Important Note:** You will need to redo your keybinds after installing this release.

---

## Action Bars & Cooldown Manager

Customizable action bars and cooldown tracking with built-in QoL features.

* **Modular & Minimalist Layout:** Configure your setup from **1 button up to 15+ buttons** (or expand across all 6 bars)—pair a stripped-down core bar with Blizzard's 1:1 matched Cooldown Manager, flip Bar 5 horizontally, or hide extra bars completely.
* **Custom 5-Row Action Bar Stack (60 Buttons):** Full drag-and-drop, stance/form paging (Druid, Rogue, Warrior, Priest), range red tinting, out-of-mana blue tinting, and spell proc / execute glow overlays.
* **Essential, Utility & Buff Cooldown Manager (Ess CD / Util CD / Buff CD):** Independent scale, padding, and 1–4 row controls, Bar 5 Horizontal Orientation (Flip 90°), automatic attachment to Bar 1 with mathematical scaling, and live Buff Test Mode (Test 4 / Test 5) inside **`/ui`**.
* **Clean Numeric Keybind Labels & Bar Editor (`/ui`):** Crisp, readable keybind formatting (mouse buttons, scroll wheel & modifiers) with per-bar scale, padding, rows, and hover-fade controls—plus hides the green "equipped item" border square on action bar buttons.
* **Pet Battle, Possess & Vehicle Mirroring:** Automatically hides action bars and Micro Menu during Pet Battles, mirroring Bar 4 (1–6) keybinds to Pet Battle, Possess/Mind Control, and Vehicle actions.
* **Movable Blizzard Micro-Frames & Stance Bar (`/ui`):** Unlock, drag, and save positions (or hide completely) for Micro Menu, Stance / Form Bar, Bag Bar, Pet Bar, and Queue Eye across your account.

---

## Performance & Anti-Stutter (`/op`)

* **Not Just Potato Mode — Real Fast FPS:** Lightweight, throttled event architecture built to run smoother than default without heavy frame bloat.
* **Potato / Anti-Stutter Mode:** One-click frame-pacing & low-audio preset (28 sound channels, small audio cache, Bilinear resample & texture filtering, multithreaded rendering enabled, V-Sync off, View Distance 3/10 & Projected Textures kept on for Mythic+ mechanics). Automatically snapshots your exact personal settings and restores them when unchecked.
* **Draggable FPS & World Latency Readout:** Clean on-screen performance counter (Shift + Drag to move, toggleable in **`/op`**).

---

## Quality-of-Life & Dungeon/PvP Automation

* **Midnight War Crate Rotation Tracker (`/wc` / `/warcrate`):** Auto-sorting faded-glass tracker for **The Coiled Isle, Slayer's Rise, Voidstorm, Eversong Woods, Zul'Aman, and Harandar** with shard-offset rotation prediction, flight-vector landing pins, group timer sync, Shift + Left-Click / drag-and-drop shard swapping, and one-click raid rally map pins.
* **Disable Greyscale Ghost Screen Effect (`/op`):** Optional toggle to remove the washed-out greyscale death screen filter while running back as a ghost.
* **PvP Tab-Target Toggle (`/dmtoggle`):** Ctrl + Click **`/dmtoggle`** to quickly switch between PvP player-only tab targeting and standard PvE tab targeting.
* **Auto-Accept Dungeon "Tag Along" Re-Queue (`/op`):** Optional toggle to automatically accept group dungeon re-queues when chain-running dungeons.
* **Smart Vendor & Gold Tools:** Auto-repair (Guild Bank or personal gold), auto-sell grey junk, and Ctrl + Right-Click items to queue them up for selling.
* **Quest & Cinematic Streamlining:** Auto-skip NPC gossip, optional auto-accept for quests (hold Shift at an NPC to pause once), and auto-skip cinematics & movies.
* **Group & PvP Ready Utilities:** Auto-accept summons, combat rez, BG spirit release, ready checks, and role checks—plus instant item delete confirmation and faster auto-loot.
* **Clutter Removal & Tuning:** Hides Talking Heads, Quick Join button, blinking chat tabs, Raid Frame Manager tab, and XP/Reputation bars, with a smooth cursor ring (combat opacity), clean "LEFT COMBAT" alert, and out-of-the-box PvP & camera tuning.

---

## Nameplate & Unit Frame Suite (`/frames`)

* **Clean Numeric Health Readouts (`/frames`):** Toggle crisp, secret-safe health numbers on Player, Target, and enemy/neutral nameplates using Blizzard's native nameplate font.
* **Hide Friendly NPC, Mount Vendor & Pet Names (`/frames`):** Optional toggle to declutter cities and hubs by hiding floating names on friendly NPCs, Mammoth/Brutosaur mount vendors, and pets.
* **Target & Mouseover Highlights (`/frames`):** Instant 0ms cyan-blue target glow & chevrons (`> <`) plus toggleable mouseover outline.
* **Live Execute Highlight (`/frames`):** Syncs nameplate highlights to execute spell procs (Shadow Word: Death, Execute, Kill Shot, Hammer of Wrath, Touch of Death, etc.).
* **Quests & Shields (`/frames`):** Clear quest objective (`!`), Rare/RareElite markers, toggleable electric cyan-jade absorb shield overlays (on unit, nameplate, party & raid frames), and larger nameplate buffs.

---

## Chat, Castbar & Tooltip Utilities

* **Copyable Chat, URLs & Arrow Recall (`/copychat` / `/cc`):** Clickable chat URLs that open **`/copychat`** pre-highlighted for Ctrl + C (or Shift + Click any chat tab), Shift + Left-Click player names in chat for instant group invites, and press **Up / Down Arrow** in an empty chat box to recall your last 50 messages and commands without holding Alt (saved across reloads).
* **Castbar & Tooltips:** Player castbar channel ticks & latency safe-zone, plus Spell & Quest IDs displayed on tooltips.

---

## Slash Commands

* **`/options`, `/option`, `/op`, `/cmab`** — Open the Amelie faded-glass options panel.
* **`/frames`** — Open the Unit Frames & Nameplates health number, absorb shield, highlight, and vendor/NPC clutter settings.
* **`/wc`** or **`/warcrate`** — Toggle the Midnight War Supply Crate rotation tracker window (also toggleable inside **`/options`**).
* **`/ui`** — Unlock & drag action bars, Stance/Pet/Bag/Menu bars & LFG Eye; fine-tune bar width/height, button scale, padding & rows.
* **`/kb`** — Toggle hover keybind mode (supports mousewheel & modifiers).
* **`/dmtoggle`** — Toggle Damage Meter and Details! (Shift: Bars 2–4 | Ctrl: PvP Tab Target | Alt: Quest Tracker).
* **`/copychat`** or **`/cc`** — Open clean copyable chat log (or Shift + Click any chat tab).
* **Up / Down Arrow (in Chat Box)** — Recall your last 50 sent messages and slash commands without holding Alt (persistent across reloads).
* **`/specswap`** — Cycle specialization, talent loadout & equipment set (name equipment sets and talent loadouts the same; toggles between the first two).
  * **Example:** `/specswap MONK:2-3/1 Druid:2-3/1/4` (Shift + Alt click to swap directly, Ctrl + `/specswap` to sync equipment and talents).
* **`/rl`** — Reload the UI. *Pair with **!AmelieBugGrabber** on CurseForge / Wago for clean, zero-bloat bug catching!*


Also note Jurassic park sound works.

