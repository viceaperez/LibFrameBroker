-- See adopters.js.
local G = assert(loadstring(GAME_SRC, "=game.lua"))()
local S, drag, fight, topleft = G.S, G.drag, G.fight, G.topleft
G.lenient()
local fails, count = 0, 0
local function check(what, got, want)
  count = count + 1
  if type(want) == "number" and type(got) == "number" and math.abs(got - want) < 0.02 then return end
  if got ~= want then fails = fails + 1 print("FAIL " .. what .. ": got " .. tostring(got) .. ", want " .. tostring(want)) end
end

-- What the addons ask the game while they load
local plain, listening = CreateFrame, {}
function CreateFrame(kind, name, parent, template)
  local f = plain(kind, name, parent, template)
  f.HighlightText, f.SetCursorPosition = function() end, function() end
  local text = f.CreateFontString
  function f:CreateFontString() local t = text(self) t.GetStringWidth = function() return 50 end return t end
  local register = f.RegisterEvent
  function f:RegisterEvent(event) listening[#listening + 1] = { self, event } return register(self, event) end
  if kind == "CheckButton" then f.Text = f:CreateFontString() end
  return f
end
function strsplit(sep, s) local t = {} for p in (s .. sep):gmatch("(.-)%" .. sep) do t[#t + 1] = p end return unpack(t) end
SOUNDKIT, ChatTypeInfo, ITEM_QUALITY_COLORS = {}, { RAID_WARNING = { r = 1, g = 0.28, b = 0 } }, {}
LOOT_GROUP_LOOT, ITEM_QUALITY2_DESC = "Group Loot", "Uncommon"
C_PartyInfo = { GetLootMethod = function() return "freeforall" end }
Minimap = CreateFrame("Frame", "Minimap", UIParent)
function IsInRaid() return false end
IsInGroup, UnitIsConnected, UnitIsGroupLeader, PlaySound, PlaySoundFile, UnitExists = IsInRaid, IsInRaid, IsInRaid, IsInRaid, IsInRaid, IsInRaid
function GetNumSubgroupMembers() return 0 end
function UnitGUID() return "Player-1" end
function GetLootThreshold() return 2 end
function GetCursorPosition() return 0, 0 end
function GetUnitSpeed() return 7, 7 end
function UnitPosition() end

-- One login: the addons in this order, with these settings
local spaces
local function login(order)
  LibStub, spaces = nil, {}
  for _, l in ipairs(listening) do l[1]:UnregisterEvent(l[2]) end -- (the last login's addons are gone)
  listening = {}
  for _, name in ipairs(order) do
    if ADDONS[name] then
      local ns = {}
      spaces[name] = ns
      if name == "OpenChat" then OpenChatDB = OpenChatDB or {} ns.db = OpenChatDB end
      for _, file in ipairs(ADDONS[name]) do Elune.call(Elune.addon(name, file.src, file.name), name, ns) end
    end
  end
  for _, name in ipairs(order) do G.fire("ADDON_LOADED", name) end
  G.fire("PLAYER_LOGIN")
  return LibStub("LibFrameBroker-1.0")
end
local function clean(what) check(what .. ": no errors", G.errors[1], nil) for i = #G.errors, 1, -1 do G.errors[i] = nil end end
local function wipe() ForeverSpeedDB, PartyAlertDB, OpenChatDB, FrameBrokerDB = nil, nil, nil, nil end

if ADDONS.ForeverSpeed then
  -- What the released 1.2 did with a saved spot: SetPoint with the frame's own scale. Every shape must land on the same place.
  for name, p in pairs({ default = { "CENTER", "UIParent", "CENTER", 0, -180 }, corner = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -30, 40 },
    top = { "TOP", "UIParent", "TOP", 5, -5 }, left = { "LEFT", "UIParent", "LEFT", 12, 34 } }) do
    for _, scale in ipairs({ 1, 1.55, 0.5 }) do
      wipe() ForeverSpeedDB = { point = { unpack(p) }, scale = scale, showFrame = true }
      login({ "ForeverSpeed" })
      local was = CreateFrame("Frame", nil, UIParent) was:SetSize(160, 58) was:SetScale(scale) was:SetPoint(p[1], UIParent, p[3], p[4], p[5])
      local x, y = topleft(was) local gx, gy = topleft(ForeverSpeedFrame)
      check("old spot " .. name .. " at " .. scale .. ": left", gx, x) check("old spot " .. name .. " at " .. scale .. ": top", gy, y)
      check("and left as it was", table.concat(ForeverSpeedDB.point, ","), table.concat(p, ","))
    end
  end
  clean("old spots")

  wipe() login({ "ForeverSpeed" })
  local f, w, ns = ForeverSpeedFrame, ForeverSpeedSettings, spaces.ForeverSpeed
  check("a new player's display", select(2, topleft(f)), -451) check("in the middle", (topleft(f)), 420)
  local _, b, _, h = G.rect(w) check("settings centred", (b + h / 2) / 0.8, 300)
  drag(f, f, 100, 20) local x, y = topleft(f)
  ns.Set("scale", 2) check("its corner stays when scaled", (topleft(f)), x) check("top too", select(2, topleft(f)), y) check("scaled", f:GetScale(), 2)
  ns.Set("showFrame", false) check("hidden", f:IsShown(), false) ns.Set("showFrame", true)
  fight(true)
  SlashCmdList.FOREVERSPEED("") check("settings open in combat", w:IsShown(), true) check("drag in combat", drag(w, w, 30, 0), true)
  G.escape() check("Escape in combat", w:IsShown(), false) SlashCmdList.FOREVERSPEED("") G.click(w.CloseButton) check("X in combat", w:IsShown(), false)
  fight(false)
  local wx = topleft(w)
  login({ "ForeverSpeed" }) f, w = ForeverSpeedFrame, ForeverSpeedSettings
  check("next login: display", (topleft(f)), x) check("next login: settings", (topleft(w)), wx) check("next login: scale", f:GetScale(), 2)
  SlashCmdList.FOREVERSPEED("reset") check("reset", (topleft(f)), 420) check("reset scale", f:GetScale(), 1)
  clean("ForeverSpeed")
end

if ADDONS.OpenChat then
  wipe() login({ "OpenChat" })
  local copy = spaces.OpenChat.CopyBox
  local function middle(f) local l, b, wd, h = G.rect(f) return (l + wd / 2) / 0.8, (b + h / 2) / 0.8 end
  copy.Show("Copy link", "a.com") local win = copy.window
  local mx, my = middle(win) check("copy window where it was", mx, 500) check("and as high", my, 420) check("title", win.TitleText:GetText(), "Copy link")
  copy.ShowLines("Lines", "a\nb") mx, my = middle(win) check("centred at the other size", mx, 500) check("height", my, 420)
  drag(win, win, 60, -40) local x, y = topleft(win)
  copy.Show("Copy link", "b.com") check("keeps its corner", (topleft(win)), x) check("top", select(2, topleft(win)), y)
  fight(true) win.CloseButton:GetParent() G.click(win.CloseButton) check("closes in combat", win:IsShown(), false)
  copy.Show("Copy link", "c.com") check("opens in combat", win:IsShown(), true) fight(false)
  G.run(copy.box, "OnEscapePressed") check("Escape", win:IsShown(), false)
  login({ "OpenChat" }) copy = spaces.OpenChat.CopyBox copy.Show("Copy link", "d.com") check("next login", (topleft(copy.window)), x)
  clean("OpenChat's copy window")
end

-- All together, in several load orders: the newest library wins, the hub lists every window, nobody's own spot is touched
for _, order in ipairs({ { "ForeverSpeed", "FrameBroker", "OpenChat", "PartyAlert" }, { "PartyAlert", "OpenChat", "FrameBroker", "ForeverSpeed" },
  { "FrameBroker", "ForeverSpeed", "OpenChat", "PartyAlert" } }) do
  local tag = order[1] .. " first"
  wipe() FrameBrokerDB = nil
  ForeverSpeedDB = { point = { "TOP", "UIParent", "TOP", 5, -5 }, scale = 1.5 }
  local lib = login(order)
  check(tag .. ": newest library", lib.revision, 3)
  if spaces.OpenChat then spaces.OpenChat.CopyBox.Show("Copy link", "a.com") end
  local hub = spaces.FrameBroker
  if spaces.ForeverSpeed then
    local h, f, ns = lib:Get("ForeverSpeed.display"), ForeverSpeedFrame, spaces.ForeverSpeed
    local home, top = topleft(f)
    drag(f, f, 50, -50) check(tag .. ": the hub keeps the move", table.concat(ForeverSpeedDB.point, ","), "TOP,UIParent,TOP,5,-5")
    ns.Set("scale", 2) check(tag .. ": the slider still scales", f:GetScale(), 2)
    hub.SetScale(h, 0.8) check(tag .. ": the hub scales", f:GetScale(), 0.8) check(tag .. ": not the setting", ForeverSpeedDB.scale, 2)
    ns.Set("scale", 1.2) check(tag .. ": the slider after that", f:GetScale(), 1.2)
    ns.Set("locked", true) check(tag .. ": the addon's lock", h:IsLocked(), true) hub.SetLocked(h, false) check(tag .. ": the hub's wins", h:IsLocked(), false)
    ns.Set("locked", false) ns.Set("scale", 1.5)
    hub.Reset(h) check(tag .. ": back to its own spot", (topleft(f)), home) check(tag .. ": top", select(2, topleft(f)), top) check(tag .. ": own scale", f:GetScale(), 1.5)
    ns.Set("showFrame", false) hub.Arrange.Start() check(tag .. ": shown to arrange", f:IsShown(), true)
    hub.Arrange.Stop() check(tag .. ": hidden again", f:IsShown(), false) ns.Set("showFrame", true)
    drag(f, f, 50, -50) SlashCmdList.FOREVERSPEED("reset") check(tag .. ": /fspeed reset", (topleft(f)), 420) check(tag .. ": the hub let go", hub.HasOverride("ForeverSpeed.display"), false)
  end
  for id, addon in pairs({ ["ForeverSpeed.settings"] = "ForeverSpeed", ["PartyAlert.settings"] = "PartyAlert", ["OpenChat.copy"] = "OpenChat" }) do
    if spaces[addon] then
      local h = lib:Get(id) local f = h:GetFrame() h:Show()
      local x = topleft(f)
      drag(f, f, 25, 0) hub.Profiles.Create("Two") check(tag .. ": " .. id .. " in a new profile", (topleft(f)), x)
      hub.Profiles.Delete("Two") check(tag .. ": " .. id .. " in the first", (topleft(f)), x + 25)
      fight(true) h:Hide() h:Show() check(tag .. ": " .. id .. " in combat", f:IsShown(), true) fight(false)
    end
  end
  hub.ToggleWindow() check(tag .. ": the hub's list", #lib:Handles(), 1 + (spaces.ForeverSpeed and 2 or 0) + (spaces.PartyAlert and 1 or 0) + (spaces.OpenChat and 1 or 0))
  clean(tag)
end

print(fails == 0 and ("ALL PASS (" .. count .. " checks)") or (fails .. " of " .. count .. " FAILED"))
if fails > 0 then os.exit(1) end
