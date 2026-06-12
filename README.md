# WardUI

Arena PvP helper for **WotLK 3.3.5a (Warmane)**.  
Tracks critical **defensive buffs on your current enemy target** and displays them as
a colour-coded icon row directly above their nameplate — so you instantly know whether
to stop casting, save your cooldowns, or queue up a purge.

---

## Why it exists

You cast a spell into a warrior's **Spell Reflection** and kill yourself.  
You dump your burst into a paladin's **Divine Shield** and waste your entire window.  
You forget to purge **Power Word: Shield** and your kill target heals through everything.

WardUI puts a visible reminder on the nameplate the moment any of those go up.

---

## Features

### Four warning groups

Each tracked buff belongs to one group. Each group has its own border colour and configurable sound:

| Group | Border | Default sound | What it means |
|---|---|---|---|
| **Reflect** | Red | Alarm Clock | Spell will be reflected / absorbed — **stop casting** |
| **Immune** | Orange | Raid Warning | Target is fully immune — **save all cooldowns** |
| **Reduce** | Purple | Bell Toll | Major damage reduction active — **consider waiting** |
| **Purge** | Blue | Silent | High-value buff a Shaman or Mage should dispel |

### Nameplate icon row
- Up to **5 icons** displayed above the target's nameplate in the world.
- If the nameplate is off-screen, icons fall back to just below the **TargetFrame** unit portrait.
- Icons are sorted by priority: Reflect → Immune → Reduce → Purge.
- Cooldown swipe counts down remaining duration on each icon.
- Row hides automatically when no tracked buff is active or target is friendly.

### Sound alerts
Plays a sound the moment a critical buff is applied or refreshed (throttled to avoid spam).  
Each group has its own dropdown with a **Test** button. Set **Purge** to silent if you only
want visual feedback for dispel targets.

### Spell list
All tracked buffs are listed in `/wui` grouped by class. Per buff you can:
- **Enable / disable** tracking (checkbox).
- **Cycle the group** (Reflect → Immune → Reduce → Purge → Reflect) by clicking the group button.

---

## Install

1. Copy the **`wardui`** folder into your Warmane AddOns directory:
   ```
   <WoW>\Interface\AddOns\wardui
   ```
   The final path must be `...\Interface\AddOns\wardui\wardui.toc`.

2. **Fully close** the game client (new addons aren't detected by `/reload`).

3. At the character-select screen click **AddOns** (bottom-left):
   - Tick **WardUI**.
   - Tick **Load out of date AddOns**.

4. Log in. Chat prints: `[WardUI] loaded. Type /wui for options.`

---

## Slash commands

| Command | Effect |
|---|---|
| `/wui` | Open / close the options window |
| `/wui test` | Show 3 fake icons for 4 seconds to verify the addon is working |

---

## Options window (`/wui`)

### Icon Size
Slider from 20 to 60 px. Changes take effect immediately.

### Test Icons button
Same as `/wui test` — shows three fake icons (Reflect / Immune / Purge) for 4 seconds.

### Sounds
Four dropdowns, one per group, each with a **Test** button.  
Available sounds (all built into WotLK — no extra files needed):
- None, Alarm Clock, Raid Warning, PvP Flag, Bell Toll, Level Up, Murloc

### Buff list
Scrollable list of all tracked buffs, grouped by class.
- **Checkbox** — enable or disable tracking for that buff.
- **Group button** — cycles the buff through Reflect → Immune → Reduce → Purge.

---

## Tracked buffs

### Reflect — stop casting
| Class | Buff |
|---|---|
| Warrior | Spell Reflection |

### Immune — save cooldowns
| Class | Buff |
|---|---|
| Death Knight | Anti-Magic Shell |
| Hunter | Deterrence |
| Mage | Ice Block |
| Paladin | Divine Shield |
| Rogue | Cloak of Shadows |
| Warrior | Bladestorm *(immune to CC while spinning)* |

### Reduce — consider waiting
| Class | Buff |
|---|---|
| Death Knight | Icebound Fortitude |
| Druid | Barkskin |
| Druid | Survival Instincts |
| Paladin | Hand of Sacrifice |
| Priest | Dispersion *(90% damage reduction)* |
| Priest | Guardian Spirit *(prevents killing blow)* |
| Priest | Pain Suppression |
| Rogue | Evasion |
| Warrior | Last Stand |
| Warrior | Shield Wall |

### Purge — dispel priority (Shaman / Mage)
| Class | Buff |
|---|---|
| Druid | Lifebloom |
| Druid | Regrowth |
| Druid | Rejuvenation |
| Druid | Wild Growth |
| Priest | Power Word: Shield |
| Priest | Renew |
| Shaman | Earth Shield |
| Shaman | Riptide |

---

## Adding or editing buffs

Open `data.lua`. Each entry looks like:

```lua
{ name = "Shield Wall", group = "reduce", class = "Warrior" },
```

- `name` — must match the **exact English buff tooltip** on the Warmane client.
- `group` — starting group (`reflect`, `immune`, `reduce`, `purge`). Can be changed per-character in `/wui`.
- `class` — display only; used for grouping in the `/wui` buff list.

After editing `data.lua`, do a `/reload` in-game. New buffs appear in the list with
their default group; existing settings are preserved.

---

## Saved settings

All settings are stored in:
```
<WoW>\WTF\Account\<ACCOUNT>\SavedVariables\wardui.lua
```
Written on **logout or `/reload`** — not instantly.  
To **reset to defaults**: delete `wardui.lua` from that folder and log back in.

---

## Troubleshooting

**Icons don't appear on the nameplate**  
WotLK nameplate frames are detected by matching the enemy's name text. If the nameplate
isn't on-screen, icons automatically fall back to the TargetFrame unit portrait. Try
`/wui test` first to confirm icons render at all — if test works but live tracking
doesn't, check that the buff name in `data.lua` matches the in-game tooltip exactly.

**Icons appear on TargetFrame instead of the nameplate**  
Enable nameplates in-game (`V` key by default). The addon attaches to the nameplate only
while it's visible; when hidden it silently uses TargetFrame as a fallback.

**A buff isn't being caught**  
Hover the buff on the enemy's unit frame and read the exact tooltip title. If it differs
from the name in `data.lua`, edit that one string and `/reload`.

**Test works but real buffs aren't detected**  
Make sure the buff is enabled (checkbox ticked) in `/wui` and that the enemy is hostile
(WardUI ignores friendly targets).
