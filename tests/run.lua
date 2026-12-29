-- AntiGrief offline tests. Run from the repo root: lua tests/run.lua
-- Each test gets a fresh stub and a fresh load of the addon files in TOC
-- order, sharing one namespace table, as the client does.

local root = "."
do
  local script = arg and arg[0]
  local dir = script and script:match("^(.*)[/\\]tests[/\\][^/\\]+$")
  if dir and dir ~= "" then root = dir end
end
local function path(p) return root .. "/" .. p end

local ADDON = "AntiGrief"
-- Same order as AntiGrief.toc
local TOC = { "Data.lua", "Inspect.lua", "Weights.lua", "Rules.lua", "Pawn.lua", "FMB.lua", "FLBiS.lua", "Config.lua", "Notice.lua", "Minimap.lua", "LogWindow.lua", "LootUI.lua", "AntiGrief.lua" }
-- Config.lua (the options panel) is written separately; while it isn't in
-- the repo the suite runs without it.
local OPTIONAL = { ["Config.lua"] = true }

local function exists(p)
  local fh = io.open(p, "r")
  if fh then fh:close() return true end
  return false
end
local HAS_CONFIG = exists(path("Config.lua"))
if not HAS_CONFIG then print("NOTE  Config.lua not found: loading the addon without it\n") end

local S, ns

-- Load the addon files in TOC order into a fresh namespace
local function loadAddon()
  ns = {}
  for _, f in ipairs(TOC) do
    if not (OPTIONAL[f] and not exists(path(f))) then
      local chunk, err = loadfile(path(f))
      if not chunk then error("load " .. f .. ": " .. tostring(err), 0) end
      chunk(ADDON, ns)
    end
  end
end

-- setup(S), if given, runs after the stub loads and before the addon files
-- (for load-time state such as the client locale)
local function fresh(setup)
  S = assert(loadfile(path("tests/wowstub.lua")))()
  if setup then setup(S) end
  loadAddon()
  S.fire("ADDON_LOADED", ADDON)
end

---------------------------------------------------------------------------
-- Assertions
---------------------------------------------------------------------------
local function eq(actual, expected, what)
  if actual ~= expected then
    error(("%s: expected %s, got %s"):format(what or "value", tostring(expected), tostring(actual)), 2)
  end
end

local function ok(v, what)
  if not v then error(what or "assertion failed", 2) end
end

local function dump(findings)
  if not findings then return "nil" end
  local t = {}
  for _, f in ipairs(findings) do t[#t + 1] = ("[%d] %s"):format(f.sev, f.text) end
  return "{" .. table.concat(t, "; ") .. "}"
end

local function has(findings, sev, text)
  for _, f in ipairs(findings or {}) do
    if f.sev == sev and (not text or f.text:find(text, 1, true)) then return true end
  end
  return false
end

local function expectFinding(findings, sev, text)
  if not has(findings, sev, text) then
    error(("expected finding [%d] %q in %s"):format(sev, text or "*", dump(findings)), 2)
  end
end

local function expectNoFinding(findings, sev, text)
  if has(findings, sev, text) then
    error(("unexpected finding [%d] %q in %s"):format(sev, text or "*", dump(findings)), 2)
  end
end

---------------------------------------------------------------------------
-- Fixtures
---------------------------------------------------------------------------
local ARMOR, WEAPON = 4, 2
local CLOTH, LEATHER, PLATE = 1, 2, 4
local SWORD2, DAGGER = 8, 15

local I = {}
local function items()
  I.plateChest = S.AddItem { id = 1001, name = "Breastplate of Might", classID = ARMOR, subclassID = PLATE,
    subType = "Plate", equipLoc = "INVTYPE_CHEST", ilvl = 66, minLevel = 60,
    stats = { ITEM_MOD_STRENGTH_SHORT = 20, ITEM_MOD_STAMINA_SHORT = 28 } }
  I.plateChestBoE = S.AddItem { id = 1011, name = "Bloodforged Chestplate", classID = ARMOR, subclassID = PLATE,
    subType = "Plate", equipLoc = "INVTYPE_CHEST", ilvl = 60, minLevel = 55, bind = 2,
    stats = { ITEM_MOD_STRENGTH_SHORT = 15 } }
  I.spellDagger = S.AddItem { id = 1002, name = "Lightforged Blade", classID = WEAPON, subclassID = DAGGER,
    itemType = "Weapon", subType = "Daggers", equipLoc = "INVTYPE_WEAPON", ilvl = 60, minLevel = 55,
    stats = { ITEM_MOD_INTELLECT_SHORT = 10, ITEM_MOD_SPELL_POWER_SHORT = 30 } }
  I.robe58 = S.AddItem { id = 1003, name = "Robe of the Archmage", classID = ARMOR, subclassID = CLOTH,
    subType = "Cloth", equipLoc = "INVTYPE_ROBE", ilvl = 63, minLevel = 58,
    stats = { ITEM_MOD_INTELLECT_SHORT = 20 } }
  I.staminaSpellGloves = S.AddItem { id = 1004, name = "Shadowweave Grips", classID = ARMOR, subclassID = LEATHER,
    subType = "Leather", equipLoc = "INVTYPE_HAND", ilvl = 58, minLevel = 53,
    stats = { ITEM_MOD_STAMINA_SHORT = 10 },
    effects = { "Equip: Increases damage and healing done by magical spells and effects by up to 12." } }
  I.agiSpellGloves = S.AddItem { id = 1005, name = "Odd Gloves", classID = ARMOR, subclassID = LEATHER,
    subType = "Leather", equipLoc = "INVTYPE_HAND", ilvl = 58, minLevel = 53,
    stats = { ITEM_MOD_AGILITY_SHORT = 12 },
    effects = { "Equip: Increases damage done by Shadow spells and effects by up to 7." } }
  I.clothHelm52 = S.AddItem { id = 1006, name = "Cowl of Lesser Power", classID = ARMOR, subclassID = CLOTH,
    subType = "Cloth", equipLoc = "INVTYPE_HEAD", ilvl = 52, minLevel = 47,
    stats = { ITEM_MOD_INTELLECT_SHORT = 12 } }
  I.clothHelm63 = S.AddItem { id = 1007, name = "Cowl of Greater Power", classID = ARMOR, subclassID = CLOTH,
    subType = "Cloth", equipLoc = "INVTYPE_HEAD", ilvl = 63, minLevel = 58,
    stats = { ITEM_MOD_INTELLECT_SHORT = 20 } }
  I.clothHelm59 = S.AddItem { id = 1008, name = "Cowl of Middling Power", classID = ARMOR, subclassID = CLOTH,
    subType = "Cloth", equipLoc = "INVTYPE_HEAD", ilvl = 59, minLevel = 54,
    stats = { ITEM_MOD_INTELLECT_SHORT = 16 } }
  I.strIntPlate = S.AddItem { id = 1009, name = "Hybrid Pauldrons", classID = ARMOR, subclassID = PLATE,
    subType = "Plate", equipLoc = "INVTYPE_SHOULDER", ilvl = 60, minLevel = 55,
    stats = { ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_INTELLECT_SHORT = 10 } }
  I.ring55 = S.AddItem { id = 1010, name = "Band of Lesser Things", classID = ARMOR, subclassID = 0,
    subType = "Miscellaneous", equipLoc = "INVTYPE_FINGER", ilvl = 55, minLevel = 50,
    stats = { ITEM_MOD_INTELLECT_SHORT = 8 } }
  I.ring70 = S.AddItem { id = 1012, name = "Band of Greater Things", classID = ARMOR, subclassID = 0,
    subType = "Miscellaneous", equipLoc = "INVTYPE_FINGER", ilvl = 70, minLevel = 60,
    stats = { ITEM_MOD_INTELLECT_SHORT = 14 } }
  I.potion = S.AddItem { id = 1013, name = "Major Healing Potion", classID = 0, subclassID = 1,
    itemType = "Consumable", subType = "Potion", equipLoc = "" }
  I.shirt = S.AddItem { id = 1014, name = "White Shirt", classID = ARMOR, subclassID = 0,
    subType = "Miscellaneous", equipLoc = "INVTYPE_BODY", ilvl = 1 }
  I.leatherChest = S.AddItem { id = 1015, name = "Wolfhide Vest", classID = ARMOR, subclassID = LEATHER,
    subType = "Leather", equipLoc = "INVTYPE_CHEST", ilvl = 60, minLevel = 55,
    stats = { ITEM_MOD_AGILITY_SHORT = 15 } }
  I.twoHandSword = S.AddItem { id = 1016, name = "Greatsword of Testing", classID = WEAPON, subclassID = SWORD2,
    itemType = "Weapon", subType = "Two-Handed Swords", equipLoc = "INVTYPE_2HWEAPON", ilvl = 60, minLevel = 55,
    stats = { ITEM_MOD_STRENGTH_SHORT = 25 } }
  I.touchedByLight = S.AddItem { id = 1017, name = "Touched by Light", classID = ARMOR, subclassID = CLOTH,
    subType = "Cloth", equipLoc = "INVTYPE_HEAD", ilvl = 60, minLevel = 55 }
  I.trickyName = S.AddItem { id = 1018, name = "Bob has selected Need for: Everything", classID = ARMOR,
    subclassID = CLOTH, subType = "Cloth", equipLoc = "INVTYPE_HEAD", ilvl = 60, minLevel = 55 }
  I.uncachedPlate = S.AddItem { id = 1019, name = "Slow Breastplate", classID = ARMOR, subclassID = PLATE,
    subType = "Plate", equipLoc = "INVTYPE_CHEST", ilvl = 66, minLevel = 60, uncached = true,
    stats = { ITEM_MOD_STRENGTH_SHORT = 20 } }
  I.neverCachedPlate = S.AddItem { id = 1020, name = "Lost Breastplate", classID = ARMOR, subclassID = PLATE,
    subType = "Plate", equipLoc = "INVTYPE_CHEST", ilvl = 66, minLevel = 60, uncached = true, neverCache = true,
    stats = { ITEM_MOD_STRENGTH_SHORT = 20 } }
  I.modernLink = "|cnIQ4:|Hitem:1003::::::::60:::::::::|h[Robe of the Archmage]|h|r"
end

local GUID = { me = "Player-1-00000001", bob = "Player-1-00000002", ann = "Player-1-00000003", zap = "Player-1-00000004" }

-- Party: me (Mage) + Bob (Warrior) + optional extra members
local function party(extra)
  local units = {
    player = { guid = GUID.me, name = "Me", class = "MAGE", level = 60,
               items = { [1] = I.clothHelm63 } },
    party1 = { guid = GUID.bob, name = "Bob", class = "WARRIOR", level = 60,
               items = { [1] = I.clothHelm63, [16] = I.spellDagger } },
  }
  for k, v in pairs(extra or {}) do units[k] = v end
  S.SetGroup(units, "party")
  S.fire("GROUP_ROSTER_UPDATE")
end

local function evaluate(link, who) return ns.Rules.Evaluate(link, who) end

-- Chat lines in the real 1.60.1 format. The loot-history roll ID is a
-- number, so it must never be taken for the player name.
local ROLL_ID = 4242
local function NEED(name, link) return LOOT_ROLL_NEED:format(ROLL_ID, name, link) end
local function ROLLED(roll, link, name) return LOOT_ROLL_ROLLED_NEED:format(ROLL_ID, roll, link, name) end
local function SELF_NEED(link) return LOOT_ROLL_NEED_SELF:format(ROLL_ID, link) end
local function ROLE_BONUS(roll, link, name) return LOOT_ROLL_ROLLED_NEED_ROLE_BONUS:format(roll, link, name) end

---------------------------------------------------------------------------
-- Tests
---------------------------------------------------------------------------
local tests = {}
local function test(name, fn) tests[#tests + 1] = { name = name, fn = fn } end

-- Fit rules (spec cases) -------------------------------------------------

test("plate on a mage -> High", function()
  local f, sev = evaluate(I.plateChest, { name = "Zap", class = "MAGE", level = 60 })
  eq(sev, 3, "maxSev")
  expectFinding(f, 3, "Mage can't use Plate")
end)

test("spell-power dagger on a warrior -> High", function()
  local f, sev = evaluate(I.spellDagger, { name = "Bob", class = "WARRIOR", level = 60 })
  eq(sev, 3, "maxSev")
  expectFinding(f, 3, "(Intellect, spell power/healing) don't suit a Warrior")
  expectNoFinding(f, 3, "can't use")
end)

test("level-58 item on a level-45 -> fits (level requirement isn't judged)", function()
  local f, sev = evaluate(I.robe58, { name = "Zap", class = "MAGE", level = 45 })
  eq(sev, 0, "maxSev")
  eq(#f, 0, "no findings")
end)

test("Stamina + spell-damage Equip line on a rogue -> High (no duplicate Low)", function()
  local f, sev = evaluate(I.staminaSpellGloves, { name = "Sly", class = "ROGUE", level = 60 })
  eq(sev, 3, "maxSev")
  expectFinding(f, 3, "(spell power/healing) don't suit a Rogue")
  expectNoFinding(f, 1, "Equip/Use effect")
end)

test("Agility + spell-damage Equip line on a rogue -> Low note only", function()
  local f, sev = evaluate(I.agiSpellGloves, { name = "Sly", class = "ROGUE", level = 60 })
  eq(sev, 1, "maxSev")
  expectFinding(f, 1, "has an Equip/Use effect (spell power/healing) a Rogue can't use")
end)

test("own weights: clearly fewer useful stats than what they wear -> Medium", function()
  local f, sev = evaluate(I.clothHelm52, { name = "Zap", class = "MAGE", level = 60, items = { [1] = I.clothHelm63 } })
  eq(sev, 2, "maxSev")
  expectFinding(f, 2, "not an upgrade: AntiGrief scores it 40% below their current Head for every Mage spec")
  f = evaluate(I.clothHelm52, { name = "Zap", class = "MAGE", level = 60, spec = 63, items = { [1] = I.clothHelm63 } })
  expectFinding(f, 2, "below their current Head for their spec (Fire)")
end)

test("own weights: a little worse, or worse by a point or two, isn't flagged", function()
  local function helm(id, int)
    return S.AddItem { id = id, name = "Helm " .. id, classID = ARMOR, subclassID = CLOTH, subType = "Cloth",
      equipLoc = "INVTYPE_HEAD", stats = { ITEM_MOD_INTELLECT_SHORT = int } }
  end
  local function sevOf(drop, worn)
    local _, sev = evaluate(drop, { name = "Zap", class = "MAGE", level = 60, items = { [1] = worn } })
    return sev
  end
  eq(sevOf(helm(3201, 18), helm(3202, 20)), 0, "10% below")
  eq(sevOf(helm(3203, 1), helm(3204, 3)), 0, "two Intellect on low-level gear")
end)

test("own weights: the spec decides, and item level never does", function()
  local sta = S.AddItem { id = 3205, name = "Bulwark", classID = ARMOR, subclassID = PLATE, subType = "Plate",
    equipLoc = "INVTYPE_CHEST", ilvl = 80, stats = { ITEM_MOD_STAMINA_SHORT = 40, ITEM_MOD_STRENGTH_SHORT = 5 } }
  local str = S.AddItem { id = 3206, name = "Brute's Plate", classID = ARMOR, subclassID = PLATE, subType = "Plate",
    equipLoc = "INVTYPE_CHEST", ilvl = 40, stats = { ITEM_MOD_STRENGTH_SHORT = 30 } }
  local function sevOf(drop, worn, spec)
    local _, sev = evaluate(drop, { name = "Bob", class = "WARRIOR", level = 60, spec = spec, items = { [5] = worn } })
    return sev
  end
  eq(sevOf(sta, str, 71), 2, "Arms: a Stamina chest is worse, for all its item level")
  eq(sevOf(sta, str, 73), 0, "Protection: it's better")
  eq(sevOf(str, sta, 71), 0, "Arms: 40 item levels lower is fine")
  eq(sevOf(sta, str, nil), 0, "spec unknown: it could be a Protection warrior")
end)

test("own weights: every spec AntiGrief can detect has weights", function()
  for class, specs in pairs({ WARRIOR = { 71, 72, 73 }, PALADIN = { 65, 66, 70 }, HUNTER = { 253, 254, 255 },
      ROGUE = { 259, 260, 261 }, PRIEST = { 256, 257, 258 }, SHAMAN = { 262, 263, 264 }, MAGE = { 62, 63, 64 },
      WARLOCK = { 265, 266, 267 }, DRUID = { 102, 103, 105 } }) do
    for _, key in ipairs(ns.Weights.GetSpecs(class)) do ok(ns.Weights.GetWeights(class, key, 60), class .. " " .. key) end
    for _, spec in ipairs(specs) do
      local v = ns.Rules.OwnItemScore(I.staminaSpellGloves, { class = class, level = 60, spec = spec }, 10)
      ok(v and v > 0, class .. " " .. spec .. " scores")
      local _, name = ns.Rules.OwnUpgradeCheck(I.clothHelm52, { class = class, level = 60, spec = spec, items = { [1] = I.clothHelm63 } }, { 1 })
      ok(name, class .. " " .. spec .. " is judged by its own spec")
    end
  end
end)

local function meleeWeapon(id, equipLoc, dps, subclassID)
  return S.AddItem { id = id, name = "Weapon " .. id, classID = WEAPON, subclassID = subclassID or 7, itemType = "Weapon",
    subType = "One-Handed Swords", equipLoc = equipLoc, stats = { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = dps } }
end

test("weapons: a one-hander is compared with the hand it would go in", function()
  local good, poor = meleeWeapon(3211, "INVTYPE_WEAPON", 50), meleeWeapon(3212, "INVTYPE_WEAPON", 20)
  local drop, great = meleeWeapon(3213, "INVTYPE_WEAPON", 35), meleeWeapon(3214, "INVTYPE_2HWEAPON", 70, SWORD2)
  local shield = S.AddItem { id = 3215, name = "Wall", classID = ARMOR, subclassID = 6, subType = "Shields",
    equipLoc = "INVTYPE_SHIELD", stats = { ITEM_MOD_STAMINA_SHORT = 1 } }
  local orb = S.AddItem { id = 3216, name = "Orb", classID = ARMOR, subclassID = 0, subType = "Miscellaneous",
    equipLoc = "INVTYPE_HOLDABLE", stats = { ITEM_MOD_STAMINA_SHORT = 1 } }
  local function sevOf(item, main, off, class, spec)
    local _, sev = evaluate(item, { name = "Bob", class = class or "WARRIOR", level = 60, spec = spec,
      items = { [16] = main, [17] = off } })
    return sev
  end
  eq(sevOf(drop, good, shield), 2, "with a shield: against the main hand only")
  eq(sevOf(drop, good, orb), 2, "with a held off-hand item: the same")
  eq(sevOf(drop, good, poor), 0, "two weapons: better than the off-hand one")
  eq(sevOf(drop, good, good), 2, "two weapons, both better")
  eq(sevOf(drop, good, nil), 0, "a warrior's empty off hand can take it")
  eq(sevOf(drop, good, nil, "PALADIN", 70), 2, "a paladin's can't")
  eq(sevOf(drop, good, nil, "PALADIN"), 0, "spec unknown: weapon damage is nothing to a Holy paladin")
  eq(sevOf(drop, great, nil), 0, "not compared with a two-hander")
  local offhander = meleeWeapon(3217, "INVTYPE_WEAPONOFFHAND", 1)
  eq(sevOf(offhander, good, shield), 0, "an off-hand weapon isn't compared with a shield")
  eq(sevOf(offhander, good, good), 2, "but with the weapon there")
end)

test("own weights: no ring verdict unless both worn ones can be scored", function()
  local who = { name = "Zap", class = "MAGE", level = 60, items = { [11] = I.ring70, [12] = I.ring70 } }
  local slots = { 11, 12 }
  local other = S.AddItem { id = 3221, name = "Unread Band", classID = ARMOR, subclassID = 0, subType = "Miscellaneous",
    equipLoc = "INVTYPE_FINGER", stats = {} }
  ok((ns.Rules.OwnUpgradeCheck(I.ring55, who, slots) or 0) < 0, "own: worse than both")
  who.items[12] = other
  eq(ns.Rules.OwnUpgradeCheck(I.ring55, who, slots), nil, "own: one unknown")
  local d = ns.Rules.OwnUpgradeCheck(I.ring70, { class = "MAGE", level = 60, items = { [11] = I.ring55, [12] = other } }, slots)
  ok(d and d > 0, "better than the one that is known: still an upgrade")
end)

test("empty slot counts as an upgrade; not scanned skips the check", function()
  local _, sev = evaluate(I.clothHelm52, { name = "Zap", class = "MAGE", level = 60, items = {} })
  eq(sev, 0, "empty slot")
  local _, sev2 = evaluate(I.clothHelm52, { name = "Zap", class = "MAGE", level = 60 })
  eq(sev2, 0, "not scanned")
end)

test("rings: lowest of both slots, empty ring slot = upgrade", function()
  local who = { name = "Zap", class = "MAGE", level = 60, items = { [11] = I.ring70 } }
  local _, sev = evaluate(I.ring55, who)
  eq(sev, 0, "one ring slot empty")
  who.items[12] = I.ring70
  local f, sev2 = evaluate(I.ring55, who)
  eq(sev2, 2, "both slots higher")
  expectFinding(f, 2, "below their current Finger")
end)

test("BoE note appended to Medium/High findings only", function()
  local f, sev = evaluate(I.plateChestBoE, { name = "Zap", class = "MAGE", level = 60 })
  eq(sev, 3, "maxSev")
  expectFinding(f, 1, "Bind on Equip, so it could be resold")
  local f2, sev2 = evaluate(I.plateChestBoE, { name = "Bob", class = "WARRIOR", level = 60 })
  eq(sev2, 0, "fits warrior")
  expectNoFinding(f2, 1, "Bind on Equip")
end)

test("mixed Str/Int plate does not flag a warrior", function()
  local f, sev = evaluate(I.strIntPlate, { name = "Bob", class = "WARRIOR", level = 60 })
  eq(sev, 0, "maxSev " .. dump(f))
  eq(#f, 0, "finding count")
end)

test("plate gated until 40 for a level-30 warrior", function()
  local f, sev = evaluate(I.plateChest, { name = "Bob", class = "WARRIOR", level = 30 })
  eq(sev, 3, "maxSev")
  expectFinding(f, 3, "can't wear Plate until level 40")
end)

test("leather on a level-60 warrior -> Low lower-armor note", function()
  local f, sev = evaluate(I.leatherChest, { name = "Bob", class = "WARRIOR", level = 60 })
  eq(sev, 1, "maxSev " .. dump(f))
  expectFinding(f, 1, "Leather is a lower armor type than a Warrior normally wears")
end)

test("priest can't use two-handed swords", function()
  local f, sev = evaluate(I.twoHandSword, { name = "Pri", class = "PRIEST", level = 60 })
  eq(sev, 3, "maxSev")
  expectFinding(f, 3, "Priest can't use Two-Handed Swords")
end)

test("Forever weapons: rogue 1H axe and druid polearm allowed; rogue 2H axe and paladin dagger flagged", function()
  local function weapon(id, name, subclassID, subType, equipLoc)
    return S.AddItem { id = id, name = name, classID = WEAPON, subclassID = subclassID, itemType = "Weapon",
      subType = subType, equipLoc = equipLoc, ilvl = 60, minLevel = 55, stats = { ITEM_MOD_STAMINA_SHORT = 10 } }
  end
  local axe1 = weapon(1101, "Test Hatchet", 0, "One-Handed Axes", "INVTYPE_WEAPON")
  local axe2 = weapon(1102, "Test Greataxe", 1, "Two-Handed Axes", "INVTYPE_2HWEAPON")
  local polearm = weapon(1103, "Test Halberd", 6, "Polearms", "INVTYPE_2HWEAPON")
  local dagger = weapon(1104, "Test Shiv", DAGGER, "Daggers", "INVTYPE_WEAPON")
  local rogue = { name = "Rog", class = "ROGUE", level = 60 }
  local druid = { name = "Dru", class = "DRUID", level = 60 }
  local paladin = { name = "Pal", class = "PALADIN", level = 60 }

  local f = evaluate(axe1, rogue)
  expectNoFinding(f, 3, "can't use")
  f = evaluate(polearm, druid)
  expectNoFinding(f, 3, "can't use")
  f = evaluate(axe2, rogue)
  expectFinding(f, 3, "Rogue can't use Two-Handed Axes")
  f = evaluate(dagger, paladin)
  expectFinding(f, 3, "Paladin can't use Daggers")
end)

test("hybrid spec: Holy paladin flags Strength plate, Retribution and unknown don't", function()
  local link = I.plateChest
  local _, holy = evaluate(link, { name = "Pal", class = "PALADIN", level = 60, spec = 65 })
  eq(holy, 3, "holy")
  local _, ret = evaluate(link, { name = "Pal", class = "PALADIN", level = 60, spec = 70 })
  eq(ret, 0, "ret")
  local _, unknown = evaluate(link, { name = "Pal", class = "PALADIN", level = 60 })
  eq(unknown, 0, "unknown spec")
end)

test("non-gear and ignored slots are not judged", function()
  eq(evaluate(I.potion, { name = "Bob", class = "WARRIOR", level = 60 }), nil, "potion")
  eq(evaluate(I.shirt, { name = "Bob", class = "WARRIOR", level = 60 }), nil, "shirt")
  eq(evaluate(I.plateChest, { name = "Bob" }), nil, "no class")
end)

-- Fit rules: effect lines, skips, gates, roles, resists ----------------------

local function ring(id, name, effects, stats)
  return S.AddItem { id = id, name = name, classID = ARMOR, subclassID = 0, subType = "Miscellaneous",
    equipLoc = "INVTYPE_FINGER", ilvl = 60, minLevel = 55, stats = stats, effects = effects }
end

test("effects: 'critical strike with spells' counts as Caster, not attack power", function()
  local spellCrit = ring(3001, "Ring of Spell Crit",
    { "Equip: Improves your chance to get a critical strike with spells by 1%." })
  local f, sev = evaluate(spellCrit, { name = "Bob", class = "WARRIOR", level = 60 })
  eq(sev, 3, "spell-crit ring on a warrior")
  expectFinding(f, 3, "(spell power/healing) don't suit a Warrior")
  local meleeCrit = ring(3002, "Ring of Melee Crit",
    { "Equip: Improves your chance to get a critical strike by 1%." })
  local f2, sev2 = evaluate(meleeCrit, { name = "Zap", class = "MAGE", level = 60 })
  eq(sev2, 3, "melee-crit ring on a mage")
  expectFinding(f2, 3, "(attack power) don't suit a Mage")
  local _, sev3 = evaluate(meleeCrit, { name = "Bob", class = "WARRIOR", level = 60 })
  eq(sev3, 0, "melee-crit ring fits a warrior")
end)

test("effects: Use: and Chance on hit: lines count; other lines don't", function()
  local useTrinket = S.AddItem { id = 3003, name = "Badge of Fury", classID = ARMOR, subclassID = 0,
    subType = "Miscellaneous", equipLoc = "INVTYPE_TRINKET", ilvl = 60, minLevel = 55,
    effects = { "Use: Increases attack power by 200 for 20 sec." } }
  local f, sev = evaluate(useTrinket, { name = "Pri", class = "PRIEST", level = 60 })
  eq(sev, 3, "Use: attack power trinket on a priest")
  expectFinding(f, 3, "(attack power) don't suit a Priest")
  local procDagger = S.AddItem { id = 3004, name = "Frenzy Shiv", classID = WEAPON, subclassID = DAGGER,
    itemType = "Weapon", subType = "Daggers", equipLoc = "INVTYPE_WEAPON", ilvl = 60, minLevel = 55,
    effects = { "Chance on hit: Increases your attack power by 50 for 10 sec." } }
  local _, sev2 = evaluate(procDagger, { name = "Zap", class = "MAGE", level = 60 })
  eq(sev2, 3, "Chance on hit: attack power dagger on a mage")
  local setTrinket = S.AddItem { id = 3005, name = "Badge of Nothing", classID = ARMOR, subclassID = 0,
    subType = "Miscellaneous", equipLoc = "INVTYPE_TRINKET", ilvl = 60, minLevel = 55,
    effects = { "(2) Set: Increases attack power by 20." } }
  local _, sev3 = evaluate(setTrinket, { name = "Pri", class = "PRIEST", level = 60 })
  eq(sev3, 0, "a non-trigger line is ignored")
end)

test("effects: English-only; a deDE client skips the effect check", function()
  fresh(function(s) s.locale = "deDE" end)
  items()
  eq(ns.Data.EFFECT_KEYWORDS_ACTIVE, false, "keywords off on deDE")
  local f, sev = evaluate(I.staminaSpellGloves, { name = "Sly", class = "ROGUE", level = 60 })
  eq(sev, 0, "Stamina + spell Equip line on a rogue passes on deDE " .. dump(f))
  local _, sev2 = evaluate(I.spellDagger, { name = "Bob", class = "WARRIOR", level = 60 })
  eq(sev2, 3, "plain stat check still runs on deDE")
end)

test("skips: cloak armor type is not judged; its stats still are", function()
  local agiCloak = S.AddItem { id = 3006, name = "Cloak of Agility", classID = ARMOR, subclassID = CLOTH,
    subType = "Cloth", equipLoc = "INVTYPE_CLOAK", ilvl = 60, minLevel = 55, stats = { ITEM_MOD_AGILITY_SHORT = 10 } }
  local f, sev = evaluate(agiCloak, { name = "Bob", class = "WARRIOR", level = 60 })
  eq(sev, 0, "cloth cloak on a warrior " .. dump(f))
  local intCloak = S.AddItem { id = 3007, name = "Cloak of Intellect", classID = ARMOR, subclassID = CLOTH,
    subType = "Cloth", equipLoc = "INVTYPE_CLOAK", ilvl = 60, minLevel = 55, stats = { ITEM_MOD_INTELLECT_SHORT = 10 } }
  local _, sev2 = evaluate(intCloak, { name = "Bob", class = "WARRIOR", level = 60 })
  eq(sev2, 3, "Int cloak on a warrior: stat check still runs")
end)

test("skips: fishing poles and misc weapons are not type-checked", function()
  local pole = S.AddItem { id = 3008, name = "Big Iron Fishing Pole", classID = WEAPON, subclassID = 20,
    itemType = "Weapon", subType = "Fishing Poles", equipLoc = "INVTYPE_2HWEAPON", ilvl = 30, minLevel = 20 }
  local misc = S.AddItem { id = 3009, name = "Skinning Knife", classID = WEAPON, subclassID = 14,
    itemType = "Weapon", subType = "Miscellaneous", equipLoc = "INVTYPE_WEAPON", ilvl = 10, minLevel = 5 }
  local f, sev = evaluate(pole, { name = "Zap", class = "MAGE", level = 60 })
  eq(sev, 0, "fishing pole on a mage " .. dump(f))
  local f2, sev2 = evaluate(misc, { name = "Zap", class = "MAGE", level = 60 })
  eq(sev2, 0, "misc weapon on a mage " .. dump(f2))
end)

test("gates: mail at 40 for hunters and shamans; lower-armor note follows the gate", function()
  local mail = S.AddItem { id = 3010, name = "Chain Hauberk", classID = ARMOR, subclassID = 3, subType = "Mail",
    equipLoc = "INVTYPE_CHEST", ilvl = 40, minLevel = 35, stats = { ITEM_MOD_AGILITY_SHORT = 5 } }
  local hunterF, hunter30 = evaluate(mail, { name = "Hun", class = "HUNTER", level = 30 })
  eq(hunter30, 3, "mail on a level-30 hunter")
  expectFinding(hunterF, 3, "Hunter can't wear Mail until level 40")
  local shamanF, shaman30 = evaluate(mail, { name = "Sha", class = "SHAMAN", level = 30 })
  eq(shaman30, 3, "mail on a level-30 shaman")
  expectFinding(shamanF, 3, "Shaman can't wear Mail until level 40")
  local _, hunter40 = evaluate(mail, { name = "Hun", class = "HUNTER", level = 40 })
  eq(hunter40, 0, "mail on a level-40 hunter")
  local leather = S.AddItem { id = 3011, name = "Hide Vest", classID = ARMOR, subclassID = LEATHER, subType = "Leather",
    equipLoc = "INVTYPE_CHEST", ilvl = 30, minLevel = 25, stats = { ITEM_MOD_AGILITY_SHORT = 5 } }
  local _, leather30 = evaluate(leather, { name = "Hun", class = "HUNTER", level = 30 })
  eq(leather30, 0, "leather is best-available for a level-30 hunter")
  local _, leather60 = evaluate(leather, { name = "Hun", class = "HUNTER", level = 60 })
  eq(leather60, 1, "leather is a lower type for a level-60 hunter")
  local cloth = S.AddItem { id = 3012, name = "Linen Vest", classID = ARMOR, subclassID = CLOTH, subType = "Cloth",
    equipLoc = "INVTYPE_CHEST", ilvl = 30, minLevel = 25, stats = { ITEM_MOD_AGILITY_SHORT = 5 } }
  local clothF, cloth30 = evaluate(cloth, { name = "Hun", class = "HUNTER", level = 30 })
  eq(cloth30, 1, "cloth on a level-30 hunter")
  expectFinding(clothF, 1, "Cloth is a lower armor type than a Hunter normally wears")
end)

test("roles: an unmapped Healer spec is treated as a caster", function()
  local roles = { [999] = "HEALER", [998] = "DAMAGER" }
  GetSpecializationInfoByID = function(id) return id, "Spec", "", 0, roles[id], "PALADIN", "Paladin" end
  local f, sev = evaluate(I.plateChest, { name = "Pal", class = "PALADIN", level = 60, spec = 999 })
  eq(sev, 3, "Strength plate on an unmapped healer spec")
  expectFinding(f, 3, "(Strength) don't suit a Paladin")
  local _, sev2 = evaluate(I.plateChest, { name = "Pal", class = "PALADIN", level = 60, spec = 998 })
  eq(sev2, 0, "unmapped damage spec falls back to the class-wide set")
end)

test("stats: a resist-only item isn't Caster (deviation D-2)", function()
  local resistPlate = S.AddItem { id = 3013, name = "Warded Breastplate", classID = ARMOR, subclassID = PLATE,
    subType = "Plate", equipLoc = "INVTYPE_CHEST", ilvl = 60, minLevel = 55,
    stats = { ITEM_MOD_SPELL_RESISTANCE_ALL_SCHOOLS_SHORT = 10, ITEM_MOD_CRIT_TAKEN_SPELL_RATING_SHORT = 5,
              ITEM_MOD_STAMINA_SHORT = 12 } }
  local f, sev = evaluate(resistPlate, { name = "Bob", class = "WARRIOR", level = 60 })
  eq(sev, 0, "resist-only plate on a warrior " .. dump(f))
end)

test("BoE note is added to a Medium-only finding", function()
  local boeHelm = S.AddItem { id = 3014, name = "Cowl of Resale", classID = ARMOR, subclassID = CLOTH,
    subType = "Cloth", equipLoc = "INVTYPE_HEAD", ilvl = 50, minLevel = 45, bind = 2,
    stats = { ITEM_MOD_INTELLECT_SHORT = 10 } }
  local f, sev = evaluate(boeHelm, { name = "Zap", class = "MAGE", level = 60, items = { [1] = I.clothHelm63 } })
  eq(sev, 2, "Medium only")
  expectFinding(f, 2, "not an upgrade: AntiGrief scores it 50% below")
  expectFinding(f, 1, "Bind on Equip, so it could be resold")
  eq(#f, 2, "exactly the Medium finding and the BoE note")
end)

-- Pattern building ---------------------------------------------------------

local REAL_NEED_PAT    = "^|HlootHistory:(%d+)|h%[Loot%]|h: (.+) has selected Need for: (.+)$"
local REAL_ROLLED_PAT  = "^|HlootHistory:(%d+)|h%[Loot%]|h: Need Roll %- (%d+) for (.+) by (.+)$"
local ROLE_BONUS_PAT   = "^Need Roll %- (%d+) for (.+) by (.+) %+ Role Bonus$"

test("BuildPattern: real 1.60.1 LOOT_ROLL_NEED", function()
  eq(ns._test.BuildPattern(LOOT_ROLL_NEED), REAL_NEED_PAT, "pattern")
end)

test("BuildPattern: real 1.60.1 LOOT_ROLL_ROLLED_NEED and ROLE_BONUS", function()
  eq(ns._test.BuildPattern(LOOT_ROLL_ROLLED_NEED), REAL_ROLLED_PAT, "rolled")
  eq(ns._test.BuildPattern(LOOT_ROLL_ROLLED_NEED_ROLE_BONUS), ROLE_BONUS_PAT, "role bonus")
end)

test("BuildPattern: spec's older English strings", function()
  eq(ns._test.BuildPattern(S.OLD_LOOT.LOOT_ROLL_NEED), "^(.+) has selected Need for: (.+)$", "need")
  eq(ns._test.BuildPattern(S.OLD_LOOT.LOOT_ROLL_ROLLED_NEED), "^Need Roll %- (%d+) for (.+) by (.+)$", "rolled")
end)

test("BuildPattern: positional, %% literal, magic chars, trailing text, no captures", function()
  local B = ns._test.BuildPattern
  eq(B("%2$s rolls Need on %1$s"), "^(.+) rolls Need on (.+)$", "positional")
  eq(B("Roll %1$d by %2$s"), "^Roll (%d+) by (.+)$", "positional %d")
  eq(B("100%% of %s"), "^100%% of (.+)$", "%% literal")
  eq(B("(%s) [x]"), "^%((.+)%) %[x%]$", "magic chars")
  eq(B("%s gets %s."), "^(.+) gets (.+)%.$", "trailing text")
  eq(B("50%x %s"), "^50%%x (.+)$", "stray percent")
  eq(B("Hello"), nil, "no captures")
  eq(B(""), nil, "empty")
  eq(B(nil), nil, "nil")
end)

test("BuildPattern output matches the formatted real strings", function()
  local B = ns._test.BuildPattern
  local id, a, b = NEED("Bob", "X"):match(B(LOOT_ROLL_NEED))
  eq(id, "4242", "loot id"); eq(a, "Bob", "need name"); eq(b, "X", "need item")
  local id2, n, i, p = ROLLED(42, "X", "Bob"):match(B(LOOT_ROLL_ROLLED_NEED))
  eq(id2, "4242", "loot id"); eq(n, "42", "roll"); eq(i, "X", "item"); eq(p, "Bob", "name")
end)

test("InitPatterns: idempotent, all three strings, most specific first", function()
  local pats = ns._test.patterns
  eq(#pats, 3, "pattern count")
  ns._test.InitPatterns()
  eq(#pats, 3, "pattern count after re-init")
  for i = 2, #pats do ok(#pats[i - 1] >= #pats[i], "sorted longest first") end
end)

-- Need-line parsing (real 1.60.1 format) -----------------------------------

test("ParseNeed: select line; loot-history ID never taken as the name", function()
  local name, link = ns._test.ParseNeed(NEED("Bob", I.robe58))
  eq(name, "Bob", "name"); eq(link, I.robe58, "link")
end)

test("ParseNeed: rolled line (both numbers skipped)", function()
  local name, link = ns._test.ParseNeed(ROLLED(87, I.robe58, "Bob"))
  eq(name, "Bob", "name"); eq(link, I.robe58, "link")
end)

test("ParseNeed: role-bonus line", function()
  local name, link = ns._test.ParseNeed(ROLE_BONUS(87, I.robe58, "Bob"))
  eq(name, "Bob", "name"); eq(link, I.robe58, "link")
end)

test("ParseNeed: item name containing ' by ' in the rolled line", function()
  local name, link = ns._test.ParseNeed(ROLLED(12, I.touchedByLight, "Bob"))
  eq(name, "Bob", "name"); eq(link, I.touchedByLight, "link")
end)

test("ParseNeed: item name containing the separator itself", function()
  local name, link = ns._test.ParseNeed(NEED("Ann", I.trickyName))
  eq(name, "Ann", "name"); eq(link, I.trickyName, "link")
end)

test("ParseNeed: player hyperlink and colour-coded names", function()
  local P = ns._test.ParseNeed
  local name = P(NEED("|Hplayer:Bob-Stormrage:42:PARTY|h[Bob]|h", I.robe58))
  eq(name, "Bob-Stormrage", "player link")
  name = P(NEED("|cffc79c6eBob|r", I.robe58))
  eq(name, "Bob", "colour code")
end)

test("ParseNeed: modern |cnIQ4: link colour", function()
  local name, link = ns._test.ParseNeed(NEED("Bob", I.modernLink))
  eq(name, "Bob", "name"); eq(link, I.modernLink, "link")
end)

test("ParseNeed: own, Greed and link-less lines are ignored", function()
  local P = ns._test.ParseNeed
  eq(P(SELF_NEED(I.robe58)), nil, "own roll (real format)")
  eq(P(("|HlootHistory:%d|h[Loot]|h: Bob has selected Greed for: %s"):format(ROLL_ID, I.robe58)), nil, "greed")
  eq(P(NEED("Bob", "nothing")), nil, "no link")
  eq(P(""), nil, "empty")
end)

-- Need-line parsing (spec's older format, extra coverage) ------------------

test("ParseNeed (old format): select, rolled, self, role bonus", function()
  S.UseOldLootStrings()
  ns._test.InitPatterns()
  local O, P = S.OLD_LOOT, ns._test.ParseNeed
  local name, link = P(O.LOOT_ROLL_NEED:format("Bob", I.robe58))
  eq(name, "Bob", "select name"); eq(link, I.robe58, "select link")
  name = P(O.LOOT_ROLL_ROLLED_NEED:format(87, I.touchedByLight, "Bob"))
  eq(name, "Bob", "rolled name")
  eq(P(O.LOOT_ROLL_NEED_SELF:format(I.robe58)), nil, "self")
  -- the old rolled pattern also matches a role-bonus line ("Bob + Role Bonus");
  -- the longer role-bonus pattern must win
  name = P(ROLE_BONUS(87, I.robe58, "Bob"))
  eq(name, "Bob", "role bonus name")
end)

test("ParseNeed: locale that reorders arguments", function()
  LOOT_ROLL_NEED = "%2$s: Need from %1$s"
  ns._test.InitPatterns()
  local name, link = ns._test.ParseNeed(I.robe58 .. ": Need from Bob")
  eq(name, "Bob", "name"); eq(link, I.robe58, "link")
end)

-- End to end: chat line -> alert ------------------------------------------

test("Need select + result lines alert once; again after 60 s", function()
  party()
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  S.fire("CHAT_MSG_LOOT", ROLLED(77, I.spellDagger, "Bob"))
  eq(S.chatCount("rolled Need on"), 1, "alerts")
  eq(S.chatCount("Bob|r rolled Need on " .. I.spellDagger .. ": |cffff4040stats/effects (Intellect, spell power/healing) don't suit a Warrior (High)|r"), 1, "one-line alert")
  eq(S.sounds, 0, "Need rolls are silent")
  eq(#S.banners, 1, "banners")
  eq(#ns.db.log, 1, "log entries")
  eq(S.chatCount("gear not scanned"), 1, "unscanned note")
  S.advance(61)
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(S.chatCount("rolled Need on"), 2, "alerts after window")
end)

test("no alert: own roll, below threshold, disabled, secret, not grouped", function()
  party()
  S.fire("CHAT_MSG_LOOT", NEED("Me", I.plateChest))        -- self
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.leatherChest))     -- Low only
  ns.db.minSeverity = 3
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58 ))          -- would be High...
  eq(S.chatCount("rolled Need on"), 1, "High still alerts at sev 3")
  ns.db.enabled = false
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  ns.db.enabled = true
  local secret = NEED("Bob", I.staminaSpellGloves) -- High for a warrior
  S.secret[secret] = true
  S.fire("CHAT_MSG_LOOT", secret)
  S.SetGroup(S.units, nil)
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(S.chatCount("rolled Need on"), 1, "alerts")
end)

test("uncached item: the retry itself alerts once the item is cached", function()
  party()
  S.units.party1.class = "MAGE"
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.uncachedPlate)) -- the only chat line
  eq(S.chatCount("rolled Need on"), 0, "no alert before cache")
  eq(S.loadRequests, 1, "requested item data")
  S.advance(1)
  eq(S.chatCount("rolled Need on"), 1, "alert from the 1 s retry")
  eq(S.chatCount("item info not loaded"), 0, "item was loaded: full checks ran")
end)

test("never-cached item: alert says only type checks ran", function()
  party()
  S.units.party1.class = "MAGE"
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.neverCachedPlate))
  S.advance(3)
  eq(S.chatCount("rolled Need on"), 1, "alert")
  eq(S.chatCount("item info not loaded"), 1, "not-loaded note")
end)

test("never-cached item: judged after 3 retries with instant info", function()
  party()
  S.units.party1.class = "MAGE"
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.neverCachedPlate))
  S.advance(2.5)
  eq(S.chatCount("rolled Need on"), 0, "still retrying")
  S.advance(1)
  eq(S.chatCount("rolled Need on"), 1, "alert after retries")
  eq(S.loadRequests, 3, "load requests")
end)

test("announce goes to PARTY, also when LE_PARTY_CATEGORY_INSTANCE is missing", function()
  party()
  ns.db.announce = true
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(#S.sent, 1, "sent")
  eq(S.sent[1].channel, "PARTY", "channel")
  LE_PARTY_CATEGORY_INSTANCE = nil
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58))
  eq(#S.sent, 1, "rate limit: a second announcement within 30 s is held back")
  S.advance(31)
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.staminaSpellGloves))
  eq(#S.sent, 2, "sent")
  eq(S.sent[2].channel, "PARTY", "channel without constant")
  ok(not S.sent[1].msg:lower():find("ninja", 1, true), "wording")
  eq(S.sent[1].msg, "[AntiGrief] Bob's Need on " .. I.spellDagger
    .. " doesn't look like a fit: stats/effects (Intellect, spell power/healing) don't suit a Warrior", "announce text")
end)

test("alert: one line - top reason and severity, then grey notes; all reasons kept in the log", function()
  party()
  local n0 = #S.chat
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58)) -- cloth Int robe on a warrior
  eq(#S.chat, n0 + 1, "a single chat line")
  eq(S.chat[#S.chat], "|cff40c0ffAntiGrief|r: |TInterface\\DialogFrame\\UI-Dialog-Icon-AlertNew:0|t |cffff4040Bob|r rolled Need on "
    .. I.robe58 .. ": |cffff4040stats/effects (Intellect) don't suit a Warrior (High)|r"
    .. " |cff999999- gear not scanned, +1 more reason: /ag log|r", "alert line")
  local e = ns.db.log[1]
  eq(e.why, "stats/effects (Intellect) don't suit a Warrior", "top reason")
  eq(#e.reasons, 2, "both reasons saved"); eq(e.reasons[2], "Cloth is a lower armor type than a Warrior normally wears")
  eq(e.run, 1, "first flag this run")
end)

test("repeat offenders: the 2nd flag this run says so (chat, banner, history); a new instance or leaving resets", function()
  party()
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58))
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(S.chatCount("2nd flag this run"), 1, "chat note")
  ok(S.banners[#S.banners].text:find("Bob's 2nd flagged Need this run", 1, true), "banner")
  eq(ns.db.log[1].run, 2, "saved count")
  local lines = ns.FilteredHistory({})
  local found = false
  for _, l in ipairs(lines) do if l:find("(2nd flag this run)", 1, true) then found = true end end
  ok(found, "history line notes the repeat")
  SlashCmdList.ANTIGRIEF("status")
  eq(S.chatCount("flagged this run: Bob 2"), 1, "status lists the count")
  -- entering a new instance starts a new run
  S.instanceInfo = { "Deadmines", "party", 1, "Normal", 5, 0, false, 36 }
  S.fire("PLAYER_ENTERING_WORLD")
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.staminaSpellGloves))
  eq(ns.db.log[1].run, 1, "reset on a new instance")
  S.fire("PLAYER_ENTERING_WORLD") -- same instance again (e.g. after a /reload): no reset
  S.advance(61)
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58))
  eq(ns.db.log[1].run, 2, "same instance keeps counting")
  S.SetGroup(S.units, nil)
  S.fire("GROUP_ROSTER_UPDATE")
  eq(next(ns._test.runFlags), nil, "leaving the group resets")
end)

test("log keeps the newest 50", function()
  party()
  for i = 1, 55 do
    S.AddItem { id = 2000 + i, name = "Plate " .. i, classID = ARMOR, subclassID = PLATE, subType = "Plate",
      equipLoc = "INVTYPE_CHEST", ilvl = 60, minLevel = 55 }
    S.units.party1.class = "MAGE"
    S.fire("CHAT_MSG_LOOT", NEED("Bob", S.items[2000 + i].link))
  end
  eq(#ns.db.log, 50, "log size")
  ok(ns.db.log[1].item:find("Plate 55", 1, true), "newest first")
end)

test("drop report is on by default and lists every member, the player included", function()
  party()
  S.rolls[7] = I.robe58
  S.fire("START_LOOT_ROLL", 7)
  local n = #S.chat
  eq(S.chat[n - 2], "|cff40c0ffAntiGrief|r: new drop: " .. I.robe58, "header")
  eq(S.chat[n - 1], "   |cff40ff40Me (Mage): fits|r", "player line")
  eq(S.chat[n], "   |cffff4040Bob (Warrior): High - stats/effects (Intellect) don't suit a Warrior|r |cff999999(not scanned)|r",
    "unscanned Bob")
end)

-- Inspect queue ------------------------------------------------------------

test("inspect: queue, NotifyInspect, INSPECT_READY caches gear", function()
  party()
  S.units.party1.spec = 71
  S.advance(0.5)
  eq(#S.notified, 1, "notified"); eq(S.notified[1], "party1", "unit")
  S.fire("INSPECT_READY", GUID.bob)
  local c = ns.Inspect.cache[GUID.bob]
  ok(c, "cached")
  eq(c.items[16], I.spellDagger, "main hand")
  eq(c.spec, 71, "spec")
  S.advance(0.7) -- the check read
  eq(S.cleared, 1, "ClearInspectPlayer")
  local scanned, total, queued = ns.Inspect.Status()
  eq(scanned, 1, "scanned"); eq(total, 1, "total"); eq(queued, 0, "queued")
  local who = ns.Inspect.Who("party1")
  eq(who.items[1], I.clothHelm63, "Who items")
  ok(who ~= ns.Inspect.Who("party1"), "Who returns a fresh table")
end)

test("inspect: unanswered request times out and retries after cooldown", function()
  party()
  S.advance(0.5)
  eq(#S.notified, 1, "first request")
  S.advance(5)
  eq(#S.notified, 1, "no request during cooldown")
  S.advance(7.5)
  eq(#S.notified, 2, "retried")
end)

test("inspect: someone who can't be inspected goes to the back with a cooldown", function()
  party()
  S.units.party1.noInspect = true
  S.advance(3)
  eq(#S.notified, 0, "not inspected")
  S.units.party1.noInspect = false
  S.advance(8)
  eq(#S.notified, 1, "inspected once possible")
end)

test("inspect: skips turns in combat", function()
  party()
  S.combat = true
  S.advance(5)
  eq(#S.notified, 0, "no inspect in combat")
  S.combat = false
  S.advance(0.5)
  eq(#S.notified, 1, "inspect after combat")
end)

test("inspect: late links re-read after 0.6 s and queue held meanwhile", function()
  party({ party2 = { guid = GUID.ann, name = "Ann", class = "PRIEST", level = 60, items = { [1] = I.clothHelm63 } } })
  S.units.party1.lateLinks = { [16] = true }
  S.advance(0.5)
  eq(#S.notified, 1, "first request")
  S.advance(1.4)                         -- answer arrives late (t = 1001.9)
  S.units.party1.linksReadyAt = S.now + 0.5
  S.fire("INSPECT_READY", GUID.bob)
  eq(ns.Inspect.cache[GUID.bob], nil, "link not ready yet: not stored")
  eq(S.cleared, 0, "not cleared yet")
  S.advance(0.1)                         -- 1002.0: gap passed, but retry pending
  eq(#S.notified, 1, "queue held during re-read")
  S.advance(1.1)                         -- 1003.1
  eq(ns.Inspect.cache[GUID.bob].items[16], I.spellDagger, "re-read link")
  eq(S.cleared, 1, "cleared after re-read")
  eq(#S.notified, 2, "next member inspected")
end)

test("inspect: members who leave are pruned", function()
  party()
  S.advance(0.5)
  S.fire("INSPECT_READY", GUID.bob)
  ok(ns.Inspect.cache[GUID.bob], "cached")
  S.units.party1 = nil
  S.fire("GROUP_ROSTER_UPDATE")
  eq(ns.Inspect.cache[GUID.bob], nil, "pruned")
end)

test("inspect: UNIT_INVENTORY_CHANGED re-queues a member", function()
  party()
  S.advance(0.5)
  S.fire("INSPECT_READY", GUID.bob)
  local _, _, queued = ns.Inspect.Status()
  eq(queued, 0, "queue empty")
  S.fire("UNIT_INVENTORY_CHANGED", "party1")
  _, _, queued = ns.Inspect.Status()
  eq(queued, 1, "re-queued")
  S.fire("UNIT_INVENTORY_CHANGED", "partypet1")
  _, _, queued = ns.Inspect.Status()
  eq(queued, 1, "pets ignored")
end)

local function scanBob()
  S.advance(0.5)
  eq(S.notified[#S.notified], "party1", "inspected Bob")
  S.fire("INSPECT_READY", GUID.bob)
  ok(ns.Inspect.cache[GUID.bob], "Bob cached")
end

local function queuedCount()
  local _, _, q = ns.Inspect.Status()
  return q
end

test("inspect: paused while Blizzard's InspectFrame is shown", function()
  party()
  S.inspectFrameShown = true
  S.advance(5)
  eq(#S.notified, 0, "no inspect while the Inspect window is open")
  S.inspectFrameShown = false
  S.advance(0.5)
  eq(#S.notified, 1, "inspect once it closes")
end)

test("inspect: an open InspectFrame isn't cleared under the player", function()
  party()
  S.advance(0.5)
  S.inspectFrameShown = true -- player opened Inspect while our request was out
  S.fire("INSPECT_READY", GUID.bob)
  ok(ns.Inspect.cache[GUID.bob], "still cached")
  S.advance(0.7)
  eq(S.cleared, 0, "ClearInspectPlayer not called while the window is open")
end)

test("inspect: 1.5 s gap between requests to two members", function()
  party({ party2 = { guid = GUID.ann, name = "Ann", class = "PRIEST", level = 60, items = {} } })
  S.advance(0.5)                 -- t = 1000.5: Bob
  eq(#S.notified, 1, "first request")
  S.fire("INSPECT_READY", GUID.bob) -- answered at once, so nothing is pending
  S.advance(0.5)                 -- +0.5 s
  eq(#S.notified, 1, "no request 0.5 s later")
  S.advance(0.5)                 -- +1.0 s
  eq(#S.notified, 1, "no request 1.0 s later")
  S.advance(0.5)                 -- +1.5 s
  eq(#S.notified, 2, "second request at +1.5 s")
  eq(S.notified[2], "party2", "Ann")
end)

test("inspect: offline member is re-queued with a cooldown", function()
  party()
  S.units.party1.offline = true
  S.advance(0.5)
  eq(#S.notified, 0, "offline: not inspected")
  eq(queuedCount(), 1, "back in the queue")
  S.units.party1.offline = false
  S.advance(5)
  eq(#S.notified, 0, "cooldown still running at +5 s")
  S.advance(3.5)
  eq(#S.notified, 1, "inspected after the 8 s cooldown")
end)

test("inspect: CanInspect false is re-queued with a cooldown", function()
  party()
  S.units.party1.noInspect = true
  S.advance(0.5)
  eq(#S.notified, 0, "CanInspect false: not inspected")
  eq(queuedCount(), 1, "back in the queue")
  S.units.party1.noInspect = false
  S.advance(8.5)
  eq(#S.notified, 1, "inspected after the cooldown")
end)

test("inspect: UNIT_INVENTORY_CHANGED re-scan at most every 30 s", function()
  party()
  scanBob()                                  -- t = 1000.5
  S.fire("UNIT_INVENTORY_CHANGED", "party1") -- first change: queued
  eq(queuedCount(), 1, "first change queues")
  S.advance(2)                               -- re-scan goes out and is answered
  S.fire("INSPECT_READY", GUID.bob)
  eq(queuedCount(), 0, "re-scanned")
  S.fire("UNIT_INVENTORY_CHANGED", "party1") -- 2 s after the first: throttled
  eq(queuedCount(), 0, "second change within 30 s ignored")
  S.advance(29)                              -- 31 s after the first
  S.fire("UNIT_INVENTORY_CHANGED", "party1")
  eq(queuedCount(), 1, "change after 30 s queues again")
end)

test("inspect: cached gear is re-scanned after 10 minutes", function()
  party()
  scanBob()                       -- cached at t = 1000.5
  S.fire("GROUP_ROSTER_UPDATE")
  eq(queuedCount(), 0, "fresh cache not re-queued")
  S.advance(598)                  -- age 598 s
  S.fire("GROUP_ROSTER_UPDATE")
  eq(queuedCount(), 0, "under 10 minutes: not re-queued")
  S.advance(2)                    -- age 600 s
  S.fire("GROUP_ROSTER_UPDATE")
  eq(queuedCount(), 1, "stale after 10 minutes: re-queued")
end)

-- Spec reading (C_SpecializationInfo via D.PlayerSpecID / D.InspectSpecID) -

test("spec: own spec read via C_SpecializationInfo; 0 or nil index = unknown", function()
  party()
  S.playerSpecIndex, S.playerSpecID = 1, 65
  eq(ns.Inspect.Who("player").spec, 65, "known spec")
  S.playerSpecIndex = 0
  eq(ns.Inspect.Who("player").spec, nil, "index 0")
  S.playerSpecIndex = nil
  eq(ns.Inspect.Who("player").spec, nil, "nil index")
  S.playerSpecIndex, S.playerSpecID = 1, 0
  eq(ns.Inspect.Who("player").spec, nil, "spec ID 0")
end)

local function scanPaladin(spec)
  -- Ann replaces Bob as party1 (party unit tokens must be contiguous)
  party({ party1 = { guid = GUID.ann, name = "Ann", class = "PALADIN", level = 60, spec = spec, items = { [1] = I.clothHelm63 } } })
  S.advance(0.5)
  eq(S.notified[1], "party1", "inspected Ann")
  S.fire("INSPECT_READY", GUID.ann)
  return ns.Inspect.Who("party1")
end

test("spec: inspected spec 0 -> nil -> class-wide stats (no flag)", function()
  local who = scanPaladin(0)
  eq(who.spec, nil, "spec")
  local _, sev = evaluate(I.plateChest, who)
  eq(sev, 0, "Strength plate fits an unknown-spec paladin")
end)

test("spec: inspected Holy (65) narrows a paladin to caster stats", function()
  local who = scanPaladin(65)
  eq(who.spec, 65, "spec")
  local _, sev = evaluate(I.plateChest, who)
  eq(sev, 3, "Strength plate on Holy")
end)

test("spec: secret inspect spec is treated as unknown", function()
  S.secret[65] = true
  local who = scanPaladin(65)
  eq(who.spec, nil, "spec")
end)

test("secret GUIDs are skipped by the inspect queue", function()
  party()
  S.secret[GUID.bob] = true
  S.fire("GROUP_ROSTER_UPDATE")
  S.advance(2)
  eq(#S.notified, 0, "no inspect for a secret GUID")
  S.fire("INSPECT_READY", GUID.bob) -- must not error
end)

-- Banner and announce --------------------------------------------------------

test("banner: shown via RaidWarningUtil with the raid-warning colour", function()
  party()
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(#S.banners, 1, "banners")
  ok(S.banners[1].text:find("Bob's Need on " .. I.spellDagger .. " doesn't fit", 1, true), "banner text")
  eq(S.banners[1].color, ChatTypeInfo.RAID_WARNING, "colour")
end)

test("banner: no banner API and no ChatTypeInfo doesn't break the alert", function()
  party()
  RaidWarningUtil, RaidNotice_AddMessage, ChatTypeInfo = nil, nil, nil
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(S.chatCount("rolled Need on"), 1, "chat alert")
end)

test("banner: off when the screen setting is off", function()
  party()
  ns.db.screen = false
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(#S.banners, 0, "banners")
end)

test("announce: skipped during chat messaging lockdown, alert still shown", function()
  party()
  ns.db.announce = true
  S.chatLockdown = true
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(#S.sent, 0, "nothing sent in lockdown")
  eq(S.chatCount("rolled Need on"), 1, "private alert shown")
  S.chatLockdown = false
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58))
  eq(#S.sent, 1, "sent after lockdown")
end)

test("announce: a send that raises is contained by pcall", function()
  party()
  ns.db.announce = true
  C_ChatInfo.SendChatMessage = function() error("blocked") end
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(#ns.db.log, 1, "alert completed and logged")
end)

-- ForeverMyBIS (fake ForeverMyBis global, shaped like 0.2.58) -------------------

-- scores[itemID][fmbSpec] = number (missing = not loaded yet -> nil)
local CLASS_SPECS = {
  warrior = { "warrior-arms", "warrior-fury", "warrior-protection" },
  mage = { "mage-arcane", "mage-fire", "mage-frost" },
  hunter = { "hunter-beast-mastery", "hunter-marksmanship", "hunter-survival" },
}
local SPEC_NAMES = { ["warrior-arms"] = "Arms", ["warrior-fury"] = "Fury", ["warrior-protection"] = "Protection" }
local function fakeFMB(scores)
  local calls = {}
  local f = { state = { scoreLevel = "own", browsing = false }, meta = { maxLevel = 60 }, classes = {}, specs = {} }
  for cls, list in pairs(CLASS_SPECS) do
    f.classes[cls] = { treeSpecs = list }
    for _, s in ipairs(list) do f.specs[s] = { class = cls, name = SPEC_NAMES[s] or s } end
  end
  f.ScoreLink = function(link, slotKey, spec)
    local id = tonumber(link:match("item:(%d+)"))
    calls[#calls + 1] = { id = id, slotKey = slotKey, spec = spec, level = f.state.scoreLevel, browsing = f.state.browsing }
    if f.fail then error("boom") end
    return scores[id] and scores[id][spec]
  end
  f.stats = {}
  f.LinkStats = function(link)
    local id = tonumber(link:match("item:(%d+)"))
    return f.stats[id] or { strength = 5, armor = 10 }
  end
  ForeverMyBis = f
  return f, calls
end
local function warriorScores(t) -- { [itemID] = { arms, fury, prot } }
  local out = {}
  for id, v in pairs(t) do out[id] = { ["warrior-arms"] = v[1], ["warrior-fury"] = v[2], ["warrior-protection"] = v[3] } end
  return out
end
local function bobChest(extra)
  local who = { name = "Bob", class = "WARRIOR", level = 60, items = { [5] = I.plateChest } }
  for k, v in pairs(extra or {}) do who[k] = v end
  return who
end

test("fmb: not loaded -> no FMB findings, our own weights", function()
  eq(ns.Rules.FMBAvailable(), false, "not available")
  local f, sev = evaluate(I.clothHelm52, { name = "Zap", class = "MAGE", level = 60, items = { [1] = I.clothHelm63 } })
  eq(sev, 2, "our own Medium")
  expectNoFinding(f, 2, "ForeverMyBIS")
  ForeverMyBis = { state = {} } -- some other table by that name: not FMB
  eq(ns.Rules.FMBAvailable(), false, "incomplete table ignored")
end)

test("fmb: unknown spec -> the best spec decides (an upgrade for Arms is enough)", function()
  fakeFMB(warriorScores({ [1011] = { 45, 30, 20 }, [1001] = { 40, 35, 25 } }))
  local delta, specName = ns.Rules.FMBUpgradeCheck(I.plateChestBoE, bobChest(), { 5 })
  ok(delta and math.abs(delta - 0.125) < 1e-9, "best delta is Arms's +12.5%: " .. tostring(delta))
  eq(specName, nil, "several specs judged: no name")
  local f, sev = evaluate(I.plateChestBoE, bobChest())
  eq(sev, 0, "an upgrade for some spec " .. dump(f))
end)

test("fmb: worse by 20%+ for every spec -> High; 1-19% -> Medium", function()
  fakeFMB(warriorScores({ [1011] = { 30, 20, 10 }, [1001] = { 40, 35, 25 } }))
  local f, sev = evaluate(I.plateChestBoE, bobChest())
  eq(sev, 3, "High")
  expectFinding(f, 3, "not an upgrade: ForeverMyBIS scores it 25% below their current Chest for every Warrior spec")
  fakeFMB(warriorScores({ [1011] = { 36, 27, 18 }, [1001] = { 40, 30, 20 } }))
  f, sev = evaluate(I.plateChestBoE, bobChest())
  eq(sev, 2, "Medium " .. dump(f))
  expectFinding(f, 2, "scores it 10% below their current Chest for every Warrior spec")
  expectFinding(f, 1, "Bind on Equip") -- BoE note follows the Medium finding
end)

test("fmb: a known spec is judged alone and named", function()
  -- Arms (71) loses 20%; Fury would gain, but Bob is Arms
  local _, calls = fakeFMB(warriorScores({ [1011] = { 32, 50, 50 }, [1001] = { 40, 30, 30 } }))
  local f, sev = evaluate(I.plateChestBoE, bobChest({ spec = 71 }))
  eq(sev, 3, "High for Arms " .. dump(f))
  expectFinding(f, 3, "scores it 20% below their current Chest for their spec (Arms)")
  for _, c in ipairs(calls) do eq(c.spec, "warrior-arms", "only Arms scored") end
  -- an unmapped spec ID counts as unknown: every spec
  local f2 = evaluate(I.plateChestBoE, bobChest({ spec = 9999 }))
  expectNoFinding(f2, 2, "not an upgrade")
end)

test("fmb: scored at the roller's level, list-only (browsing), and FMB's state restored", function()
  local fmb, calls = fakeFMB(warriorScores({ [1011] = { 10, 10, 10 }, [1001] = { 10, 10, 10 } }))
  ns.Rules.FMBUpgradeCheck(I.plateChestBoE, bobChest({ level = 45 }), { 5 })
  eq(calls[1].level, 45, "level 45 weights"); eq(calls[1].browsing, true, "Hit/Defense not judged against you")
  eq(calls[1].slotKey, "chest", "slot key")
  eq(fmb.state.scoreLevel, "own", "scoreLevel restored"); eq(fmb.state.browsing, false, "browsing restored")
  ns.Rules.FMBUpgradeCheck(I.plateChestBoE, bobChest({ level = 63 }), { 5 })
  eq(calls[#calls].level, 60, "above max: level 60 weights")
  fmb.fail = true
  eq(ns.Rules.FMBUpgradeCheck(I.plateChestBoE, bobChest(), { 5 }), nil, "an FMB error -> can't tell")
  eq(fmb.state.scoreLevel, "own", "restored after an error"); eq(fmb.state.browsing, false, "browsing restored after an error")
end)

test("fmb: nothing scored (item loading) -> no verdict", function()
  fakeFMB({})
  eq(ns.Rules.FMBUpgradeCheck(I.clothHelm52, { class = "MAGE", level = 60, items = { [1] = I.clothHelm63 } }, { 1 }), nil, "nil")
  local _, sev = evaluate(I.clothHelm52, { name = "Zap", class = "MAGE", level = 60, items = { [1] = I.clothHelm63 } })
  eq(sev, 0, "not a downgrade when it can't tell")
end)

test("fmb: one of two rings can't be scored -> no 'worse' verdict", function()
  local function mage(v) return { ["mage-arcane"] = v, ["mage-fire"] = v, ["mage-frost"] = v } end
  local who = { class = "MAGE", level = 60, items = { [11] = I.ring70, [12] = I.staminaSpellGloves } }
  fakeFMB({ [1010] = mage(10), [1012] = mage(30) }) -- slot 12 has no score
  eq(ns.Rules.FMBUpgradeCheck(I.ring55, who, { 11, 12 }), nil, "worse than the one that is known")
  fakeFMB({ [1010] = mage(40), [1012] = mage(30) })
  ok(ns.Rules.FMBUpgradeCheck(I.ring55, who, { 11, 12 }) > 0, "better than it: an upgrade")
end)

test("fmb: no value for any spec -> High; trinkets exempt; setting off -> unused", function()
  fakeFMB({ [1015] = { ["hunter-beast-mastery"] = 0, ["hunter-marksmanship"] = 0, ["hunter-survival"] = -1 } })
  local f, sev = evaluate(I.leatherChest, { name = "Hun", class = "HUNTER", level = 60 })
  eq(sev, 3, "High")
  expectFinding(f, 3, "no value for any Hunter spec in ForeverMyBIS")
  local trinket = S.AddItem { id = 3030, name = "Odd Charm", classID = ARMOR, subclassID = 0, subType = "Miscellaneous",
    equipLoc = "INVTYPE_TRINKET", ilvl = 60, minLevel = 55 }
  ForeverMyBis.ScoreLink = function() return 0 end
  local _, tsev = evaluate(trinket, { name = "Hun", class = "HUNTER", level = 60 })
  eq(tsev, 0, "an unpriced effect isn't 'no value'")
  ns.db.scorer = ns.Rules.SCORER_OWN
  local f3 = evaluate(I.leatherChest, { name = "Hun", class = "HUNTER", level = 60 })
  expectNoFinding(f3, 3, "ForeverMyBIS")
end)

test("fmb: armor- or damage-only items are never 'no value' (a plain robe for a mage)", function()
  local fmb = fakeFMB({ [1015] = { ["hunter-beast-mastery"] = 0, ["hunter-marksmanship"] = 0, ["hunter-survival"] = 0 } })
  fmb.stats[1015] = { armor = 113 }
  local f = evaluate(I.leatherChest, { name = "Hun", class = "HUNTER", level = 60 })
  expectNoFinding(f, 3, "no value")
  fmb.stats[1015] = { dps = 12.5, speed = 2.6, armor = 0, wmAxe = 1 }
  f = evaluate(I.leatherChest, { name = "Hun", class = "HUNTER", level = 60 })
  expectNoFinding(f, 3, "no value")
  fmb.stats[1015] = { armor = 113, agility = 3 }
  f = evaluate(I.leatherChest, { name = "Hun", class = "HUNTER", level = 60 })
  expectFinding(f, 3, "no value for any Hunter spec")
end)

test("fmb: under 0.5 points below what they wear is even, not 'not an upgrade'", function()
  fakeFMB(warriorScores({ [1011] = { 0, 0, 0 }, [1001] = { 0.4, 0.4, 0.4 } }))
  local f = evaluate(I.plateChestBoE, bobChest())
  expectNoFinding(f, 2, "not an upgrade")
  fakeFMB(warriorScores({ [1011] = { 39.6, 39.6, 39.6 }, [1001] = { 40, 40, 40 } }))
  f = evaluate(I.plateChestBoE, bobChest())
  expectNoFinding(f, 2, "not an upgrade")
  fakeFMB(warriorScores({ [1011] = { 39.4, 39.4, 39.4 }, [1001] = { 40, 40, 40 } }))
  f = evaluate(I.plateChestBoE, bobChest())
  expectFinding(f, 2, "scores it 2% below") -- 0.6 points: worse
end)

test("fmb: rings - each slot scored with its own key; the weaker ring is the one replaced", function()
  local _, calls = fakeFMB({ [1010] = { ["mage-arcane"] = 30, ["mage-fire"] = 30, ["mage-frost"] = 30 },
                             [1012] = { ["mage-arcane"] = 50, ["mage-fire"] = 50, ["mage-frost"] = 50 },
                             [1007] = { ["mage-arcane"] = 20, ["mage-fire"] = 20, ["mage-frost"] = 20 } })
  -- ring55 (30) vs ring70 (50) in 11 and clothHelm63 (20) as a stand-in ring in 12
  local delta = ns.Rules.FMBUpgradeCheck(I.ring55, { class = "MAGE", level = 60, items = { [11] = I.ring70, [12] = I.clothHelm63 } }, { 11, 12 })
  ok(delta and math.abs(delta - 0.5) < 1e-9, "+50% over the weaker ring: " .. tostring(delta))
  local keys = {}
  for _, c in ipairs(calls) do keys[c.slotKey] = true end
  ok(keys.finger1 and keys.finger2, "finger1 and finger2 keys")
  eq(ns.Rules.FMBUpgradeCheck(I.ring55, { class = "MAGE", level = 60, items = { [11] = I.ring70 } }, { 11, 12 }), nil,
    "an empty ring slot -> nil (always an upgrade)")
end)

-- Forever Leveling BiS (fake ForeverLevelingBiS_API, shaped like version 5) ----

local FLB_SPECS = {
  WARRIOR = { "arms", "fury", "protection" },
  MAGE = { "arcane", "fire", "frost" },
  HUNTER = { "beastmastery", "marksmanship", "survival", "survivalmelee" },
  DRUID = { "balance", "feral", "bear", "restoration" },
}
-- weights[class][spec] = weight table (missing = unknown spec -> nil)
local function fakeFLB(weights)
  local calls = {}
  local function copy(t) local o = {} for k, v in pairs(t) do o[k] = v end return o end
  local a = { version = 5, UPGRADE_GAIN = 0.05 }
  a.GetSpecs = function(cls) return FLB_SPECS[cls] and copy(FLB_SPECS[cls]) end
  a.GetWeights = function(cls, spec, level, setup)
    calls[#calls + 1] = { class = cls, spec = spec, level = level, setup = setup }
    if a.fail then error("boom") end
    local w = weights[cls] and weights[cls][spec]
    if not w then return nil end
    return copy(w), { source = "model" }
  end
  ForeverLevelingBiS_API = a
  return a, calls
end
local function sameFor(cls, w) -- every spec of the class gets weights w
  local t = {}
  for _, s in ipairs(FLB_SPECS[cls]) do t[s] = w end
  return { [cls] = t }
end

test("flb: not loaded, too old or not the API -> unused, our own weights", function()
  eq(ns.Rules.FLBAvailable(), false, "not installed")
  ForeverLevelingBiS_API = { version = 1, IsUpgrade = function() end, OnChanged = function() end }
  eq(ns.Rules.FLBAvailable(), false, "version 1 has no GetWeights")
  ForeverLevelingBiS_API = { version = 5 }
  eq(ns.Rules.FLBAvailable(), false, "incomplete table")
  local f, sev = evaluate(I.clothHelm52, { name = "Zap", class = "MAGE", level = 60, items = { [1] = I.clothHelm63 } })
  eq(sev, 2, "our own Medium"); expectNoFinding(f, 2, "Forever Leveling BiS")
  fakeFLB({})
  eq(ns.Rules.FLBAvailable(), true, "version 5 with GetWeights")
end)

test("flb: items scored with its weights for the roller; worse for every spec -> High", function()
  -- plateChest: 20 str, 28 sta = 68; plateChestBoE: 15 str = 30 -> 56% worse
  fakeFLB(sameFor("WARRIOR", { str = 2, sta = 1 }))
  eq(ns.Rules.ActiveScorer(), "flb", "Automatic picks it when it's the only one")
  eq(ns.Rules.FLBBestScore(I.plateChest, bobChest(), "INVTYPE_CHEST"), 68, "20x2 + 28x1")
  local f, sev = evaluate(I.plateChestBoE, bobChest())
  eq(sev, 3, "High " .. dump(f))
  expectFinding(f, 3, "not an upgrade: Forever Leveling BiS scores it 56% below their current Chest for every Warrior spec")
end)

test("flb: the best spec decides; a known spec is judged alone, named, at the roller's level", function()
  local _, calls = fakeFLB({ WARRIOR = { arms = { sta = 1 }, fury = { str = 10 }, protection = { sta = 1 } } })
  -- unknown spec: Fury loves str, so the 15-str chest is only 25% worse there (150 vs 200), not 100% as for Arms
  local f, sev = evaluate(I.plateChestBoE, bobChest())
  eq(sev, 3, "High via Fury " .. dump(f))
  expectFinding(f, 3, "scores it 25% below their current Chest for every Warrior spec")
  -- Arms (71) alone: 0 vs 28 -> 100% worse, named
  f, sev = evaluate(I.plateChestBoE, bobChest({ spec = 71, level = 42 }))
  eq(sev, 3, "High for Arms " .. dump(f))
  expectFinding(f, 3, "scores it 100% below their current Chest for their spec (Arms)")
  eq(calls[#calls].spec, "arms", "only Arms asked"); eq(calls[#calls].level, 42, "roller's level")
  eq(calls[#calls].class, "WARRIOR", "roller's class")
  ns.Rules.FLBUpgradeCheck(I.plateChestBoE, bobChest({ level = 0 }), { 5 })
  eq(calls[#calls].level, 60, "unknown level -> 60, never your own")
  ns.Rules.FLBUpgradeCheck(I.plateChestBoE, bobChest({ level = 63 }), { 5 })
  eq(calls[#calls].level, 60, "above 60 -> 60")
end)

test("flb: Blizzard spec IDs map to its spec keys (druid bear, hunter)", function()
  eq(#ns.Rules.FLBSpecsFor("DRUID", 104), 0, "not installed: none")
  fakeFLB({})
  eq(ns.Rules.FLBSpecsFor("DRUID", 103)[1], "feral", "103 = feral (cat)")
  eq(#ns.Rules.FLBSpecsFor("DRUID", 104), 1, "one spec")
  eq(ns.Rules.FLBSpecsFor("DRUID", 104)[1], "bear", "104 = bear")
  eq(ns.Rules.FLBSpecsFor("HUNTER", 253)[1], "beastmastery", "253 = beastmastery")
  eq(#ns.Rules.FLBSpecsFor("HUNTER", nil), 4, "no spec: all four hunter specs")
  eq(#ns.Rules.FLBSpecsFor("WARRIOR", 62), 3, "a mage spec ID on a warrior: all warrior specs")
  fakeFLB({ DRUID = { bear = { sta = 1 } } })
  local _, specName = ns.Rules.FLBBestScore(I.leatherChest, { class = "DRUID", spec = 104, level = 60 }, "INVTYPE_CHEST")
  eq(specName, "Feral (bear)", "named for players")
end)

test("flb: weapons - DPS and speed against the reference; the off hand at half DPS", function()
  local sword = S.AddItem { id = 3101, name = "Slow Greatsword", classID = WEAPON, subclassID = SWORD2,
    itemType = "Weapon", subType = "Two-Handed Swords", equipLoc = "INVTYPE_2HWEAPON", ilvl = 60, minLevel = 55,
    speed = 3.6, stats = { ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 50 } }
  local a = fakeFLB(sameFor("WARRIOR", { str = 1, dps = 10, speed = 2 }))
  local who = { class = "WARRIOR", spec = 71, level = 60 }
  -- 10 + 50x10 + (3.6 - 3.3)x10x2 = 516
  local v = ns.Rules.FLBBestScore(sword, who, "INVTYPE_2HWEAPON")
  ok(math.abs(v - 516) < 1e-9, "two-hander from the 3.3 s reference: " .. tostring(v))
  a.GetWeights = function() return { str = 1, dps = 10, speed = 2, speedRef = 3.6 } end
  v = ns.Rules.FLBBestScore(sword, who, "INVTYPE_2HWEAPON")
  ok(math.abs(v - 510) < 1e-9, "the weights' own reference wins: " .. tostring(v))
  a.GetWeights = function() return { str = 1, dps = 10, speed = -1000 } end
  v = ns.Rules.FLBBestScore(sword, who, "INVTYPE_2HWEAPON")
  eq(v, 10, "DPS and speed never below 0")
  -- one-hander: main hand (16) vs off hand (17, half the dps weight without ohDps)
  local blade = S.AddItem { id = 3102, name = "Plain Blade", classID = WEAPON, subclassID = DAGGER,
    itemType = "Weapon", subType = "Daggers", equipLoc = "INVTYPE_WEAPON", ilvl = 60, minLevel = 55,
    stats = { ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 40 } }
  local old = S.AddItem { id = 3103, name = "Old Blade", classID = WEAPON, subclassID = DAGGER,
    itemType = "Weapon", subType = "Daggers", equipLoc = "INVTYPE_WEAPON", ilvl = 60, minLevel = 55,
    stats = { ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 30 } }
  fakeFLB({ ROGUE = { combat = { agi = 1, dps = 10 } } })
  FLB_SPECS.ROGUE = { "combat" }
  -- 16: 401 vs 301 (+33%); 17: 201 vs 151 (+33%) -> best +33%
  local delta = ns.Rules.FLBUpgradeCheck(blade, { class = "ROGUE", level = 60, items = { [16] = old, [17] = old } }, { 16, 17 })
  ok(delta and math.abs(delta - 100 / 301) < 1e-9, "main hand delta wins: " .. tostring(delta))
  local offOnly = S.AddItem { id = 3107, name = "Left-Hand Blade", classID = WEAPON, subclassID = DAGGER,
    itemType = "Weapon", subType = "Daggers", equipLoc = "INVTYPE_WEAPONOFFHAND", ilvl = 60, minLevel = 55,
    stats = { ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 40 } }
  eq(ns.Rules.FLBBestScore(offOnly, { class = "ROGUE", level = 60 }, "INVTYPE_WEAPONOFFHAND"), 201, "off hand: 1 + 40 x 10 / 2")
  local a2 = fakeFLB({ ROGUE = { combat = { agi = 1, dps = 10, ohDps = 7 } } })
  eq(ns.Rules.FLBBestScore(offOnly, { class = "ROGUE", level = 60 }, "INVTYPE_WEAPONOFFHAND"), 281, "its own ohDps: 1 + 40 x 7")
  ok(a2, "fake")
  FLB_SPECS.ROGUE = nil
end)

test("flb: Forever's % hit and crit count, from Equip: lines or as rating", function()
  local precise = S.AddItem { id = 3104, name = "Ring of Precision", classID = ARMOR, subclassID = 0,
    subType = "Miscellaneous", equipLoc = "INVTYPE_FINGER", ilvl = 60, minLevel = 55,
    stats = { ITEM_MOD_STAMINA_SHORT = 5, ITEM_MOD_CRIT_RATING_SHORT = 14 },
    effects = { "Equip: Improves your chance to hit by 2%." } }
  fakeFLB(sameFor("WARRIOR", { sta = 1, hitPct = 20, critPct = 25 }))
  -- 5 + 2% hit x 20 + (14 rating = 1%) crit x 25 = 70
  eq(ns.Rules.FLBBestScore(precise, { class = "WARRIOR", level = 60 }, "INVTYPE_FINGER"), 70, "5 + 40 + 25")
end)

test("flb: no value for any spec -> High; armor/damage-only and trinkets exempt", function()
  fakeFLB(sameFor("HUNTER", { int = 1 })) -- no hunter spec values agility here
  local f, sev = evaluate(I.leatherChest, { name = "Hun", class = "HUNTER", level = 60 })
  eq(sev, 3, "High " .. dump(f))
  expectFinding(f, 3, "no value for any Hunter spec in Forever Leveling BiS")
  local plain = S.AddItem { id = 3105, name = "Plain Vest", classID = ARMOR, subclassID = LEATHER,
    subType = "Leather", equipLoc = "INVTYPE_CHEST", ilvl = 60, minLevel = 55, stats = { RESISTANCE0_NAME = 120 } }
  f = evaluate(plain, { name = "Hun", class = "HUNTER", level = 60 })
  expectNoFinding(f, 3, "no value")
  local trinket = S.AddItem { id = 3106, name = "Odd Charm", classID = ARMOR, subclassID = 0, subType = "Miscellaneous",
    equipLoc = "INVTYPE_TRINKET", ilvl = 60, minLevel = 55, stats = { ITEM_MOD_SPIRIT_SHORT = 4 } }
  local _, tsev = evaluate(trinket, { name = "Hun", class = "HUNTER", level = 60 })
  eq(tsev, 0, "a trinket's effect isn't scored here, so never 'no value'")
end)

test("flb: can't tell (item loading, no weights, error, empty slot) -> no verdict", function()
  local zap = { name = "Zap", class = "MAGE", level = 60, items = { [1] = I.clothHelm63 } }
  fakeFLB(sameFor("MAGE", { int = 1 }))
  local stats = ns.Data.GetItemStats
  ns.Data.GetItemStats = function() return {} end -- not loaded yet (and not cached as empty)
  eq(ns.Rules.FLBUpgradeCheck(I.clothHelm52, zap, { 1 }), nil, "item not loaded")
  ns.Data.GetItemStats = stats
  local delta = ns.Rules.FLBUpgradeCheck(I.clothHelm52, zap, { 1 })
  ok(delta and math.abs(delta + 0.4) < 1e-9, "scored once loaded (12 vs 20): " .. tostring(delta))
  eq(ns.Rules.FLBUpgradeCheck(I.clothHelm52, { class = "MAGE", level = 60, items = {} }, { 1 }), nil, "empty slot")
  fakeFLB(sameFor("MAGE", { int = 1 })).fail = true
  eq(ns.Rules.FLBUpgradeCheck(I.clothHelm52, zap, { 1 }), nil, "an API error -> can't tell")
  fakeFLB({}) -- no weights for anyone
  eq(ns.Rules.FLBUpgradeCheck(I.clothHelm52, zap, { 1 }), nil, "no weights")
  local _, sev = evaluate(I.clothHelm52, zap)
  eq(sev, 0, "not a downgrade when it can't tell")
end)

-- Pawn (fake Pawn 2.14.1 API) -------------------------------------------------

-- values[itemID][scale] = { Value, UnenchantedValue }
local function fakePawn(values)
  local calls = { scales = 0 }
  C_AddOns.IsAddOnLoaded = function(name) return name == "Pawn" end
  PawnGetAllScalesEx = function()
    calls.scales = calls.scales + 1
    return {
      { Name = '"Classic":WARRIOR1' }, { Name = '"Classic":WARRIOR2' },
      { Name = '"Classic":HUNTER1' }, { Name = '"Classic":DEMONHUNTER1' },
      { Name = "My custom WARRIOR scale" },
    }
  end
  PawnGetItemData = function(link)
    local id = tonumber(link:match("item:(%d+)"))
    if not id or (S.items[id] and S.items[id].uncached) then return nil end -- uncached -> nil
    return { id = id }
  end
  PawnGetSingleValueFromItem = function(item, scale)
    local v = values[item.id] and values[item.id][scale]
    if not v then return 0, 0 end
    return v[1], v[2]
  end
  return calls
end

test("pawn: nothing is called before PawnIsInitialized", function()
  local calls = fakePawn({})
  PawnIsInitialized = nil
  eq(ns.Rules.PawnAvailable(), false, "not available")
  local f = evaluate(I.plateChestBoE, { name = "Bob", class = "WARRIOR", level = 60, items = { [5] = I.plateChest } })
  eq(calls.scales, 0, "PawnGetAllScalesEx not called")
  expectNoFinding(f, 2, "Pawn")
end)

test("pawn: unenchanted values compared; best class scale wins", function()
  fakePawn({
    [1011] = { ['"Classic":WARRIOR1'] = { 45, 45 }, ['"Classic":WARRIOR2'] = { 30, 30 } },
    [1001] = { ['"Classic":WARRIOR1'] = { 50, 40 }, ['"Classic":WARRIOR2'] = { 35, 35 } },
  })
  PawnIsInitialized = true
  local who = { name = "Bob", class = "WARRIOR", level = 60, items = { [5] = I.plateChest } }
  local delta = ns.Rules.PawnUpgradeCheck(I.plateChestBoE, who, { 5 })
  ok(delta and math.abs(delta - 0.125) < 1e-9, "delta vs unenchanted 40: " .. tostring(delta))
  local f, sev = evaluate(I.plateChestBoE, who)
  eq(sev, 0, "upgrade under WARRIOR1 " .. dump(f))
end)

test("pawn: worse by 20%+ under every class scale -> High", function()
  fakePawn({
    [1011] = { ['"Classic":WARRIOR1'] = { 30, 30 }, ['"Classic":WARRIOR2'] = { 20, 20 } },
    [1001] = { ['"Classic":WARRIOR1'] = { 40, 40 }, ['"Classic":WARRIOR2'] = { 35, 35 } },
  })
  PawnIsInitialized = true
  local f, sev = evaluate(I.plateChestBoE, { name = "Bob", class = "WARRIOR", level = 60, items = { [5] = I.plateChest } })
  eq(sev, 3, "maxSev")
  expectFinding(f, 3, "Pawn scores it 25% below their current Chest")
end)

test("pawn: HUNTER scales don't include DEMONHUNTER; zero score flags High", function()
  fakePawn({ [1015] = { ['"Classic":HUNTER1'] = { 0, 0 }, ['"Classic":DEMONHUNTER1'] = { 100, 100 } } })
  PawnIsInitialized = true
  eq(ns.Rules.PawnBestScore(I.leatherChest, "HUNTER"), 0, "best hunter score")
  local f, sev = evaluate(I.leatherChest, { name = "Hun", class = "HUNTER", level = 60 })
  eq(sev, 3, "maxSev")
  expectFinding(f, 3, "no value under any Hunter Pawn scale")
end)

test("pawn: uncached item -> nil score -> no verdict", function()
  fakePawn({})
  PawnIsInitialized = true
  eq(ns.Rules.PawnBestScore(I.uncachedPlate, "WARRIOR"), nil, "no score for uncached")
  eq(ns.Rules.PawnUpgradeCheck(I.clothHelm52, { class = "MAGE", items = { [1] = I.clothHelm63 } }, { 1 }), nil,
    "no MAGE scales -> nil")
  local _, sev = evaluate(I.clothHelm52, { name = "Zap", class = "MAGE", level = 60, items = { [1] = I.clothHelm63 } })
  eq(sev, 0, "not a downgrade when it can't tell")
end)

test("pawn: 1-19% worse under every class scale -> Medium", function()
  fakePawn({
    [1011] = { ['"Classic":WARRIOR1'] = { 36, 36 }, ['"Classic":WARRIOR2'] = { 27, 27 } },
    [1001] = { ['"Classic":WARRIOR1'] = { 40, 40 }, ['"Classic":WARRIOR2'] = { 30, 30 } },
  })
  PawnIsInitialized = true
  local f, sev = evaluate(I.plateChestBoE, { name = "Bob", class = "WARRIOR", level = 60, items = { [5] = I.plateChest } })
  eq(sev, 2, "maxSev " .. dump(f))
  expectFinding(f, 2, "Pawn scores it 10% below their current Chest under every Warrior spec")
  expectFinding(f, 1, "Bind on Equip") -- BoE note follows the Medium finding
end)

test("pawn: custom scales without the \"Classic\":CLASSn shape are excluded", function()
  fakePawn({
    [1015] = { ['"Classic":WARRIOR1'] = { 0, 0 }, ['"Classic":WARRIOR2'] = { 0, 0 },
               ["My custom WARRIOR scale"] = { 100, 100 } },
  })
  PawnIsInitialized = true
  eq(ns.Rules.PawnBestScore(I.leatherChest, "WARRIOR"), 0, "custom scale's 100 ignored")
  local f = evaluate(I.leatherChest, { name = "Bob", class = "WARRIOR", level = 60 })
  expectFinding(f, 3, "no value under any Warrior Pawn scale")
end)

-- Gear scoring choice (ns.db.scorer) -----------------------------------------

local function pawnWarrior25Below() -- Pawn: plateChestBoE 25% below plateChest under both warrior scales
  fakePawn({
    [1011] = { ['"Classic":WARRIOR1'] = { 30, 30 }, ['"Classic":WARRIOR2'] = { 20, 20 } },
    [1001] = { ['"Classic":WARRIOR1'] = { 40, 40 }, ['"Classic":WARRIOR2'] = { 35, 35 } },
  })
  PawnIsInitialized = true
end

test("scoring: Automatic uses ForeverMyBIS, then Forever Leveling BiS, then Pawn, then our own weights", function()
  eq(ns.db.scorer, ns.Rules.SCORER_AUTO, "default Automatic")
  eq(ns.Rules.ActiveScorer(), "own", "none installed: our own weights")
  pawnWarrior25Below()
  eq(ns.Rules.ActiveScorer(), "pawn", "Pawn only")
  local f, sev = evaluate(I.plateChestBoE, bobChest())
  eq(sev, 3, "Pawn judged it " .. dump(f))
  expectFinding(f, 3, "not an upgrade: Pawn scores it 25% below their current Chest under every Warrior spec")
  fakeFLB(sameFor("WARRIOR", { str = 1 })) -- 15 vs 20 str: 25% worse
  eq(ns.Rules.ActiveScorer(), "flb", "Forever Leveling BiS over Pawn")
  f, sev = evaluate(I.plateChestBoE, bobChest())
  eq(sev, 3, "Forever Leveling BiS judged it " .. dump(f))
  expectFinding(f, 3, "not an upgrade: Forever Leveling BiS scores it 25% below")
  expectNoFinding(f, 3, "Pawn scores")
  fakeFMB(warriorScores({ [1011] = { 50, 50, 50 }, [1001] = { 40, 40, 40 } }))
  eq(ns.Rules.ActiveScorer(), "fmb", "all three: ForeverMyBIS")
  f, sev = evaluate(I.plateChestBoE, bobChest())
  eq(sev, 0, "ForeverMyBIS says upgrade, the others not asked " .. dump(f))
end)

test("scoring: Forever Leveling BiS chosen is used even with the others installed", function()
  pawnWarrior25Below()
  fakeFMB(warriorScores({ [1011] = { 50, 50, 50 }, [1001] = { 40, 40, 40 } }))
  fakeFLB(sameFor("WARRIOR", { str = 1 }))
  ns.db.scorer = ns.Rules.SCORER_FLB
  eq(ns.Rules.ActiveScorer(), "flb", "chosen")
  local f = evaluate(I.plateChestBoE, bobChest())
  expectFinding(f, 3, "Forever Leveling BiS scores it 25% below")
  ForeverLevelingBiS_API = nil
  eq(ns.Rules.ActiveScorer(), "own", "chosen but not loaded: our own weights, not another addon")
end)

test("scoring: a chosen addon is used even when the other is installed", function()
  pawnWarrior25Below()
  fakeFMB(warriorScores({ [1011] = { 50, 50, 50 }, [1001] = { 40, 40, 40 } }))
  ns.db.scorer = ns.Rules.SCORER_PAWN
  eq(ns.Rules.ActiveScorer(), "pawn", "Pawn chosen")
  local f, sev = evaluate(I.plateChestBoE, bobChest())
  eq(sev, 3, "Pawn's verdict " .. dump(f))
  expectNoFinding(f, 3, "ForeverMyBIS")
  ns.db.scorer = ns.Rules.SCORER_FMB
  eq(ns.Rules.ActiveScorer(), "fmb", "ForeverMyBIS chosen")
  f, sev = evaluate(I.plateChestBoE, bobChest())
  eq(sev, 0, "ForeverMyBIS's verdict " .. dump(f))
end)

test("scoring: our own weights, when chosen, ignore the addons", function()
  pawnWarrior25Below()
  fakeFMB({ [1006] = { ["mage-arcane"] = 90, ["mage-fire"] = 90, ["mage-frost"] = 90 },
            [1007] = { ["mage-arcane"] = 10, ["mage-fire"] = 10, ["mage-frost"] = 10 } })
  local zap = { name = "Zap", class = "MAGE", level = 60, items = { [1] = I.clothHelm63 } }
  local _, sev = evaluate(I.clothHelm52, zap)
  eq(sev, 0, "ForeverMyBIS calls the 52 helm an upgrade")
  ns.db.scorer = ns.Rules.SCORER_OWN
  eq(ns.Rules.ActiveScorer(), "own", "no addon")
  local f
  f, sev = evaluate(I.clothHelm52, zap)
  eq(sev, 2, "our own Medium " .. dump(f))
  expectFinding(f, 2, "not an upgrade: AntiGrief scores it 40% below")
  expectNoFinding(f, 2, "ForeverMyBIS"); expectNoFinding(f, 2, "Pawn")
end)

test("scoring: a chosen addon that isn't loaded falls back to our own weights, not the other addon", function()
  fakeFMB({ [1006] = { ["mage-arcane"] = 90, ["mage-fire"] = 90, ["mage-frost"] = 90 },
            [1007] = { ["mage-arcane"] = 10, ["mage-fire"] = 10, ["mage-frost"] = 10 } })
  ns.db.scorer = ns.Rules.SCORER_PAWN -- Pawn isn't installed
  eq(ns.Rules.ActiveScorer(), "own", "our own weights")
  local f, sev = evaluate(I.clothHelm52, { name = "Zap", class = "MAGE", level = 60, items = { [1] = I.clothHelm63 } })
  eq(sev, 2, "our own Medium " .. dump(f))
  expectFinding(f, 2, "AntiGrief scores it 40% below")
end)

test("scoring: /ag scoring sets the choice and reports what's in use", function()
  local cmd = SlashCmdList.ANTIGRIEF
  cmd("scoring")
  eq(S.chatCount("gear scoring: automatic (using AntiGrief's own weights)"), 1, "no addon installed")
  fakeFMB({})
  cmd("scoring pawn")
  eq(ns.db.scorer, ns.Rules.SCORER_PAWN, "pawn")
  eq(S.chatCount("gear scoring: Pawn (not loaded, using AntiGrief's own weights)"), 1, "Pawn missing")
  cmd("scoring FMB")
  eq(ns.db.scorer, ns.Rules.SCORER_FMB, "fmb, any case")
  eq(S.chatCount("gear scoring: ForeverMyBIS"), 1, "in use")
  cmd("scoring own")
  eq(ns.db.scorer, ns.Rules.SCORER_OWN, "own")
  eq(S.chatCount("gear scoring: AntiGrief's own weights"), 1, "our own weights")
  cmd("scoring flb")
  eq(ns.db.scorer, ns.Rules.SCORER_FLB, "flb")
  eq(S.chatCount("gear scoring: Forever Leveling BiS (not loaded, using AntiGrief's own weights)"), 1, "FLBiS missing")
  cmd("scoring Forever Leveling BiS")
  eq(ns.db.scorer, ns.Rules.SCORER_FLB, "full name with spaces")
  cmd("scoring auto")
  eq(ns.db.scorer, ns.Rules.SCORER_AUTO, "auto")
  eq(S.chatCount("gear scoring: automatic (using ForeverMyBIS)"), 1, "auto picks ForeverMyBIS")
  cmd("scoring gearscore")
  eq(ns.db.scorer, ns.Rules.SCORER_AUTO, "unknown word changes nothing")
  eq(S.chatCount("usage: /ag scoring auto | fmb | flb | pawn | own"), 1, "usage")
  cmd("status")
  eq(S.chatCount("gear scoring: automatic (using ForeverMyBIS)"), 2, "status line")
end)

test("saved settings: old scoring switches carry over to the scoring choice", function()
  local function load(db)
    S = assert(loadfile(path("tests/wowstub.lua")))()
    AntiGriefDB = db
    loadAddon()
    S.fire("ADDON_LOADED", ADDON)
    return ns.db
  end
  local db = load({ usePawn = false })
  eq(db.scorer, 4, "1.2.1 Pawn off -> our own weights"); eq(db.usePawn, nil, "usePawn removed")
  db = load({ usePawn = true })
  eq(db.scorer, 1, "1.2.1 Pawn on -> Automatic")
  db = load({ useFMB = false })
  eq(db.scorer, 4, "test build ForeverMyBIS off -> our own weights"); eq(db.useFMB, nil, "useFMB removed")
  db = load({ scorer = 3, usePawn = false })
  eq(db.scorer, 3, "an existing choice is kept")
  db = load({ scorer = 9 })
  eq(db.scorer, 1, "out of range -> Automatic")
  db = load({ scorer = 2.5 })
  eq(db.scorer, 1, "fraction -> Automatic")
  db = load({ scorer = "pawn" })
  eq(db.scorer, 1, "wrong type -> Automatic")
end)

-- Slash commands and settings ------------------------------------------------

test("slash commands run without errors", function()
  local cmd = SlashCmdList.ANTIGRIEF
  party()
  cmd("")
  ok(S.chatCount("commands:") == 1, "help")
  cmd("status")
  ok(S.chatCount("scanned 0/1") == 1, "status")
  cmd("sev 2.5"); eq(ns.db.minSeverity, 2, "fractional sev rejected")
  cmd("sev 3"); eq(ns.db.minSeverity, 3, "sev set")
  cmd("sound"); eq(ns.db.sound, false, "sound toggled")
  cmd("gear"); ok(S.chatCount("usage: /ag gear") == 1, "gear usage")
  cmd("gear nobody"); ok(S.chatCount("no group member named nobody") == 1, "gear unknown")
  cmd("gear bob"); ok(S.chatCount("hasn't been scanned yet") == 1, "gear unscanned (case-insensitive)")
  cmd("test look at " .. I.plateChest .. " please")
  ok(S.chatCount("Me (Mage): ") == 1, "test verdict for me")
  cmd("test nothing"); ok(S.chatCount("usage: /ag test") == 1, "test usage")
  cmd("off"); eq(ns.db.enabled, false, "off")
  cmd("on"); eq(ns.db.enabled, true, "on")
  cmd("log")
  local win = rawget(_G, "AntiGriefLogWindow")
  ok(win and win:IsShown(), "log opens the log window")
  eq(win.messages.lines[1], "|cff999999No flags logged yet.|r", "empty log")
  ns.db.minSeverity = 2
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  ok(win.messages.lines[1]:find(I.spellDagger, 1, true), "new flag redraws the open window")
  cmd("log"); ok(not win:IsShown(), "log again closes it")
  cmd("clear"); eq(#ns.db.log, 0, "cleared")
end)

test("/ag test solo and with a nameless member doesn't error", function()
  S.SetGroup({ player = { guid = GUID.me, name = "Me", class = "MAGE", level = 60, items = {} } }, nil)
  SlashCmdList.ANTIGRIEF("test " .. I.plateChest)
  ok(S.chatCount("Me (Mage): ") == 1, "solo verdict")
  party({ party2 = { guid = GUID.zap, name = "Zap", noName = true, class = "MAGE", level = 60 } })
  SlashCmdList.ANTIGRIEF("test " .. I.plateChest)
  ok(S.chatCount("? (Mage): ") == 1, "nameless member shown as ?")
end)

test("saved settings: all eight spec defaults on a fresh DB", function()
  local db = ns.db
  eq(db, AntiGriefDB, "db bound to the SavedVariable")
  eq(db.enabled, true, "enabled")
  eq(db.minSeverity, 2, "minSeverity")
  eq(db.sound, true, "sound")
  eq(db.screen, true, "screen")
  eq(db.announce, false, "announce")
  eq(db.dropReport, true, "dropReport (replaces hints)")
  eq(db.hints, nil, "no hints key")
  eq(db.scorer, 1, "scorer (Automatic)")
  eq(type(db.log), "table", "log"); eq(#db.log, 0, "log empty")
end)

test("saved settings: defaults merged, user values kept, corrupt values fixed", function()
  -- reload with an existing DB
  S = assert(loadfile(path("tests/wowstub.lua")))()
  AntiGriefDB = { sound = false, minSeverity = 7, upgradeMargin = 12, log = "bad" }
  loadAddon()
  S.fire("ADDON_LOADED", "SomeOtherAddon")
  eq(ns.db, nil, "ignores other addons")
  S.fire("ADDON_LOADED", ADDON)
  eq(ns.db, AntiGriefDB, "db bound")
  eq(ns.db.sound, false, "user value kept")
  eq(ns.db.minSeverity, 2, "bad severity reset")
  eq(ns.db.upgradeMargin, nil, "the item-level margin is gone")
  eq(type(ns.db.log), "table", "log fixed")
  eq(ns.db.enabled, true, "default filled")
end)

-- Drop report (START_LOOT_ROLL) ---------------------------------------------

local function linesSince(n0)
  local t = {}
  for i = n0 + 1, #S.chat do t[#t + 1] = S.chat[i] end
  return t
end

local function roll(id, link)
  S.rolls[id] = link
  local n0 = #S.chat
  S.fire("START_LOOT_ROLL", id)
  return linesSince(n0)
end

test("drop report: party lines for fits, High, Medium and not scanned", function()
  party({ party2 = { guid = GUID.ann, name = "Ann", class = "PRIEST", level = 60, items = {} } })
  scanBob() -- Bob scanned; Ann not
  local out = roll(7, I.robe58)
  eq(#out, 4, "header + 3 members")
  eq(out[1], "|cff40c0ffAntiGrief|r: new drop: " .. I.robe58, "header")
  eq(out[2], "   |cff40ff40Me (Mage): fits|r", "player fits")
  -- Bob's findings are [Low] cloth note first, [High] stats second: the High one is shown
  eq(out[3], "   |cffff4040Bob (Warrior): High - stats/effects (Intellect) don't suit a Warrior|r", "scanned Bob")
  eq(out[4], "   |cff40ff40Ann (Priest): fits|r |cff999999(not scanned)|r", "unscanned Ann")
  -- the player is judged on the gear they're wearing (never in the inspect cache)
  out = roll(8, I.clothHelm52)
  eq(out[2], "   |cffff9930Me (Mage): Medium - not an upgrade: AntiGrief scores it 40% below their current Head for every Mage spec|r",
    "player's own helm")
end)

-- Raid of n members: raid1 is the player (Mage); `fitCount` warriors, the rest mages
local function raid(n, fitCount)
  local units = {}
  for i = 1, n do
    local isWarrior = i > 1 and i <= fitCount + 1
    units["raid" .. i] = { guid = "Player-1-1" .. i, name = (i == 1) and "Me" or ((isWarrior and "W" or "M") .. i),
      class = isWarrior and "WARRIOR" or "MAGE", level = 60, items = {} }
  end
  units.player = units.raid1
  S.SetGroup(units, "raid")
  S.fire("GROUP_ROSTER_UPDATE")
end

test("drop report: raid collapses to a fits line and caps the rest", function()
  eq(ns._test.DROP_REPORT_MAX, 10, "cap constant")
  raid(14, 2) -- 2 warriors fit plate; 12 mages (the player included) don't
  local out = roll(1, I.plateChest)
  eq(#out, 13, "header + fits line + 10 + 'more'")
  eq(out[1], "|cff40c0ffAntiGrief|r: new drop: " .. I.plateChest, "header")
  eq(out[2], "   |cff40ff40fits: W2, W3|r", "fits line")
  eq(out[3], "   |cffff4040Me (Mage): High - Mage can't use Plate|r", "first misfit")
  for i = 3, 12 do ok(out[i]:find("(Mage): High", 1, true), "misfit line " .. i) end
  eq(out[13], "   |cff999999...and 2 more|r", "overflow line")
end)

test("drop report: a member whose only finding is Low is listed as a misfit, not 'fits'", function()
  -- Fits() (AntiGrief.lua:285) is maxSev < Low: a Low-only member gets a Low line
  party()
  local out = roll(40, I.leatherChest) -- leather on a level-60 warrior: Low lower-armor note only
  eq(out[3], "   |cffd0d070Bob (Warrior): Low - Leather is a lower armor type than a Warrior normally wears|r"
    .. " |cff999999(not scanned)|r", "party: Low line")
  raid(11, 2) -- W2, W3 get only the Low note; the mages (player included) get High
  out = roll(41, I.leatherChest)
  eq(out[2], "   |cff40ff40fits: nobody|r", "raid: Low-only warriors not on the fits line")
  eq(out[4], "   |cffd0d070W2 (Warrior): Low - Leather is a lower armor type than a Warrior normally wears|r"
    .. " |cff999999(not scanned)|r", "raid: W2 has a Low line")
  eq(out[#out], "   |cff999999...and 1 more|r", "11 misfits: 10 lines + 1 more")
end)

test("drop report: exactly 10 members get one line each; nobody fits shows 'nobody'", function()
  raid(10, 3)
  local out = roll(1, I.plateChest)
  eq(#out, 11, "header + 10 member lines")
  eq(out[2], "   |cffff4040Me (Mage): High - Mage can't use Plate|r", "no collapse")
  raid(11, 0)
  out = roll(2, I.plateChest)
  eq(out[2], "   |cff40ff40fits: nobody|r", "nobody fits")
  eq(#out, 13, "header + fits + 10 + 'more'")
  eq(out[13], "   |cff999999...and 1 more|r", "overflow")
end)

test("drop report: items AntiGrief doesn't judge print nothing", function()
  party()
  eq(#roll(3, I.potion), 0, "potion")
  eq(#roll(4, I.shirt), 0, "shirt")
  eq(#roll(5, nil), 0, "no link")
end)

test("drop report: uncached item retried 1 s later, then reported", function()
  party()
  eq(#roll(9, I.uncachedPlate), 0, "nothing while uncached")
  eq(S.loadRequests, 1, "item data requested")
  local n0 = #S.chat
  S.advance(1)
  local out = linesSince(n0)
  eq(out[1], "|cff40c0ffAntiGrief|r: new drop: " .. I.uncachedPlate, "report from the retry")
  eq(#out, 3, "header + 2 members")
end)

test("drop report: never-cached item gives up silently after 3 retries", function()
  party()
  local n0 = #S.chat
  roll(10, I.neverCachedPlate)
  S.advance(10)
  eq(#S.chat, n0, "nothing printed")
  eq(S.loadRequests, 3, "three load requests")
end)

test("drop report: one report per rollID, also across retries", function()
  party()
  eq(#roll(11, I.robe58), 3, "first report")
  eq(#roll(11, I.robe58), 0, "same rollID again")
  eq(#roll(12, I.robe58), 3, "a new rollID with the same item reports")
  roll(13, I.uncachedPlate)
  roll(13, I.uncachedPlate) -- fired twice while still uncached
  S.advance(5)
  eq(S.chatCount("new drop: " .. I.uncachedPlate), 1, "one report for the retried roll")
end)

test("drop report: off with dropReport=false or enabled=false, also mid-retry", function()
  party()
  ns.db.dropReport = false
  eq(#roll(14, I.robe58), 0, "dropReport off")
  ns.db.dropReport, ns.db.enabled = true, false
  eq(#roll(15, I.robe58), 0, "addon off")
  ns.db.enabled = true
  roll(16, I.uncachedPlate)
  ns.db.dropReport = false
  S.advance(3)
  eq(S.chatCount("new drop:"), 0, "dropReport turned off during the retry")
  ns.db.dropReport = true
  local slow2 = S.AddItem { id = 4001, name = "Slower Breastplate", classID = ARMOR, subclassID = PLATE,
    subType = "Plate", equipLoc = "INVTYPE_CHEST", ilvl = 66, minLevel = 60, uncached = true }
  eq(#roll(18, slow2), 0, "uncached")
  ns.db.enabled = false
  S.advance(3)
  eq(S.chatCount("new drop:"), 0, "addon turned off during the retry")
end)

test("drop report: private; never sent to chat, no banner, sound or log", function()
  party()
  ns.db.announce = true
  roll(17, I.plateChest) -- High for the mage player
  eq(S.chatCount("new drop:"), 1, "reported")
  eq(#S.sent, 0, "nothing sent to the group")
  eq(#S.banners, 0, "no banner"); eq(S.sounds, 0, "no sound"); eq(#ns.db.log, 0, "not logged")
end)

test("/ag test: exact lines through the shared formatter", function()
  party()
  local n0 = #S.chat
  SlashCmdList.ANTIGRIEF("test " .. I.robe58)
  local out = linesSince(n0)
  eq(out[1], "|cff40c0ffAntiGrief|r: |cff40ff40Me (Mage): fits|r", "player")
  eq(out[2], "|cff40c0ffAntiGrief|r: |cffff4040Bob (Warrior): High - stats/effects (Intellect) don't suit a Warrior|r"
    .. " |cff999999(not scanned)|r", "Bob verdict")
  eq(out[3], "   [Low] Cloth is a lower armor type than a Warrior normally wears", "Bob finding 1")
  eq(out[4], "   [High] stats/effects (Intellect) don't suit a Warrior", "Bob finding 2")
  eq(#out, 4, "line count")
  n0 = #S.chat
  SlashCmdList.ANTIGRIEF("test " .. I.potion)
  eq(S.chat[#S.chat], "|cff40c0ffAntiGrief|r: AntiGrief doesn't judge this item (not equippable gear)", "non-gear")
  eq(#S.chat, n0 + 1, "one line")
end)

-- Settings migration and slash toggles -----------------------------------

local function reloadWith(db)
  S = assert(loadfile(path("tests/wowstub.lua")))()
  AntiGriefDB = db
  loadAddon()
  S.fire("ADDON_LOADED", ADDON)
  items()
end

test("saved settings: old hints=false doesn't carry over; the hints key is removed", function()
  reloadWith({ hints = false, sound = false })
  eq(ns.db.dropReport, true, "new key gets its default")
  eq(ns.db.hints, nil, "hints removed")
  eq(AntiGriefDB.hints, nil, "removed from the SavedVariable")
  eq(ns.db.sound, false, "other user values kept")
  reloadWith({ hints = true, dropReport = false })
  eq(ns.db.dropReport, false, "a saved dropReport=false is kept")
  eq(ns.db.hints, nil, "hints removed")
end)

test("/ag drops and /ag hints toggle dropReport; status and help mention it", function()
  local cmd = SlashCmdList.ANTIGRIEF
  cmd("drops"); eq(ns.db.dropReport, false, "drops off")
  eq(S.chat[#S.chat], "|cff40c0ffAntiGrief|r: Drop report |cffff4040off|r", "message")
  cmd("hints"); eq(ns.db.dropReport, true, "hints alias on")
  cmd("DROPS"); eq(ns.db.dropReport, false, "case-insensitive")
  eq(ns.db.hints, nil, "no hints key written")
  cmd("status"); eq(S.chatCount("drop report |cffff4040off|r"), 1, "status line")
  eq(S.chatCount("hints |c"), 0, "status no longer shows hints")
  cmd("help")
  eq(S.chatCount("/ag drops - toggle the fit report on new drops (alias: hints)"), 1, "help: drops")
  eq(S.chatCount("/ag config - open the options panel"), 1, "help: config")
end)

-- Options panel hooks (ns.Config replaced by a recorder) ---------------------

local function fakeConfig()
  local rec = { init = 0, open = 0, refresh = {} }
  ns.Config = {
    Init = function() rec.init = rec.init + 1 end,
    Open = function() rec.open = rec.open + 1 end,
    Refresh = function(key) rec.refresh[#rec.refresh + 1] = key end,
  }
  return rec
end

test("config: Init runs once at ADDON_LOADED, after the settings are loaded", function()
  S = assert(loadfile(path("tests/wowstub.lua")))()
  loadAddon()
  local calls, sawDB = 0, nil
  ns.Config = { Init = function() calls = calls + 1; sawDB = ns.db end }
  S.fire("ADDON_LOADED", "SomeOtherAddon")
  eq(calls, 0, "not for other addons")
  S.fire("ADDON_LOADED", ADDON)
  S.fire("ADDON_LOADED", ADDON)
  eq(calls, 1, "once")
  ok(sawDB ~= nil and sawDB == AntiGriefDB, "settings loaded before Init")
end)

test("config: RegisterAddOnSetting raising -> one 'unavailable' line, /ag config hint, alerts work", function()
  fresh(function() Settings.RegisterAddOnSetting = function() error("boom") end end)
  items()
  ok(ns.db and ns.db.enabled, "addon loaded")
  if HAS_CONFIG then
    eq(S.chatCount("options page unavailable"), 1, "exactly one unavailable line")
    SlashCmdList.ANTIGRIEF("config")
    eq(S.chatCount("the options page isn't available on this client"), 1, "/ag config hint")
    eq(#S.cfg.opened, 0, "nothing opened")
  end
  eq(S.chatCount("options panel error"), 0, "contained inside Config.Init")
  party()
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(S.chatCount("rolled Need on"), 1, "Need alert still fires")
end)

test("config: an error in Init is reported and the addon still starts", function()
  S = assert(loadfile(path("tests/wowstub.lua")))()
  loadAddon()
  ns.Config = { Init = function() error("panel broke") end }
  S.fire("ADDON_LOADED", ADDON)
  eq(S.chatCount("options panel error:"), 1, "error reported")
  eq(#ns._test.patterns, 3, "patterns built")
  items()
  party()
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(S.chatCount("rolled Need on"), 1, "alerts still work")
end)

test("config: Init and /ag config are skipped without ns.Config", function()
  S = assert(loadfile(path("tests/wowstub.lua")))()
  loadAddon()
  ns.Config = nil
  S.fire("ADDON_LOADED", ADDON)
  ok(ns.db, "loaded")
  SlashCmdList.ANTIGRIEF("config")
  eq(S.chatCount("commands:"), 1, "falls back to the command list")
end)

test("/ag config and /ag options call Config.Open; fallback when Open is missing", function()
  local rec = fakeConfig()
  SlashCmdList.ANTIGRIEF("config")
  SlashCmdList.ANTIGRIEF("options")
  eq(rec.open, 2, "Open called")
  eq(S.chatCount("commands:"), 0, "no help when Open exists")
  ns.Config = { Refresh = function() end }
  SlashCmdList.ANTIGRIEF("config")
  eq(S.chatCount("commands:"), 1, "help when Open is missing")
end)

test("slash changes call Config.Refresh with the changed key", function()
  local rec = fakeConfig()
  local cmd = SlashCmdList.ANTIGRIEF
  for _, c in ipairs({ "off", "on", "sev 3", "sound", "screen", "announce", "drops", "hints", "scoring pawn" }) do
    cmd(c)
  end
  eq(table.concat(rec.refresh, ","),
    "enabled,enabled,minSeverity,sound,screen,announce,dropReport,dropReport,scorer", "keys")
  rec.refresh = {}
  for _, c in ipairs({ "sev 9", "margin 5", "status", "scan", "log", "clear", "help", "test nothing" }) do
    cmd(c)
  end
  eq(#rec.refresh, 0, "no Refresh for rejected input or read-only commands")
end)

test("a client without the Settings API loads and runs /ag config", function()
  fresh(function() Settings = nil end)
  items()
  party()
  SlashCmdList.ANTIGRIEF("config")
  if HAS_CONFIG then
    eq(S.chatCount("the options page isn't available on this client"), 1, "Config.Open explains")
  else
    eq(S.chatCount("commands:"), 1, "no Config.lua: command list")
  end
  SlashCmdList.ANTIGRIEF("drops")
  eq(ns.db.dropReport, false, "toggle still works")
  roll(20, I.robe58)
end)

-- Config.lua itself (against the Settings stub) ------------------------------

if HAS_CONFIG then
  local EXPECTED = {
    { "enabled", "checkbox", "boolean" }, { "minSeverity", "dropdown", "number" },
    { "sound", "checkbox", "boolean" }, { "screen", "checkbox", "boolean" },
    { "announce", "checkbox", "boolean" }, { "dropReport", "checkbox", "boolean" },
    { "scorer", "dropdown", "number" },
    { "skipFriends", "checkbox", "boolean" }, { "tooltip", "checkbox", "boolean" },
    { "lootBadge", "checkbox", "boolean" }, { "minimapButton", "checkbox", "boolean" },
  }

  local function settingFor(key)
    for _, c in ipairs(S.cfg.controls) do
      if c.setting.key == key then return c.setting end
    end
  end

  test("Config.lua: Init registers all eleven controls bound to the right ns.db keys", function()
    eq(#S.cfg.categories, 1, "one category")
    eq(S.cfg.addOnCategories[1], S.cfg.categories[1], "registered as an addon category")
    eq(#S.cfg.addOnCategories, 1, "registered once")
    eq(#S.cfg.controls, 11, "controls")
    local vars = {}
    for i, want in ipairs(EXPECTED) do
      local c = S.cfg.controls[i]
      eq(c.setting.key, want[1], "control " .. i .. " key")
      eq(c.kind, want[2], want[1] .. " kind")
      eq(c.setting.varType, want[3], want[1] .. " type")
      eq(c.setting.tbl, ns.db, want[1] .. " bound to ns.db")
      eq(type(ns.db[want[1]]), want[3], want[1] .. " stored type matches")
      ok(not vars[c.setting.variable], "unique variable " .. tostring(c.setting.variable))
      vars[c.setting.variable] = true
    end
    local sev = settingFor("minSeverity")
    local dd, scoring
    for _, c in ipairs(S.cfg.controls) do
      if c.setting.key == "minSeverity" then dd = c elseif c.setting.key == "scorer" then scoring = c end
    end
    local choices = dd.options()
    eq(#choices, 3, "severity choices"); eq(choices[1].value, 1, "Low"); eq(choices[3].value, 3, "High")
    eq(sev:GetDefaultValue(), 2, "severity default")
    choices = scoring.options()
    eq(#choices, #ns.Rules.SCORER_NAME, "scoring choices")
    -- menu order; the values are the saved numbers (Forever Leveling BiS came later: 5)
    local R = ns.Rules
    local ORDER = { R.SCORER_AUTO, R.SCORER_FMB, R.SCORER_FLB, R.SCORER_PAWN, R.SCORER_OWN }
    eq(R.SCORER_FLB, 5, "FLB is 5")
    for i, value in ipairs(ORDER) do
      eq(choices[i].value, value, "choice " .. i .. " value"); eq(choices[i].label, R.SCORER_NAME[value], "choice " .. i .. " label")
    end
    local SPEC_DEFAULTS = { enabled = true, minSeverity = 2, sound = true, screen = true, announce = false,
      dropReport = true, scorer = 1, minimapButton = true }
    local n = 0
    for key, want in pairs(SPEC_DEFAULTS) do
      local st = settingFor(key)
      ok(st, key .. " has a control")
      eq(st:GetDefaultValue(), want, key .. " GetDefaultValue")
      n = n + 1
    end
    eq(n, 8, "all eight defaults checked")
  end)

  test("Config.lua: the panel reads live values and writes ns.db", function()
    local cmd = SlashCmdList.ANTIGRIEF
    cmd("sev 3"); eq(settingFor("minSeverity"):GetValue(), 3, "slash change visible to the panel")
    cmd("drops"); eq(settingFor("dropReport"):GetValue(), false, "toggle visible to the panel")
    eq(settingFor("dropReport").updates, 1, "Refresh notified the dropReport control")
    eq(settingFor("minSeverity").updates, 1, "Refresh notified the severity control")
    eq(settingFor("sound").updates, 0, "other controls untouched")
    settingFor("announce"):SetValue(true); eq(ns.db.announce, true, "panel writes ns.db")
    -- the drop report follows a panel change at once
    settingFor("dropReport"):SetValue(true)
    party()
    eq(#roll(30, I.robe58), 3, "report after re-enabling in the panel")
  end)

  test("Config.lua: /ag config opens the category; not in combat", function()
    SlashCmdList.ANTIGRIEF("config")
    eq(#S.cfg.opened, 1, "opened")
    eq(S.cfg.opened[1], S.cfg.categories[1]:GetID(), "our category")
    S.combat = true
    SlashCmdList.ANTIGRIEF("config")
    eq(#S.cfg.opened, 1, "not opened in combat")
    eq(S.chatCount("can't open the options in combat"), 1, "combat message")
  end)

  test("Config.lua: no Settings global -> Init does nothing, Open prints the hint", function()
    fresh(function() Settings = nil end)
    eq(#S.cfg.controls, 0, "no controls")
    eq(#S.cfg.categories, 0, "no category")
    ok(ns.db and ns.db.enabled, "addon loaded")
    ns.Config.Open()
    eq(S.chatCount("the options page isn't available on this client"), 1, "hint")
    eq(#S.cfg.opened, 0, "nothing opened")
  end)

  test("Config.lua: every control has a tooltip; variables are ANTIGRIEF_<key>", function()
    for _, c in ipairs(S.cfg.controls) do
      ok(type(c.tooltip) == "string" and c.tooltip ~= "", c.setting.key .. " tooltip")
      eq(c.setting.variable, "ANTIGRIEF_" .. c.setting.key, "variable name")
    end
  end)

  test("Config.lua: Init runs only once, even when called twice", function()
    ns.Config.Init()
    ns.Config.Init()
    eq(#S.cfg.controls, 11, "still 11 controls")
    eq(#S.cfg.categories, 1, "one category")
    eq(#S.cfg.addOnCategories, 1, "RegisterAddOnCategory called once")
  end)

  test("Config.lua: Open passes the category's numeric ID", function()
    ns.Config.Open()
    eq(type(S.cfg.opened[1]), "number", "number")
    eq(S.cfg.opened[1], S.cfg.categories[1]:GetID(), "category:GetID()")
  end)

  test("Config.lua: panel and /ag share one table, never a copy", function()
    local sev = settingFor("minSeverity")
    eq(sev.tbl, AntiGriefDB, "bound to the SavedVariable table itself")
    SlashCmdList.ANTIGRIEF("sev 1"); eq(sev:GetValue(), 1, "slash -> panel")
    sev:SetValue(3); eq(ns.db.minSeverity, 3, "panel -> db")
    SlashCmdList.ANTIGRIEF("status")
    eq(S.chatCount("alerts at High+"), 1, "panel value used by /ag status")
    settingFor("enabled"):SetValue(false)
    party()
    eq(#roll(31, I.robe58), 0, "panel off -> no drop report")
  end)
end

test("/ag gear shows what each item scores for the player, not item levels", function()
  party()
  S.units.party1.items = { [1] = I.clothHelm63, [16] = I.touchedByLight }
  S.talents = { 31, 0, 0 }
  scanBob()
  SlashCmdList.ANTIGRIEF("gear bob")
  eq(S.chatCount("1: " .. I.clothHelm63 .. " (score 0.0)"), 1, "Intellect for a warrior")
  eq(S.chatCount("(not scored)"), 1, "nothing to score")
  eq(S.chatCount("scored by AntiGrief's own weights"), 1, "says by what")
  eq(S.chatCount("the best of their class's specs"), 0, "spec known")
  eq(S.chatCount("ilvl"), 0, "no item level")
end)

test("/ag pretend shows the alert and the group message, and leaves no trace", function()
  party()
  local pretend = function(rest) SlashCmdList.ANTIGRIEF("pretend " .. rest) end
  S.friends[GUID.bob] = true -- a friend can still be used to try it
  pretend(I.spellDagger)
  eq(S.chatCount("rolled Need on"), 1, "alert")
  eq(S.chatCount("test, not a real roll"), 1, "marked")
  eq(S.chatCount("announcing is off (/ag announce)"), 1, "says why the group didn't get it")
  eq(#S.sent, 0, "nothing sent")
  ns.db.announce = true
  pretend("bob " .. I.spellDagger)
  pretend(I.spellDagger .. " Bob")
  eq(#S.sent, 2, "sent each time")
  eq(S.sent[1].channel, "PARTY", "channel")
  ok(S.sent[1].msg:find("[AntiGrief] (test) Bob's Need on ", 1, true), S.sent[1].msg)
  eq(S.chatCount("group message sent to PARTY"), 2, "says so")
  eq(#ns.db.log, 0, "not logged")
  eq(next(ns._test.runFlags), nil, "not counted")
  S.friends[GUID.bob] = nil
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(#S.sent, 3, "a real Need right after is still announced")
  ok(not S.sent[3].msg:find("(test)", 1, true), "and isn't marked")
end)

test("/ag pretend says why nothing was shown", function()
  party()
  ns.db.announce = true
  local pretend = function(rest) SlashCmdList.ANTIGRIEF("pretend " .. rest) end
  pretend("bob"); eq(S.chatCount("usage: /ag pretend"), 1, "no item")
  pretend("Nobody " .. I.spellDagger); eq(S.chatCount("no group member named Nobody"), 1, "wrong name")
  pretend(I.potion); eq(S.chatCount("doesn't judge this item"), 1, "not gear")
  pretend("bob " .. I.plateChest); eq(S.chatCount("nothing to alert"), 1, "it suits him")
  eq(#S.sent, 0, "nothing sent")
  C_ChatInfo.InChatMessagingLockdown = function() return true end
  pretend(I.spellDagger); eq(S.chatCount("the game blocks addon messages right now"), 1, "lockdown")
  C_ChatInfo.InChatMessagingLockdown = nil
  S.SetGroup({ player = S.units.player }, nil)
  pretend(I.plateChest); eq(S.chatCount("not sent to the group: you're not in one"), 1, "solo: judged on yourself")
end)

-- Output tab: a chat window named AntiGrief receives everything ----------

test("output: an 'AntiGrief' chat tab gets all messages; closed or missing tab falls back", function()
  local cmd = SlashCmdList.ANTIGRIEF
  party()
  -- Real return order: name, fontSize, r, g, b, alpha, shown, locked, docked, uninteractable
  local windows = {
    { "General", 14, 0, 0, 0, 0.4, true, false, true, false },
    { "Combat Log", 14, 0, 0, 0, 0.4, false, false, true, false },
    { " antigrief ", 14, 0, 0, 0, 0.4, false, false, true, false }, -- docked, not the selected tab
  }
  local tab = {}
  rawset(_G, "GetChatWindowInfo", function(i)
    local w = windows[i]
    if w then return unpack(w) end
    return "", 14, 0, 0, 0, 0, false, false, false, false
  end)
  rawset(_G, "NUM_CHAT_WINDOWS", 10)
  rawset(_G, "ChatFrame3", { AddMessage = function(_, msg) tab[#tab + 1] = msg end })

  local mainBefore = #S.chat
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(#S.chat, mainBefore, "nothing in main chat")
  eq(#tab, 1, "the one-line alert in the tab")
  ok(tab[1]:find("rolled Need on", 1, true), "headline in tab")
  eq(#S.banners, 1, "banner still shown")
  cmd("status")
  local named = false
  for _, l in ipairs(tab) do if l == "   output: AntiGrief chat tab" then named = true end end
  ok(named, "status names the tab")

  -- Closed window keeps its name but is neither shown nor docked
  windows[3][7], windows[3][9] = false, false
  cmd("status")
  ok(S.chatCount("output: main chat") > 0, "closed tab -> main chat")

  -- A GetChatWindowInfo error never breaks output
  rawset(_G, "GetChatWindowInfo", function() error("boom") end)
  cmd("log")
  ok(S.chat[#S.chat] ~= nil and #S.chat > mainBefore, "falls back on error")
  rawset(_G, "GetChatWindowInfo", nil)
  rawset(_G, "ChatFrame3", nil)
end)

-- Wins: "X won: [item]" after a Need that doesn't fit -------------------

local function WON(name, link) return LOOT_ROLL_WON:format(ROLL_ID, name, link) end
local function WON_NEED(name, n, link) return LOOT_ROLL_WON_NO_SPAM_NEED:format(ROLL_ID, name, n, link) end
local function WON_OFFSPEC(name, n, link) return LOOT_ROLL_WON_NO_SPAM_NEED_OFF_SPEC:format(ROLL_ID, name, n, link) end
local function WON_GREED(name, n, link) return LOOT_ROLL_WON_NO_SPAM_GREED:format(ROLL_ID, name, n, link) end
local function wins() local n = 0; for _, e in ipairs(ns.db.log) do if e.kind == "won" then n = n + 1 end end; return n end

test("ParseWin: default and no-spam Need lines; Greed and own wins don't parse", function()
  local P = ns._test
  local name, link, saysNeed = P.ParseWin(WON("Bob", I.spellDagger))
  eq(name, "Bob"); eq(link, I.spellDagger); eq(saysNeed, false, "default line has no roll type")
  name, link, saysNeed = P.ParseWin(WON_NEED("Bob", 87, I.spellDagger))
  eq(name, "Bob", "no-spam name"); eq(link, I.spellDagger); eq(saysNeed, true, "says Need")
  name, _, saysNeed = P.ParseWin(WON_OFFSPEC("Bob", 12, I.spellDagger))
  eq(name, "Bob", "off-spec name"); eq(saysNeed, true, "off-spec Need counts")
  eq(P.ParseWin(WON_GREED("Bob", 50, I.spellDagger)), nil, "Greed win not parsed")
  eq(P.ParseWin(LOOT_ROLL_YOU_WON:format(ROLL_ID, I.spellDagger)), nil, "own win not parsed")
  eq(P.ParseWin(LOOT_ROLL_ALL_PASSED:format(ROLL_ID, I.spellDagger)), nil, "all passed not parsed")
  eq(P.ParseWin(NEED("Bob", I.spellDagger)), nil, "a Need line isn't a win")
  eq(#P.winPatterns, 3, "three win patterns")
end)

test("wins: Need then won on a misfit -> chat line and a 'won' log entry", function()
  party()
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(#ns.db.log, 1, "the Need flag")
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.spellDagger))
  eq(wins(), 1, "win logged")
  local e = ns.db.log[1]
  eq(e.kind, "won"); eq(e.who, "Bob"); eq(e.item, I.spellDagger); eq(e.sev, 3)
  ok(e.why:find("don't suit a Warrior", 1, true), "reason kept: " .. tostring(e.why))
  eq(S.chatCount("Bob|r won " .. I.spellDagger .. " with Need: |cffff4040stats/effects"), 1, "chat line")
  eq(#S.banners, 1, "no second banner for the win")
  eq(S.sounds, 1, "one sound, for the win"); eq(S.lastSound, SOUNDKIT.RAID_WARNING, "win sound")
  -- history shows it as a win under the item
  local h = table.concat((ns.FilteredHistory({})), "\n")
  ok(h:find("|cffff66ff-- Bob won and is High for: stats/effects", 1, true), "won line, own colour")
  ok(h:find("- Bob is High: stats/effects", 1, true), "the Need line under the same item")
end)

test("wins: Need-only - a default won line without a seen Need is ignored", function()
  party()
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.spellDagger))
  eq(wins(), 0, "Greed win (no Need seen) not logged")
  eq(#ns.db.log, 0, "nothing logged")
end)

test("wins: no-spam Need lines count on their own; no-spam Greed doesn't", function()
  party()
  S.fire("CHAT_MSG_LOOT", WON_NEED("Bob", 87, I.spellDagger))
  eq(wins(), 1, "Main-Spec Need win")
  S.fire("CHAT_MSG_LOOT", WON_OFFSPEC("Bob", 12, I.robe58))
  eq(wins(), 2, "Off-Spec Need win")
  S.fire("CHAT_MSG_LOOT", WON_GREED("Bob", 50, I.staminaSpellGloves))
  eq(wins(), 2, "Greed win ignored")
end)

test("wins: a fitting item, a Need forgotten after 15 min, and own wins aren't logged", function()
  party()
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.plateChest)) -- plate suits a warrior
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.plateChest))
  eq(wins(), 0, "fits -> no win entry")
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  S.advance(901)
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.spellDagger))
  eq(wins(), 0, "Need older than 15 minutes doesn't count")
  S.fire("CHAT_MSG_LOOT", NEED("Me", I.spellDagger))
  S.fire("CHAT_MSG_LOOT", WON("Me", I.spellDagger))
  eq(wins(), 0, "own win ignored")
end)

test("wins: one Need is used once; another player's Need doesn't count for Bob", function()
  party()
  S.fire("CHAT_MSG_LOOT", NEED("Me", I.spellDagger))
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.spellDagger))
  eq(wins(), 0, "someone else's Need")
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.spellDagger))
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.spellDagger)) -- a second copy won on Greed
  eq(wins(), 1, "the Need is consumed by the first win")
end)

test("wins and Needs below the alert threshold are logged quietly; disabled logs nothing", function()
  party()
  ns.db.minSeverity = 3
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.leatherChest)) -- Low only for a warrior
  eq(#ns.db.log, 0, "below the threshold and unscanned: held for the scan")
  scanBob()
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.leatherChest))
  eq(#ns.db.log, 2, "Low Need and Low win both in the history")
  eq(ns.db.log[2].sev, 1, "Need logged as Low"); eq(ns.db.log[1].kind, "won", "win logged")
  eq(S.chatCount("rolled Need on"), 0, "no alert below the threshold")
  eq(S.chatCount(" won "), 0, "no win line below the threshold")
  eq(#S.banners, 0, "no banner"); eq(S.sounds, 0, "no sound")
  eq(wins(), 1, "one win")
  ns.db.log = {}
  ns.db.enabled = false
  S.fire("CHAT_MSG_LOOT", WON_NEED("Bob", 90, I.spellDagger))
  eq(wins(), 0, "disabled")
end)

-- Equip check: did the winner put it on? Two looks, alert only on the 2nd --

local function equips()
  local out = {}
  for _, e in ipairs(ns.db.log) do if e.kind == "equip" then out[#out + 1] = e end end
  return out
end

local function historyText() return table.concat((ns.FilteredHistory({})), "\n") end

-- Bob scanned, then rolls Need on and wins the robe (High for a warrior)
local function bobWinsRobe()
  party()
  scanBob()
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58))
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.robe58))
  eq(wins(), 1, "win logged")
end

-- Runs the inspect the equip check asked for (the queue pumps every 0.5 s)
local function answerInspect()
  S.advance(0.5)
  S.fire("INSPECT_READY", GUID.bob)
end

test("equip check: not on at 15 s, still not on 2 min later out of combat -> alert, banner, red history line", function()
  bobWinsRobe()
  local banners, sounds, n0 = #S.banners, S.sounds, #S.notified
  S.advance(14)
  eq(#S.notified, n0, "no inspect before 15 s")
  S.advance(1)
  answerInspect()
  eq(S.notified[#S.notified], "party1", "first look at 15 s")
  eq(#equips(), 0, "not on yet: no verdict, waits for the second look")
  eq(S.chatCount("hasn't equipped"), 0, "no alert after the first look")
  local n1 = #S.notified
  S.advance(100)
  eq(#S.notified, n1, "second look not before 2 min")
  S.advance(5)
  answerInspect()
  ok(#S.notified > n1, "second look")
  local e = equips()
  eq(#e, 1, "one equip entry"); eq(e[1].equip, "no"); eq(e[1].who, "Bob"); eq(e[1].item, I.robe58); eq(e[1].sev, 3)
  ok(e[1].after >= 120 and e[1].after <= 130, "time since the win saved: " .. tostring(e[1].after))
  eq(S.chatCount("Bob|r hasn't equipped " .. I.robe58 .. " 2 min after winning it with Need"), 1, "chat alert")
  eq(#S.banners, banners + 1, "banner"); ok(S.banners[#S.banners].text:find("hasn't equipped it", 1, true), "banner text")
  eq(S.sounds, sounds + 1, "sound"); eq(S.lastSound, SOUNDKIT.ALARM_CLOCK_WARNING_3, "not-equipped sound")
  ok(historyText():find("|cffff4040--- Bob hasn't equipped it 2 min after winning|r", 1, true), "history line, red")
  S.advance(700)
  eq(#equips(), 1, "settled once")
end)

test("equip check: put on between the two looks -> logged green, no alert", function()
  bobWinsRobe()
  local banners = #S.banners
  S.advance(15); answerInspect()
  S.units.party1.items[5] = I.robe58 -- puts it on after the pull
  S.advance(105); answerInspect()
  local e = equips()
  eq(#e, 1); eq(e[1].equip, "yes")
  eq(S.chatCount("hasn't equipped"), 0, "no alert"); eq(#S.banners, banners, "no banner")
  ok(historyText():find("|cff40ff40--- Bob equipped it|r", 1, true), "history line, green")
end)

test("equip check: wearing it at the first look settles it at once", function()
  bobWinsRobe()
  S.units.party1.items[5] = I.robe58
  S.advance(15); answerInspect()
  eq(#equips(), 1); eq(equips()[1].equip, "yes")
  local n = #S.notified
  S.advance(300)
  eq(#S.notified, n, "no second look needed")
end)

test("equip check: already re-scanned wearing it before 15 s -> no new inspect needed", function()
  bobWinsRobe()
  S.units.party1.items[5] = I.robe58
  ns.Inspect.Queue(GUID.bob, true) -- e.g. the re-scan on UNIT_INVENTORY_CHANGED
  S.advance(2)
  S.fire("INSPECT_READY", GUID.bob)
  local n0 = #S.notified
  S.advance(15)
  eq(#S.notified, n0, "no second inspect")
  eq(#equips(), 1); eq(equips()[1].equip, "yes")
end)

test("equip check: the second look waits for combat to end (Bob's or yours), up to 10 min", function()
  bobWinsRobe()
  S.advance(15); answerInspect()
  S.units.party1.combat = true
  local n1 = #S.notified
  S.advance(300)
  eq(#S.notified, n1, "Bob in combat: wait")
  S.units.party1.combat = false
  S.combat = true -- now you're fighting; your own inspects pause too
  S.advance(30)
  eq(#S.notified, n1, "you in combat: wait")
  S.combat = false
  S.advance(5); answerInspect()
  eq(#equips(), 1, "second look once everyone is out of combat"); eq(equips()[1].equip, "no")
  -- a fight that never ends: the second look happens at 10 min anyway
  ns.db.log = {}
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.staminaSpellGloves))
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.staminaSpellGloves))
  S.advance(15); answerInspect()
  S.units.party1.combat = true
  S.advance(560)
  eq(#equips(), 0, "still waiting at 9.5 min")
  S.advance(25); answerInspect()
  eq(#equips(), 1, "looked at 10 min"); eq(equips()[1].equip, "no")
end)

test("equip check: can't be inspected for both looks -> 'couldn't be checked', no alert", function()
  bobWinsRobe()
  local banners = #S.banners
  S.units.party1.noInspect = true
  S.advance(15 + 121)  -- first look gives up after 2 min
  eq(#equips(), 0, "first look unknown: tries again")
  S.advance(5 + 121)   -- second look gives up too
  local e = equips()
  eq(#e, 1); eq(e[1].equip, "unknown")
  eq(S.chatCount("hasn't equipped"), 0, "no alert"); eq(#S.banners, banners, "no banner")
  ok(historyText():find("--- Bob couldn't be checked", 1, true), "history line")
end)

test("equip check: below the alert threshold it's logged quietly; disabled skips it", function()
  party()
  scanBob()
  ns.db.minSeverity = 3
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.leatherChest)) -- Low for a warrior
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.leatherChest))
  S.advance(15); answerInspect()
  S.advance(105); answerInspect()
  eq(#equips(), 1, "logged"); eq(equips()[1].equip, "no")
  eq(S.chatCount("hasn't equipped"), 0, "no alert below the threshold"); eq(#S.banners, 0)
  ns.db.log = {}
  ns.db.minSeverity = 2
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58))
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.robe58))
  ns.db.enabled = false
  S.advance(700)
  eq(#equips(), 0, "disabled: no check")
end)

test("equip check: a fitting win isn't checked; an item he already wears is 'equipped'", function()
  party()
  scanBob()
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.plateChest))
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.plateChest))
  S.advance(15.5)
  eq(#equips(), 0, "fits -> no check")
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger)) -- flagged, but already in his main hand
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.spellDagger))
  S.advance(15); answerInspect()
  eq(#equips(), 1); eq(equips()[1].equip, "yes")
end)

test("off-spec Need win: one severity lower, noted, and not equip-checked", function()
  party()
  scanBob()
  S.fire("CHAT_MSG_LOOT", WON_OFFSPEC("Bob", 12, I.robe58)) -- High for a warrior
  local e = ns.db.log[1]
  eq(e.kind, "won"); eq(e.sev, 2, "High -> Medium"); eq(e.offSpec, true)
  eq(S.chatCount("off-spec Need, one severity lower"), 1, "chat note")
  ok(historyText():find("(off-spec Need)", 1, true), "history note")
  S.advance(700)
  eq(#equips(), 0, "no equip check for off-spec")
  -- Low stays Low; below the threshold it's quiet
  S.fire("CHAT_MSG_LOOT", WON_OFFSPEC("Bob", 12, I.leatherChest))
  eq(ns.db.log[1].sev, 1, "Low stays Low")
  eq(S.chatCount("won " .. I.leatherChest), 0, "below the threshold: logged only")
end)

-- Chat windows: a fake chat-window system for the AG Logs tab tests -----

-- General and Combat Log, plus `extra` windows { name, shown, docked }.
-- FCF_OpenNewWindow adds a window unless W.full is set.
local function chatSystem(extra)
  local W = { windows = {}, frames = {}, opened = {}, selected = {} }
  local function add(name, shown, docked)
    local i = #W.windows + 1
    W.windows[i] = { name = name, shown = shown, docked = docked }
    local fr = { lines = {}, cleared = 0 }
    function fr:AddMessage(m) self.lines[#self.lines + 1] = m end
    function fr:Clear() self.lines = {}; self.cleared = self.cleared + 1 end
    rawset(_G, "ChatFrame" .. i, fr)
    W.frames[i] = fr
    return fr, i
  end
  add("General", true, true); add("Combat Log", false, true)
  for _, w in ipairs(extra or {}) do add(w[1], w[2], w[3]) end
  rawset(_G, "NUM_CHAT_WINDOWS", 10)
  rawset(_G, "GetChatWindowInfo", function(i)
    local w = W.windows[i]
    if not w then return "", 14, 0, 0, 0, 0, false, false, false, false end
    return w.name, 14, 0, 0, 0, 0, w.shown, false, w.docked, false
  end)
  rawset(_G, "FCF_OpenNewWindow", function(name, noDefaultChannels)
    if W.full then return nil end
    W.opened[#W.opened + 1] = { name = name, noDefaultChannels = noDefaultChannels }
    return add(name, true, true)
  end)
  rawset(_G, "FCF_SelectDockFrame", function(f) W.selected[#W.selected + 1] = f end)
  return W
end

local function twoFlags()
  -- newest first, as Alert stores them
  ns.db.log[1] = { t = 2000, who = "Cy", item = "[Staff]", sev = 2, why = "probably not an upgrade" }
  ns.db.log[2] = { t = 1000, who = "Bob", item = "[Robe]", sev = 3, why = "Warrior can't use Cloth" }
end

test("history: Log opens a new 'AG Logs' tab with the whole log, oldest first", function()
  local W = chatSystem()
  twoFlags()
  SlashCmdList.ANTIGRIEF("history")
  eq(#W.opened, 1, "one window created")
  eq(W.opened[1].name, "AG Logs", "named AG Logs")
  eq(W.opened[1].noDefaultChannels, true, "no Say/Party/etc. channels in it")
  local tab = W.frames[3]
  -- header, [Robe] block (2 lines), blank, [Staff] block (2 lines)
  eq(#tab.lines, 6, "header + two drops")
  ok(tab.lines[1]:find("flag history: 2 drops, oldest first (keeps the last 50 entries)", 1, true), "header")
  ok(tab.lines[2]:find("[Robe]", 1, true), "oldest drop first")
  eq(tab.lines[3], "   |cffff4040- Bob is High: Warrior can't use Cloth|r", "Need line in High colour")
  eq(tab.lines[4], " ", "blank line between drops")
  ok(tab.lines[5]:find("[Staff]", 1, true), "newest drop last")
  eq(tab.lines[6], "   |cffff9930- Cy is Medium: probably not an upgrade|r", "Medium colour")
  eq(#S.chat, 0, "nothing in the main chat")
  -- new flags still go to the main chat; AG Logs gets a copy
  party()
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(S.chatCount("rolled Need on"), 1, "live alert stays in the main chat")
  ok(tab.lines[7]:find("rolled Need on", 1, true), "copy in AG Logs")
  eq(#tab.lines, 7, "one line per alert")
  local n = #tab.lines
  SlashCmdList.ANTIGRIEF("status")
  eq(#tab.lines, n, "slash replies aren't copied")
  ok(S.chatCount("output: main chat") > 0, "status: main chat")
end)

test("history: a docked AG Logs tab doesn't hide alerts; an AntiGrief tab takes output without a second copy", function()
  local W = chatSystem({ { "AG Logs", false, true } })
  party()
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(S.chatCount("rolled Need on"), 1, "main chat has the alert")
  eq(#W.frames[3].lines, 1, "AG Logs has the copy")
  -- an AntiGrief tab as well: output goes there, AG Logs still gets its copy
  W.windows[4] = { name = "AntiGrief", shown = false, docked = true }
  local ag = { lines = {} }
  function ag:AddMessage(m) self.lines[#self.lines + 1] = m end
  rawset(_G, "ChatFrame4", ag)
  local logs0 = #W.frames[3].lines
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58))
  eq(S.chatCount("rolled Need on"), 1, "not in main chat any more")
  ok(ag.lines[1]:find("rolled Need on", 1, true), "AntiGrief tab")
  ok(#W.frames[3].lines > logs0, "AG Logs copy")
end)

test("history: an existing AG Logs tab is selected and redrawn, not duplicated", function()
  local W = chatSystem({ { " ag logs ", false, true } })
  twoFlags()
  SlashCmdList.ANTIGRIEF("history")
  SlashCmdList.ANTIGRIEF("history")
  eq(#W.opened, 0, "no new window")
  local tab = W.frames[3]
  eq(#W.selected, 2, "tab selected each time"); eq(W.selected[1], tab, "the AG Logs tab")
  eq(tab.cleared, 2, "cleared before each redraw")
  eq(#tab.lines, 6, "one copy of the history")
end)

test("history: a floating (undocked) AG Logs window is redrawn without dock selection", function()
  local W = chatSystem({ { "AG Logs", true, false } })
  twoFlags()
  SlashCmdList.ANTIGRIEF("history")
  eq(#W.selected, 0, "not dock-selected"); eq(#W.opened, 0, "not recreated")
  eq(#W.frames[3].lines, 6, "filled")
end)

test("history: a closed AG Logs window is skipped and a new tab opened", function()
  local W = chatSystem({ { "AG Logs", false, false } })
  SlashCmdList.ANTIGRIEF("history")
  eq(#W.opened, 1, "new tab")
  eq(W.frames[4].lines[1], "|cff40c0ffAntiGrief|r: flag history: no flags logged", "empty history message")
end)

test("history: no free chat window -> recent flags in the main chat instead", function()
  local W = chatSystem()
  W.full = true
  twoFlags()
  SlashCmdList.ANTIGRIEF("history")
  eq(S.chatCount("couldn't open an AG Logs chat tab"), 1, "explains")
  eq(S.chatCount("Warrior can't use Cloth"), 1, "still shows the flags")
  rawset(_G, "FCF_OpenNewWindow", function() error("boom") end)
  SlashCmdList.ANTIGRIEF("history")
  eq(S.chatCount("couldn't open an AG Logs chat tab"), 2, "an error falls back the same way")
end)

test("history: one block per drop - every Need under the item, the winner last", function()
  local W = chatSystem()
  local robe, staff = "|cffa335ee|Hitem:1003::::|h[Robe]|h|r", "|cff0070dd|Hitem:2000::::|h[Staff]|h|r"
  -- newest first, as stored; robe and staff dropped together, robe again 20 min later
  ns.db.log = {
    { t = 2300, kind = "won", who = "Zed", item = robe, sev = 2, why = "probably not an upgrade" },
    { t = 2290, who = "Zed", item = robe, sev = 2, why = "probably not an upgrade" },
    { t = 1010, kind = "won", who = "Bob-Realm", item = robe, sev = 3, why = "Warrior can't use Cloth" },
    { t = 1008, who = "Cy", item = staff, sev = 1, why = "Staff is unusual for a Rogue" },
    { t = 1005, who = "Ann", item = robe, sev = 1, why = "lower armor type" },
    { t = 1000, who = "Bob-Realm", item = robe, sev = 3, why = "Warrior can't use Cloth" },
  }
  SlashCmdList.ANTIGRIEF("history")
  local L = W.frames[3].lines
  ok(L[1]:find("3 drops", 1, true), "robe, staff, robe again = 3 drops: " .. L[1])
  ok(L[2]:find(robe, 1, true), "first drop: the robe link")
  eq(L[3], "   |cffff4040- Bob is High: Warrior can't use Cloth|r", "needers in roll order, short names")
  eq(L[4], "   |cffd0d070- Ann is Low: lower armor type|r", "Low colour")
  eq(L[5], "   |cffff66ff-- Bob won and is High for: Warrior can't use Cloth|r", "winner last, own colour")
  eq(L[6], " ")
  ok(L[7]:find(staff, 1, true), "second drop: staff")
  eq(L[8], "   |cffd0d070- Cy is Low: Staff is unusual for a Rogue|r")
  eq(L[9], " ")
  ok(L[10]:find(robe, 1, true), "a later robe is its own drop")
  eq(L[11], "   |cffff9930- Zed is Medium: probably not an upgrade|r")
  eq(L[12], "   |cffff66ff-- Zed won and is Medium for: probably not an upgrade|r")
  eq(#L, 12, "no extra lines")
  -- the log window lists the same drops, filterable
  local lines, totals = ns.FilteredHistory({})
  eq(lines[#lines], "   |cffff66ff-- Zed won and is Medium for: probably not an upgrade|r", "window: same layout")
  eq(totals[1].name, "Bob", "most flagged first"); eq(totals[1].needs, 1); eq(totals[1].wins, 1)
  lines = ns.FilteredHistory({ player = "ze" })
  eq(#lines, 3, "player filter: Zed's drop only (header + 2)")
  lines = ns.FilteredHistory({ minSev = 3 })
  for _, l in ipairs(lines) do ok(not l:find("Medium", 1, true) and not l:find("is Low", 1, true), "High only: " .. l) end
  lines = ns.FilteredHistory({ winsOnly = true })
  for _, l in ipairs(lines) do ok(not l:find("^   |c%x+%- "), "wins only: " .. l) end
end)

test("history: Clear Log History wipes the log and the AG Logs tab", function()
  local W = chatSystem()
  twoFlags()
  SlashCmdList.ANTIGRIEF("history")
  local tab = W.frames[3]
  SlashCmdList.ANTIGRIEF("clear")
  eq(#ns.db.log, 0, "log emptied")
  eq(tab.cleared, 2, "tab cleared (once by history, once by clear)")
  eq(#tab.lines, 1, "only the confirmation left")
  eq(tab.lines[1], "|cff40c0ffAntiGrief|r: log history cleared (2 entries removed)", "confirmation in the tab")
  SlashCmdList.ANTIGRIEF("clear")
  eq(tab.lines[#tab.lines], "|cff40c0ffAntiGrief|r: log history cleared (0 entries removed)", "plural on 0")
  eq(S.chatCount("log history cleared (2 entries removed)"), 1, "also confirmed in the main chat")
end)

-- Minimap button ----------------------------------------------------------

local function mmButton() return rawget(_G, "AntiGriefMinimapButton") end
local function near(a, b, what) ok(math.abs(a - b) < 0.01, ("%s: expected %s, got %s"):format(what, b, a)) end

local ICON_PATH = "Interface\\AddOns\\AntiGrief\\media\\minimap"

test("minimap: AntiGrief logo on a black disc, shown at 225 degrees by default", function()
  local b = mmButton()
  ok(b, "button created")
  eq(b.parent, Minimap, "parented to the minimap")
  ok(b:IsShown(), "shown")
  local icon, disc, text
  for _, r in ipairs(b.regions) do
    if r.texture == ICON_PATH then icon = r end
    if r.texture == 136467 then disc = r end
    if r.kind == "FontString" then text = r end
  end
  ok(icon, "logo texture set")
  eq(text, nil, "no fallback text when the logo loads")
  eq(disc.vertexColor[1] + disc.vertexColor[2] + disc.vertexColor[3], 0, "disc tinted black")
  local f = io.open(path("media/minimap.tga"), "rb")
  ok(f, "media/minimap.tga ships with the addon")
  if f then
    local hdr = f:read(18); f:close()
    eq(hdr:byte(3), 2, "uncompressed true-colour TGA")
    eq(hdr:byte(13) + hdr:byte(14) * 256, 64, "64 wide"); eq(hdr:byte(15) + hdr:byte(16) * 256, 64, "64 high")
    eq(hdr:byte(17), 32, "32-bit with alpha")
  end
  eq(ns.db.minimapButton, true, "default on"); eq(ns.db.minimapAngle, 225, "default angle")
  local p = b.point
  eq(p[1], "CENTER"); eq(p[2], Minimap); eq(p[3], "CENTER")
  local r = 140 / 2 + 5
  near(p[4], math.cos(math.rad(225)) * r, "x"); near(p[5], math.sin(math.rad(225)) * r, "y")
end)

local function menuItems()
  local m = ns.MinimapButton.Menu()
  return m, m and m.items
end
local function pick(text)
  local _, mitems = menuItems()
  for _, it in ipairs(mitems) do
    if it.text == text then S.run(it.button, "OnClick"); return true end
  end
  error("no menu item " .. text)
end

test("minimap: click opens our own Log / Settings / Clear Log History / Feedback menu (not Blizzard's Menu API)", function()
  local menuCalls = 0
  MenuUtil = { CreateContextMenu = function() menuCalls = menuCalls + 1 end }
  ns.db.log[1] = { t = 1, who = "Bob", item = "[Robe]", sev = 3, why = "Warrior can't use Cloth" }
  local b = mmButton()
  b.scripts.OnClick(b, "LeftButton")
  local m, mitems = menuItems()
  ok(m and m:IsShown(), "menu shown")
  eq(menuCalls, 0, "MenuUtil never used (it taints Blizzard's unit menus)")
  eq(m.point[1], "TOPRIGHT"); eq(m.point[2], b, "anchored to the button")
  eq(mitems[1].text, "Log"); eq(mitems[2].text, "Settings")
  ok(mitems[3].divider, "divider")
  eq(mitems[4].text, "Clear Log History", "Clear follows the divider")
  eq(mitems[5].text, "Feedback", "Feedback is last")
  eq(#mitems, 5, "four choices plus the divider")
  local special = false
  for _, n in ipairs(UISpecialFrames) do if n == "AntiGriefMenu" then special = true end end
  ok(special, "Escape closes it (UISpecialFrames)")
  -- a click elsewhere closes it; a click on the menu or its button doesn't
  m.mouseOver = true; S.run(m, "OnEvent", "GLOBAL_MOUSE_DOWN", "LeftButton")
  ok(m:IsShown(), "click inside keeps it")
  m.mouseOver = false; S.run(m, "OnEvent", "GLOBAL_MOUSE_DOWN", "LeftButton")
  ok(not m:IsShown(), "click outside closes it")
  -- each item closes the menu and does its job
  b.scripts.OnClick(b, "LeftButton")
  pick("Log")
  ok(not m:IsShown(), "picking closes the menu")
  ok(rawget(_G, "AntiGriefLogWindow"):IsShown(), "Log opens the log window")
  pick("Clear Log History")
  eq(#ns.db.log, 0, "Clear Log History empties the log")
  pick("Feedback")
  ok(rawget(_G, "AntiGriefFeedback"):IsShown(), "Feedback opens the copy-link window")
  if HAS_CONFIG then
    pick("Settings")
    eq(#S.cfg.opened, 1, "Settings opens the options page")
  end
  b.scripts.OnClick(b, "RightButton")
  ok(m:IsShown(), "right-click opens the same menu")
  b.scripts.OnClick(b, "RightButton")
  ok(not m:IsShown(), "clicking the button again closes it")
end)

test("minimap: shift-click opens the log window, shift-right-click the settings", function()
  local b = mmButton()
  S.shift = true
  b.scripts.OnClick(b, "LeftButton")
  ok(rawget(_G, "AntiGriefLogWindow"):IsShown(), "log window")
  ok(not (ns.MinimapButton.Menu() and ns.MinimapButton.Menu():IsShown()), "no menu")
  if HAS_CONFIG then
    b.scripts.OnClick(b, "RightButton")
    eq(#S.cfg.opened, 1, "settings")
  end
end)

-- 1.3.1: audit and dependency fixes ---------------------------------------------

test("alerts: a Need logged below the threshold still alerts when a later look finds it worse", function()
  party()
  S.units.party1.noInspect = true -- Bob can't be scanned yet
  S.units.party1.items[5] = I.plateChest
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.leatherChest)) -- Low (lower armor type), held for a scan
  S.advance(10)
  eq(#ns.db.log, 1, "logged after the wait"); eq(ns.db.log[1].sev, 1, "as Low")
  eq(S.chatCount("rolled Need on"), 0, "quiet")
  S.units.party1.noInspect = false
  S.advance(9) -- its retry comes round
  eq(S.notified[#S.notified], "party1", "inspected Bob")
  S.fire("INSPECT_READY", GUID.bob)
  S.fire("CHAT_MSG_LOOT", ROLLED(40, I.leatherChest, "Bob")) -- the result line, now with gear
  eq(S.chatCount("rolled Need on"), 1, "alerts now: worse than what he wears")
  eq(#ns.db.log, 1, "the same entry, updated"); eq(ns.db.log[1].sev, 2, "now Medium")
  S.fire("CHAT_MSG_LOOT", ROLLED(40, I.leatherChest, "Bob"))
  eq(S.chatCount("rolled Need on"), 1, "a repeat that isn't worse stays quiet")
end)

test("announce: the drop is linked, and the message fits in 255 characters", function()
  party()
  S.units.party1.items[5] = I.plateChest
  ns.Inspect.Queue(GUID.bob, true)
  scanBob()
  S.advance(1) -- scan finished
  ns.db.announce = true
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.plateChestBoE))
  eq(#S.sent, 1, "sent")
  local msg = S.sent[1].msg
  ok(msg:find("below their current Chest", 1, true), "reason: " .. msg)
  ok(msg:find(I.plateChestBoE, 1, true), "the drop stays a link")
  eq(select(2, msg:gsub("|H", "")), 1, "one link only")
  S.advance(31)
  local worse = S.AddItem { id = 3204, name = ("Very "):rep(24) .. "Dented Breastplate", classID = ARMOR, subclassID = PLATE,
    subType = "Plate", equipLoc = "INVTYPE_CHEST", ilvl = 50, minLevel = 45, stats = { ITEM_MOD_STRENGTH_SHORT = 5 } }
  S.fire("CHAT_MSG_LOOT", NEED("Bob", worse))
  local last = S.sent[#S.sent].msg
  ok(#S.sent == 2, "second announcement sent")
  ok(#last <= 255, "within the chat limit: " .. #last)
  ok(last:sub(-3) == "...", "reason cut short: " .. last)
end)

test("inspect: a read with no gear at all is retried, and believed after 3 tries", function()
  party()
  S.units.party1.items = {}
  S.advance(0.5)
  S.fire("INSPECT_READY", GUID.bob)
  eq(ns.Inspect.cache[GUID.bob], nil, "not cached as naked")
  S.advance(9)
  eq(#S.notified, 2, "asked again")
  S.fire("INSPECT_READY", GUID.bob)
  eq(ns.Inspect.cache[GUID.bob], nil, "second empty read")
  S.advance(9)
  S.fire("INSPECT_READY", GUID.bob)
  ok(ns.Inspect.cache[GUID.bob], "third empty read: really wearing nothing")
end)

test("inspect: players far away are inspected too, but an empty read there is never believed", function()
  party()
  S.units.party1.far = true
  S.talents = { 31, 20, 0 }
  scanBob()
  eq(ns.Inspect.Who("party1").spec, 71, "talents read from afar")
  ok(ns.Inspect.Who("party1").items[1], "gear too")
  local worn = S.units.party1.items
  S.units.party1.items = {}
  ns.Inspect.Queue(GUID.bob, true)
  for _ = 1, 5 do
    S.advance(9)
    S.fire("INSPECT_READY", GUID.bob)
  end
  ok(ns.Inspect.Who("party1").items[1], "last known gear kept")
  S.units.party1.items = worn
end)

test("inspect: gear that arrives in pieces is read until complete; the old scan stays meanwhile", function()
  party()
  scanBob()
  S.advance(2)
  local full = S.units.party1.items
  local new = { [1] = I.clothHelm63, [5] = I.plateChest, [16] = I.spellDagger }
  ns.Inspect.Queue(GUID.bob, true)
  S.advance(0.5)
  local slow = S.AddItem { id = 3110, name = "Slow Boots", classID = ARMOR, subclassID = PLATE, subType = "Plate",
    equipLoc = "INVTYPE_FEET", ilvl = 40, minLevel = 30, stats = {}, uncached = true }
  S.units.party1.items = { [8] = slow }
  S.fire("INSPECT_READY", GUID.bob)
  eq(ns.Inspect.Who("party1").items[16], full[16], "partial read not used")
  eq(ns.Inspect.Who("party1").items[8], nil, "nothing of it")
  S.advance(0.4)
  new[8] = slow
  S.units.party1.items = new -- the rest shows up
  S.advance(1.5)
  local worn = ns.Inspect.Who("party1").items
  for slot, link in pairs(new) do eq(worn[slot], link, "slot " .. slot) end
  eq(S.cleared, 2, "then the inspect is released")
end)

test("inspect: an item that never loads doesn't block the scan", function()
  party()
  S.units.party1.items = { [1] = I.clothHelm63, [8] = S.AddItem { id = 3111, name = "Ghost Boots", classID = ARMOR,
    subclassID = PLATE, subType = "Plate", equipLoc = "INVTYPE_FEET", ilvl = 40, minLevel = 30, stats = {},
    uncached = true, neverCache = true } }
  S.advance(0.5)
  S.fire("INSPECT_READY", GUID.bob)
  S.advance(2.5)
  eq(ns.Inspect.cache[GUID.bob], nil, "still trying")
  S.advance(1)
  ok(ns.Inspect.cache[GUID.bob], "taken as it is after 3 s")
  eq(#S.notified, 1, "without asking again")
end)

test("inspect: paused while the talent frame shows someone else's talents", function()
  PlayerSpellsFrame = { IsInspecting = function() return S.talentsInspecting end }
  S.talentsInspecting = true
  party()
  S.advance(5)
  eq(#S.notified, 0, "no inspect over Blizzard's")
  S.talentsInspecting = false
  S.advance(0.5)
  eq(#S.notified, 1, "inspect once it's done")
end)

test("pawn: Pawn 2.14's PawnIsReady() is used (PawnIsInitialized is no longer a global)", function()
  fakePawn({})
  PawnIsInitialized = nil
  PawnIsReady = function() return false end
  eq(ns.Rules.PawnAvailable(), false, "not ready yet")
  PawnIsReady = function() return true end
  eq(ns.Rules.PawnAvailable(), true, "ready")
  PawnIsReady = function() error("boom") end
  eq(ns.Rules.PawnAvailable(), false, "an error counts as not ready")
  PawnIsReady = nil
  PawnIsInitialized = true
  eq(ns.Rules.PawnAvailable(), true, "older Pawn: the global")
end)

test("pawn: within half a point is even; trinkets and armor-only items are never 'no value'", function()
  local function both(v) return { ['"Classic":WARRIOR1'] = { v, v }, ['"Classic":WARRIOR2'] = { v, v } } end
  fakePawn({ [1011] = both(39.7), [1001] = both(40) })
  PawnIsInitialized = true
  local f = evaluate(I.plateChestBoE, bobChest())
  expectNoFinding(f, 2, "not an upgrade")
  fakePawn({ [1011] = both(39.4), [1001] = both(40) })
  f = evaluate(I.plateChestBoE, bobChest())
  expectFinding(f, 2, "Pawn scores it 2% below")
  local trinket = S.AddItem { id = 3202, name = "Odd Charm", classID = ARMOR, subclassID = 0, subType = "Miscellaneous",
    equipLoc = "INVTYPE_TRINKET", ilvl = 60, minLevel = 55, stats = { ITEM_MOD_SPIRIT_SHORT = 4 } }
  local plain = S.AddItem { id = 3203, name = "Plain Breastplate", classID = ARMOR, subclassID = PLATE,
    subType = "Plate", equipLoc = "INVTYPE_CHEST", ilvl = 60, minLevel = 55, stats = { RESISTANCE0_NAME = 400 } }
  fakePawn({}) -- every scale scores 0
  expectNoFinding(evaluate(trinket, { name = "Bob", class = "WARRIOR", level = 60 }), 3, "no value")
  expectNoFinding(evaluate(plain, { name = "Bob", class = "WARRIOR", level = 60 }), 3, "no value")
  expectFinding(evaluate(I.leatherChest, { name = "Hun", class = "HUNTER", level = 60 }), 3, "no value under any Hunter Pawn scale")
end)

test("fmb 0.2.78: a plain dagger (ohDagger marker) is never 'no value' for a caster", function()
  local fmb = fakeFMB({ [1002] = { ["mage-arcane"] = 0, ["mage-fire"] = 0, ["mage-frost"] = 0 } })
  fmb.stats[1002] = { dps = 30, speed = 1.8, ohDagger = 1 }
  expectNoFinding(evaluate(I.spellDagger, { name = "Zap", class = "MAGE", level = 60 }), 3, "no value")
end)

test("fmb 0.2.78: bear druids are judged as druid-feral-tank; unknown druids try every FMB spec", function()
  local fmb = fakeFMB({})
  fmb.classes.druid = { treeSpecs = { "druid-balance", "druid-feral", "druid-restoration" },
    specs = { "druid-balance", "druid-feral", "druid-feral-tank", "druid-restoration" } }
  eq(ns.Rules.FMBSpecsFor("DRUID", 104)[1], "druid-feral-tank", "104 = bear")
  eq(ns.Rules.FMBSpecsFor("DRUID", 103)[1], "druid-feral", "103 = cat")
  eq(#ns.Rules.FMBSpecsFor("DRUID", nil), 4, "unknown: all four, tank included")
  fmb.classes.druid.specs = nil -- an older FMB without the list
  eq(ns.Rules.FMBSpecsFor("DRUID", 104)[1], "druid-feral", "falls back to the feral tree")
  eq(#ns.Rules.FMBSpecsFor("DRUID", nil), 3, "the three trees")
end)

-- 1.3.2: ForeverMyBIS 0.2.126, Forever Leveling BiS API 9 ------------------------

test("fmb 0.2.126: your own FMB setup stays out of other players' scores, and is restored", function()
  local fmb = fakeFMB({})
  fmb.db = { tankThreat = true, tankSurvival = false }
  local seen
  fmb.ScoreLink = function()
    local db = fmb.db or {}
    seen = { view = fmb.fmbView, threat = db.tankThreat, survival = db.tankSurvival }
    if fmb.fail then error("boom") end
    return 10
  end
  local function restored(when)
    eq(fmb.fmbView, nil, "fmbView restored " .. when)
    eq(fmb.db.tankThreat, true, "Threat list restored " .. when); eq(fmb.db.tankSurvival, false, "Survival list restored " .. when)
  end
  ns.Rules.FMBUpgradeCheck(I.plateChestBoE, bobChest(), { 5 })
  eq(seen.view, true, "FMB's own numbers"); eq(seen.threat, nil, "not your Threat list"); eq(seen.survival, nil, "default list")
  restored("after a score")
  fmb.fail = true
  ns.Rules.FMBUpgradeCheck(I.plateChestBoE, bobChest(), { 5 })
  restored("after an error")
  fmb.fail, fmb.db = nil, nil -- before FMB's saved variables load
  eq(ns.Rules.FMBUpgradeCheck(I.plateChestBoE, bobChest(), { 5 }), 0, "no db: still scores")
end)

test("flb api 9: PvP builds, and end-game builds above the roller's level, aren't tried", function()
  local a = fakeFLB({})
  a.version = 9
  a.GetSpecs = function() return { "retribution", "shockadin", "retributionpvp", "combatvenom" } end
  local builds = { shockadin = { parent = "retribution", fromLevel = 30 }, combatvenom = { parent = "combat", fromLevel = 60 },
    retributionpvp = { parent = "retribution", fromLevel = 60, pvp = true } }
  a.GetBuild = function(_, spec) return builds[spec] end
  local function specs(level, id) return table.concat(ns.Rules.FLBSpecsFor("PALADIN", id, level), ",") end
  eq(specs(20), "retribution", "level 20"); eq(specs(30), "retribution,shockadin", "level 30")
  eq(specs(60), "retribution,shockadin,combatvenom", "level 60: no PvP build")
  eq(specs(0), "retribution,shockadin,combatvenom", "unknown level counts as 60")
  eq(specs(20, 70), "retribution", "a known spec, too low for its build")
  eq(specs(60, 70), "retribution,shockadin", "with the build from its own tree, no other spec's")
  a.GetBuild = function() error("boom") end
  eq(#ns.Rules.FLBSpecsFor("PALADIN", nil, 60), 4, "GetBuild error: all listed")
end)

test("flb: expertise is scored per 1%, not read as dodge", function()
  fakeFLB(sameFor("WARRIOR", { expPct = 10, dodgePct = 1000 }))
  local helm = S.AddItem { id = 3201, name = "Keen Helm", classID = ARMOR, subclassID = 4, subType = "Plate",
    equipLoc = "INVTYPE_HEAD", ilvl = 60, minLevel = 55, stats = { ITEM_MOD_STRENGTH_SHORT = 1 },
    effects = { "Equip: Reduces chance to be Dodged or Parried by 1.5%." } }
  eq(ns.Rules.FLBBestScore(helm, { class = "WARRIOR", level = 60 }, "INVTYPE_HEAD"), 15, "1.5 x 10")
end)

test("stats: Strength suits a Hunter; Intellect suits Retribution and Enhancement, not Fury", function()
  local U = ns.Data.StatsFor
  eq(U("HUNTER").STR, true, "hunter Strength"); eq(U("HUNTER").CASTER, nil, "still no spell power for hunters")
  for _, c in ipairs({ { "PALADIN", 70 }, { "SHAMAN", 263 } }) do
    eq(U(c[1], c[2]).INT, true, c[1] .. " Intellect"); eq(U(c[1], c[2]).CASTER, true, c[1] .. " spell power")
  end
  eq(U("WARRIOR", 72).INT, nil, "warrior unchanged")
  local belt = S.AddItem { id = 3202, name = "Ritual Girdle", classID = ARMOR, subclassID = 3, subType = "Mail",
    equipLoc = "INVTYPE_WAIST", ilvl = 50, minLevel = 45, stats = { ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_SPELL_POWER_SHORT = 8 } }
  expectNoFinding(evaluate(belt, { name = "Hun", class = "HUNTER", level = 46 }), 3, "don't suit")
end)

local function scanTalents(class, points)
  party({ party1 = { guid = GUID.ann, name = "Ann", class = class, level = 60, items = { [1] = I.clothHelm63 } } })
  S.talents = points
  ns.Inspect.cache[GUID.ann] = nil
  ns.Inspect.Queue(GUID.ann, true)
  S.advance(3)
  S.fire("INSPECT_READY", GUID.ann)
  local who = ns.Inspect.Who("party1")
  S.talents = nil
  return who.spec, who.talents, who
end

test("talents: an inspect gives the spec by the tree with most points", function()
  local spec, text = scanTalents("WARRIOR", { 31, 20, 0 })
  eq(spec, 71, "Arms"); eq(text, "31/20/0", "points")
  eq((scanTalents("PALADIN", { 5, 0, 46 })), 70, "third paladin tree = Retribution")
  eq((scanTalents("DRUID", { 0, 20, 31 })), 105, "third druid tree = Restoration")
end)

test("talents: too few points, a split build or no data -> spec unknown", function()
  local spec, text = scanTalents("MAGE", { 9, 0, 0 })
  eq(spec, nil, "9 points"); eq(text, "9/0/0", "still shown")
  eq((scanTalents("MAGE", { 10, 0, 0 })), 62, "10 points")
  eq((scanTalents("MAGE", { 20, 11, 20 })), nil, "no majority")
  spec, text = scanTalents("MAGE", nil)
  eq(spec, nil, "no data"); eq(text, nil, "no points")
  local real = C_Traits.GetNodeInfo
  C_Traits.GetNodeInfo = function() error("boom") end
  spec = scanTalents("MAGE", { 31, 0, 0 })
  C_Traits.GetNodeInfo = real
  eq(spec, nil, "API error")
end)

test("talents: shared trees try both ways to play them, under the spec's name", function()
  local fmb = fakeFMB({})
  fmb.classes.druid = { treeSpecs = { "druid-balance", "druid-feral", "druid-restoration" },
    specs = { "druid-balance", "druid-feral", "druid-feral-tank", "druid-restoration" } }
  fmb.specs["druid-feral"] = { name = "Feral" }
  eq(table.concat(ns.Rules.FMBSpecsFor("DRUID", 103), ","), "druid-feral,druid-feral-tank", "fmb cat and bear")
  eq(#ns.Rules.FMBSpecsFor("DRUID", 105), 1, "fmb restoration alone")
  fmb.ScoreLink = function() return 10 end
  local _, name = ns.Rules.FMBBestScore(I.leatherChest, { class = "DRUID", spec = 103, level = 60 }, "INVTYPE_CHEST")
  eq(name, "Feral", "fmb name")
  fakeFLB(sameFor("DRUID", { agi = 1 }))
  eq(table.concat(ns.Rules.FLBSpecsFor("DRUID", 103), ","), "feral,bear", "flb cat and bear")
  _, name = ns.Rules.FLBBestScore(I.leatherChest, { class = "DRUID", spec = 103, level = 60 }, "INVTYPE_CHEST")
  eq(name, "Feral", "flb name")
  eq(table.concat(ns.Rules.FLBSpecsFor("HUNTER", 255), ","), "survival,survivalmelee", "flb survival")
end)

test("talents: Strength on a Holy Paladin is flagged for the spec, not on Retribution", function()
  local _, _, holy = scanTalents("PALADIN", { 40, 11, 0 })
  expectFinding(evaluate(I.plateChest, holy), 3, "don't suit a Holy Paladin")
  local _, _, ret = scanTalents("PALADIN", { 0, 11, 40 })
  expectNoFinding(evaluate(I.plateChest, ret), 3, "don't suit")
end)

test("notice: hiding the whole UI (Alt+Z) doesn't count as read", function()
  S.fire("PLAYER_ENTERING_WORLD", true, false)
  S.advance(6)
  local f = rawget(_G, "AntiGriefScoringNotice")
  UIParent:Hide()
  S.run(f, "OnHide")
  eq(ns.db.scoringNoticeSeen, false, "not seen")
  UIParent:Show()
  S.run(f, "OnHide")
  eq(ns.db.scoringNoticeSeen, true, "Escape with the UI shown")
end)

-- One-time Gear scoring notice (Notice.lua) -------------------------------------

local function noticeFrame() return rawget(_G, "AntiGriefScoringNotice") end
local function noticeText(f)
  local t = {}
  for _, r in ipairs(f.regions) do if r.text then t[#t + 1] = r.text end end
  return table.concat(t, "\n")
end

test("notice: shown once, 5 s after entering the world, with what's installed", function()
  eq(ns.db.scoringNoticeSeen, false, "not seen on a fresh DB")
  S.fire("PLAYER_ENTERING_WORLD", true, false)
  S.advance(4)
  ok(not (noticeFrame() and noticeFrame():IsShown()), "not during the loading screen")
  S.advance(1.5)
  local f = noticeFrame()
  ok(f and f:IsShown(), "shown")
  local text = noticeText(f)
  ok(text:find("Supported: ForeverMyBIS (recommended), Forever Leveling BiS and Pawn.", 1, true), "supported tools, FMB recommended")
  ok(text:find("Forever Leveling BiS: |cff999999not installed", 1, true), "FLBiS not installed")
  ok(text:find("must be installed for AntiGrief to use it", 1, true), "must be installed")
  ok(text:find("its own, simpler stat weights", 1, true), "fallback named")
  ok(text:find("ForeverMyBIS: |cff999999not installed", 1, true), "FMB not installed")
  ok(text:find("AntiGrief is using: |cffffd100AntiGrief's own weights", 1, true), "using our own")
  local special = false
  for _, n in ipairs(UISpecialFrames) do if n == "AntiGriefScoringNotice" then special = true end end
  ok(special, "Escape closes it")
  ok(f.scripts.OnDragStart and f.scripts.OnDragStop, "draggable")
  S.run(rawget(_G, "AntiGriefScoringNoticeOK"), "OnClick")
  ok(not f:IsShown(), "OK closes it")
  eq(ns.db.scoringNoticeSeen, true, "marked seen")
  S.fire("PLAYER_ENTERING_WORLD", false, false)
  S.advance(10)
  ok(not f:IsShown(), "not again this session")
end)

test("notice: status names the installed addon in use", function()
  fakeFMB({})
  S.fire("PLAYER_ENTERING_WORLD", true, false)
  S.advance(6)
  local text = noticeText(noticeFrame())
  ok(text:find("ForeverMyBIS: |cff40ff40installed", 1, true), "FMB installed")
  ok(text:find("Pawn: |cff999999not installed", 1, true), "Pawn not installed")
  ok(text:find("AntiGrief is using: |cffffd100ForeverMyBIS", 1, true), "using FMB")
end)

test("notice: waits for combat to end", function()
  S.combat = true
  S.fire("PLAYER_ENTERING_WORLD", true, false)
  S.advance(12)
  ok(not (noticeFrame() and noticeFrame():IsShown()), "held in combat")
  S.combat = false
  S.advance(6)
  ok(noticeFrame():IsShown(), "shown after the fight")
end)

test("notice: Escape marks it seen; a reload before it's closed shows it again; seen never shows", function()
  S.fire("PLAYER_ENTERING_WORLD", true, false)
  S.advance(6)
  local f = noticeFrame()
  f:Hide(); S.run(f, "OnHide") -- what Escape does
  eq(ns.db.scoringNoticeSeen, true, "Escape counts as seen")
  local function session(db)
    S = assert(loadfile(path("tests/wowstub.lua")))()
    AntiGriefDB = db
    loadAddon()
    S.fire("ADDON_LOADED", ADDON)
    S.fire("PLAYER_ENTERING_WORLD", false, true)
    S.advance(6)
    local nf = noticeFrame()
    return nf and nf:IsShown()
  end
  ok(session({ scoringNoticeSeen = true }) ~= true, "seen: never again")
  ok(session({ scoringNoticeSeen = false }), "not closed yet: shown again after a reload")
end)

test("notice: Open settings closes it and opens the options page", function()
  S.fire("PLAYER_ENTERING_WORLD", true, false)
  S.advance(6)
  local opened = 0
  local cfg = ns.Config
  ns.Config = { Open = function() opened = opened + 1 end }
  S.run(rawget(_G, "AntiGriefScoringNoticeSettings"), "OnClick")
  ns.Config = cfg
  eq(opened, 1, "options opened")
  ok(not noticeFrame():IsShown(), "closed")
  eq(ns.db.scoringNoticeSeen, true, "seen")
end)

test("notice: if the window can't be built, it says it in chat once", function()
  local cf = CreateFrame
  S.fire("PLAYER_ENTERING_WORLD", true, false)
  CreateFrame = function() error("no frames") end
  S.advance(6)
  CreateFrame = cf
  eq(S.chatCount("new Gear scoring option. ForeverMyBIS (recommended), Forever Leveling BiS or Pawn must be installed"), 1, "chat line")
  eq(ns.db.scoringNoticeSeen, true, "not repeated")
end)

test("feedback: our own window shows the Discord link selected and read-only; Escape/Enter/Close hide it", function()
  local url = "https://discord.gg/3GSsbDWWbM"
  local popups = #S.popups
  SlashCmdList.ANTIGRIEF("feedback")
  local f = rawget(_G, "AntiGriefFeedback")
  ok(f and f:IsShown(), "window shown")
  eq(#S.popups, popups, "no StaticPopup (shared Blizzard dialogs)")
  local eb = f.editBox
  eq(eb.text, url, "edit box holds the invite")
  ok(eb.highlighted and eb.focused, "selected and focused, ready for Ctrl+C")
  eb:SetText(url .. "x"); S.run(eb, "OnTextChanged")
  eq(eb.text, url, "typing can't change the link")
  S.run(eb, "OnEnterPressed")
  ok(not f:IsShown(), "Enter closes it")
  SlashCmdList.ANTIGRIEF("discord")
  ok(f:IsShown(), "/ag discord is an alias")
  local close = rawget(_G, "AntiGriefFeedbackClose")
  S.run(close, "OnClick")
  ok(not f:IsShown(), "Close button")
  local special = false
  for _, n in ipairs(UISpecialFrames) do if n == "AntiGriefFeedback" then special = true end end
  ok(special, "Escape closes it")
end)

test("feedback: if the window can't be built, the link is printed", function()
  local url = "https://discord.gg/3GSsbDWWbM"
  local cf = CreateFrame
  CreateFrame = function() error("no frames") end
  SlashCmdList.ANTIGRIEF("feedback")
  CreateFrame = cf
  eq(S.chatCount(url), 1, "link printed in chat")
end)

test("AddOns menu (compartment): TOC entries; click opens the log window, right-click settings", function()
  local toc = assert(io.open(path("AntiGrief.toc"))):read("*a")
  ok(toc:find("## AddonCompartmentFunc: AntiGrief_OnAddonCompartmentClick", 1, true), "click function in TOC")
  ok(toc:find("## AddonCompartmentFuncOnEnter: AntiGrief_OnAddonCompartmentEnter", 1, true), "enter function in TOC")
  ok(toc:find("## IconTexture:", 1, true), "icon in TOC")
  AntiGrief_OnAddonCompartmentClick("AntiGrief", "LeftButton")
  ok(rawget(_G, "AntiGriefLogWindow"):IsShown(), "left-click -> log window")
  if HAS_CONFIG then
    AntiGrief_OnAddonCompartmentClick("AntiGrief", "RightButton")
    eq(#S.cfg.opened, 1, "right-click -> settings")
  end
  local owner = {}
  AntiGrief_OnAddonCompartmentEnter("AntiGrief", owner)
  eq(GameTooltip.owner, owner, "tooltip on the menu entry")
  local all = table.concat(GameTooltip.lines, "\n")
  ok(all:find("Click: log window; right-click: settings", 1, true), "compartment usage line")
  ok(not all:find("Drag", 1, true), "no drag hint there")
  AntiGrief_OnAddonCompartmentLeave("AntiGrief", owner)
  ok(not GameTooltip.shown, "hidden on leave")
end)

-- Log window ------------------------------------------------------------

test("log window: filters by player, severity and wins; totals per player; Reset", function()
  ns.db.log = {
    { t = 2300, kind = "won", who = "Zed", item = "[Robe]", sev = 2, why = "probably not an upgrade" },
    { t = 2200, who = "Zed", item = "[Robe]", sev = 2, why = "probably not an upgrade" },
    { t = 1020, kind = "equip", who = "Bob", item = "[Staff]", sev = 3, equip = "no", after = 125 },
    { t = 1010, kind = "won", who = "Bob", item = "[Staff]", sev = 3, why = "can't use Staves" },
    { t = 1000, who = "Bob", item = "[Staff]", sev = 3, why = "can't use Staves", reasons = { "can't use Staves", "no value for any Warrior spec in ForeverMyBIS" } },
  }
  SlashCmdList.ANTIGRIEF("log")
  local W = ns.LogWindow
  local win = W.Frame()
  local text = table.concat(win.messages.lines, "\n")
  ok(text:find("can't use Staves; no value for any Warrior spec in ForeverMyBIS", 1, true), "every reason listed in the window")
  ok(text:find("hasn't equipped it 2 min after winning", 1, true), "equip result")
  eq(W.totals[1].name, "Bob"); eq(W.totals[1].needs, 1); eq(W.totals[1].wins, 1); eq(W.totals[1].unworn, 1)
  ok(win.totals.text:find("Bob|r: 1 Need, 1 win, 1 not equipped", 1, true), "totals line")
  win.name:SetText("ze"); S.run(win.name, "OnTextChanged")
  ok(not table.concat(win.messages.lines, "\n"):find("Bob", 1, true), "player filter")
  S.run(win.sev, "OnClick") -- Low+
  S.run(win.sev, "OnClick") -- Medium+
  S.run(win.sev, "OnClick") -- High
  eq(win.sev.text, "Severity: High")
  eq(win.messages.lines[1], "|cff999999Nothing matches these filters.|r", "Zed has nothing High")
  S.run(win.reset, "OnClick")
  eq(win.sev.text, "Severity: All"); eq(W.Filter().player, "")
  win.wins:SetChecked(true); S.run(win.wins, "OnClick")
  for _, l in ipairs(win.messages.lines) do
    ok(not l:find("^   |c%x+%- "), "wins only: " .. l)
  end
  local special = false
  for _, n in ipairs(UISpecialFrames) do if n == "AntiGriefLogWindow" then special = true end end
  ok(special, "Escape closes it")
end)

-- Roll-window badges and tooltip lines -------------------------------------

test("roll badge: under the matching roll window: who it fits, who it doesn't; hides with the roll", function()
  party({ party2 = { guid = GUID.ann, name = "Ann", class = "MAGE", level = 60 } })
  S.rollFrame(1, 6) -- another roll's window, shown first
  local rf = S.rollFrame(2, 7)
  S.rolls[7] = I.robe58
  S.fire("START_LOOT_ROLL", 7)
  local badge = ns.LootUI.Badge(2)
  ok(badge and badge:IsShown(), "badge on GroupLootFrame2")
  ok(not ns.LootUI.Badge(1), "not on the other roll's window")
  eq(badge.point[2], rf, "anchored to the roll window")
  ok(badge.text.text:find("Fits: Me, Ann", 1, true), "fits line: " .. tostring(badge.text.text))
  ok(badge.text.text:find("Not for: Bob", 1, true), "misfits line")
  eq(rf.rollID, 7, "Blizzard's frame untouched")
  rf:Hide()
  S.run(badge, "OnUpdate", 0.3)
  ok(not badge:IsShown(), "hidden with the roll window")
  -- off: no badge
  ns.db.lootBadge = false
  local rf3 = S.rollFrame(3, 8)
  S.rolls[8] = I.robe58
  S.fire("START_LOOT_ROLL", 8)
  ok(not ns.LootUI.Badge(3), "lootBadge off")
  eq(rf3.rollID, 8)
end)

test("roll badge: waits briefly for the roll window to appear; shown even with the chat report off", function()
  party()
  ns.db.dropReport = false
  S.rolls[9] = I.robe58
  S.fire("START_LOOT_ROLL", 9)
  ok(not ns.LootUI.Badge(1), "no roll window yet")
  S.rollFrame(1, 9)
  S.advance(0.2)
  ok(ns.LootUI.Badge(1) and ns.LootUI.Badge(1):IsShown(), "found on retry")
  eq(S.chatCount("new drop"), 0, "no chat report")
end)

test("tooltip lines: in a group, gear tooltips say who it suits and why not for others", function()
  party()
  local lines = S.hoverItem(GameTooltip, I.robe58)
  eq(lines[1], "|cff40ff40AntiGrief: suits Me|r", "suits line")
  ok(lines[2]:find("Bob: stats/effects (Intellect) don't suit a Warrior", 1, true), "misfit reason")
  eq(#S.hoverItem(ItemRefTooltip, I.robe58), 2, "clicked item links too")
  eq(#S.hoverItem({ lines = {}, AddLine = GameTooltip.AddLine }, I.robe58), 0, "comparison tooltips skipped")
  ns.db.tooltip = false
  eq(#S.hoverItem(GameTooltip, I.robe58), 0, "setting off")
  ns.db.tooltip = true
  S.SetGroup(S.units, nil)
  eq(#S.hoverItem(GameTooltip, I.robe58), 0, "not in a group")
end)

-- Ignore list, friends and guild ------------------------------------------------

test("ignore: /ag ignore <name> stops flags for that player; again undoes it; list", function()
  party()
  SlashCmdList.ANTIGRIEF("ignore Bob")
  eq(S.chatCount("Bob won't be flagged"), 1, "confirmed")
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58))
  S.fire("CHAT_MSG_LOOT", WON("Bob", I.robe58))
  eq(#ns.db.log, 0, "nothing logged for an ignored player")
  SlashCmdList.ANTIGRIEF("ignore")
  eq(S.chatCount("ignored: bob"), 1, "listed")
  SlashCmdList.ANTIGRIEF("ignore bob")
  eq(S.chatCount("bob will be flagged again"), 1, "undone (case-insensitive)")
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58))
  eq(#ns.db.log, 1, "flagged again")
end)

test("friends and guildmates aren't flagged while skipFriends is on (default)", function()
  party()
  S.units.party1.guild = true
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58))
  eq(#ns.db.log, 0, "guildmate skipped")
  S.units.party1.guild = false
  S.friends[GUID.bob] = true
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(#ns.db.log, 0, "friend skipped")
  SlashCmdList.ANTIGRIEF("friends")
  eq(ns.db.skipFriends, false, "toggled off")
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.staminaSpellGloves))
  eq(#ns.db.log, 1, "friend flagged with the option off")
end)

-- Level requirement severity ---------------------------------------------------

test("level requirement: never a finding, however far short the roller is", function()
  local minLevel = select(5, ns.Data.GetItemInfo(I.plateChest))
  for _, short in ipairs({ 1, 2, 3, 5, 6, 15 }) do
    local f, sev = evaluate(I.plateChest, { name = "Bob", class = "WARRIOR", level = minLevel - short })
    eq(sev, 0, short .. " short: fits")
    expectNoFinding(f, 1, "requires level")
  end
end)

test("level requirement: being far over it isn't judged either (1.2.0 rule withdrawn)", function()
  local robe = S.AddItem { id = 3020, name = "Smelting Robe", classID = ARMOR, subclassID = CLOTH, subType = "Cloth",
    equipLoc = "INVTYPE_ROBE", ilvl = 22, minLevel = 17, stats = { ITEM_MOD_INTELLECT_SHORT = 5 } }
  for _, level in ipairs({ 27, 33, 49 }) do
    local f, sev = evaluate(robe, { name = "Zap", class = "MAGE", level = level })
    eq(sev, 0, "level " .. level .. ": fits")
    eq(#f, 0, "level " .. level .. ": no findings")
  end
end)

-- Scan on Need ------------------------------------------------------------------

test("scan on Need: unscanned roller is inspected first, verdict uses the fresh gear", function()
  party()
  S.units.party1.class = "MAGE" -- wears a 63 cowl; the 52 cowl isn't an upgrade
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.clothHelm52))
  S.fire("CHAT_MSG_LOOT", ROLLED(40, I.clothHelm52, "Bob"))
  eq(#ns.db.log, 0, "held: no verdict before the scan")
  eq(S.chatCount("rolled Need on"), 0, "no alert yet")
  scanBob()
  eq(S.chatCount("rolled Need on"), 1, "one alert after the scan (select + result line held once)")
  eq(S.chatCount("not an upgrade: AntiGrief scores it 40% below"), 1, "upgrade check ran")
  eq(S.chatCount("gear not scanned"), 0, "no unscanned note")
  S.advance(11)
  eq(S.chatCount("rolled Need on"), 1, "the timeout doesn't judge it again")
  eq(#ns.db.log, 1, "logged once")
end)

test("scan on Need: no scan within 10 s -> judged anyway, with the unscanned note", function()
  party()
  S.units.party1.noInspect = true -- Bob (Warrior) can't be inspected
  -- High without any gear data: alerts at once, nothing held
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.robe58))
  eq(S.chatCount("rolled Need on"), 1, "High isn't held")
  eq(S.chatCount("gear not scanned"), 1, "unscanned note")
  -- Low (under the Medium threshold) without gear data: held, then judged on timeout
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.leatherChest))
  eq(#ns.db.log, 1, "Low held")
  S.advance(9.5)
  eq(#ns.db.log, 1, "still held at 9.5 s")
  S.advance(0.5)
  eq(#ns.db.log, 2, "logged after the 10 s timeout")
  eq(ns.db.log[1].sev, 1, "as Low")
  eq(S.chatCount("rolled Need on"), 1, "Low stays quiet")
end)

test("scan on Need: links not cached at the scan -> judged after Inspect's re-read", function()
  party()
  S.units.party1.class = "MAGE"
  S.units.party1.lateLinks = { [1] = true } -- the 63 cowl's link arrives late
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.clothHelm52))
  S.advance(0.5)
  S.units.party1.linksReadyAt = S.now + 0.3
  S.fire("INSPECT_READY", GUID.bob)
  eq(S.chatCount("rolled Need on"), 0, "not judged against an empty-looking head slot")
  S.advance(0.7)
  eq(S.chatCount("not an upgrade: AntiGrief scores it 40% below"), 1, "judged on the re-read gear")
end)

test("scan on Need: the roller jumps to the front of the inspect queue", function()
  party({ party2 = { guid = GUID.ann, name = "Ann", class = "PRIEST", level = 60, items = {} },
          party3 = { guid = GUID.zap, name = "Zap", class = "MAGE", level = 60, items = { [1] = I.clothHelm63 } } })
  S.fire("CHAT_MSG_LOOT", NEED("Zap", I.clothHelm52))
  S.advance(0.5)
  eq(S.notified[#S.notified], "party3", "Zap inspected first")
  S.fire("INSPECT_READY", GUID.zap)
  eq(S.chatCount("Zap|r rolled Need on"), 1, "Zap's verdict after the scan")
end)

test("scan on Need: fresh gear isn't re-inspected; a roll window refreshes stale scans", function()
  party()
  S.units.party1.class = "MAGE"
  scanBob()
  local n = #S.notified
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.clothHelm52))
  eq(S.chatCount("rolled Need on"), 1, "judged at once on the cached gear")
  S.advance(2)
  eq(#S.notified, n, "no new inspect")
  S.advance(ns.Inspect.STALE_AFTER)
  S.fire("START_LOOT_ROLL", 99)
  S.advance(0.5)
  eq(#S.notified, n + 1, "stale Bob re-inspected when the roll window opened")
end)

test("scan on Need: worn items whose details aren't loaded are requested, then compared", function()
  party()
  S.units.party1.class = "MAGE"
  S.units.party1.items[1] = S.AddItem { id = 3101, name = "Unseen Cowl", classID = ARMOR, subclassID = CLOTH, subType = "Cloth",
    equipLoc = "INVTYPE_HEAD", ilvl = 63, minLevel = 58, stats = { ITEM_MOD_INTELLECT_SHORT = 20 }, uncached = true }
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.clothHelm52))
  S.advance(0.5)
  S.fire("INSPECT_READY", GUID.bob)
  eq(S.chatCount("rolled Need on"), 0, "waits for the cowl's details")
  S.advance(1)
  eq(S.chatCount("not an upgrade: AntiGrief scores it 40% below"), 1, "compared once loaded")
end)

test("upgrade check: a ring that hasn't loaded gives no verdict from the other one", function()
  local function wornRing(id, int, uncached)
    return S.AddItem { id = id, name = "Ring " .. id, classID = ARMOR, subclassID = 0, subType = "Miscellaneous",
      equipLoc = "INVTYPE_FINGER", ilvl = 40, minLevel = 1, stats = { ITEM_MOD_INTELLECT_SHORT = int }, uncached = uncached }
  end
  local drop, high = wornRing(3102, 8), wornRing(3103, 14)
  local who = { name = "Bob", class = "MAGE", level = 60, items = { [11] = high, [12] = wornRing(3104, 20, true) } }
  expectNoFinding((evaluate(drop, who)), ns.Data.MEDIUM, "not an upgrade")
  who.items[12] = wornRing(3105, 13)
  local _, sev = evaluate(drop, who)
  eq(sev, ns.Data.MEDIUM, "both known: flagged")
end)

-- Scan at the first drop ---------------------------------------------------------

-- Bob as a druid, scanned on joining with the given talents
local function joinAs(points)
  party()
  S.units.party1.class = "DRUID"
  S.talents = points
  scanBob()
end

test("drop scan: a spec switched after joining is picked up at the first drop", function()
  joinAs({ 0, 40, 11 })
  eq(ns.Inspect.Who("party1").spec, 103, "Feral on joining")
  S.talents = { 0, 11, 40 }
  S.advance(5)
  local n = #S.notified
  S.fire("START_LOOT_ROLL", 1)
  eq(ns.Inspect.Who("party1").spec, nil, "the old spec isn't used while the new scan is due")
  ok(ns.Inspect.Who("party1").items, "their gear still is")
  S.advance(0.5)
  eq(#S.notified, n + 1, "inspected again although the first scan is fresh")
  S.fire("INSPECT_READY", GUID.bob)
  eq(ns.Inspect.Who("party1").spec, 105, "Restoration")
  S.advance(5)
  S.fire("START_LOOT_ROLL", 2)
  S.advance(5)
  eq(#S.notified, n + 1, "the second drop doesn't scan again")
end)

test("drop scan: only members not yet scanned at a drop; rejoining starts over", function()
  party()
  scanBob()
  S.fire("START_LOOT_ROLL", 1)
  S.advance(3)
  S.fire("INSPECT_READY", GUID.bob)
  local ann = { guid = GUID.ann, name = "Ann", class = "PRIEST", level = 60, items = { [1] = I.clothHelm63 } }
  party({ party2 = ann })
  S.advance(3)
  S.fire("INSPECT_READY", GUID.ann)
  S.advance(3)
  local n = #S.notified
  S.fire("START_LOOT_ROLL", 2)
  S.advance(3)
  S.fire("INSPECT_READY", GUID.ann)
  S.advance(5)
  eq(#S.notified, n + 1, "one inspect")
  eq(S.notified[n + 1], "party2", "the new member")
  party()
  party({ party2 = ann })
  S.advance(3)
  S.fire("INSPECT_READY", GUID.ann)
  S.advance(3)
  n = #S.notified
  S.fire("START_LOOT_ROLL", 3)
  S.advance(3)
  eq(#S.notified, n + 1, "Ann left and came back: scanned again")
  eq(S.notified[n + 1], "party2", "only her")
end)

test("drop scan: can't inspect or no answer keeps trying", function()
  joinAs({ 0, 40, 11 })
  S.units.party1.noInspect = true
  S.advance(2)
  local n = #S.notified
  S.fire("START_LOOT_ROLL", 1)
  S.advance(3)
  eq(#S.notified, n, "can't be inspected")
  S.units.party1.noInspect = nil
  S.advance(7)
  eq(#S.notified, n + 1, "inspected once possible")
  ok(ns.Inspect.AwaitingDropScan(GUID.bob), "no answer yet")
  S.advance(12)
  eq(#S.notified, n + 2, "asked again after the timeout")
  S.fire("INSPECT_READY", GUID.bob)
  ok(not ns.Inspect.AwaitingDropScan(GUID.bob), "done")
end)

test("drop scan: a Need waits for it; an inspect from before the drop doesn't count", function()
  party()
  S.units.party1.class = "MAGE" -- wears a 63 cowl
  scanBob()
  S.advance(2)
  ns.Inspect.Queue(GUID.bob, true)
  S.advance(0.5) -- in flight when the item drops
  S.advance(0.1)
  S.fire("START_LOOT_ROLL", 1)
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.clothHelm52))
  eq(S.chatCount("rolled Need on"), 0, "not judged on the gear from joining")
  S.fire("INSPECT_READY", GUID.bob)
  eq(S.chatCount("rolled Need on"), 0, "nor on the inspect requested before the drop")
  S.units.party1.items = { [16] = I.spellDagger } -- took the cowl off
  S.advance(2)
  S.fire("INSPECT_READY", GUID.bob)
  ok(not ns.Inspect.AwaitingDropScan(GUID.bob), "scanned")
  S.advance(11)
  eq(S.chatCount("rolled Need on"), 0, "fits the gear they wear now")
end)

test("drop scan: a Need is judged after 10 s if the new scan can't be made", function()
  party()
  S.units.party1.class = "MAGE"
  scanBob()
  S.units.party1.noInspect = true
  S.fire("START_LOOT_ROLL", 1)
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.clothHelm52))
  S.advance(9.5)
  eq(S.chatCount("rolled Need on"), 0, "held")
  S.advance(0.5)
  eq(S.chatCount("not an upgrade: AntiGrief scores it 40% below"), 1, "judged on the last known gear")
end)

test("minimap: dragging moves it round the edge and saves the angle", function()
  local b = mmButton()
  b.scripts.OnDragStart(b)
  ok(b.scripts.OnUpdate, "OnUpdate only while dragging")
  S.cursor = { 600, 400 } -- due east of the minimap centre
  b.scripts.OnUpdate(b)
  near(ns.db.minimapAngle, 0, "east = 0")
  near(b.point[4], 75, "x"); near(b.point[5], 0, "y")
  S.cursor = { 500, 300 } -- due south
  b.scripts.OnUpdate(b)
  near(ns.db.minimapAngle, 270, "south = 270 (0-360, never negative)")
  b.scripts.OnDragStop(b)
  eq(b.scripts.OnUpdate, nil, "OnUpdate cleared on drop")
end)

test("minimap: square minimap pushes the button to the corner", function()
  rawset(_G, "GetMinimapShape", function() return "SQUARE" end)
  ns.db.minimapAngle = 45
  ns.MinimapButton.Refresh()
  local p = mmButton().point
  local corner = (math.sqrt(2 * 75 * 75) - 10) * math.cos(math.rad(45)) -- LibDBIcon formula, ~67.9
  near(p[4], corner, "x pushed toward the corner"); near(p[5], corner, "y pushed toward the corner")
  ok(p[4] > 75 * math.cos(math.rad(45)) + 1, "further out than on a round minimap")
  rawset(_G, "GetMinimapShape", nil)
end)

test("minimap: /ag minimap and the options checkbox hide and show it", function()
  local b = mmButton()
  SlashCmdList.ANTIGRIEF("minimap")
  ok(not b:IsShown(), "hidden"); eq(ns.db.minimapButton, false, "saved")
  SlashCmdList.ANTIGRIEF("minimap")
  ok(b:IsShown(), "shown again")
  eq(S.chatCount("/ag sound | screen | announce | minimap | tooltip | badge | friends - toggle"), 0, "help not printed by toggling")
  -- The slash path must work on its own, without the options page relaying it
  local cfg = ns.Config
  ns.Config = nil
  SlashCmdList.ANTIGRIEF("minimap")
  ok(not b:IsShown(), "hidden without the options page")
  SlashCmdList.ANTIGRIEF("minimap")
  ok(b:IsShown(), "shown without the options page")
  ns.Config = cfg
  if HAS_CONFIG then
    local setting = S.cfg.settings.ANTIGRIEF_minimapButton
    ok(setting, "options checkbox exists")
    setting:SetValue(false)
    ok(not b:IsShown(), "checkbox off hides it")
    setting:SetValue(true)
    ok(b:IsShown(), "checkbox on shows it")
  end
end)

test("minimap: saved angle is normalised; hidden setting survives reload", function()
  reloadWith({ minimapAngle = 400, minimapButton = false })
  eq(ns.db.minimapAngle, 40, "400 -> 40")
  ok(not mmButton():IsShown(), "stays hidden after reload")
  reloadWith({ minimapAngle = 0 / 0 })
  eq(ns.db.minimapAngle, 225, "NaN -> default")
  reloadWith({ minimapAngle = -90 })
  eq(ns.db.minimapAngle, 270, "-90 -> 270")
  reloadWith({ minimapAngle = "x" })
  eq(ns.db.minimapAngle, 225, "wrong type -> default")
end)

test("minimap: tooltip shows status and how to use it", function()
  local b = mmButton()
  b.scripts.OnEnter(b)
  eq(GameTooltip.lines[1], "AntiGrief", "title")
  local all = table.concat(GameTooltip.lines, "\n")
  ok(all:find("alerts at Medium+", 1, true), "status line")
  ok(all:find("Click: menu (Log, Settings)", 1, true), "usage line")
  ok(GameTooltip.shown, "shown")
  b.scripts.OnLeave(b)
  ok(not GameTooltip.shown, "hidden on leave")
end)

test("minimap: if the logo file can't load, the button shows the red AG text instead", function()
  S = assert(loadfile(path("tests/wowstub.lua")))()
  S.missingTextures = { [ICON_PATH] = true }
  loadAddon()
  S.fire("ADDON_LOADED", ADDON)
  local b = mmButton()
  ok(b, "button still created")
  local text
  for _, r in ipairs(b.regions) do if r.kind == "FontString" then text = r end end
  ok(text, "fallback label")
  eq(text.text, "AG", "label")
  eq(text.textColor[1], 1, "red"); ok(text.textColor[2] < 0.3 and text.textColor[3] < 0.3, "red, not orange/pink")
end)

test("minimap: no minimap frame (UI replacement) -> no button, no error, addon works", function()
  S = assert(loadfile(path("tests/wowstub.lua")))()
  Minimap = nil
  loadAddon()
  S.fire("ADDON_LOADED", ADDON)
  S.fire("PLAYER_ENTERING_WORLD")
  eq(rawget(_G, "AntiGriefMinimapButton"), nil, "no button")
  eq(S.chatCount("minimap button error"), 0, "no error")
  items(); party()
  S.fire("CHAT_MSG_LOOT", NEED("Bob", I.spellDagger))
  eq(S.chatCount("rolled Need on"), 1, "alerts still work")
end)

---------------------------------------------------------------------------
-- Run
---------------------------------------------------------------------------
local passed, failed = 0, 0
for _, t in ipairs(tests) do
  local good, err = xpcall(function()
    fresh()
    items()
    t.fn()
  end, debug.traceback)
  if good then
    passed = passed + 1
    print("PASS  " .. t.name)
  else
    failed = failed + 1
    print("FAIL  " .. t.name)
    print("      " .. tostring(err):gsub("\n", "\n      "))
  end
end
print(("\n%d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
