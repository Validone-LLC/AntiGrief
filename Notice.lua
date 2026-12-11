-- AntiGrief: one-time notice (1.3.0) that a gear comparison addon can be
-- chosen for the upgrade check. Shown once per account, a few seconds after
-- the first time the player enters the world on this version (not in
-- combat). Closing it any way (OK, Open settings, Escape) sets
-- ns.db.scoringNoticeSeen. Our own frame rather than a StaticPopup, for the
-- same reason as the feedback window in AntiGrief.lua.

local _, ns = ...

local Notice = {}
ns.Notice = Notice

local DELAY = 5 -- seconds after entering the world: past the loading screen
local FRAME_NAME = "AntiGriefScoringNotice"
local GREEN, GREY, GOLD = "|cff40ff40", "|cff999999", "|cffffd100"

local BODY = GOLD .. "New: choose a gear comparison addon|r\n\n"
  .. "AntiGrief can now use a gear comparison addon to judge whether a Need is really an upgrade "
  .. "for the player rolling.\n\n"
  .. "Supported: ForeverMyBIS (recommended), Forever Leveling BiS and Pawn.\n\n"
  .. "The comparison addon must be installed for AntiGrief to use it. Only you need it, "
  .. "not the players you group with. Without one, AntiGrief falls back to a basic "
  .. "item-level comparison."
local FOOTER = GREY .. "Change it any time: Esc > Options > AddOns > AntiGrief > Gear scoring, or /ag scoring.|r"

local frame

local function Installed(fn)
  local f = ns.Rules and ns.Rules[fn]
  return f and f() and true or false
end

-- What this player has installed, and what AntiGrief will use
function Notice.StatusText()
  local function mark(name, yes)
    return name .. ": " .. (yes and (GREEN .. "installed|r") or (GREY .. "not installed|r"))
  end
  local active = ns.Rules and ns.Rules.ActiveScorer and ns.Rules.ActiveScorer()
  local using = (active == "fmb" and "ForeverMyBIS") or (active == "flb" and "Forever Leveling BiS")
    or (active == "pawn" and "Pawn")
    or "the basic item-level comparison"
  return mark("ForeverMyBIS", Installed("FMBAvailable"))
    .. "\n" .. mark("Forever Leveling BiS", Installed("FLBAvailable"))
    .. "\n" .. mark("Pawn", Installed("PawnAvailable"))
    .. "\nAntiGrief is using: " .. GOLD .. using .. "|r"
end

local function MarkSeen()
  if ns.db then ns.db.scoringNoticeSeen = true end
end

local function Close()
  MarkSeen()
  if frame then frame:Hide() end
end

local function Create()
  local f = CreateFrame("Frame", FRAME_NAME, UIParent, "BackdropTemplate")
  f:SetSize(440, 360)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
  f:SetFrameStrata("DIALOG")
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  if f.SetBackdrop then
    f:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 32,
      insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
  end

  local title = f:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOP", f, "TOP", 0, -18)
  title:SetText("AntiGrief")

  local body = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  body:SetPoint("TOPLEFT", f, "TOPLEFT", 24, -44)
  body:SetWidth(392)
  body:SetJustifyH("LEFT")
  body:SetText(BODY)
  f.body = body

  local status = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  status:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 0, -12)
  status:SetWidth(392)
  status:SetJustifyH("LEFT")
  f.status = status

  local footer = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  footer:SetPoint("BOTTOM", f, "BOTTOM", 0, 44)
  footer:SetWidth(392)
  footer:SetText(FOOTER)

  local settings = CreateFrame("Button", FRAME_NAME .. "Settings", f, "UIPanelButtonTemplate")
  settings:SetSize(120, 22)
  settings:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -6, 16)
  settings:SetText("Open settings")
  settings:SetScript("OnClick", function()
    Close()
    if ns.Config and ns.Config.Open then ns.Config.Open() end
  end)

  local okButton = CreateFrame("Button", FRAME_NAME .. "OK", f, "UIPanelButtonTemplate")
  okButton:SetSize(120, 22)
  okButton:SetPoint("BOTTOMLEFT", f, "BOTTOM", 6, 16)
  okButton:SetText(OKAY or "OK")
  okButton:SetScript("OnClick", Close)

  -- Escape (UISpecialFrames) hides it without a click. Hiding the whole UI
  -- (Alt+Z, a cinematic) hides it too: that doesn't count as read.
  f:SetScript("OnHide", function()
    if not (UIParent and UIParent:IsShown() == false) then MarkSeen() end
  end)
  f:Hide()
  if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, FRAME_NAME) end
  return f
end

-- Shows the notice now. If the window can't be built, says it in chat instead.
function Notice.Show()
  local ok = CreateFrame and UIParent and pcall(function()
    frame = frame or Create()
    frame.status:SetText(Notice.StatusText())
    frame:Show()
  end)
  if not ok then
    if DEFAULT_CHAT_FRAME then
      DEFAULT_CHAT_FRAME:AddMessage("|cff40c0ffAntiGrief|r: new Gear scoring option. ForeverMyBIS (recommended), "
        .. "Forever Leveling BiS or Pawn must be installed for AntiGrief to use it; otherwise it uses a basic item-level comparison. "
        .. "See /ag scoring.")
    end
    MarkSeen()
  end
end

local scheduled = false

local function Try()
  if not ns.db or ns.db.scoringNoticeSeen then return end
  if InCombatLockdown and InCombatLockdown() then
    C_Timer.After(DELAY, Try) -- wait for the fight to end
    return
  end
  Notice.Show()
end

-- Called by AntiGrief.lua on PLAYER_ENTERING_WORLD; schedules once per session
function Notice.OnEnteringWorld()
  if scheduled or not ns.db or ns.db.scoringNoticeSeen then return end
  if not (C_Timer and C_Timer.After) then return end
  scheduled = true
  C_Timer.After(DELAY, Try)
end
