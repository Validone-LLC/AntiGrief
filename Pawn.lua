-- AntiGrief: optional Pawn scoring. Does nothing unless Pawn is loaded.
-- Checked against Pawn 2.14.13 (VgerMods/Pawn): PawnIsReady, PawnGetItemData,
-- PawnGetSingleValueFromItem, PawnGetAllScalesEx.

local _, ns = ...
local Rules = ns.Rules
local D = ns.Data

-- Before Pawn initializes, its API prints "ERROR: ..." lines to chat
-- (PawnCore.Fail) instead of raising, so pcall can't hide them: wait until
-- it's ready. Pawn 2.14 made PawnIsInitialized a local and offers
-- PawnIsReady(); older builds had the global.
local function Ready()
  if type(PawnIsReady) == "function" then
    local ok, ready = pcall(PawnIsReady)
    return ok and ready and true or false
  end
  return PawnIsInitialized and true or false
end

local function Available()
  local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Pawn")
  return (loaded and Ready() and type(PawnGetItemData) == "function"
    and type(PawnGetSingleValueFromItem) == "function") and true or false
end
Rules.PawnAvailable = Available

-- Built-in scale names look like "Classic":WARRIOR1, where the number is a
-- per-class index (not a spec ID). Match the token right after the last
-- colon, so WARRIOR can't match e.g. a DEMONHUNTER scale on HUNTER, and
-- custom scales without that shape are skipped.
local function ScaleClass(name)
  return name:match(":(%u+)%d*$")
end

local scaleCache = {}
local function ScalesForClass(classToken)
  if type(classToken) ~= "string" then return {} end
  if scaleCache[classToken] then return scaleCache[classToken] end
  local list = {}
  local all
  if Ready() and type(PawnGetAllScalesEx) == "function" then
    local ok, res = pcall(PawnGetAllScalesEx)
    if ok then all = res end
  end
  if type(all) ~= "table" then all = {} end
  for _, s in ipairs(all) do
    local name = (type(s) == "table") and s.Name or s
    if type(name) == "string" and ScaleClass(name) == classToken then list[#list + 1] = name end
  end
  if #list > 0 then scaleCache[classToken] = list end -- don't cache before Pawn is ready
  return list
end

local function Score(link, scale)
  local ok, item = pcall(PawnGetItemData, link)
  if not ok or not item then return nil end
  -- returns (Value, UnenchantedValue). Prefer the unenchanted value: a fresh
  -- drop has no enchant, their equipped gear may, and comparing enchanted
  -- gear to a bare drop would bias toward "not an upgrade".
  local ok2, v, unenchanted = pcall(PawnGetSingleValueFromItem, item, scale)
  if not ok2 then return nil end
  if type(unenchanted) == "number" then return unenchanted end
  if type(v) == "number" then return v end
end

-- Like ForeverMyBIS and Forever Leveling BiS: trinkets and relics (effects a
-- scale can't price) and items with nothing but armor or weapon damage (a
-- plain robe or staff for a caster) are never "no value".
local NO_VALUE_SKIP = { INVTYPE_TRINKET = true, INVTYPE_RELIC = true }
local BASE_STATS = { RESISTANCE0_NAME = true, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = true }

local function HasRealStats(link)
  local stats = D.GetItemStats and D.GetItemStats(link)
  if type(stats) ~= "table" then return false end
  for k, v in pairs(stats) do
    if not BASE_STATS[k] and (tonumber(v) or 0) ~= 0 then return true end
  end
  return false
end

-- Best score of an item across every scale for the class (nil = can't tell)
function Rules.PawnBestScore(link, classToken, equipLoc)
  if not Available() or NO_VALUE_SKIP[equipLoc] or not HasRealStats(link) then return nil end
  local best
  for _, scale in ipairs(ScalesForClass(classToken)) do
    local v = Score(link, scale)
    if v and (not best or v > best) then best = v end
  end
  return best
end

local NOISE = 0.5 -- within half a point of what they wear counts as even (as ForeverMyBIS)

-- Score of one item for the roller, the best of their class's scales
function Rules.PawnItemScore(link, who)
  if not Available() then return nil end
  local best
  for _, scale in ipairs(ScalesForClass(who.class)) do
    local v = Score(link, scale)
    if v and (not best or v > best) then best = v end
  end
  return best
end

-- Relative change vs their worst equipped item in the slot(s), best spec wins.
-- < 0 = worse under every spec. nil = no verdict: no Pawn, no scales, an empty
-- slot (always an upgrade), or worse than one ring while the other can't be
-- scored.
function Rules.PawnUpgradeCheck(link, who, slots)
  if not Available() or not who or not who.items or not slots then return nil end
  for _, slot in ipairs(slots) do
    if not who.items[slot] then return nil end -- empty slot: always an upgrade
  end
  local bestDelta, unknown
  for _, scale in ipairs(ScalesForClass(who.class)) do
    local new = Score(link, scale)
    local worst
    for _, slot in ipairs(slots) do
      local v = Score(who.items[slot], scale)
      if new and not v then unknown = true end
      if v and (not worst or v < worst) then worst = v end
    end
    if new and worst then
      local delta = (new >= worst - NOISE) and math.max(0, (new - worst) / math.max(worst, 1))
        or (new - worst) / math.max(worst, 1)
      if not bestDelta or delta > bestDelta then bestDelta = delta end
    end
  end
  if bestDelta and bestDelta < 0 and unknown then return nil end
  return bestDelta
end
