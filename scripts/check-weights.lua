-- Compares AntiGrief's own stat weights (Weights.lua) with ForeverMyBIS's
-- simulator-based ones, to see whether a patch has made ours out of date.
-- Development tool: not part of the addon. It only reads ForeverMyBIS's data.
--
--   lua scripts/check-weights.lua "<AddOns folder>/ForeverMyBis"
--
-- For every spec it takes pairs of real items for the same slot that a player
-- of that level could be choosing between, and asks both: is the first one
-- worse than the second?
--   flags    how often AntiGrief would call it a downgrade
--   wrong    of those, how many ForeverMyBIS rates equal or better (a player
--            would be flagged unfairly): the number that matters most
--   caught   of the pairs ForeverMyBIS rates 30%+ worse, how many we flag
-- A spec with a high "wrong" is marked; its weights need a look.

local dir = arg[1]
if not dir then
  io.stderr:write('usage: lua scripts/check-weights.lua "<AddOns folder>/ForeverMyBis"\n')
  os.exit(2)
end

local MARGIN, GAP = 0.15, 2 -- OWN_MARGIN and OWN_GAP in FLBiS.lua
local WRONG_MAX = 0.05 -- mark a spec above this share of unfair flags
local PAIRS_MAX = 400  -- pairs per slot, spec and level (evenly spread)

local root = (arg[0]:gsub("scripts[/\\][^/\\]*$", ""))
local own, fmb = {}, {}
assert(loadfile(root .. "Weights.lua"))("AntiGrief", own)
for _, f in ipairs({ "Specs", "Items", "Stats" }) do
  assert(loadfile(dir .. "/Data/" .. f .. ".lua"))("ForeverMyBis", fmb)
end

-- { class, our spec key, their spec key, armor letters worn, weapon kinds, off hand }
local SPECS = {
  { "WARRIOR", "arms", "warrior-arms" }, { "WARRIOR", "fury", "warrior-fury" },
  { "WARRIOR", "protection", "warrior-protection" },
  { "PALADIN", "holy", "paladin-holy" }, { "PALADIN", "protection", "paladin-protection" },
  { "PALADIN", "retribution", "paladin-retribution" },
  { "HUNTER", "beastmastery", "hunter-beast-mastery" }, { "HUNTER", "marksmanship", "hunter-marksmanship" },
  { "HUNTER", "survivalmelee", "hunter-survival" },
  { "ROGUE", "assassination", "rogue-assassination" }, { "ROGUE", "combat", "rogue-combat" },
  { "ROGUE", "subtlety", "rogue-subtlety" },
  { "PRIEST", "discipline", "priest-discipline" }, { "PRIEST", "holy", "priest-holy" },
  { "PRIEST", "shadow", "priest-shadow" },
  { "SHAMAN", "elemental", "shaman-elemental" }, { "SHAMAN", "enhancement", "shaman-enhancement" },
  { "SHAMAN", "restoration", "shaman-restoration" },
  { "MAGE", "arcane", "mage-arcane" }, { "MAGE", "fire", "mage-fire" }, { "MAGE", "frost", "mage-frost" },
  { "WARLOCK", "affliction", "warlock-affliction" }, { "WARLOCK", "demonology", "warlock-demonology" },
  { "WARLOCK", "destruction", "warlock-destruction" },
  { "DRUID", "balance", "druid-balance" }, { "DRUID", "feral", "druid-feral" },
  { "DRUID", "bear", "druid-feral-tank" }, { "DRUID", "restoration", "druid-restoration" },
}
local ARMOR = { WARRIOR = { "m", "p" }, PALADIN = { "m", "p" }, HUNTER = { "l", "m" }, SHAMAN = { "l", "m" },
  ROGUE = { "l", "l" }, DRUID = { "l", "l" }, PRIEST = { "c", "c" }, MAGE = { "c", "c" }, WARLOCK = { "c", "c" } }
local ARMOR_SLOTS = { head = true, shoulder = true, chest = true, wrist = true, hands = true, waist = true, legs = true, feet = true }
local WEAPON_KINDS = {
  WARRIOR = "|axe|mace|sword|dagger|fist weapon|two-hand axe|two-hand mace|two-hand sword|polearm|",
  PALADIN = "|axe|mace|sword|two-hand axe|two-hand mace|two-hand sword|polearm|",
  HUNTER = "|axe|sword|dagger|two-hand axe|two-hand sword|polearm|staff|bow|gun|crossbow|",
  ROGUE = "|axe|mace|sword|dagger|fist weapon|", PRIEST = "|mace|dagger|staff|wand|",
  SHAMAN = "|axe|mace|dagger|fist weapon|two-hand axe|two-hand mace|staff|",
  MAGE = "|sword|dagger|staff|wand|", WARLOCK = "|sword|dagger|staff|wand|",
  DRUID = "|mace|dagger|fist weapon|two-hand mace|staff|polearm|",
}
local PLAIN_SLOTS = { neck = true, back = true, finger = true }
local WEAPON_SLOTS = { ["one-hand"] = true, ["main-hand"] = true, ["two-hand"] = true, ranged = true }

-- Their stat names -> ours; ratings per 1%
local KEYS = {
  strength = "str", agility = "agi", stamina = "sta", intellect = "int", spirit = "spi", armor = "armor",
  bonusArmor = "armorbonus", attackPower = "atkpwr", rangedAttackPower = "rgdatkpwr", feralAttackPower = "feratkpwr",
  spellPower = "splpwr", spellDamage = "spldmg", healing = "splheal", spellPen = "splpen", mp5 = "manargn",
  arcaneDamage = "arcsplpwr", fireDamage = "firsplpwr", frostDamage = "frosplpwr", holyDamage = "holsplpwr",
  natureDamage = "natsplpwr", shadowDamage = "shasplpwr", defense = "defrtng", blockValue = "block",
}
local RATINGS = { hit = { "hitPct", 10 }, crit = { "critPct", 14 }, expertise = { "expPct", 10 },
  haste = { "hastePct", 10 },
  dodge = { "dodgePct", 12 }, parry = { "parryPct", 15 }, block = { "blockPct", 5 } }

local function Stats(id)
  local s = fmb.itemStats[id]
  if not s then return nil end
  local out, real = {}, false
  for k, v in s:gmatch("(%a+)(%-?[%d%.]+)") do
    local name = fmb.statCodes[k]
    if name then
      out[name] = tonumber(v)
      if name ~= "armor" and name ~= "dps" then real = true end
    end
    if k == "r" then return nil end -- a random suffix: its stats aren't here
  end
  return out, real
end

local function OwnScore(stats, w, slot)
  local v = 0
  for k, n in pairs(stats) do
    if KEYS[k] then v = v + n * (w[KEYS[k]] or 0) end
    if RATINGS[k] then v = v + n / RATINGS[k][2] * (w[RATINGS[k][1]] or 0) end
  end
  return v + (stats.dps or 0) * ((slot == "ranged" and w.rangedDps or slot ~= "ranged" and w.dps) or 0)
end

local function TheirScore(stats, w, slot)
  local v = 0
  for k, n in pairs(stats) do
    if k == "dps" then v = v + n * (w[slot == "ranged" and "rangedDps" or "weaponDps"] or 0) else v = v + n * (w[k] or 0) end
  end
  return v / 1000
end

local function Candidates(class, level)
  local bySlot = {}
  for id, it in pairs(fmb.items) do
    local req, slot = tonumber(it.r) or 0, it.s
    if slot and req > 0 and req <= level and req >= level - 12 then
      local fits = PLAIN_SLOTS[slot]
        or (ARMOR_SLOTS[slot] and it.am == ARMOR[class][level >= 40 and 2 or 1])
        or (WEAPON_SLOTS[slot] and it.wk and WEAPON_KINDS[class]:find("|" .. it.wk .. "|", 1, true))
      if fits then
        local stats, real = Stats(id)
        if stats and (real or stats.dps) then
          bySlot[slot] = bySlot[slot] or {}
          table.insert(bySlot[slot], { id = id, stats = stats })
        end
      end
    end
  end
  for _, list in pairs(bySlot) do table.sort(list, function(a, b) return a.id < b.id end) end
  return bySlot
end

local verbose = arg[2] == "-v"
local marked = 0
print(("%-24s %5s  %7s %6s %6s %7s"):format("spec", "level", "pairs", "flags", "wrong", "caught"))
for _, s in ipairs(SPECS) do
  local class, key, theirs = s[1], s[2], fmb.weights[s[3]]
  if not theirs then
    print(("%-24s not in ForeverMyBIS any more"):format(s[3]))
    marked = marked + 1
  else
    for _, level in ipairs({ 20, 40, 60 }) do
      local ow, tw = own.Weights.GetWeights(class, key, level), level >= 60 and theirs.max or theirs.lv
      local n, flags, wrong, bad, caught = 0, 0, 0, 0, 0
      local examples = {}
      for slot, list in pairs(Candidates(class, level)) do
        -- only what the player could sensibly wear: worth something to them
        local worn = {}
        for _, it in ipairs(list) do
          it.o, it.t = OwnScore(it.stats, ow, slot), TheirScore(it.stats, tw, slot)
          if it.t > 1 then worn[#worn + 1] = it end
        end
        local total = #worn * (#worn - 1)
        local step, i = math.max(1, total / PAIRS_MAX), 0
        local nextAt = 0
        for a = 1, #worn do
          for b = 1, #worn do
            if a ~= b then
              if i >= nextAt then
                nextAt = nextAt + step
                local drop, has = worn[a], worn[b]
                local flag = (drop.o - has.o) / math.max(has.o, 1) <= -MARGIN and has.o - drop.o > GAP
                local rel = (drop.t - has.t) / math.max(has.t, 1)
                n = n + 1
                if flag then
                  flags = flags + 1
                  if rel >= 0 then
                    wrong = wrong + 1
                    examples[#examples + 1] = { rel, fmb.items[drop.id].n, fmb.items[has.id].n, drop.o, has.o, drop.t, has.t }
                  end
                end
                if rel <= -0.3 then
                  bad = bad + 1
                  if flag then caught = caught + 1 end
                end
              end
              i = i + 1
            end
          end
        end
      end
      local share = flags > 0 and wrong / flags or 0
      local mark = share > WRONG_MAX
      if mark then marked = marked + 1 end
      print(("%-24s %5d  %7d %5.0f%% %5.1f%% %6.0f%%%s"):format(s[3], level, n, 100 * flags / math.max(n, 1),
        100 * share, 100 * caught / math.max(bad, 1), mark and "  <-- check" or ""))
      if verbose and mark then
        table.sort(examples, function(x, y) return x[1] > y[1] end)
        for i = 1, math.min(4, #examples) do
          local e = examples[i]
          print(("      %s over %s: ours %.0f vs %.0f, theirs %.0f vs %.0f"):format(e[2], e[3], e[4], e[5], e[6], e[7]))
        end
      end
    end
  end
end
print(marked == 0 and "all specs agree well enough" or (marked .. " row(s) to look at (-v shows examples)"))
os.exit(marked == 0 and 0 or 1)
