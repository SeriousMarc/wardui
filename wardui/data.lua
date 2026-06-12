-- data.lua
-- Catalog of critical enemy buffs to track on your target.
--
-- Matching is by SPELL NAME (English / Warmane 3.3.5a client).
--
-- group = "reflect" -> spell will be reflected/absorbed back at you (RED)
--                      Stop casting immediately.
-- group = "immune"  -> target is fully immune to attacks or spells (ORANGE)
--                      Don't waste cooldowns.
-- group = "reduce"  -> major damage reduction active (PURPLE)
--                      Consider waiting it out.
-- group = "purge"   -> high-value buff that a Shaman/Mage should purge (BLUE)

WardUI = WardUI or {}

WardUI.catalog = {
    --=================== REFLECT (stop casting) ============================
    { name = "Spell Reflection",     group = "reflect", class = "Warrior" },

    --=================== IMMUNE (don't waste anything) =====================
    { name = "Divine Shield",        group = "immune",  class = "Paladin" },
    { name = "Ice Block",            group = "immune",  class = "Mage"    },
    { name = "Cloak of Shadows",     group = "immune",  class = "Rogue"   },
    { name = "Deterrence",           group = "immune",  class = "Hunter"  },
    { name = "Anti-Magic Shell",     group = "immune",  class = "Death Knight" },
    { name = "Bladestorm",           group = "immune",  class = "Warrior" }, -- immune to CC while spinning

    --=================== REDUCE (consider waiting) =========================
    { name = "Shield Wall",          group = "reduce",  class = "Warrior"      },
    { name = "Last Stand",           group = "reduce",  class = "Warrior"      },
    { name = "Icebound Fortitude",   group = "reduce",  class = "Death Knight" },
    { name = "Barkskin",             group = "reduce",  class = "Druid"        },
    { name = "Survival Instincts",   group = "reduce",  class = "Druid"        },
    { name = "Pain Suppression",     group = "reduce",  class = "Priest"       },
    { name = "Guardian Spirit",      group = "reduce",  class = "Priest"       }, -- prevents killing blow
    { name = "Dispersion",           group = "reduce",  class = "Priest"       }, -- 90% dmg reduction
    { name = "Hand of Sacrifice",    group = "reduce",  class = "Paladin"      },
    { name = "Evasion",              group = "reduce",  class = "Rogue"        }, -- high dodge, near-immune to melee

    --=================== PURGE (high-value shaman/mage targets) ============
    { name = "Power Word: Shield",   group = "purge",   class = "Priest"  },
    { name = "Earth Shield",         group = "purge",   class = "Shaman"  },
    { name = "Riptide",              group = "purge",   class = "Shaman"  },
    { name = "Renew",                group = "purge",   class = "Priest"  },
    { name = "Rejuvenation",         group = "purge",   class = "Druid"   },
    { name = "Lifebloom",            group = "purge",   class = "Druid"   },
    { name = "Regrowth",             group = "purge",   class = "Druid"   },
    { name = "Wild Growth",          group = "purge",   class = "Druid"   },
}

WardUI.sounds = {
    { name = "Alarm Clock",  file = "Sound\\interface\\AlarmClockWarning3.wav" },
    { name = "Raid Warning", file = "Sound\\interface\\RaidWarning.wav"        },
    { name = "PvP Flag",     file = "Sound\\Spells\\PVPFlagTaken.wav"          },
    { name = "Bell Toll",    file = "Sound\\Doodad\\BellTollHorde.wav"         },
    { name = "Level Up",     file = "Sound\\interface\\LevelUp.wav"            },
    { name = "Murloc",       file = "Sound\\Creature\\Murloc\\mMurlocAggroOld.wav" },
}