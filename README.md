# Amelie — Official 1.0 Release

<p align="center">
  <img src="https://github.com/amelieguildmasterbevara-cloud/Amelie/blob/main/UI.jpg?raw=1" alt="Amelie UI" width="900" />
</p>

**Midnight 12.1.7+ Compatible**

A high-FPS foundational UI overhaul featuring custom faded-glass unit frames, independent party & raid frames, a lightweight damage-only meter, clean rimless minimap, matching player & target castbars, enhanced action bars, nameplates, profile export/import sharing, and War Crate tracking without heavy replacement bloat.

> **Installation (GitHub):** Download the ZIP (`Code -> Download ZIP`), extract it into `World of Warcraft\_retail_\Interface\AddOns\`, and rename the folder from `Amelie-main` to **`Amelie`**.  
> **Important Note:** You will need to redo your keybinds after installing this release (once set via `/kb`, keybinds automatically sync account-wide across all characters and specs).

***

## Faded-Glass Unit Frames, Independent Party & Raid Frames, Damage Meter & Minimap (`/ui`, `/frames` & `/dmtoggle`)

Midnight 12.0+ secret-safe custom modules styled to match your castbars—toggleable anytime in **`/frames`** or **`/dmtoggle`** and independently movable/resizable in **`/ui`**.

*   **Faded-Glass all Frames (`in` `/ui`):** Sleek translucent dark-glass health bars with crisp white names, abbreviated numeric health readouts, a warm **beech** power/resource strip on Player (and a clean full-height health bar on Target), Energy-Deflector absorb shields, and live **Test Unit Frames** preview mode.
*   **Glowing Round Class Orbs:** Centered glowing round resource orbs underneath the Player frame for Windwalker Chi, Combo Points, Holy Power, Soul Shards, Arcane Charges, Essence, and Runes. And rogues supercharged combo points.
*   **Independent Faded-Glass Party & Raid Frames (`Party` & `Raid` in `/ui`):** Separate, independently movable and resizable 5-man Party Frames (`Party`) and 40-man Raid Frames (`Raid`) built in the same compact faded-glass style without bottom resource bars, complete with Energy-Deflector absorb shields, toggleable **Class-Colored Health Bars** in **`/frames`**, and live **Test Party + Debuffs** / **Test Raid + Debuffs** previews.
*   **Shared Dispellable Debuffs Only Filter (`/frames` & `/ui`):** Automatically detects your current class and spec dispel capabilities (Magic, Poison, Curse, Disease) with a unified toggleable filter that applies across both Party and Raid frames simultaneously.
*   **Faded-Glass Damage-Only Meter (`/dmtoggle` & `DPS` in `/ui`):** Zero-bloat single-window damage meter with clean class-colored bars (no DPS number clutter), **`M`** header toggle between **Current** and **Overall**, **`R`** reset button, automatic session reset on reload/login, and smart pinning so your own row is always visible regardless of raid rank.
*   **Clean Rimless Minimap (`Map` in `/ui`):** Strips away Blizzard's bulky bronze ring and coordinate clutter while keeping your zone header, clock, mail, calendar, and tracking intact—framed by unified crisp white **N / E / S / W** compass indicators and a 1-pixel mover in **`/ui`**.
*   **One-Click Profile Export / Import (`/ui`):** Share your layout between characters, accounts, or other players using lightweight `!AMELIE1!` profile strings (automatically excludes personal chat history and graphics CVar backups).

***

## Action Bars, Castbars & Cooldown Manager

Customizable action bars, matched faded-glass Player & Target castbars, and cooldown tracking with built-in QoL features.

*   **Modular & Minimalist Layout:** Configure your setup from **1 button up to 15+ buttons** (or expand across all 6 bars)—pair a stripped-down core bar with Blizzard's 1:1 matched Cooldown Manager, flip Bar 5 horizontally, or hide extra bars completely.
*   **Custom 5-Row Action Bar Stack (60 Buttons):** Full drag-and-drop, stance/form paging (Druid, Rogue, Warrior, Priest), range red tinting, out-of-mana blue tinting, and spell proc / execute glow overlays.
*   **Matching Faded-Glass Player & Target Castbars (`Castbar` / `Tgt Cast` in `/ui`):** Sleek translucent dark-glass castbars with crisp 1px borders, dedicated left spell icons, live remaining cast timers, non-interruptible indicator on Target casts, channel tick markers, latency safe-zone, and queue window line—each independently movable and resizable (Width, Height, and live Test Cast preview) inside **`/ui`**.
*   **Essential, Utility & Buff Cooldown Manager (Ess CD / Util CD / Buff CD):** Clean borderless icons with independent scale, padding, and 1–4 row controls, Bar 5 Horizontal Orientation (Flip 90°), automatic attachment to Bar 1 with mathematical scaling, and live Buff Test Mode (Test 4 / Test 5) inside **`/ui`**.
*   **Clean Numeric Keybind Labels, Account-Wide Sync & 2-Row Bar Editor (`/ui`):** Crisp, readable keybind formatting (mouse buttons, scroll wheel & modifiers) with per-bar scale, padding, rows, and hover-fade controls—automatically enforces account-wide keybinds across characters and spec swaps, and hides the green "equipped item" border square on action bar buttons.
*   **Pet Battle, Possess & Vehicle Mirroring:** Automatically hides action bars and Micro Menu during Pet Battles, mirroring Bar 4 (1–6) keybinds to Pet Battle, Possess/Mind Control, and Vehicle actions.

***

## Performance & Anti-Stutter (`/op`)

*   **Not Just Potato Mode — Real Fast FPS:** Lightweight, coalesced event architecture built to run smoother than default without heavy frame bloat or mid-combo button spikes.
*   **Potato / Anti-Stutter Mode:** One-click frame-pacing & low-audio preset (28 sound channels, small audio cache, Bilinear resample & texture filtering, multithreaded rendering enabled, V-Sync off, View Distance 3/10 & Projected Textures kept on for Mythic+ mechanics). Automatically snapshots your exact personal settings and restores them when unchecked.
*   **Draggable FPS & World Latency Readout:** Clean on-screen performance counter (Shift + Drag to move, toggleable in **`/op`**).

***

## Quality-of-Life & Dungeon/PvP Automation

*   **Midnight War Crate Rotation Tracker (`/wc` / `/warcrate`):** Auto-sorting faded-glass tracker for **The Coiled Isle, Slayer's Rise, Voidstorm, Eversong Woods, Zul'Aman, and Harandar** with shard-offset rotation prediction, flight-vector landing pins, group timer sync, Shift + Left-Click / drag-and-drop shard swapping, and one-click raid rally map pins.
*   **Target, Player & Nameplates Unit Health Numbers & Spell ID on tooltip (/frames):** Toggleable
*   **Mute Error Speech & Hide Combat Error Text (`/op`):** Optional toggle to silence error voice lines (_"That ability is not ready yet"_) and suppress red top-center error text spam during combat while keeping out-of-combat alerts intact.
*   **Auto-Accept Friend/Guild Invites & Trades (`/op`):** Automatically accepts party invites from Battle.net friends, character friends, and guild members, plus safe auto-accept for trades initiated by party/raid members, friends, or guildmates.
*   **Disable Greyscale Ghost Screen Effect (`/op`):** Optional toggle to remove the washed-out greyscale death screen filter while running back as a ghost.
*   **PvP Tab-Target Toggle (`/dmtoggle`):** Ctrl + Click **`/dmtoggle`** to quickly switch between PvP player-only tab targeting and standard PvE tab targeting.
*   **Auto-Accept Dungeon "Tag Along" Re-Queue (`/op`):** Optional toggle to automatically accept group dungeon re-queues when chain-running dungeons.
*   **Smart Vendor & Gold Tools:** Auto-repair (Guild Bank or personal gold), auto-sell grey junk, and Ctrl + Right-Click items to queue them up for selling.
*   **Quest & Cinematic Streamlining:** Auto-skip NPC gossip, optional auto-accept for quests (hold Shift at an NPC to pause once), and auto-skip cinematics & movies.
*   **Group & PvP Ready Utilities:** Auto-accept summons, combat rez, BG spirit release, ready checks, and role checks—plus instant item delete confirmation and faster auto-loot.
*   **Clutter Removal & Tuning:** Hides Talking Heads visual frame, Quick Join button, blinking chat tabs, Raid Frame Manager tab, and XP/Reputation bars, with a smooth cursor ring (combat opacity), clean "LEFT COMBAT" alert, and out-of-the-box PvP & camera tuning.

***

## Nameplate Enhancements (`/frames`)

*   **Faded-All Frames (in `/ui`):** Sleek translucent dark-glass health bars with crisp white names, abbreviated numeric health readouts, smart spec-aware bottom resource bar on Player (showing live **Green / Yellow / Red Stagger** on Brewmaster Monk, **Insanity / Astral Power / Maelstrom** on Shadow, Balance, and Elemental, and a warm **beech** resource strip on other specs—with a clean full-height health bar on Target), Energy-Deflector absorb shields, and live **Test Unit Frames** preview mode.
*   **Hide Pet Bar & Guardian Icons (`/op`):** Optional toggle to hide both the Pet Action Bar and temporary guardian/totem frames (such as Brewmaster's Niuzao) without combat taint.
*   **Clean Numeric Health Readouts (`/frames`):** Toggle crisp, secret-safe health numbers on Player, Target, and enemy/neutral nameplates using Blizzard's native nameplate font.
*   **Hide Friendly NPC, Mount Vendor & Pet Names (`/frames`):** Optional toggle to declutter cities and hubs by hiding floating names on friendly NPCs, Mammoth/Brutosaur mount vendors, and pets.
*   **Hide Enemy Pet & Minion Nameplates (`/frames`):** Optional toggle to hide cluttered enemy pet, guardian, and minion nameplates in Battlegrounds and large AoE pulls while keeping your target, focus, and mouseover visible.
*   **Target & Mouseover Highlights (`/frames`):** Instant 0ms cyan-blue target glow & chevrons (`> <`) plus toggleable mouseover outline.
*   **Live Execute Highlight (`/frames`):** Syncs nameplate highlights to execute spell procs (Shadow Word: Death, Execute, Kill Shot, Hammer of Wrath, Touch of Death, etc.).
*   **Quests & Shields (`/frames`):** Clear quest objective (`!`), Rare/RareElite markers, toggleable electric cyan-jade Energy-Deflector absorb shield overlays (on unit, party/raid & nameplate frames), and larger nameplate buffs.

***

## Chat & Tooltip Utilities

*   **Copyable Chat, URLs & Arrow Recall (`/copychat` / `/cc`):** Clickable chat URLs that open **`/copychat`** pre-highlighted for Ctrl + C (or Shift + Click any chat tab), Shift + Left-Click player names in chat for instant group invites, and press **Up / Down Arrow** in an empty chat box to recall your last 50 messages and commands without holding Alt (saved across reloads).
*   **Tooltips:** Spell & Quest IDs displayed directly on tooltips.

***

## Slash Commands

*   **`/options`, `/option`, `/op`, `/cmab`** — Open the Amelie faded-glass options panel.
*   **`/frames`** — Open the Unit Frames, Party & Raid Frames, Dispellable Debuffs filter, Party/Raid class colors, health numbers, absorb shields, highlights, and friendly/enemy pet clutter settings.
*   **`/wc`** or **`/warcrate`** — Toggle the Midnight War Supply Crate rotation tracker window (also toggleable inside **`/options`**).
*   **`/ui`** — Unlock & drag action bars, Frames & Castbars; fine-tune bar width/height, button scale, padding, rows, test modes & **Export / Import** profile strings.
*   **`/kb`** — Toggle hover keybind mode (supports mousewheel & modifiers, synced account-wide).
*   **`/dmtoggle`** — Toggle the Faded-Glass Damage Meter (Shift: Bars 2–4 | Ctrl: PvP Tab Target | Alt: Quest Tracker).
*   **`/copychat`** or **`/cc`** — Open clean copyable chat log (or Shift + Click any chat tab).
*   **Up / Down Arrow (in Chat Box)** — Recall your last 50 sent messages and slash commands without holding Alt (persistent across reloads).
*   **`/specswap`** — Cycle specialization, talent loadout & equipment set (toggles between your first 2 specs by default; hold **Ctrl** to toggle matching talent loadouts & equipment sets with the same name, **Shift** for 3rd, or **Alt** for 4th — e.g., `DRUID:1-2/3/4`).
    *   **Example:** `/specswap MONK:2-3/1 Druid:2-3/1/4` (Shift + Alt click to swap directly, Ctrl + `/specswap` to sync equipment and talents).
*   **`/gg`** — Leaves the arena but you still see the scoreboard.
*   **`/rl`** — Reload the UI. _Pair with **[!AmelieBugGrabber](https://github.com/amelieguildmasterbevara-cloud/AmelieBugGrabber)** for clean, zero-bloat bug catching (with layered Arcane alert sound & `/amelie crates` sighting logger)—and the Jurassic Park sound works!_

***

## Author's Default Layout String (`/ui` -> `Export / Import`)

Want to start with the exact layout shown in the preview? Open **`/ui`**, click **`Export / Import`**, paste the string below, and click **`Import & Reload`**:

```
!AMELIE1!arenaCellHeight=n:42;arenaCellWidth=n:135;autoAcceptSocial=b:1;autoGroupUtils=b:1;autoQuestGossip=b:1;autoSkipCinematics=b:1;autoTagAlong=b:0;bar4SkyridingPaging=b:0;bar4StancePaging=b:0;bar5Horizontal=b:1;barHoverOnly.#6=b:1;barHoverOnly.menu=b:1;barPositions.#1.#1=n:-95;barPositions.#1.#2=n:-464;barPositions.#2.#1=n:-645;barPositions.#2.#2=n:510;barPositions.#3.#1=n:-646;barPositions.#3.#2=n:457;barPositions.#4.#1=n:-646;barPositions.#4.#2=n:404;barPositions.#5.#1=n:361;barPositions.#5.#2=n:-464;barPositions.#6.#1=n:857;barPositions.#6.#2=n:-82;barPositions.arenaframes.#1=n:831;barPositions.arenaframes.#2=n:115;barPositions.bags.#1=n:611;barPositions.bags.#2=n:513;barPositions.buffs.#1=n:247;barPositions.buffs.#2=n:-389;barPositions.castbar.#1=n:-59;barPositions.castbar.#2=n:-404;barPositions.damagemeter.#1=n:850;barPositions.damagemeter.#2=n:472;barPositions.essential.#1=n:42;barPositions.essential.#2=n:-513;barPositions.friendlyarenaframes.#1=n:-818;barPositions.friendlyarenaframes.#2=n:58;barPositions.lfg.#1=n:941;barPositions.lfg.#2=n:-451;barPositions.menu.#1=n:506;barPositions.menu.#2=n:518;barPositions.minimap.#1=n:831;barPositions.minimap.#2=n:-345;barPositions.partyframes.#1=n:-854;barPositions.partyframes.#2=n:94;barPositions.pet.#1=n:-36;barPositions.pet.#2=n:-367;barPositions.playerframe.#1=n:-308;barPositions.playerframe.#2=n:-166;barPositions.raidframes.#1=n:-679;barPositions.raidframes.#2=n:122;barPositions.stance.#1=n:-180;barPositions.stance.#2=n:-365;barPositions.targetcastbar.#1=n:272;barPositions.targetcastbar.#2=n:-200;barPositions.targetframe.#1=n:272;barPositions.targetframe.#2=n:-166;barPositions.utility.#1=n:-48;barPositions.utility.#2=n:-291;buffDefaultPos=b:0;buffViewerIconZoom=n:98;buffViewerPadding=n:0;buffViewerScale=n:155;castbarHeight=n:24;castbarWidth=n:195;cdViewerCapStyle=s:CUSTOM_GRYPHON;cdViewerEndCaps=b:0;cdViewerPadding=n:-2;cdViewerRows=n:1;centerBuffGrowth=b:1;disableGhostScreenEffect=b:1;essViewerIconZoom=n:100;essViewerScale=n:95;friendlyArenaCellHeight=n:42;friendlyArenaCellWidth=n:135;hideBagBar=b:1;hideButtonBG=b:1;hideCombatErrorText=b:1;hideDamageMeter=b:0;hideEnemyPetNames=b:1;hideExecuteGlow=b:1;hideFPSDisplay=b:1;hideFriendlyNPCNames=b:1;hideMouseoverGlow=b:1;hidePetBar=b:1;hideQuestTracker=b:1;hideStanceBar=b:1;hideToggleBars=b:1;hideTooltipIDs=b:0;iconPadding=n:-2;iconScalePercent=n:95;invertBuffGrowth=b:0;muteErrorSpeech=b:1;partyCellHeight=n:42;partyCellWidth=n:135;playerFrameHeight=n:38;playerFrameWidth=n:155;potatoMode=b:1;raidClassColor=b:1;raidDispellableOnly=b:1;revealWorldMap=b:1;showUnitFrameHealth=b:1;suppressErrorsAll=b:1;tabPlayerOnly=b:0;targetCastbarHeight=n:24;targetCastbarWidth=n:120;targetFrameHeight=n:38;targetFrameWidth=n:155;thankBuffWhisper=b:0
```
