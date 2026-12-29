-- AntiGrief: its own stat weights, used when no scoring addon is (or when
-- chosen in the options). They only have to tell a clear downgrade from a
-- fair Need, not rank two good items, so they are round numbers and
-- FLBiS.lua leaves a wide margin before it calls something worse.
--
-- Per point of a stat, with the main stat at about 1; hit, crit and other
-- percentages are per 1%; dps is weapon damage per second. One set per spec
-- for every level.
--
-- Items need no upkeep: their stats are read from the game. The weights need
-- a look when a patch changes what a stat does or how a spec plays:
--   lua scripts/check-weights.lua "<AddOns folder>/ForeverMyBis"
-- compares them with ForeverMyBIS (forevermybis.com), whose numbers come from
-- the wowsims Forever simulator and were the reference for setting these.
-- Last checked: game 1.60.1, ForeverMyBIS 0.2.126 (2026-12-29).

local _, ns = ...

-- Copy of `base` with `extra` on top
local function With(base, extra)
  local t = {}
  for k, v in pairs(base) do t[k] = v end
  for k, v in pairs(extra) do t[k] = v end
  return t
end

local MELEE = { str = 1, agi = 0.65, sta = 0.1, atkpwr = 0.45, armor = 0.003, armorbonus = 0.003,
  hitPct = 15, critPct = 15, expPct = 15, hastePct = 9, dps = 5, ohDps = 2.5 }
local TANK = { sta = 1, str = 0.5, agi = 0.7, atkpwr = 0.2, armor = 0.05, armorbonus = 0.05,
  defrtng = 0.8, dodgePct = 5, parryPct = 5, blockPct = 2, block = 0.6,
  hitPct = 11, critPct = 6, expPct = 20, hastePct = 3, dps = 1.8, ohDps = 0.9 }
local CASTER = { splpwr = 1, spldmg = 1, int = 0.35, spi = 0.15, sta = 0.15, manargn = 0.3, splpen = 0.2,
  hitPct = 15, critPct = 10, hastePct = 8, armor = 0.003, armorbonus = 0.003 }
local HEALER = { int = 1, spi = 0.8, splpwr = 2, splheal = 2, manargn = 2.5, sta = 0.3, critPct = 8, hastePct = 10,
  armor = 0.003, armorbonus = 0.003 }
local RANGED = { agi = 1, sta = 0.1, int = 0.4, atkpwr = 0.35, rgdatkpwr = 0.35, armor = 0.003, armorbonus = 0.003,
  hitPct = 12, critPct = 12, hastePct = 7, rangedDps = 3.5 }
local ROGUE = With(MELEE, { str = 0.55, agi = 1, atkpwr = 0.5, hitPct = 12, critPct = 12, expPct = 13, ohDps = 1.5 })

-- Spec keys as in FLBiS.lua's SPEC_KEY (shared with Forever Leveling BiS)
local WEIGHTS = {
  WARRIOR = {
    arms = MELEE,
    fury = MELEE,
    protection = TANK,
  },
  PALADIN = {
    holy = With(HEALER, { spi = 0.4, splpwr = 1.5, splheal = 1.5, manargn = 2, critPct = 12 }),
    protection = With(TANK, { agi = 0.5, splpwr = 0.9, spldmg = 0.9, holsplpwr = 0.9, defrtng = 2, dodgePct = 2,
      parryPct = 2, blockPct = 4.5, block = 0.2, hitPct = 16, critPct = 8, dps = 2.3 }),
    retribution = With(MELEE, { agi = 0.7, int = 0.4, splpwr = 0.6, spldmg = 0.6, holsplpwr = 0.6, hitPct = 28 }),
  },
  HUNTER = {
    beastmastery = RANGED,
    marksmanship = RANGED,
    survival = RANGED,
    -- fights in melee on Forever
    survivalmelee = With(MELEE, { str = 0.45, agi = 1, int = 0.6, atkpwr = 0.4, ohDps = 1.2, rangedDps = 1 }),
  },
  ROGUE = { assassination = ROGUE, combat = ROGUE, subtlety = ROGUE },
  PRIEST = {
    discipline = HEALER,
    holy = HEALER,
    shadow = With(CASTER, { shasplpwr = 1, spi = 0.25 }),
  },
  SHAMAN = {
    elemental = With(CASTER, { int = 0.2, spi = 0, natsplpwr = 0.9, firsplpwr = 0.2 }),
    enhancement = With(MELEE, { agi = 0.7, int = 0.75, splpwr = 0.35, spldmg = 0.35, hitPct = 28, dps = 6.5 }),
    restoration = With(HEALER, { spi = 0.5, critPct = 7 }),
  },
  MAGE = {
    arcane = With(CASTER, { int = 0.8, spi = 0.25, arcsplpwr = 0.9 }),
    fire = With(CASTER, { int = 0.6, spi = 0.2, firsplpwr = 1 }),
    frost = With(CASTER, { int = 0.6, spi = 0.2, frosplpwr = 1 }),
  },
  WARLOCK = {
    affliction = With(CASTER, { shasplpwr = 1, sta = 0.25 }),
    demonology = With(CASTER, { shasplpwr = 0.8, firsplpwr = 0.3, sta = 0.25 }),
    destruction = With(CASTER, { shasplpwr = 0.7, firsplpwr = 0.5, sta = 0.2 }),
  },
  DRUID = {
    balance = With(CASTER, { arcsplpwr = 0.5, natsplpwr = 0.5 }),
    -- Forever: the weapon's damage counts in cat and bear form too
    feral = With(MELEE, { agi = 1, atkpwr = 0.4, feratkpwr = 0.4, hitPct = 8, critPct = 10, expPct = 8, dps = 4, ohDps = 0 }),
    bear = With(TANK, { sta = 0.85, str = 0.6, agi = 0.8, atkpwr = 0.28, feratkpwr = 0.28, armor = 0.1, armorbonus = 0.1,
      defrtng = 0.7, dodgePct = 3, parryPct = 0, blockPct = 0, block = 0, expPct = 25, dps = 4, ohDps = 0 }),
    restoration = With(HEALER, { spi = 1 }),
  },
}
local ORDER = {
  WARRIOR = { "arms", "fury", "protection" }, PALADIN = { "holy", "protection", "retribution" },
  HUNTER = { "beastmastery", "marksmanship", "survival", "survivalmelee" },
  ROGUE = { "assassination", "combat", "subtlety" }, PRIEST = { "discipline", "holy", "shadow" },
  SHAMAN = { "elemental", "enhancement", "restoration" }, MAGE = { "arcane", "fire", "frost" },
  WARLOCK = { "affliction", "demonology", "destruction" }, DRUID = { "balance", "feral", "bear", "restoration" },
}

-- The same two calls as Forever Leveling BiS's API, so FLBiS.lua scores with
-- either (the class token and its own spec keys in, weights per point out)
ns.Weights = {
  GetSpecs = function(class) return ORDER[class] end,
  GetWeights = function(class, spec) return WEIGHTS[class] and WEIGHTS[class][spec] end,
}
