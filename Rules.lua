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
-- (5 came later: saved settings keep their numbers)
Rules.SCORER_AUTO, Rules.SCORER_FMB, Rules.SCORER_PAWN, Rules.SCORER_ILVL, Rules.SCORER_FLB = 1, 2, 3, 4, 5
Rules.SCORER_NAME = { "Automatic", "ForeverMyBIS", "Pawn", "Item level only", "Forever Leveling BiS" }

-- The addon that scores gear right now: "fmb", "flb", "pawn" or nil (item
-- level). Automatic prefers ForeverMyBIS, then Forever Leveling BiS, then
-- Pawn. A chosen addon that isn't loaded falls back to item level, not to
-- another addon.
function Rules.ActiveScorer()
  local choice = (ns.db and ns.db.scorer) or Rules.SCORER_AUTO
  local auto = (choice == Rules.SCORER_AUTO)
  if (auto or choice == Rules.SCORER_FMB) and Rules.FMBAvailable and Rules.FMBAvailable() then return "fmb" end
  if (auto or choice == Rules.SCORER_FLB) and Rules.FLBAvailable and Rules.FLBAvailable() then return "flb" end
  if (auto or choice == Rules.SCORER_PAWN) and Rules.PawnAvailable and Rules.PawnAvailable() then return "pawn" end
  return nil
end

local function ItemLevelOf(link)
  if not link then return nil end
  local getDetailed = (C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo
  local ilvl = getDetailed and getDetailed(link)
  if not ilvl or ilvl == 0 then ilvl = select(4, D.GetItemInfo(link)) end
  return ilvl
end
Rules.ItemLevelOf = ItemLevelOf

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

-- Returns findings ({sev, text} list), highest severity (0 = fits), item level.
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
  local ilvl = ItemLevelOf(link)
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

  -- 4) Not an upgrade over what they wear (needs a gear scan); the chosen
  -- scoring addon first, item level fallback
  local slots = D.SLOTS_FOR[equipLoc]
  if who.items and slots then
    local delta, tool, judgedFor
    if scorer == "fmb" then
      local specName
      delta, specName = Rules.FMBUpgradeCheck(link, who, slots)
      tool = "ForeverMyBIS"
      judgedFor = specName and ("for their spec (" .. specName .. ")") or ("for every " .. className .. " spec")
    elseif scorer == "flb" then
      local specName
      delta, specName = Rules.FLBUpgradeCheck(link, who, slots)
      tool = "Forever Leveling BiS"
      judgedFor = specName and ("for their spec (" .. specName .. ")") or ("for every " .. className .. " spec")
    elseif scorer == "pawn" then
      delta = Rules.PawnUpgradeCheck(link, who, slots)
      tool, judgedFor = "Pawn", "under every " .. className .. " spec"
    end
    if delta then
      if delta < 0 then
        local sev = (delta <= -0.2) and D.HIGH or D.MEDIUM
        add(sev, ("not an upgrade: %s scores it %d%% below their current %s %s"):format(
          tool, math.floor(-delta * 100 + 0.5), _G[equipLoc] or "item", judgedFor))
      end
    elseif ilvl then
      -- an empty slot always counts as an upgrade; otherwise compare to the
      -- lowest. A worn item that hasn't loaded might be the lowest: no verdict.
      local worst, worstLink, skip = nil, nil, false
      for _, slot in ipairs(slots) do
        local eq = who.items[slot]
        if not eq then
          skip = true
        else
          local eqLvl = ItemLevelOf(eq)
          if not eqLvl then
            skip = true
          elseif not worst or eqLvl < worst then
            worst, worstLink = eqLvl, eq
          end
        end
      end
      local margin = (ns.db and tonumber(ns.db.upgradeMargin)) or 8
      if not skip and worst and (worst - ilvl) >= margin then
        add(D.MEDIUM, ("not an upgrade: item level %d vs their %s (item level %d)"):format(ilvl, worstLink, worst))
      end
    end
  end

  -- Context note for sellable loot
  if maxSev >= D.MEDIUM and bindType == 2 then
    add(D.LOW, "Bind on Equip, so it could be resold")
  end

  return findings, maxSev, ilvl
end
