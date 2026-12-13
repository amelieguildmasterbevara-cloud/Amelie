# Amelie — Official 1.0 Release

![Amelie UI Preview](Amelie.jpg)

**Midnight 12.1.7+ Compatible**

A high-FPS foundational UI overhaul featuring custom faded-glass unit frames, party & raid frames, a lightweight damage-only meter, clean rimless minimap, matching player & target castbars, enhanced action bars, nameplates, and War Crate tracking without heavy replacement bloat.

> **Installation (GitHub):** Download the ZIP (`Code -> Download ZIP`), extract it into `World of Warcraft\_retail_\Interface\AddOns\`, and rename the folder from `Amelie-main` to **`Amelie`**.  
> **Important Note:** You will need to redo your keybinds after installing this release (once set via `/kb`, keybinds automatically sync account-wide across all characters and specs).

---

## Faded-Glass Unit Frames, Raid Frames, Damage Meter & Minimap (`/ui`, `/frames` & `/dmtoggle`)

Midnight 12.0+ secret-safe custom modules styled to match your castbars—toggleable anytime in **`/frames`** or **`/dmtoggle`** and movable/resizable in **`/ui`**.

* **Faded-Glass Player & Target Unit Frames (`Player` / `Target` in `/ui`):** Sleek translucent dark-glass health bars with crisp white names, abbreviated numeric health readouts, a warm **beech** power/resource strip, Energy-Deflector absorb shields, and live **Test Unit Frames** preview mode.
* **Glowing Round Class Orbs:** Centered glowing round resource orbs underneath the Player frame for Windwalker Chi, Combo Points, Holy Power, Soul Shards, Arcane Charges, Essence, and Runes.
* **Faded-Glass Party & Raid Frames (`Raid` in `/ui`):** Compact group & raid grid (up to 40 players) built in the same faded-glass style without bottom resource bars, complete with Energy-Deflector absorb shields, a toggleable **Class-Colored Health Bars** option, and a **Test Raid + Debuffs** preview button.
* **Dispellable Debuffs Only Filter (`/frames` & `/ui`):** Automatically detects your current class and spec dispel capabilities (Magic, Poison, Curse, Disease) with a toggleable filter to display only debuffs you can cleanse.
* **Faded-Glass Damage-Only Meter (`/dmtoggle` & `DPS` in `/ui`):** Zero-bloat single-window damage meter with clean class-colored bars (no DPS number clutter), **`M`** header toggle between **Current** and **Overall**, **`R`** reset button, automatic session reset on reload/login, and smart pinning so your own row is always visible regardless of raid rank.
* **Clean Rimless Minimap (`Map` in `/ui`):** Strips away Blizzard's bulky bronze ring and coordinate clutter while keeping your zone header, clock, mail, calendar, and tracking intact—framed by unified crisp white **N / E / S / W** compass indicators and a 1-pixel mover in **`/ui`**.

---

## Action Bars, Castbars & Cooldown Manager

Customizable action bars, matched faded-glass Player & Target castbars, and cooldown tracking with built-in QoL features.

* **Modular & Minimalist Layout:** Configure your setup from **1 button up to 15+ buttons** (or expand across all 6 bars)—pair a stripped-down core bar with Blizzard's 1:1 matched Cooldown Manager, flip Bar 5 horizontally, or hide extra bars completely.
* **Custom 5-Row Action Bar Stack (60 Buttons):** Full drag-and-drop, stance/form paging (Druid, Rogue, Warrior, Priest), range red tinting, out-of-mana blue tinting, and spell proc / execute glow overlays.
* **Matching Faded-Glass Player & Target Castbars (`Castbar` / `Tgt Cast` in `/ui`):** Sleek translucent dark-glass castbars with crisp 1px borders, dedicated left spell icons, live remaining cast timers, non-interruptible indicator on Target casts, channel tick markers, latency safe-zone, and queue window line—each independently movable and resizable (Width, Height, and live Test Cast preview) inside **`/ui`**.
* **Essential, Utility & Buff Cooldown Manager (Ess CD / Util CD / Buff CD):** Independent scale, padding, and 1–4 row controls, Bar 5 Horizontal Orientation (Flip 90°), automatic attachment to Bar 1 with mathematical scaling, and live Buff Test Mode (Test 4 / Test 5) inside **`/ui`**.
* **Clean Numeric Keybind Labels, Account-Wide Sync & 2-Row Bar Editor (`/ui`):** Crisp, readable keybind formatting (mouse buttons, scroll wheel & modifiers) with per-bar scale, padding, rows, and hover-fade controls—automatically enforces account-wide keybinds across characters and spec swaps, and hides the green "equipped item" border square on action bar buttons.
* **Pet Battle, Possess & Vehicle Mirroring:** Automatically hides action bars and Micro Menu during Pet Battles, mirroring Bar 4 (1–6) keybinds to Pet Battle, Possess/Mind Control, and Vehicle actions.
* **Movable Blizzard Micro-Frames & Stance Bar (`/ui`):** Unlock, drag, and save positions (or hide completely) for Micro Menu, Stance / Form Bar, Bag Bar, Pet Bar, and Queue Eye across your account.

---

## Performance & Anti-Stutter (`/op`)

* **Not Just Potato Mode — Real Fast FPS:** Lightweight, coalesced event architecture built to run smoother than default without heavy frame bloat or mid-combo button spikes.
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

## Nameplate Enhancements (`/frames`)

* **Clean Numeric Health Readouts (`/frames`):** Toggle crisp, secret-safe health numbers on Player, Target, and enemy/neutral nameplates using Blizzard's native nameplate font.
* **Hide Friendly NPC, Mount Vendor & Pet Names (`/frames`):** Optional toggle to declutter cities and hubs by hiding floating names on friendly NPCs, Mammoth/Brutosaur mount vendors, and pets.
* **Hide Enemy Pet & Minion Nameplates (`/frames`):** Optional toggle to hide cluttered enemy pet, guardian, and minion nameplates in Battlegrounds and large AoE pulls while keeping your target, focus, and mouseover visible.
* **Target & Mouseover Highlights (`/frames`):** Instant 0ms cyan-blue target glow & chevrons (`> <`) plus toggleable mouseover outline.
* **Live Execute Highlight (`/frames`):** Syncs nameplate highlights to execute spell procs (Shadow Word: Death, Execute, Kill Shot, Hammer of Wrath, Touch of Death, etc.).
* **Quests & Shields (`/frames`):** Clear quest objective (`!`), Rare/RareElite markers, toggleable electric cyan-jade Energy-Deflector absorb shield overlays (on unit, raid & nameplate frames), and larger nameplate buffs.

---

## Chat & Tooltip Utilities

* **Copyable Chat, URLs & Arrow Recall (`/copychat` / `/cc`):** Clickable chat URLs that open **`/copychat`** pre-highlighted for Ctrl + C (or Shift + Click any chat tab), Shift + Left-Click player names in chat for instant group invites, and press **Up / Down Arrow** in an empty chat box to recall your last 50 messages and commands without holding Alt (saved across reloads).
* **Tooltips:** Spell & Quest IDs displayed directly on tooltips.

---

## Slash Commands

* **`/options`, `/option`, `/op`, `/cmab`** — Open the Amelie faded-glass options panel.
* **`/frames`** — Open the Unit Frames, Raid Frames, Dispellable Debuffs filter, Raid class colors, health numbers, absorb shields, highlights, and friendly/enemy pet clutter settings.
* **`/wc`** or **`/warcrate`** — Toggle the Midnight War Supply Crate rotation tracker window (also toggleable inside **`/options`**).
* **`/ui`** — Unlock & drag action bars, Player & Target Castbars, Player/Target Unit Frames, Raid Frames, Minimap, Damage Meter, Stance/Pet/Bag/Menu bars & LFG Eye; fine-tune bar width/height, button scale, padding, rows & test modes.
* **`/kb`** — Toggle hover keybind mode (supports mousewheel & modifiers, synced account-wide).
* **`/dmtoggle`** — Toggle the Faded-Glass Damage Meter (Shift: Bars 2–4 | Ctrl: PvP Tab Target | Alt: Quest Tracker).
* **`/copychat`** or **`/cc`** — Open clean copyable chat log (or Shift + Click any chat tab).
* **Up / Down Arrow (in Chat Box)** — Recall your last 50 sent messages and slash commands without holding Alt (persistent across reloads).
* **`/specswap`** — Cycle specialization, talent loadout & equipment set (toggles between your first 2 specs by default; hold **Ctrl** to toggle matching talent loadouts & equipment sets with the same name, **Shift** for 3rd, or **Alt** for 4th — e.g., `DRUID:1-2/3/4`).
  * **Example:** `/specswap MONK:2-3/1 Druid:2-3/1/4` (Shift + Alt click to swap directly, Ctrl + `/specswap` to sync equipment and talents).
* **`/rl`** — Reload the UI. *Pair with **[!AmelieBugGrabber](https://github.com)** for clean, zero-bloat bug catching (with layered Arcane alert sound & `/amelie crates` sighting logger)—and the Jurassic Park sound works!*

