-- AntiGrief: throttled inspect queue that caches every group member's gear

local _, ns = ...
local D = ns.Data
local Inspect = {}
ns.Inspect = Inspect

local REQUEST_GAP = 1.5   -- seconds between inspect requests
local TIMEOUT     = 4     -- give up on a request after this long
local STALE_AFTER = 600   -- re-inspect cached gear older than this
local RETRY_AFTER = 8     -- wait before retrying someone who couldn't be inspected
local LINK_RETRY  = 0.6   -- wait between reads while gear is still loading
local READ_TRIES  = 5     -- re-reads before taking the gear as it is (stay under TIMEOUT)
local EMPTY_TRIES = 3     -- inspects that found no gear at all before it's believed

Inspect.cache = {}        -- guid -> { guid, name, class, level, spec, talents, items = { [slot] = link }, ids = { [slot] = itemID }, time }
-- Optional hook, called as onScan(guid, entry) after each completed inspect
-- (the equip check in AntiGrief.lua uses it). Errors are caught.
Inspect.onScan = nil
local queue, queued, notBefore = {}, {}, {}
local emptyReads = {} -- guid -> inspects in a row that found no gear
-- The drop scan: a member may join in one spec and switch before the first
-- boss, so everyone is inspected again at the first drop after they join.
-- guid -> nil: no drop since they joined; a time: a drop came then and they
-- still need an inspect requested after it; true: done.
local dropScan = {}
-- The request in flight: { guid, unit, t, asked, retry }. `asked` is when it was
-- sent, `t` when the current wait began. While `retry` is set we
-- are re-reading gear that is still loading and must not start another inspect.
local pending
local lastRequest = 0

-- UnitGUID, treating a secret value as unknown (it can't be compared or
-- used as a table key safely)
local function GUID(unit)
  local g = UnitGUID(unit)
  if g == nil or (issecretvalue and issecretvalue(g)) then return nil end
  return g
end
ns.GUID = GUID

function ns.GroupUnits()
  local units = {}
  if IsInRaid() then
    for i = 1, GetNumGroupMembers() do units[#units + 1] = "raid" .. i end
  elseif IsInGroup() then
    units[1] = "player"
    for i = 1, GetNumSubgroupMembers() do units[#units + 1] = "party" .. i end
  end
  return units
end

function ns.UnitForGUID(guid)
  if not guid then return nil end
  for _, u in ipairs(ns.GroupUnits()) do
    if GUID(u) == guid then return u end
  end
end

-- Always returns a fresh table (callers may add fields to it)
local function Basic(unit)
  local _, class = UnitClass(unit)
  -- own spec is always readable; others' comes from the inspect
  local spec = UnitIsUnit(unit, "player") and D.PlayerSpecID() or nil
  return {
    guid  = GUID(unit),
    name  = GetUnitName(unit, true) or UnitName(unit),
    class = class,
    level = UnitLevel(unit),
    spec  = spec,
  }
end

-- True from the first drop after they joined until the scan it asked for is in
function Inspect.AwaitingDropScan(guid)
  return type(dropScan[guid]) == "number"
end

-- Everything known about a unit: class/level always, gear if scanned.
-- Returns a new table each call; `items` is shared with the cache, so
-- callers must replace it rather than mutate it.
function Inspect.Who(unit)
  local guid = GUID(unit)
  if not guid then return nil end
  local who = Basic(unit)
  local c = Inspect.cache[guid]
  if c then
    who.items, who.scanned = c.items, c.time
    -- a spec seen before the drop may be out of date: unknown until re-scanned
    if not Inspect.AwaitingDropScan(guid) then
      who.spec, who.talents = who.spec or c.spec, c.talents
    end
  end
  return who
end

Inspect.STALE_AFTER, Inspect.LINK_RETRY = STALE_AFTER, LINK_RETRY

-- True when a cache entry is missing, older than STALE_AFTER, or from before
-- the drop that asked for a new one
function Inspect.IsStale(guid)
  local c = guid and Inspect.cache[guid]
  return not c or Inspect.AwaitingDropScan(guid) or (GetTime() - c.time) >= STALE_AFTER
end

-- `urgent` puts them at the front of the queue (moving them there if they
-- were already waiting); a retry cooldown still applies.
function Inspect.Queue(guid, force, urgent)
  if not guid or guid == GUID("player") then return end
  if queued[guid] then
    if not urgent then return end
    for i, g in ipairs(queue) do
      if g == guid then table.remove(queue, i); break end
    end
    table.insert(queue, 1, guid)
    return
  end
  local c = Inspect.cache[guid]
  if c and not force and (GetTime() - c.time) < STALE_AFTER then return end
  queued[guid] = true
  if urgent then table.insert(queue, 1, guid) else queue[#queue + 1] = guid end
end

function Inspect.QueueGroup(force)
  for _, u in ipairs(ns.GroupUnits()) do
    if UnitIsPlayer(u) and not UnitIsUnit(u, "player") then Inspect.Queue(GUID(u), force) end
  end
end

-- An item dropped for a roll: inspect every member not yet scanned at a drop,
-- however fresh their gear is, and anyone whose scan is simply old. Failed
-- inspects (offline, combat, no answer) stay queued until one succeeds.
function Inspect.OnDrop()
  local now = GetTime()
  for _, u in ipairs(ns.GroupUnits()) do
    local guid = UnitIsPlayer(u) and not UnitIsUnit(u, "player") and GUID(u)
    if guid and dropScan[guid] ~= true then
      dropScan[guid] = dropScan[guid] or now
      -- a request already in flight counts only if it was made after the drop
      if not (pending and pending.guid == guid and pending.asked >= dropScan[guid]) then
        Inspect.Queue(guid, true)
      end
    end
  end
  Inspect.QueueGroup(false)
end

-- Blizzard's own inspect in use: the inspect window, or the talent frame
-- showing someone else's talents (it skips ClearInspectPlayer then too)
local function BlizzardInspectOpen()
  if InspectFrame and InspectFrame:IsShown() then return true end
  local talents = PlayerSpellsFrame
  if talents and talents.IsInspecting then
    local ok, inspecting = pcall(talents.IsInspecting, talents)
    if ok and inspecting then return true end
  end
  return false
end

-- Remove keys of `t` not in `keep` without mutating `t` during pairs()
local function DropMissing(t, keep)
  local drop = {}
  for g in pairs(t) do
    if not keep[g] then drop[#drop + 1] = g end
  end
  for i = 1, #drop do t[drop[i]] = nil end
end

function Inspect.Prune()
  local keep = {}
  for _, u in ipairs(ns.GroupUnits()) do
    local g = GUID(u)
    if g then keep[g] = true end
  end
  DropMissing(Inspect.cache, keep)
  DropMissing(notBefore, keep)
  DropMissing(emptyReads, keep)
  DropMissing(dropScan, keep) -- someone who rejoins starts over
  for i = #queue, 1, -1 do
    local g = queue[i]
    if not keep[g] then queued[g] = nil; table.remove(queue, i) end
  end
  if pending and not keep[pending.guid] then
    pending = nil
    if not BlizzardInspectOpen() then ClearInspectPlayer() end
  end
end

function Inspect.Status()
  local scanned, total = 0, 0
  for _, u in ipairs(ns.GroupUnits()) do
    if UnitIsPlayer(u) and not UnitIsUnit(u, "player") then
      total = total + 1
      local g = GUID(u)
      if g and Inspect.cache[g] then scanned = scanned + 1 end
    end
  end
  return scanned, total, #queue
end

-- Forever answers inspects at any distance, so this doesn't gate a request; it
-- only decides whether a read with no gear can be believed.
local function InRange(unit)
  if not CheckInteractDistance then return true end
  local ok, res = pcall(CheckInteractDistance, unit, 1)
  if ok and res ~= nil then return res and true or false end
  return true -- can't tell
end

-- Read every slot into `entry` (item IDs even when the link isn't cached yet).
-- Only ever adds: a slot that reads empty later doesn't undo an earlier read.
-- Returns the number of items seen, and whether they have all loaded.
local function ReadItems(unit, entry)
  local seen, loaded = 0, true
  for _, slot in ipairs(D.INSPECT_SLOTS) do
    local link = GetInventoryItemLink(unit, slot)
    local id = GetInventoryItemID and GetInventoryItemID(unit, slot)
    if not id and link then id = tonumber(link:match("item:(%d+)")) end
    entry.ids[slot] = id or entry.ids[slot]
    entry.items[slot] = link or entry.items[slot]
    id = entry.ids[slot]
    if id then
      seen = seen + 1
      if not entry.items[slot] then loaded = false end
      -- have its level and stats ready before it's compared with a drop
      if not D.GetItemInfo(id) then
        loaded = false
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
      end
    end
  end
  return seen, loaded
end

function Inspect.Pump()
  local now = GetTime()
  if pending then
    if now - pending.t < TIMEOUT then return end
    -- No answer in time: retry later
    local g = pending.guid
    pending = nil
    notBefore[g] = now + RETRY_AFTER
    Inspect.Queue(g, true)
  end
  if #queue == 0 or (now - lastRequest) < REQUEST_GAP then return end
  if InCombatLockdown() or BlizzardInspectOpen() then return end

  -- Take the first entry whose cooldown has passed. We return right after
  -- removing it, so removing inside the loop is safe.
  for i = 1, #queue do
    local guid = queue[i]
    if (notBefore[guid] or 0) <= now then
      table.remove(queue, i)
      queued[guid] = nil
      local unit = ns.UnitForGUID(guid)
      if unit and UnitIsConnected(unit) and CanInspect(unit) then
        pending = { guid = guid, unit = unit, t = now, asked = now }
        lastRequest = now
        NotifyInspect(unit)
      elseif unit then
        notBefore[guid] = now + RETRY_AFTER -- back of the queue, cooldown
        Inspect.Queue(guid, true)
      else
        notBefore[guid] = nil -- left the group
      end
      return
    end
  end
end

function Inspect.OnInspectReady(guid)
  if issecretvalue and issecretvalue(guid) then return end
  if not pending or pending.retry or pending.guid ~= guid then return end
  local unit = pending.unit
  if GUID(unit) ~= guid then unit = ns.UnitForGUID(guid) end
  if not unit then pending = nil; return end

  local entry = Basic(unit)
  entry.items, entry.ids, entry.time = {}, {}, GetTime()
  -- by talents first (Forever has no spec IDs of its own); nil when unknown
  local talentSpec, talents = D.InspectTalents(entry.class)
  entry.spec, entry.talents = talentSpec or D.InspectSpecID(unit), talents
  local seen, loaded = ReadItems(unit, entry)
  -- Nothing at all in any slot: the inspect data was cleared or replaced
  -- under us (another addon's inspect, out of range). Caching it would make
  -- the upgrade check see empty slots and the equip check a false "not
  -- equipped". Retry; after EMPTY_TRIES such reads, believe it.
  -- Never from far away, where the gear may just not have come through.
  if next(entry.ids) == nil then
    local near = InRange(unit)
    if near then emptyReads[guid] = (emptyReads[guid] or 0) + 1 end
    if not near or emptyReads[guid] < EMPTY_TRIES then
      pending = nil
      notBefore[guid] = GetTime() + RETRY_AFTER
      Inspect.Queue(guid, true)
      if not BlizzardInspectOpen() then ClearInspectPlayer() end
      return
    end
  end
  emptyReads[guid] = nil
  notBefore[guid] = nil

  -- Right after a login the game sends gear in pieces: links, item details or
  -- whole slots can be missing from the first read. The entry replaces the
  -- cached one only once it's complete, so a half-read player is never taken
  -- as having empty slots.
  local requestedAt, stored = pending.asked, false
  local function Store()
    if stored then return end
    stored = true
    Inspect.cache[guid] = entry
    if Inspect.AwaitingDropScan(guid) and requestedAt >= dropScan[guid] then dropScan[guid] = true end
    if Inspect.onScan then pcall(Inspect.onScan, guid, entry) end
  end
  if loaded then Store() end

  -- Keep reading until two reads in a row agree. Holds the queue meanwhile, so
  -- a new NotifyInspect doesn't replace this player's inspect data under us.
  local hold = { guid = guid, unit = unit, t = GetTime(), asked = requestedAt, retry = true }
  pending = hold
  local function Reread(try)
    if pending ~= hold then return end -- timed out or pruned meanwhile
    local before = seen
    if GUID(unit) ~= guid then unit = ns.UnitForGUID(guid) end
    if unit then seen, loaded = ReadItems(unit, entry) end
    if unit and not (loaded and seen == before) and try < READ_TRIES then
      C_Timer.After(LINK_RETRY, function() Reread(try + 1) end)
      return
    end
    pending = nil
    -- a link that never came: the plain item is better than an empty slot
    for slot, id in pairs(entry.ids) do
      if not entry.items[slot] then entry.items[slot] = select(2, D.GetItemInfo(id)) end
    end
    if unit then Store() end
    if not BlizzardInspectOpen() then ClearInspectPlayer() end
  end
  C_Timer.After(LINK_RETRY, function() Reread(1) end)
end
