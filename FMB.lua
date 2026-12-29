-- AntiGrief: optional ForeverMyBIS scoring. Does nothing unless ForeverMyBIS
-- (folder ForeverMyBis, one global table ForeverMyBis) is loaded.
--
-- Uses FMB's own ScoreLink(link, slotKey, specId): the score its Loadouts and
-- tooltips rank items by, bare (enchants never count). FMB scores for the
-- player at the player's level, so each call here sets these and puts them
-- back afterwards:
--   state.scoreLevel = the roller's level (60 and up: the level 60 weights)
--   state.browsing   = true, so Hit and Defense count at the list's rate
--                      instead of against *your* character's Hit, Defense
--                      and worn gear (ns.HitRule / ns.DefenseRule return nil)
--   fmbView = true, FMB's own switch for scoring another player: *your*
--                      weights, talents, race and dungeon Hit stay out
--   db.tankSurvival, db.tankThreat = off, so tanks are judged by the default
--                      list, not the one *you* picked (fmbView leaves these)
-- Verified against ForeverMyBIS 0.2.126 (Score.lua, Weights.lua, Inspect.lua).

local _, ns = ...
local Rules = ns.Rules

local function FMB()
  local f = ForeverMyBis
  if type(f) ~= "table" or type(f.ScoreLink) ~= "function" or type(f.state) ~= "table"
      or type(f.classes) ~= "table" or type(f.specs) ~= "table" then
    return nil
  end
  return f
end

local function Available() return FMB() ~= nil end
Rules.FMBAvailable = Available

-- Our inventory slot -> FMB's slot key (it picks main-hand, off-hand or
-- ranged weapon DPS weights by this)
local SLOT_KEY = {
  [1] = "head", [2] = "neck", [3] = "shoulder", [5] = "chest", [6] = "waist", [7] = "legs",
  [8] = "feet", [9] = "wrist", [10] = "hands", [11] = "finger1", [12] = "finger2",
  [13] = "trinket1", [14] = "trinket2", [15] = "back", [16] = "mainHand", [17] = "offHand",
  [18] = "ranged",
}

-- Blizzard spec ID -> talent tree (1-3), FMB's treeSpecs order. Forever may
-- report no spec (nil); then every spec of the class counts.
local SPEC_TREE = {
  [71] = 1, [72] = 2, [73] = 3,         -- Warrior: Arms, Fury, Protection
  [65] = 1, [66] = 2, [70] = 3,         -- Paladin: Holy, Protection, Retribution
  [253] = 1, [254] = 2, [255] = 3,      -- Hunter
  [259] = 1, [260] = 2, [261] = 3,      -- Rogue
  [256] = 1, [257] = 2, [258] = 3,      -- Priest: Discipline, Holy, Shadow
  [262] = 1, [263] = 2, [264] = 3,      -- Shaman
  [62] = 1, [63] = 2, [64] = 3,         -- Mage
  [265] = 1, [266] = 2, [267] = 3,      -- Warlock
  [102] = 1, [103] = 2, [104] = 2, [105] = 3, -- Druid: Balance, Feral (cat and bear), Restoration
}

-- FMB spec keys ("warrior-arms") to judge a roller by: their own spec when
-- known, else all of the class's. A class's specs can include more than its
-- three talent trees (0.2.78: druid-feral-tank, paladin-shockadin); a bear
-- druid (104) is judged as druid-feral-tank when FMB has it.
local OWN_SPEC = { [104] = "druid-feral-tank" }
-- Specs played from the same talent tree: the talents alone can't tell them
-- apart, so both are tried
local SAME_TREE = { [103] = "druid-feral-tank", [70] = "paladin-shockadin" }
-- Second return: true when the list is the roller's own spec, not the class's
local function SpecsFor(f, classToken, specID)
  if type(classToken) ~= "string" then return {} end
  local cls = f.classes[classToken:lower()]
  local trees = cls and cls.treeSpecs
  if type(trees) ~= "table" then return {} end
  local all = type(cls.specs) == "table" and #cls.specs > 0 and cls.specs or trees
  local own = OWN_SPEC[specID]
  if own then
    for _, s in ipairs(all) do
      if s == own then return { own }, true end
    end
  end
  local tree = SPEC_TREE[specID]
  if tree and trees[tree] then
    local list = { trees[tree] }
    for _, s in ipairs(all) do
      if s == SAME_TREE[specID] then list[2] = s end
    end
    return list, true
  end
  return all
end
Rules.FMBSpecsFor = function(classToken, specID)
  local f = FMB()
  if not f then return {} end
  return SpecsFor(f, classToken, specID)
end

-- One score (nil = can't tell: item not loaded, no weights, error)
local function Score(f, link, slot, spec, level)
  local slotKey = SLOT_KEY[slot]
  if not (link and slotKey and spec) then return nil end
  local st = f.state
  local db = type(f.db) == "table" and f.db or {}
  local oldLevel, oldBrowsing, oldView = st.scoreLevel, st.browsing, f.fmbView
  local oldSurvival, oldThreat = db.tankSurvival, db.tankThreat
  local maxLevel = (type(f.meta) == "table" and tonumber(f.meta.maxLevel)) or 60
  level = tonumber(level) or 0
  st.scoreLevel = (level >= maxLevel or level <= 0) and maxLevel or level
  st.browsing, f.fmbView = true, true
  db.tankSurvival, db.tankThreat = nil, nil
  local ok, v = pcall(f.ScoreLink, link, slotKey, spec)
  st.scoreLevel, st.browsing, f.fmbView = oldLevel, oldBrowsing, oldView
  db.tankSurvival, db.tankThreat = oldSurvival, oldThreat
  if ok and type(v) == "number" then return v end
  return nil
end

local function SpecName(f, spec)
  local s = f.specs[spec]
  return type(s) == "table" and s.name or spec
end

-- Best score of an item across the roller's spec(s) (nil = can't tell), and
-- the spec's name when it's known.
-- Trinkets and relics return nil: FMB scores an effect it can't price
-- (most on-use trinkets) as 0, which isn't "no value".
-- Items with nothing but armor or weapon damage also return nil: those
-- score 0 for a caster, yet a plain robe or staff is a normal levelling
-- piece, not a misfit.
local NO_VALUE_SKIP = { INVTYPE_TRINKET = true, INVTYPE_RELIC = true }
local BASE_STATS = { armor = true, bonusArmor = true, dps = true, speed = true, speed2 = true, twoHand = true,
  weaponDamage = true, wmSword = true, wmAxe = true, ohDagger = true }

local function HasRealStats(f, link)
  if type(f.LinkStats) ~= "function" then return false end
  local ok, stats = pcall(f.LinkStats, link)
  if not ok or type(stats) ~= "table" then return false end
  for k, v in pairs(stats) do
    if not BASE_STATS[k] and type(v) == "number" and v ~= 0 then return true end
  end
  return false
end

function Rules.FMBBestScore(link, who, equipLoc)
  local f = FMB()
  if not f or not who or NO_VALUE_SKIP[equipLoc] then return nil end
  local slots = ns.Data.SLOTS_FOR[equipLoc]
  if not slots or not HasRealStats(f, link) then return nil end
  local specs, known = SpecsFor(f, who.class, who.spec)
  local best
  for _, spec in ipairs(specs) do
    local v = Score(f, link, slots[1], spec, who.level)
    if v and (not best or v > best) then best = v end
  end
  if best == nil then return nil end
  return best, (known or #specs == 1) and SpecName(f, specs[1]) or nil
end

local NOISE = 0.5 -- FMB's own upgrade bar is "more than max(0.5, 1%) over"

-- Score of one item for the roller, the best of the specs they could be
function Rules.FMBItemScore(link, who, slot)
  local f = FMB()
  if not f then return nil end
  local best
  for _, spec in ipairs((SpecsFor(f, who.class, who.spec))) do
    local v = Score(f, link, slot, spec, who.level)
    if v and (not best or v > best) then best = v end
  end
  return best
end

-- Relative change vs what they wear, the most favourable spec and slot
-- winning: < 0 = worse for every spec they could be. Returns delta and, when
-- their spec is known, its name. nil = no verdict: no FMB, nothing scored, an
-- empty slot (always an upgrade), or worse than one ring while the other
-- can't be scored.
function Rules.FMBUpgradeCheck(link, who, slots)
  local f = FMB()
  if not f or not who or not who.items or not slots then return nil end
  for _, slot in ipairs(slots) do
    if not who.items[slot] then return nil end -- empty slot: always an upgrade
  end
  local specs, known = SpecsFor(f, who.class, who.spec)
  local bestDelta, unknown
  for _, spec in ipairs(specs) do
    for _, slot in ipairs(slots) do
      local new = Score(f, link, slot, spec, who.level)
      local old = Score(f, who.items[slot], slot, spec, who.level)
      if new and old then
        -- within NOISE points of what they wear counts as even, not worse
        -- (tiny scores would otherwise give big percentages)
        local delta = (new >= old - NOISE) and math.max(0, (new - old) / math.max(old, 1))
          or (new - old) / math.max(old, 1)
        if not bestDelta or delta > bestDelta then bestDelta = delta end
      elseif new then
        unknown = true
      end
    end
  end
  if not bestDelta or (unknown and bestDelta < 0) then return nil end
  return bestDelta, (known or #specs == 1) and SpecName(f, specs[1]) or nil
end
