-- AntiGrief: decides whether an item is a reasonable Need for a given player

local _, ns = ...
local D = ns.Data
local Rules = {}
ns.Rules = Rules

-- Fixed order so finding text doesn't depend on pairs() iteration order
local BUCKET_ORDER = { "STR", "AGI", "INT", "CASTER", "AP", "TANK" }

local function Labels(set, skip)
  local out = {}
  for _, b in ipairs(BUCKET_ORDER) do
    if set[b] and not (skip and skip[b]) then out[#out + 1] = D.BUCKET_LABEL[b] or b end
  end
  return out
end

-- Gear scoring for the upgrade and "no value" checks: ns.db.scorer, a number
-- (the options dropdown stores numbers, like the severity one)
-- Saved settings keep their numbers: 5 came later, and 4 was "Item level
-- only" until 1.3.2.
Rules.SCORER_AUTO, Rules.SCORER_FMB, Rules.SCORER_PAWN, Rules.SCORER_OWN, Rules.SCORER_FLB = 1, 2, 3, 4, 5
Rules.SCORER_NAME = { "Automatic", "ForeverMyBIS", "Pawn", "AntiGrief's own weights", "Forever Leveling BiS" }
-- What ActiveScorer returns -> its name
Rules.SCORER_LABEL = { fmb = "ForeverMyBIS", flb = "Forever Leveling BiS", pawn = "Pawn", own = "AntiGrief's own weights" }

-- What scores gear right now: "fmb", "flb", "pawn" or "own" (Weights.lua).
-- Automatic prefers ForeverMyBIS, then Forever Leveling BiS, then Pawn. A
-- chosen addon that isn't loaded falls back to our own weights, not to
-- another addon. Item levels are never used.
function Rules.ActiveScorer()
  local choice = (ns.db and ns.db.scorer) or Rules.SCORER_AUTO
  local auto = (choice == Rules.SCORER_AUTO)
  if (auto or choice == Rules.SCORER_FMB) and Rules.FMBAvailable and Rules.FMBAvailable() then return "fmb" end
  if (auto or choice == Rules.SCORER_FLB) and Rules.FLBAvailable and Rules.FLBAvailable() then return "flb" end
  if (auto or choice == Rules.SCORER_PAWN) and Rules.PawnAvailable and Rules.PawnAvailable() then return "pawn" end
  return "own"
end

-- The slots a drop competes for with what the roller wears, or nil when there
-- is nothing fair to compare it with.
-- A one-hander goes in either hand of someone holding two weapons, but only
-- in the main hand next to a shield or a held off-hand item. One hand isn't
-- compared with a two-hander, nor an off-hand weapon with a shield or orb:
-- that's a change of setup, not a worse item.
local TWO_HAND = "INVTYPE_2HWEAPON"
local NOT_WEAPON = { INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true }
local MAIN_ONLY = { 16 }
local CANT_DUAL_WIELD = { PALADIN = true, DRUID = true, PRIEST = true, MAGE = true, WARLOCK = true }

function Rules.SlotsToCompare(equipLoc, who)
  local slots, items = D.SLOTS_FOR[equipLoc], who.items
  if not slots or not items then return nil end
  local function Loc(slot) return items[slot] and select(4, D.GetItemInfoInstant(items[slot])) or nil end
  if equipLoc == "INVTYPE_WEAPON" or equipLoc == "INVTYPE_WEAPONMAINHAND" then
    if Loc(16) == TWO_HAND then return nil end
    if equipLoc == "INVTYPE_WEAPON" and (NOT_WEAPON[Loc(17)] or (not items[17] and CANT_DUAL_WIELD[who.class])) then
      return MAIN_ONLY
    end
  elseif slots[1] == 17 and items[17] then
    if (NOT_WEAPON[equipLoc] or false) ~= (NOT_WEAPON[Loc(17)] or false) then return nil end
  end
  return slots
end

-- A worn item's score for the player, by the scorer in use, for display.
-- Nil when it can't be scored (still loading, an effect only).
function Rules.WornScore(link, who, slot)
  local scorer = Rules.ActiveScorer()
  if scorer == "fmb" then return Rules.FMBItemScore(link, who, slot) end
  if scorer == "flb" then return Rules.FLBItemScore(link, who, slot) end
  if scorer == "pawn" then return Rules.PawnItemScore(link, who) end
  return Rules.OwnItemScore(link, who, slot)
end

-- Set of buckets from the item's plain stats
local function StatBuckets(link)
  local found = {}
  local stats = D.GetItemStats and D.GetItemStats(link)
  if type(stats) ~= "table" then return found end
  for statKey, value in pairs(stats) do
    if type(statKey) == "string" and (tonumber(value) or 0) > 0 then
      for _, b in ipairs(D.STAT_BUCKETS) do
        if statKey:find(b.key, 1, true) then found[b.bucket] = true end
      end
    end
  end
  return found
end

-- Buckets from Equip:/Use:/Chance on hit: tooltip lines. Vanilla-style items
-- often carry spell power, crit, hit and attack power here, not as stats.
local TRIGGERS = {
  ITEM_SPELL_TRIGGER_ONEQUIP or "Equip:",
  ITEM_SPELL_TRIGGER_ONUSE or "Use:",
  ITEM_SPELL_TRIGGER_ONPROC or "Chance on hit:",
}

local function EffectBuckets(link)
  local found = {}
  if not D.EFFECT_KEYWORDS_ACTIVE or not (C_TooltipInfo and C_TooltipInfo.GetHyperlink) then return found end
  local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
  if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return found end
  for _, line in ipairs(data.lines) do
    local text = type(line) == "table" and line.leftText
    if type(text) == "string" then
      text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", "")
      local isEffect = false
      for _, t in ipairs(TRIGGERS) do
        if text:find(t, 1, true) == 1 then isEffect = true; break end
      end
      if isEffect then
        local lower = text:lower()
        for _, k in ipairs(D.EFFECT_KEYWORDS) do
          if lower:find(k.pattern) then found[k.bucket] = true; break end
        end
      end
    end
  end
  return found
end

-- Returns findings ({sev, text} list) and the highest severity (0 = fits).
-- Returns nil for items AntiGrief doesn't judge (non-gear, cosmetics).
function Rules.Evaluate(link, who)
  if type(link) ~= "string" or not who or not who.class then return nil end
  local itemID, _, subTypeName, equipLoc, _, classID, subclassID = D.GetItemInfoInstant(link)
  if not itemID then return nil end
  if classID ~= D.CLASS_ARMOR and classID ~= D.CLASS_WEAPON then return nil end
  if not equipLoc or equipLoc == "" or D.IGNORE_LOC[equipLoc] then return nil end

  local findings, maxSev = {}, 0
  local function add(sev, text)
    findings[#findings + 1] = { sev = sev, text = text }
    if sev > maxSev then maxSev = sev end
  end

  local cls = who.class
  local level = tonumber(who.level) or 0
  local className = D.ClassName(cls)
  -- bindType is nil while the item isn't cached
  local bindType = select(14, D.GetItemInfo(link))
  local scorer = Rules.ActiveScorer()

  -- The item's level requirement isn't judged: a lower-level player Needing
  -- gear they'll grow into is normal while levelling, not a misfit (and the
  -- game won't let them equip it early anyway).

  -- 1) Armor type
  if classID == D.CLASS_ARMOR and equipLoc ~= "INVTYPE_CLOAK" and D.ARMOR_CHECKED[subclassID] and D.ARMOR[cls] then
    local gate = D.ARMOR_LEVEL[cls] and D.ARMOR_LEVEL[cls][subclassID]
    if not D.ARMOR[cls][subclassID] then
      add(D.HIGH, ("%s can't use %s"):format(className, subTypeName or "this armor"))
    elseif gate and level > 0 and level < gate then
      add(D.HIGH, ("%s can't wear %s until level %d"):format(className, subTypeName or "this armor", gate))
    elseif D.ARMOR_TIER[subclassID] and D.BEST_ARMOR[cls] then
      local best = D.BEST_ARMOR[cls]
      local bestGate = D.ARMOR_LEVEL[cls] and D.ARMOR_LEVEL[cls][best]
      if bestGate and level > 0 and level < bestGate then best = best - 1 end
      if D.ARMOR_TIER[subclassID] < (D.ARMOR_TIER[best] or 0) then
        add(D.LOW, ("%s is a lower armor type than a %s normally wears"):format(subTypeName or "This", className))
      end
    end
  end

  -- 2) Weapon type
  if classID == D.CLASS_WEAPON and not D.WEAPON_IGNORED[subclassID] and D.WEAPON[cls] then
    if not D.WEAPON[cls][subclassID] then
      add(D.HIGH, ("%s can't use %s"):format(className, subTypeName or "this weapon"))
    end
  end

  -- 3) Stats/effects that don't suit the class (built-in buckets; the scoring
  -- addon as second opinion)
  local statFlagged = false
  local useful = D.StatsFor(cls, who.spec) -- hybrids: current spec
  if useful then
    local found = StatBuckets(link)
    local effects = EffectBuckets(link)
    for bucket in pairs(effects) do found[bucket] = true end
    local anyBucket, anyUseful = false, false
    for bucket in pairs(found) do
      anyBucket = true
      if useful[bucket] then anyUseful = true end
    end
    if anyBucket and not anyUseful then
      statFlagged = true
      -- name the spec when it, not the class, decided
      local suits, article = className, "a"
      if who.spec and D.SPEC_STATS[who.spec] then
        suits = D.SPEC_NAME[who.spec] .. " " .. className
        if suits:find("^[AEIOU]") then article = "an" end
      end
      add(D.HIGH, ("stats/effects (%s) don't suit %s %s"):format(table.concat(Labels(found), ", "), article, suits))
    else
      -- stats fit, but an Equip/Use effect doesn't: a Low note only
      local offRole = Labels(effects, useful)
      if #offRole > 0 then
        add(D.LOW, ("has an Equip/Use effect (%s) a %s can't use"):format(table.concat(offRole, ", "), className))
      end
    end
  end
  if not statFlagged and scorer == "fmb" then
    local best, specName = Rules.FMBBestScore(link, who, equipLoc)
    if best and best <= 0 then
      add(D.HIGH, ("no value for %s in ForeverMyBIS"):format(
        specName and ("their spec (" .. specName .. ")") or ("any " .. className .. " spec")))
    end
  elseif not statFlagged and scorer == "flb" then
    local best, specName = Rules.FLBBestScore(link, who, equipLoc)
    if best and best <= 0 then
      add(D.HIGH, ("no value for %s in Forever Leveling BiS"):format(
        specName and ("their spec (" .. specName .. ")") or ("any " .. className .. " spec")))
    end
  elseif not statFlagged and scorer == "pawn" then
    local best = Rules.PawnBestScore(link, cls, equipLoc)
    if best and best <= 0 then
      add(D.HIGH, ("no value under any %s Pawn scale"):format(className))
    end
  end

  -- 4) Not an upgrade over what they wear (needs a gear scan). No verdict when
  -- the stats can't be compared.
  local slots = Rules.SlotsToCompare(equipLoc, who)
  if slots then
    local delta, tool, judgedFor, specName
    if scorer == "pawn" then
      delta = Rules.PawnUpgradeCheck(link, who, slots)
      tool, judgedFor = "Pawn", "under every " .. className .. " spec"
    else
      if scorer == "fmb" then
        delta, specName = Rules.FMBUpgradeCheck(link, who, slots)
        tool = "ForeverMyBIS"
      elseif scorer == "flb" then
        delta, specName = Rules.FLBUpgradeCheck(link, who, slots)
        tool = "Forever Leveling BiS"
      else
        delta, specName = Rules.OwnUpgradeCheck(link, who, slots)
        tool = "AntiGrief"
      end
      judgedFor = specName and ("for their spec (" .. specName .. ")") or ("for every " .. className .. " spec")
    end
    if delta and delta < 0 then
      -- our own weights are rougher: never more than Medium
      local sev = (delta <= -0.2 and scorer ~= "own") and D.HIGH or D.MEDIUM
      add(sev, ("not an upgrade: %s scores it %d%% below their current %s %s"):format(
        tool, math.floor(-delta * 100 + 0.5), _G[equipLoc] or "item", judgedFor))
    end
  end

  -- Context note for sellable loot
  if maxSev >= D.MEDIUM and bindType == 2 then
    add(D.LOW, "Bind on Equip, so it could be resold")
  end

  return findings, maxSev
end
