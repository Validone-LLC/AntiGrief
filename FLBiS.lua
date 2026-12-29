-- AntiGrief: optional Forever Leveling BiS scoring. Does nothing unless
-- Forever Leveling BiS (folder ForeverLevelingBiS) is loaded and offers its
-- public API, the global table ForeverLevelingBiS_API (version 2 or later).
--
-- Its ScoreItem and GetGain only score for *your* character, so they can't
-- judge the player who rolled. Its GetWeights(class, spec, level) gives the
-- stat weights for any class, spec and level; AntiGrief scores items with
-- those weights itself, the way the API reference describes (per point of a
-- stat; weapon DPS and speed; percentage stats per 1%). It is close to the
-- addon's own tooltip score but not identical: hit caps, set bonuses, item
-- effects and racial bonuses aren't counted.
-- API reference: https://github.com/thunder426/ForeverLevelingBiS-API
--
-- AntiGrief's own weights (Weights.lua) offer the same two calls and are
-- scored by the same code: the Rules.Own... functions at the end.

local _, ns = ...
local Rules = ns.Rules
local D = ns.Data

local function API()
  local a = ForeverLevelingBiS_API
  if type(a) ~= "table" or (tonumber(a.version) or 1) < 2
      or type(a.GetWeights) ~= "function" or type(a.GetSpecs) ~= "function" then
    return nil
  end
  return a
end

local function Available() return API() ~= nil end
Rules.FLBAvailable = Available

local MAX_LEVEL = 60

-- Blizzard spec ID -> the addon's spec key. Forever may report no spec
-- (nil); then every spec of the class counts.
local SPEC_KEY = {
  [71] = "arms", [72] = "fury", [73] = "protection",
  [65] = "holy", [66] = "protection", [70] = "retribution",
  [253] = "beastmastery", [254] = "marksmanship", [255] = "survival",
  [259] = "assassination", [260] = "combat", [261] = "subtlety",
  [256] = "discipline", [257] = "holy", [258] = "shadow",
  [262] = "elemental", [263] = "enhancement", [264] = "restoration",
  [62] = "arcane", [63] = "fire", [64] = "frost",
  [265] = "affliction", [266] = "demonology", [267] = "destruction",
  [102] = "balance", [103] = "feral", [104] = "bear", [105] = "restoration",
}

local SPEC_NAME = {
  beastmastery = "Beast Mastery", survival = "Survival", survivalmelee = "Survival (melee)",
  feral = "Feral (cat)", bear = "Feral (bear)",
}
local function SpecName(spec)
  return SPEC_NAME[spec] or (spec:sub(1, 1):upper() .. spec:sub(2))
end

-- The spec's name for a finding; nil when every spec of the class was tried.
-- "Feral", not "Feral (cat)", when the bear was tried too.
local function JudgedName(specs, known)
  if #specs == 1 then return SpecName(specs[1]) end
  if not known then return nil end
  return (SpecName(specs[1]):gsub(" %(.*%)$", ""))
end

-- Since API version 7 GetSpecs also lists builds. PvP builds (9) are left out:
-- they pay for Stamina and armor by *your* Damage / Survival slider. So are
-- end-game builds the roller is too low for, which keep level 60 weights.
local function IsCandidate(a, classToken, spec, level)
  if type(a.GetBuild) ~= "function" then return true end
  local ok, build = pcall(a.GetBuild, classToken, spec)
  if not ok or type(build) ~= "table" then return true end
  if build.pvp then return false end
  level = tonumber(level) or 0
  if level <= 0 then level = MAX_LEVEL end
  return level >= (tonumber(build.fromLevel) or 0)
end

-- Played from the same talent tree: the talents alone can't tell them apart
local SAME_TREE = { [103] = "bear", [255] = "survivalmelee" }

local function ParentOf(a, classToken, spec)
  if type(a.GetBuild) ~= "function" then return nil end
  local ok, build = pcall(a.GetBuild, classToken, spec)
  return ok and type(build) == "table" and build.parent or nil
end

-- Spec keys to judge a roller by: their own spec when known (with the builds
-- and specs played from its tree), else all of the class's. Second return:
-- true for their own spec.
local function SpecsFor(a, classToken, specID, level)
  if type(classToken) ~= "string" then return {} end
  local ok, list = pcall(a.GetSpecs, classToken)
  if not ok or type(list) ~= "table" then return {} end
  local own = SPEC_KEY[specID]
  if own then
    for _, s in ipairs(list) do
      if s == own then
        local mine = { own }
        for _, b in ipairs(list) do
          if b == SAME_TREE[specID] or (ParentOf(a, classToken, b) == own and IsCandidate(a, classToken, b, level)) then
            mine[#mine + 1] = b
          end
        end
        return mine, true
      end
    end
  end
  local out = {}
  for _, s in ipairs(list) do
    if IsCandidate(a, classToken, s, level) then out[#out + 1] = s end
  end
  return out
end
Rules.FLBSpecsFor = function(classToken, specID, level)
  local a = API()
  if not a then return {} end
  return SpecsFor(a, classToken, specID, level)
end

-- Game stat keys (GetItemStats) -> the API's weight keys
local GAME_STATS = {
  ITEM_MOD_STRENGTH_SHORT = "str", ITEM_MOD_AGILITY_SHORT = "agi", ITEM_MOD_STAMINA_SHORT = "sta",
  ITEM_MOD_INTELLECT_SHORT = "int", ITEM_MOD_SPIRIT_SHORT = "spi",
  RESISTANCE0_NAME = "armor",
  ITEM_MOD_ATTACK_POWER_SHORT = "atkpwr", ITEM_MOD_RANGED_ATTACK_POWER_SHORT = "rgdatkpwr",
  ITEM_MOD_FERAL_ATTACK_POWER_SHORT = "feratkpwr", ITEM_MOD_MELEE_ATTACK_POWER_SHORT = "feratkpwr",
  ITEM_MOD_SPELL_POWER_SHORT = "splpwr", ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "spldmg",
  ITEM_MOD_SPELL_HEALING_DONE_SHORT = "splheal", ITEM_MOD_SPELL_PENETRATION_SHORT = "splpen",
  ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT = "arcsplpwr", ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = "firsplpwr",
  ITEM_MOD_FROST_DAMAGE_DONE_SHORT = "frosplpwr", ITEM_MOD_HOLY_DAMAGE_DONE_SHORT = "holsplpwr",
  ITEM_MOD_NATURE_DAMAGE_DONE_SHORT = "natsplpwr", ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = "shasplpwr",
  ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = "defrtng", ITEM_MOD_BLOCK_VALUE_SHORT = "block",
  ITEM_MOD_MANA_REGENERATION_SHORT = "manargn", ITEM_MOD_POWER_REGEN0_SHORT = "manargn",
  ITEM_MOD_HEALTH_REGEN_SHORT = "healthrgn",
  ITEM_MOD_EXTRA_ARMOR_SHORT = "armorbonus", -- bonus armor; RESISTANCE0_NAME (armor) includes it
  ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "dps",
}
-- Forever's gear hit, crit, dodge, parry and block are flat percentages,
-- usually an Equip: line. If the game reports one as a rating instead, it is
-- turned into % at the level 60 rate.
local GAME_PCT = {
  ITEM_MOD_HIT_RATING_SHORT = { "hitPct", 10 }, ITEM_MOD_CRIT_RATING_SHORT = { "critPct", 14 },
  ITEM_MOD_DODGE_RATING_SHORT = { "dodgePct", 12 }, ITEM_MOD_PARRY_RATING_SHORT = { "parryPct", 15 },
  ITEM_MOD_BLOCK_RATING_SHORT = { "blockPct", 5 }, ITEM_MOD_HASTE_RATING_SHORT = { "hastePct", 10 },
}
-- Equip: lines with a percentage (English client; other languages fall back
-- to GameStats' ratings, if any)
local PCT_LINES = {
  -- expertise, before dodge: "Reduces chance to be Dodged or Parried by 1.0%"
  { "reduces chance to be dodged or parried by (%d+%.?%d*)%%", "expPct" },
  { "critical strike[^%d]*by (%d+)%%", "critPct" },
  { "chance to hit[^%d]*by (%d+)%%", "hitPct" },
  { "dodge[^%d]*by (%d+)%%", "dodgePct" },
  { "parry[^%d]*by (%d+)%%", "parryPct" },
  { "block[^%d]*by (%d+)%%", "blockPct" },
}

-- Weapon speed and Equip: percentages from the tooltip
local function TooltipExtras(link)
  local speed, pct = nil, {}
  if not (C_TooltipInfo and C_TooltipInfo.GetHyperlink) then return speed, pct end
  local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
  if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return speed, pct end
  local equip = ITEM_SPELL_TRIGGER_ONEQUIP or "Equip:"
  for _, line in ipairs(data.lines) do
    local left = type(line) == "table" and line.leftText
    local right = type(line) == "table" and line.rightText
    if type(left) == "string" then
      left = left:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", "")
      -- "Speed 2.60" sits right of the damage line
      if not speed and type(right) == "string" and left:find("%d") then
        local whole, frac = right:match("(%d+)[%.,](%d+)%s*$")
        local v = whole and tonumber(whole .. "." .. frac)
        if v and v > 0 and v < 10 then speed = v end
      end
      if left:find(equip, 1, true) == 1 then
        local lower = left:lower()
        for _, p in ipairs(PCT_LINES) do
          local n = tonumber(lower:match(p[1]))
          if n then pct[p[2]] = (pct[p[2]] or 0) + n; break end
        end
      end
    end
  end
  return speed, pct
end

-- The item's stats under the API's keys, plus its weapon speed; nil while it
-- isn't loaded. Cached per link once loaded.
local cache, cached = {}, 0
local CACHE_MAX = 500 -- links; wiped when full (tooltip hovers, every member's gear)
local function ItemStats(link)
  if cache[link] then return cache[link] end
  local raw = D.GetItemStats and D.GetItemStats(link)
  if type(raw) ~= "table" or next(raw) == nil then return nil end
  local stats = {}
  for key, value in pairs(raw) do
    value = tonumber(value)
    if value and GAME_STATS[key] then
      stats[GAME_STATS[key]] = (stats[GAME_STATS[key]] or 0) + value
    end
  end
  local speed, pct = TooltipExtras(link)
  for key, value in pairs(raw) do
    local p = GAME_PCT[key]
    if p and tonumber(value) and not pct[p[1]] then pct[p[1]] = tonumber(value) / p[2] end
  end
  for k, v in pairs(pct) do stats[k] = v end
  if stats.armor and stats.armorbonus then stats.armor = math.max(0, stats.armor - stats.armorbonus) end
  local item = { stats = stats, speed = speed }
  if cached >= CACHE_MAX then cache, cached = {}, 0 end
  cache[link], cached = item, cached + 1
  return item
end

local TWO_HAND = { INVTYPE_2HWEAPON = true }
local RANGED_LOC = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }

-- Weapon DPS and speed: (speed - reference) x 10 x the speed weight per 0.1 s.
-- Together never below 0.
local function WeaponScore(item, w, slot, equipLoc)
  local dps = item.stats.dps
  if not dps then return 0 end
  local dpsW, key
  if slot == 18 or RANGED_LOC[equipLoc] then
    dpsW, key = w.rangedDps or 0, "rangedSpeed"
  elseif slot == 17 then
    dpsW, key = w.ohDps or 0.5 * (w.dps or 0), "ohSpeed"
  else
    dpsW, key = w.dps or 0, "speed"
  end
  local speedScore = 0
  local sw = w[key]
  if sw and sw ~= 0 and item.speed then
    local ref = w[key .. "Ref"]
      or (TWO_HAND[equipLoc] and 3.3) or (RANGED_LOC[equipLoc] and 2.8) or 2.4
    speedScore = (item.speed - ref) * 10 * sw
  end
  return math.max(0, dps * dpsW + speedScore)
end

-- One score (nil = can't tell: item not loaded, no weights, error)
local function Score(a, link, slot, classToken, spec, level)
  if not (link and slot and spec) then return nil end
  local item = ItemStats(link)
  if not item then return nil end
  level = tonumber(level) or 0
  if level <= 0 or level > MAX_LEVEL then level = MAX_LEVEL end
  local ok, w = pcall(a.GetWeights, classToken, spec, level)
  if not ok or type(w) ~= "table" then return nil end
  local equipLoc = select(4, D.GetItemInfoInstant(link))
  local score = 0
  for stat, value in pairs(item.stats) do
    if stat ~= "dps" then score = score + value * (tonumber(w[stat]) or 0) end
  end
  return score + WeaponScore(item, w, slot, equipLoc)
end

-- Best score of an item across the roller's spec(s) (nil = can't tell), and
-- the spec's name when only one was judged. Trinkets and relics return nil
-- (their effects aren't scored here), and so do items with nothing but armor
-- or weapon damage: a plain robe or staff is a normal levelling piece.
local NO_VALUE_SKIP = { INVTYPE_TRINKET = true, INVTYPE_RELIC = true }
local BASE_STATS = { armor = true, armorbonus = true, dps = true }

local function HasRealStats(link)
  local item = ItemStats(link)
  if not item then return false end
  for k, v in pairs(item.stats) do
    if not BASE_STATS[k] and v ~= 0 then return true end
  end
  return false
end

local function BestScore(a, link, who, equipLoc)
  if not a or not who or NO_VALUE_SKIP[equipLoc] then return nil end
  local slots = D.SLOTS_FOR[equipLoc]
  if not slots or not HasRealStats(link) then return nil end
  local specs, known = SpecsFor(a, who.class, who.spec, who.level)
  local best
  for _, spec in ipairs(specs) do
    local v = Score(a, link, slots[1], who.class, spec, who.level)
    if v and (not best or v > best) then best = v end
  end
  if best == nil then return nil end
  return best, JudgedName(specs, known)
end

local NOISE = 0.5 -- within half a point of what they wear counts as even

-- Score of one item for the roller, the best of the specs they could be
local function ItemScore(a, link, who, slot)
  if not a then return nil end
  local best
  for _, spec in ipairs((SpecsFor(a, who.class, who.spec, who.level))) do
    local v = Score(a, link, slot, who.class, spec, who.level)
    if v and (not best or v > best) then best = v end
  end
  return best
end

-- Relative change vs what they wear, the most favourable spec and slot
-- winning: < 0 = worse for every spec they could be. Returns delta and, when
-- one spec was judged, its name. nil = no verdict: no weights, nothing
-- scored, an empty slot (always an upgrade), or worse than one ring while the
-- other can't be scored.
local function UpgradeCheck(a, link, who, slots, noise)
  if not a or not who or not who.items or not slots then return nil end
  for _, slot in ipairs(slots) do
    if not who.items[slot] then return nil end -- empty slot: always an upgrade
  end
  local specs, known = SpecsFor(a, who.class, who.spec, who.level)
  local bestDelta, unknown
  for _, spec in ipairs(specs) do
    for _, slot in ipairs(slots) do
      local new = Score(a, link, slot, who.class, spec, who.level)
      local old = Score(a, who.items[slot], slot, who.class, spec, who.level)
      if new and old then
        local delta = (new >= old - (noise or NOISE)) and math.max(0, (new - old) / math.max(old, 1))
          or (new - old) / math.max(old, 1)
        if not bestDelta or delta > bestDelta then bestDelta = delta end
      elseif new then
        unknown = true
      end
    end
  end
  if not bestDelta or (unknown and bestDelta < 0) then return nil end
  return bestDelta, JudgedName(specs, known)
end

function Rules.FLBBestScore(link, who, equipLoc) return BestScore(API(), link, who, equipLoc) end
function Rules.FLBItemScore(link, who, slot) return ItemScore(API(), link, who, slot) end
function Rules.FLBUpgradeCheck(link, who, slots) return UpgradeCheck(API(), link, who, slots) end

-- Our own weights are round numbers: call an item worse only when it is
-- clearly so, and leave trinkets and relics alone (what they do isn't a stat)
local OWN_MARGIN, OWN_GAP = 0.15, 2 -- share, and points
function Rules.OwnItemScore(link, who, slot) return ItemScore(ns.Weights, link, who, slot) end
function Rules.OwnUpgradeCheck(link, who, slots)
  if NO_VALUE_SKIP[select(4, D.GetItemInfoInstant(link))] then return nil end
  local delta, specName = UpgradeCheck(ns.Weights, link, who, slots, OWN_GAP)
  if delta and delta < 0 and delta > -OWN_MARGIN then delta = 0 end
  return delta, specName
end
