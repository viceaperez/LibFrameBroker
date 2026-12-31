-- Stand-ins for the client's frames (points, scales, protection, the drag that re-anchors), then the library as addon code.
SECRET = newproxy(true)
function issecretvalue(v) return rawequal(v, SECRET) end
do -- a secret number says it is a number
  local real = type
  function type(v) if rawequal(v, SECRET) then return "number" end return real(v) end
end

local fails, count = 0, 0
local function check(what, got, want)
  count = count + 1
  if type(want) == "number" and type(got) == "number" and math.abs(got - want) < 0.02 then return end
  if got ~= want then fails = fails + 1 print("FAIL " .. what .. ": got " .. tostring(got) .. ", want " .. tostring(want)) end
end

local S = setmetatable({}, { __mode = "k" }) -- frame -> its state
local combat, secret, errors, listeners, keys = false, false, {}, {}, {}
local Frame = {}
local meta = { __index = Frame }
local PART = { L = 0, R = 1, T = 1, B = 0 }
local function part(p) return p:find("LEFT") and 0 or p:find("RIGHT") and 1 or 0.5, p:find("BOTTOM") and 0 or p:find("TOP") and 1 or 0.5 end
local function eff(f) return S[f].scale * (S[f].parent and eff(S[f].parent) or 1) end
local function rect(f) -- left, bottom, width, height in screen pixels
  local s, e = S[f], eff(f)
  if s.screen then return 0, 0, s.w * e, s.h * e end
  if s.all then return rect(s.all) end
  local p = s.points[1]
  if not p then return nil end
  local l, b, w, h = rect(p[2])
  local tx, ty = part(p[3])
  local fx, fy = part(p[1])
  return l + w * tx + p[4] * e - s.w * e * fx, b + h * ty + p[5] * e - s.h * e * fy, s.w * e, s.h * e
end
local function out(v) if secret then return SECRET end return v end
local function protected(f)
  if S[f].secure then return true end
  for other, s in pairs(S) do
    if other ~= f and (s.parent == f or (s.points[1] and s.points[1][2] == f)) and not s.screen and protected(other) then return true end
  end
  return false
end
local function guard(f, what)
  if combat and protected(f) then errors[#errors + 1] = "blocked " .. what return true end
end
function Frame:GetLeft() local l = rect(self) return l and out(l / eff(self)) end
function Frame:GetBottom() local _, b = rect(self) return b and out(b / eff(self)) end
function Frame:GetTop() local _, b, _, h = rect(self) return b and out((b + h) / eff(self)) end
function Frame:GetWidth() return S[self].screen and S[self].w or out(S[self].w) end
function Frame:GetHeight() return S[self].screen and S[self].h or out(S[self].h) end
function Frame:SetSize(w, h)
  if guard(self, "SetSize") or (S[self].w == w and S[self].h == h) then return end
  S[self].w, S[self].h = w, h
  local fn = S[self].scripts.OnSizeChanged if fn then Elune.call(fn, self) end
  for f, s in pairs(S) do if s.all == self and s.scripts.OnSizeChanged then Elune.call(s.scripts.OnSizeChanged, f) end end
end
function Frame:SetAllPoints(f) S[self].all = f end
function Frame:GetScale() return S[self].scale end
function Frame:SetScale(v) if not guard(self, "SetScale") then S[self].scale = v end end
function Frame:GetEffectiveScale() return eff(self) end
function Frame:GetParent() return S[self].parent end
function Frame:GetName() return S[self].name end
function Frame:IsForbidden() return false end
function Frame:IsProtected() return protected(self) end
function Frame:ClearAllPoints() if not guard(self, "ClearAllPoints") then S[self].points = {} end end
function Frame:SetPoint(p, to, toPoint, x, y)
  if guard(self, "SetPoint") then return end
  if type(to) ~= "table" then to, toPoint, x, y = S[self].parent, p, type(to) == "number" and to or 0, type(toPoint) == "number" and toPoint or 0 end
  S[self].points = { { p, to, toPoint, x or 0, y or 0 } }
end
function Frame:GetPoint() local p = S[self].points[1] if p then return unpack(p) end end
function Frame:SetMovable(v) if not guard(self, "SetMovable") then S[self].movable = v end end
function Frame:SetResizable(v) S[self].resizable = v end
function Frame:SetResizeBounds(...) S[self].bounds = { ... } end
function Frame:SetUserPlaced(v) assert(S[self].movable or S[self].resizable, "not movable") S[self].userPlaced = v end
function Frame:SetDontSavePosition(v) S[self].dontSave = v end
function Frame:SetClampedToScreen(v) S[self].clamped = v end
function Frame:StartMoving() if not guard(self, "StartMoving") then assert(S[self].movable) S[self].moving = "move" end end
function Frame:StartSizing(c) if not guard(self, "StartSizing") then assert(S[self].resizable) S[self].moving = c end end
function Frame:StopMovingOrSizing() if guard(self, "Stop") then return end if S[self].moving then S[self].userPlaced = true end S[self].moving = nil end
function Frame:EnableMouse(v) if not guard(self, "EnableMouse") then S[self].mouse = v end end
function Frame:RegisterForDrag(b) S[self].dragButton = b end
function Frame:SetScript(n, fn) S[self].scripts[n] = fn end
function Frame:RegisterEvent(e) listeners[e] = listeners[e] or {} table.insert(listeners[e], self) end
local function run(f, n, ...) local fn = S[f].scripts[n] if fn then return Elune.call(fn, f, ...) end end
local function visible(f) return S[f].shown and (not S[f].parent or visible(S[f].parent)) end
local function cascade(f, n)
  run(f, n)
  for c, s in pairs(S) do if s.parent == f and s.shown then cascade(c, n) end end
end
function Frame:IsShown() return S[self].shown end
function Frame:SetShown(v)
  if guard(self, "SetShown") or S[self].shown == v then return end
  S[self].shown = v
  if not S[self].parent or visible(S[self].parent) then cascade(self, v and "OnShow" or "OnHide") end
end
function Frame:Show() self:SetShown(true) end
function Frame:Hide() self:SetShown(false) end
function Frame:Raise() S[self].raised = true end
function Frame:SetToplevel() end
function Frame:SetFrameStrata(v) S[self].strata = v end
function Frame:SetFrameLevel() end
function Frame:GetFrameLevel() return 1 end
function Frame:SetText(t) S[self].text = t end
for _, n in ipairs({ "Normal", "Pushed", "Highlight" }) do
  Frame["Set" .. n .. "Texture"] = function(self, t) S[self][n] = t end
  Frame["Get" .. n .. "Texture"] = function() return { SetTexCoord = function() end } end
end
function Frame:CreateFontString() return CreateFrame("Frame", nil, self) end

function CreateFrame(_, name, parent, template)
  local f = setmetatable({ [0] = newproxy() }, meta)
  S[f] = { name = name, parent = parent, points = {}, w = 100, h = 50, scale = 1, shown = true, scripts = {}, secure = template == "Secure" }
  if name then _G[name] = f end
  if template == "BasicFrameTemplateWithInset" then
    f.CloseButton = CreateFrame("Button", nil, f)
    f.TitleText = CreateFrame("Frame", nil, f)
  end
  return f
end
CreateFrame = Elune.engine(CreateFrame)
for name, fn in pairs(Frame) do Frame[name] = Elune.engine(fn) end
UIParent = CreateFrame("Frame", "UIParent")
S[UIParent].screen, S[UIParent].w, S[UIParent].h, S[UIParent].scale = true, 1000, 600, 0.8
function InCombatLockdown() return combat end
function IsShiftKeyDown() return keys.SHIFT or false end
function IsControlKeyDown() return false end
function IsAltKeyDown() return false end
UISpecialFrames = {}
seterrorhandler(function(e) errors[#errors + 1] = tostring(e) end)

local function fire(event)
  for _, f in ipairs(listeners[event] or {}) do run(f, "OnEvent", event) end
end
local function fight(on)
  if on then fire("PLAYER_REGEN_DISABLED") combat = true else combat = false fire("PLAYER_REGEN_ENABLED") end
end
-- What the game does on a drag: moves the frame and hangs it from a point of its own choice
local function shift(f, dx, dy, point)
  local l, b, w, h = rect(f)
  local e = eff(f)
  local px, py = part(point)
  S[f].points = { { point, UIParent, "BOTTOMLEFT", (l + w * px) / e + dx, (b + h * py) / e + dy } }
end
local function drag(region, f, dx, dy, point)
  run(region, "OnDragStart")
  local moved = S[f].moving ~= nil
  if moved then shift(f, dx, dy, point or "CENTER") end
  run(region, "OnDragStop")
  return moved
end
local function topleft(f) local l, b, _, h = rect(f) local u = S[UIParent].scale return l / u, (b + h) / u - 600 end

-- Loads the library as an embedding addon does.
local function load(revision)
  Elune.call(Elune.addon("Host", LIBSTUB_SRC, "LibStub.lua"))
  for _, file in ipairs(LIB_FILES) do
    local src = file.src
    if revision then src = src:gsub('("LibFrameBroker%-1%.0"), %d+', "%1, " .. revision, 1) end
    Elune.call(Elune.addon("Host", src, file.name))
  end
end
load()
local lib = LibStub("LibFrameBroker-1.0")
check("a complete copy", lib._loading, nil)

local function new(id, extra)
  local f = CreateFrame("Frame", nil, UIParent)
  local def = { id = id, frame = f }
  for k, v in pairs(extra or {}) do def[k] = v end
  return f, lib:Register(def)
end

-- Defaults ---------------------------------------------------------------------------------------
do
  local f, h = new("d.center")
  local x, y = topleft(f)
  check("centred: left", x, 450) check("centred: top", y, -275)
  check("anchored by the kept corner", (f:GetPoint()), "TOPLEFT")
  check("to UIParent", select(2, f:GetPoint()), UIParent)
  check("the game keeps no spot", S[f].userPlaced, false)
  check("clamped", S[f].clamped, true)
  f:SetSize(300, 200)
  x, y = topleft(f)
  check("grows from its corner", x, 450) check("grows down", y, -275)
  h:Refresh()
  check("a refreshed default centres the new size", (topleft(f)), 350)
  local g = new("d.right", { default = { "TOPRIGHT", -20, -100 }, corner = "TOPRIGHT" })
  g:SetScale(2) lib:Get("d.right"):Refresh()
  check("the addon's own scale is left alone", g:GetScale(), 2)
  check("offsets of a default don't scale", select(4, g:GetPoint()) * g:GetScale(), -20)
end

-- Dragging and saving, both kinds of storage ------------------------------------------------------
do
  local db = {}
  local f, h = new("s.table", { storage = function() return db end })
  check("nothing saved without a drag", next(db), nil)
  h:AddDragHandle(f)
  check("drags", drag(f, f, 50, -30), true)
  check("saved corner", db.corner, "TOPLEFT") check("saved x", db.x, 500) check("saved y", db.y, -305)
  check("no size for a fixed window", db.w, nil)
  check("our anchor again", (f:GetPoint()), "TOPLEFT")
  check("not in the game's memory", S[f].userPlaced, false)
  f:SetSize(200, 100)
  check("no drift after growing", (topleft(f)), 500)
  local before = db.x
  for _ = 1, 20 do drag(f, f, 0, 0, "BOTTOMRIGHT") end
  check("twenty empty drags don't creep", db.x, before)
  h:Reset()
  check("reset empties the storage", next(db), nil)
  check("reset centres", (topleft(f)), 400)

  local kept, calls = nil, 0
  local g, k = new("s.getset", { storage = { get = function() return kept end, set = function(v) kept = v calls = calls + 1 end } })
  k:AddDragHandle(g)
  drag(g, g, 10, 10)
  check("set called", calls, 1) check("get/set x", kept.x, 460)
  kept.x = 100 k:Refresh()
  check("reads the addon's spot", (topleft(g)), 100)
  k:Reset()
  check("reset sets nil", kept, nil)

  local n, m = new("s.none") m:AddDragHandle(n) drag(n, n, 5, 0) m:Refresh()
  check("no storage: kept for the session", (topleft(n)), 455)
end

-- Spots addons saved before -----------------------------------------------------------------------
do
  local function at(id, spot, scale)
    local f = CreateFrame("Frame", nil, UIParent)
    if scale then f:SetScale(scale) end
    f:SetPoint(spot[1] or spot.point or "TOPLEFT", UIParent, spot[3] or spot.relativePoint or "BOTTOMLEFT", spot[4] or spot.x or spot.left, spot[5] or spot.y or spot.top)
    local wx, wy = topleft(f)
    lib:Register({ id = id, frame = f, storage = function() return spot end })
    local x, y = topleft(f)
    check(id .. " x", x, wx) check(id .. " y", y, wy)
  end
  at("old.five", { "BOTTOMRIGHT", nil, "CENTER", 40, 20 })
  at("old.five scaled", { "RIGHT", nil, "TOP", 40, -120 }, 1.5)
  at("old.edges scaled", { left = 120, top = 300 }, 0.7)
  at("old.keyed", { point = "TOP", relativePoint = "TOP", x = 33, y = -44 }, 1.25)
  local four = { "TOPLEFT", "BOTTOMLEFT", 80, 200 }
  local f = new("old.four", { storage = function() return four end })
  check("four values x", (topleft(f)), 80) check("four values y", select(2, topleft(f)), -400)
  for name, bad in pairs({ empty = {}, word = { "NOWHERE", 1, 2 }, text = { "TOP", "TOP", "x", "y" }, nan = { corner = "TOPLEFT", x = 0 / 0, y = 1 }, half = { corner = "TOPLEFT", x = 4 } }) do
    local g = new("bad." .. name, { storage = function() return bad end })
    check("a broken spot falls back: " .. name, (topleft(g)), 450)
  end
end

-- The game's own memory of a frame ---------------------------------------------------------------
do
  -- Seen on Forever 1.60.1: the game puts an old spot back after the addon's files ran and before PLAYER_LOGIN, whatever
  -- SetUserPlaced(false) said at load.
  local function restore(f)
    S[f].points = { { "BOTTOMLEFT", UIParent, "BOTTOMLEFT", 3, 4 } }
    S[f].userPlaced = true
  end
  local db = { corner = "TOPLEFT", x = 60, y = -70 }
  local f = new("memory.saved", { storage = function() return db end })
  local g = new("memory.default")
  local bare = CreateFrame("Frame", nil, UIParent)
  bare.SetDontSavePosition = false -- a client without it
  lib:Register({ id = "memory.bare", frame = bare })
  local locked = CreateFrame("Frame", nil, UIParent, "Secure")
  lib:Register({ id = "memory.locked", frame = locked })
  check("told not to save it", S[f].dontSave, true)
  for _, frame in ipairs({ f, g, bare, locked }) do restore(frame) end
  fight(true)
  fire("PLAYER_LOGIN")
  check("login forgets the game's spot", S[f].userPlaced, false) check("and uses ours", (topleft(f)), 60)
  check("forgets it for a default too", S[g].userPlaced, false) check("the default again", (topleft(g)), 450)
  check("works without SetDontSavePosition", S[bare].userPlaced, false)
  check("a protected frame waits", S[locked].userPlaced, true)
  fight(false)
  check("until combat ends", S[locked].userPlaced, false) check("then is placed", (topleft(locked)), 450)
  check("nothing blocked", errors[1], nil)
end

-- Late settings and late frames -------------------------------------------------------------------
do
  local db
  local f = new("late.db", { storage = function() return db end })
  db = { corner = "TOPLEFT", x = 10, y = -10 }
  fire("PLAYER_LOGIN")
  check("login reads the settings", (topleft(f)), 10)
  local built
  local h = lib:Register({ id = "late.frame", resolve = function() return built end })
  check("no frame yet", h:GetFrame(), nil)
  h:Toggle()
  built = CreateFrame("Frame", nil, UIParent) built:Hide()
  h:Show()
  check("built on demand", built:IsShown(), true) check("and placed", (topleft(built)), 450)
end

-- Scale and fit -----------------------------------------------------------------------------------
do
  local db = { corner = "TOPLEFT", x = 100, y = -100 }
  local f, h = new("scale", { storage = function() return db end })
  h:SetScale(2)
  local x, y = topleft(f)
  check("scale keeps the corner x", x, 100) check("scale keeps the corner y", y, -100)
  check("scale saved", db.scale, 2) check("scale set", f:GetScale(), 2)
  h:Reset()
  check("reset scale", f:GetScale(), 1)
  -- An addon with a scale setting of its own changes it while the hub's scale is in force
  local hub = { corner = "TOPLEFT", x = 5, y = -5, scale = 1.5 }
  lib:SetArbiter({ Place = function(_, who) if who == h then return hub end end })
  f:SetScale(0.8) h:Refresh() check("the hub's scale wins", f:GetScale(), 1.5)
  hub = nil h:Refresh() check("then the addon's newest is back", f:GetScale(), 0.8)
  h:Refresh() check("and stays", f:GetScale(), 0.8)
  lib:SetArbiter(nil) f:SetScale(1) h:Refresh()
  local big = CreateFrame("Frame", nil, UIParent) big:SetSize(500, 1160)
  local b = lib:Register({ id = "fit", frame = big, fit = true })
  check("shrunk to fit", big:GetScale(), 0.5)
  S[UIParent].h = 1300 fire("DISPLAY_SIZE_CHANGED")
  check("a larger screen gives it back", big:GetScale(), 1)
  S[UIParent].h = 600 fire("UI_SCALE_CHANGED")
  check("own scale isn't the fitted one", b:GetScale(), 1)
end

-- Lock, handles, modifiers ------------------------------------------------------------------------
do
  local f, h = new("lock", { kind = "hud" })
  local bar = CreateFrame("Frame", nil, f)
  h:AddDragHandle(bar)
  h:AddDragHandle(f, { modifier = "SHIFT" })
  check("title bar drags the window", drag(bar, f, 20, 0), true) check("moved", (topleft(f)), 470)
  check("needs Shift", drag(f, f, 20, 0), false)
  keys.SHIFT = true check("with Shift", drag(f, f, 20, 0), true) keys.SHIFT = nil
  h:SetLocked(true)
  check("locked", drag(bar, f, 20, 0), false) check("still takes clicks", S[bar].mouse, true)
  h:SetLocked(true, true) check("click-through", S[bar].mouse, false)
  h:SetLocked(false) check("unlocked", S[bar].mouse, true) check("drags again", drag(bar, f, 1, 0), true)
end

-- A drag cut short --------------------------------------------------------------------------------
do
  local db = {}
  local f, h = new("hide", { storage = function() return db end })
  h:AddDragHandle(f)
  f:SetScript("OnHide", nil) -- an addon setting its own script doesn't undo ours
  run(f, "OnDragStart") shift(f, 30, 0, "TOP")
  f:Hide()
  check("hiding ends the drag", S[f].moving, nil) check("and saves it", db.x, 480)
  f:Show()
  run(f, "OnDragStart") shift(f, 30, 0, "TOP") secret = true
  run(f, "OnDragStop") secret = false
  check("a secret spot isn't saved", db.x, 480)
  h:Refresh() check("back to the last one", (topleft(f)), 480)
end

-- Resizing ----------------------------------------------------------------------------------------
do
  local db = {}
  local f = CreateFrame("Frame", nil, UIParent) f:SetSize(200, 100)
  local h = lib:Register({ id = "size", frame = f, corner = "BOTTOMRIGHT", storage = function() return db end })
  local grip = h:MakeResizable({ minWidth = 150, minHeight = 80, maxWidth = 400 })
  local x, y = topleft(f)
  run(grip, "OnMouseDown", "LeftButton")
  check("sizes from the grip", S[f].moving, "BOTTOMRIGHT") check("holds the other corner", (f:GetPoint()), "TOPLEFT")
  S[f].w, S[f].h = 300, 160
  run(grip, "OnMouseUp")
  local x2, y2 = topleft(f)
  check("top left stayed x", x2, x) check("top left stayed y", y2, y)
  check("size saved", db.w, 300) check("kept by its own corner", (f:GetPoint()), "BOTTOMRIGHT")
  db.w = 9999 h:Refresh() check("size within bounds", f:GetWidth(), 400)
  run(grip, "OnDoubleClick") check("double-click: first size", f:GetWidth(), 200)
  h:SetLocked(true) check("no grip when locked", grip:IsShown(), false)
  run(grip, "OnMouseDown", "LeftButton") check("no sizing when locked", S[f].moving, nil)
end

local function box(f) local l, b, w, h = rect(f) local u = S[UIParent].scale return l / u, b / u, w / u, h / u end
local function same(what, anchor, f)
  local a, b = { box(anchor) }, { box(f) }
  for i, side in ipairs({ "left", "bottom", "width", "height" }) do check(what .. ": " .. side, a[i], b[i]) end
end
-- The nearest corner ------------------------------------------------------------------------------
do
  local U = 0.8 -- UIParent's scale
  local function edges(f) local l, b, w, h = rect(f) return l / U, (b + h) / U, (l + w) / U, b / U end -- left, top, right, bottom
  local function placed(id, spot, extra)
    local db = spot or {}
    local def = { corner = "NEAREST", storage = function() return db end }
    for k, v in pairs(extra or {}) do def[k] = v end
    local f, h = new("near." .. id, def)
    h:AddDragHandle(f)
    return f, h, db
  end
  -- A bag at the bottom right: grows up and to the left, whatever happens to it
  local f, h, db = placed("bag")
  check("in the middle: top left", (f:GetPoint()), "TOPLEFT") check("nothing saved", next(db), nil)
  drag(f, f, 430, -260) -- now 880 to 980, 10 to 60 from the bottom
  check("bottom right", db.corner, "BOTTOMRIGHT") check("x from there", db.x, -20) check("y from there", db.y, 15)
  f:SetSize(300, 400)
  local l, t, r, b = edges(f)
  check("right edge stays", r, 980) check("bottom edge stays", b, 15) check("grew left", l, 680) check("grew up", t, 415)
  f:SetSize(900, 590) h:Refresh() l, t, r, b = edges(f) -- (its middle is past the middle of the screen now)
  check("growing chooses no other corner", (f:GetPoint()), "BOTTOMRIGHT") check("right edge", r, 980) check("bottom edge", b, 15)
  h:SetScale(0.5) l, t, r, b = edges(f) check("nor does a scale", db.corner, "BOTTOMRIGHT") check("scaled: right", r, 980) check("scaled: bottom", b, 15)
  h:SetScale(1) f:SetSize(100, 50)
  -- Each corner after a drag, and by the addon's own report
  drag(f, f, -800, 0) check("bottom left", db.corner, "BOTTOMLEFT") drag(f, f, 0, 400) check("top left", db.corner, "TOPLEFT")
  drag(f, f, 700, 0) check("top right", db.corner, "TOPRIGHT")
  shift(f, 0, -400, "CENTER") h:Moved() check("moved by the addon", db.corner, "BOTTOMRIGHT")
  -- Around the middle
  local g, k, spot = placed("middle")
  drag(g, g, 0, 0) check("exactly the middle", spot.corner, "TOPLEFT")
  for _ = 1, 20 do drag(g, g, 0, 0, "BOTTOMRIGHT") end check("and stays so", spot.corner, "TOPLEFT")
  drag(g, g, 0.3, -0.3) check("rounding doesn't turn it over", spot.corner, "TOPLEFT")
  drag(g, g, 2, -2) check("a real move does", spot.corner, "BOTTOMRIGHT")

  -- The spot's own corner on loading, also when another is nearer now
  local far = placed("saved", { corner = "TOPLEFT", x = 800, y = -500 })
  check("the saved corner", (far:GetPoint()), "TOPLEFT") check("where it was saved", (edges(far)), 800)
  -- A spot that names a side keeps it; the rest is the nearest. Nothing moves, then or when it grows.
  local function lands(id, spot, corner, def)
    local was = CreateFrame("Frame", nil, UIParent)
    was:SetPoint(spot[1], UIParent, spot[2], spot[3], spot[4])
    local w = placed(id, not def and spot, def and { default = spot })
    for side = 1, 4 do check(id .. ": lands, side " .. side, (select(side, edges(w))), (select(side, edges(was)))) end
    check(id .. ": corner", (w:GetPoint()), corner)
    was:SetSize(260, 180) w:SetSize(260, 180) lib:Get("near." .. id):Refresh()
    check(id .. ": after growing", (w:GetPoint()), corner)
    for side = 1, 4 do check(id .. ": refreshed, side " .. side, (select(side, edges(w))), (select(side, edges(was)))) end
  end
  for _, def in ipairs({ false, true }) do
    local tag = def and "default " or "old "
    lands(tag .. "corner", { "BOTTOMRIGHT", "BOTTOMRIGHT", -30, 40 }, "BOTTOMRIGHT", def)
    lands(tag .. "other corner", { "TOPRIGHT", "CENTER", -30, 40 }, "TOPRIGHT", def)
    lands(tag .. "edge", { "RIGHT", "RIGHT", -10, -90 }, "BOTTOMRIGHT", def)
    lands(tag .. "top", { "TOP", "TOP", 60, -20 }, "TOPRIGHT", def)
    lands(tag .. "middle on a corner", { "CENTER", "BOTTOMRIGHT", -200, 150 }, "BOTTOMRIGHT", def)
    lands(tag .. "centre", { "CENTER", "CENTER", -200, -100 }, "BOTTOMLEFT", def)
  end

  -- The grip holds the corner across from it, then the nearest is back
  local z, zh, zdb = placed("sized", { corner = "BOTTOMRIGHT", x = -100, y = 100 })
  local grip = zh:MakeResizable()
  run(grip, "OnMouseDown", "LeftButton") check("sizing holds the other corner", (z:GetPoint()), "TOPLEFT")
  S[z].w, S[z].h = 60, 40 run(grip, "OnMouseUp")
  check("sizing chooses no other", zdb.corner, "BOTTOMRIGHT") check("size saved", zdb.w, 60)
  local big, bh, bdb = placed("sized big", { corner = "BOTTOMRIGHT", x = -100, y = 100 })
  grip = bh:MakeResizable({ corner = "TOPLEFT" })
  run(grip, "OnMouseDown", "LeftButton") S[big].w, S[big].h = 850, 480 run(grip, "OnMouseUp")
  l, t, r, b = edges(big) check("its middle is up and left now", l + r < 1000 and t + b > 600, true)
  check("sizing it big chooses no other either", bdb.corner, "BOTTOMRIGHT")

  -- The interface scale changes: the distance to the corner stays
  drag(f, f, 0, 0) local dx, dy = db.x, db.y
  S[UIParent].scale, S[UIParent].w, S[UIParent].h = 1, 800, 480 fire("UI_SCALE_CHANGED")
  check("new interface scale: right", 800 - (f:GetLeft() + f:GetWidth()), -dx) check("new interface scale: bottom", f:GetBottom(), dy)
  S[UIParent].scale, S[UIParent].w, S[UIParent].h = 0.8, 1000, 600 fire("UI_SCALE_CHANGED")

  -- Unreadable places
  local x, corner = db.x, db.corner
  secret = true drag(f, f, -500, 300) secret = false
  check("a secret drag saves nothing", db.x, x) check("nor a corner", db.corner, corner)
  h:Refresh() check("back at the last one", (f:GetPoint()), corner)

  -- Hub, anchors, a default beside another frame
  local anchor = lib:GetAnchor("near.bag")
  f:SetSize(200, 120) same("its anchor grows along", anchor, f)
  local own, kept = { corner = "TOPLEFT", x = 40, y = -40 }, nil
  lib:SetArbiter({ Place = function(_, who) if who == h then return own end end,
    Moved = function(_, who, to) if who == h then kept = to return true end end })
  check("the hub's corner", (f:GetPoint()), "TOPLEFT") f:SetSize(220, 120) check("grows from it", (edges(f)), 40)
  drag(f, f, 700, 0) check("a new one for the hub", kept.corner, "TOPRIGHT") check("not for the addon", db.corner, corner)
  lib:SetArbiter(nil) check("the addon's own again", (f:GetPoint()), corner)
  local side, sh, sdb = placed("beside", nil, { default = { "BOTTOMRIGHT", "near.bag", "BOTTOMLEFT", -10, 0 } })
  local right = select(3, edges(side))
  side:SetSize(180, 90) check("beside: grows away", select(3, edges(side)), right)
  drag(f, f, -30, 0) check("beside: follows", select(3, edges(side)), right - 30)
  sh:SetScale(1.5) check("beside: scaling saves the nearest", sdb.corner, "BOTTOMRIGHT")
  sh:SetScale(1) drag(side, side, -500, 300) check("beside: on its own", sdb.corner, "TOPLEFT")
  sh:Reset() sh:SetScale(1.5) check("beside again: the nearest from there", sdb.corner, "BOTTOMRIGHT")
  fight(true) drag(f, f, -700, 0) check("in combat too", db.corner, "BOTTOMLEFT") fight(false)
  check("no error", errors[1], nil)
end

-- Combat ------------------------------------------------------------------------------------------
do
  local f, h = new("fight.plain") f:Hide() h:AddDragHandle(f)
  local s, k = new("fight.secure") k:AddDragHandle(s)
  local row = CreateFrame("Button", nil, s, "Secure")
  check("a secure child protects it", s:IsProtected(), true)
  run(s, "OnDragStart") shift(s, 40, 0, "CENTER")
  fight(true)
  check("combat ends the drag of a protected frame", S[s].moving, nil) check("and keeps the spot", (topleft(s)), 490)
  h:Show() check("a plain window opens in combat", f:IsShown(), true)
  check("and drags", drag(f, f, 10, 0), true)
  check("a protected one doesn't", drag(s, s, 10, 0), false)
  k:Hide() check("hiding it waits", s:IsShown(), true)
  k:SetDefault({ "TOPLEFT", 0, 0 }) k:SetScale(1.5)
  local late = CreateFrame("Frame", nil, UIParent, "Secure")
  lib:Register({ id = "fight.late", frame = late })
  local order = {}
  lib:AfterCombat("a", function() order[#order + 1] = "old a" end)
  lib:AfterCombat("b", function() error("boom") end)
  lib:AfterCombat("c", function() order[#order + 1] = "c" end)
  lib:AfterCombat("a", function() order[#order + 1] = "a" end)
  check("nothing blocked", #errors, 0)
  fight(false)
  check("then hidden", s:IsShown(), false) check("then scaled", s:GetScale(), 1.5)
  check("then placed", (topleft(late)), 450) check("then set up", S[late].movable, true)
  check("newest per key, in order", table.concat(order, ","), "a,c")
  check("an error is reported, not fatal", #errors, 1) errors = {}
  check("out of combat: at once", lib:AfterCombat("x", function() end), true)
  row = nil
end

-- CreateWindow and Escape -------------------------------------------------------------------------
do
  local db = {}
  local win, h
  Elune.call(function()
    win, h = lib:CreateWindow({ id = "My Addon.settings", title = "My Addon", width = 300, height = 200, resizable = true, storage = function() return db end })
  end)
  check("starts hidden", win:IsShown(), false) check("title", S[win.TitleText].text, "My Addon")
  h:Toggle() check("shown", win:IsShown(), true) check("on top", S[win].raised, true)
  local name = UISpecialFrames[#UISpecialFrames]
  check("Escape finds it", _G[name], win) check("a safe name", name, "LibFrameBroker_My_Addon_settings")
  fight(true) run(win.CloseButton, "OnClick") check("the X works in combat", win:IsShown(), false) fight(false)
  local n = #UISpecialFrames h:SetFrame(win) check("listed once", #UISpecialFrames, n)
  drag(win, win, 25, 0) check("remembered", db.x, 375)
  local _, named = lib:CreateWindow({ id = "named", name = "MyNamedWindow", escape = true })
  check("its own name is used", UISpecialFrames[#UISpecialFrames], "MyNamedWindow")
  lib:CreateWindow({ id = "stays", escape = false }) check("escape off", UISpecialFrames[#UISpecialFrames], "MyNamedWindow")
  named = nil
end

-- A hub -------------------------------------------------------------------------------------------
do
  local db = { corner = "TOPLEFT", x = 30, y = -30 }
  local f, h = new("hub", { storage = function() return db end }) h:AddDragHandle(f)
  local spots, seen = { hub = { corner = "TOPLEFT", x = 200, y = -50 } }, nil
  lib:SetArbiter({
    Place = function(_, handle, spot) if handle == h then seen = spot end return spots[handle.id] end,
    Moved = function(_, handle, spot) spots[handle.id] = spot return true end,
  })
  check("the hub decides", (topleft(f)), 200) check("it sees the addon's spot", seen.x, 30)
  drag(f, f, 10, 0) check("the hub keeps the move", spots.hub.x, 210) check("the addon's spot is untouched", db.x, 30)
  lib:SetArbiter({ Place = function() error("hub bug") end })
  check("a broken hub changes nothing", (topleft(f)), 30) check("but is reported", #errors > 0, true) errors = {}
  lib:SetArbiter(nil) check("without it: the addon's own", (topleft(f)), 30)
end

-- Wrong use, letting go ---------------------------------------------------------------------------
do
  check("an id twice", pcall(lib.Register, lib, { id = "hub" }), false)
  check("no id", pcall(lib.Register, lib, {}), false)
  check("a bad default", pcall(lib.Register, lib, { id = "z", default = { "MIDDLE" } }), false)
  check("which registers nothing", lib:Get("z"), nil)
  local f, h = new("gone") h:AddDragHandle(f) h:Unregister()
  check("no longer listed", lib:Get("gone"), nil) check("no longer dragged", drag(f, f, 9, 9), false)
  h:Refresh() h:Reset() h:Show()
  check("the id is free again", lib:Register({ id = "gone", frame = f }).id, "gone")
  local list = lib:Handles()
  local sorted = true
  for i = 2, #list do if list[i - 1].id > list[i].id then sorted = false end end
  check("handles sorted", sorted, true)
end

-- Anchors ----------------------------------------------------------------------------------------
do
  check("no anchor for a stranger", lib:GetAnchor("a.nobody"), nil)
  local db = {}
  local f, h = new("a.win", { storage = function() return db end })
  h:AddDragHandle(f)
  local anchor = lib:GetAnchor("a.win")
  same("over the window", anchor, f)
  check("one per id", lib:GetAnchor("a.win"), anchor)
  drag(f, f, 40, -20) same("after a drag", anchor, f)
  f:SetSize(260, 140) same("after growing", anchor, f)
  h:SetScale(1.5) same("after a new scale", anchor, f)
  f:Hide() h:Reset() same("while hidden", anchor, f) f:Show()

  -- Something secure on the anchor locks the anchor, never the window
  local button = CreateFrame("Button", nil, UIParent, "Secure")
  button:SetPoint("LEFT", anchor, "RIGHT", 0, 0)
  check("the anchor is locked", anchor:IsProtected(), true) check("the window isn't", f:IsProtected(), false)
  fight(true)
  local left = box(anchor)
  check("drags in combat", drag(f, f, 30, 0), true)
  check("the spot is saved", db.x ~= nil, true)
  f:SetSize(300, 150) h:SetScale(1) h:Hide() h:Show()
  check("shows in combat", f:IsShown(), true)
  check("the anchor waits", (box(anchor)), left)
  check("nothing blocked", errors[1], nil)
  fight(false)
  same("and catches up", anchor, f)

  secret = true f:SetSize(310, 150) secret = false
  check("a secret size leaves it", select(3, box(anchor)), 300)
  h:Refresh() same("until it can be read", anchor, f)

  -- Gone and back
  local before = box(anchor)
  h:Unregister()
  check("kept for those who hang from it", lib:GetAnchor("a.win"), anchor) check("where it was", (box(anchor)), before)
  local g, k = new("a.win", { default = { "TOPLEFT", 5, -5 } })
  check("reused", lib:GetAnchor("a.win"), anchor) same("on the new window", anchor, g)
  local other = CreateFrame("Frame", nil, UIParent) other:SetSize(77, 66)
  k:SetFrame(other) same("on a rebuilt window", anchor, other)

  local late = lib:Register({ id = "a.late", default = { "TOPLEFT", 30, -40 } })
  local dot = lib:GetAnchor("a.late")
  local x, y = topleft(dot)
  check("before it is built: left", x, 30) check("before it is built: top", y, -40)
  late:SetDefault({ "TOPLEFT", 70, -40 }) check("a new default moves it", (topleft(dot)), 70)
  local built = CreateFrame("Frame", nil, UIParent)
  late:SetFrame(built) same("and after", dot, built)
end

-- A default beside another registered frame ---------------------------------------------------------
do
  local function right(f) local l, _, w = box(f) return l + w end
  local db = {}
  local f, h = new("b.side", { default = { "TOPRIGHT", "b.host", "TOPLEFT", -10, 0 }, storage = function() return db end })
  check("the centre while the other is missing", (topleft(f)), 450)
  local host, k = new("b.host", { default = { "TOPLEFT", 500, -100 } })
  k:AddDragHandle(host) h:AddDragHandle(f)
  check("beside it", right(f), 490) check("same top", select(2, topleft(f)), -100)
  drag(host, host, 50, 0) check("follows a drag", right(f), 540)
  f:SetScale(2) h:Refresh() check("the gap doesn't scale", right(f), 540) f:SetScale(1) h:Refresh()
  local third = new("b.third", { default = { "TOPLEFT", "b.side", "BOTTOMLEFT", 0, 0 } })
  drag(host, host, -20, 0) check("a chain follows", (box(third)), (box(f)))
  f:SetSize(120, 80) check("grows away from it", right(f), 520) check("the chain sees the growth", (box(third)), 400)
  check("nothing saved", next(db), nil)

  -- A protected frame beside it: the host still moves
  local guarded = CreateFrame("Frame", nil, UIParent, "Secure")
  lib:Register({ id = "b.guarded", frame = guarded, default = { "TOPLEFT", "b.host", "TOPRIGHT", 0, 0 } })
  fight(true)
  check("the host drags in combat", drag(host, host, 10, 0), true)
  check("nothing blocked", errors[1], nil)
  fight(false)
  check("the guarded one follows after it", (box(guarded)), right(host))

  drag(f, f, -100, 0)
  local x = box(f)
  check("its own spot is saved", db.corner, "TOPLEFT")
  drag(host, host, 60, 0) check("and wins", (box(f)), x)
  h:Reset() check("reset goes back beside", right(f), (box(host)) - 10)
  k:Unregister() check("stays when the other goes", right(f), 590)

  -- Rings
  local p, one = new("ring.a", { default = { "TOPLEFT", "ring.b", "TOPRIGHT", 5, 0 } }) one:AddDragHandle(p)
  local q, two = new("ring.b", { default = { "TOPLEFT", "ring.a", "TOPRIGHT", 5, 0 } }) two:AddDragHandle(q)
  check("a ring is reported", errors[1] and errors[1]:find("leads back", 1, true) ~= nil, true)
  check("both get the centre", (topleft(p)), 450) check("the other too", (topleft(q)), 450)
  local told = #errors
  lib:RefreshAll() check("reported once per frame", #errors, told) check("which is two", told, 2)
  drag(q, q, 100, 0) check("a drag breaks the ring", (box(p)), right(q) + 5)
  local self = new("ring.self", { default = { "TOP", "ring.self", "TOP", 0, 0 } })
  check("beside itself", (topleft(self)), 450)
  for i = #errors, 1, -1 do errors[i] = nil end
end

-- Callbacks and previews ----------------------------------------------------------------------------
do
  local seen = {}
  local f, h = new("n.cb", { storage = function() return seen.db end, default = { "TOPLEFT", 100, -100 } })
  h:AddDragHandle(f) h:MakeResizable()
  for _, event in ipairs({ "Moved", "Resized", "Scaled", "Locked", "Reset" }) do
    h:RegisterCallback(event, function(who, value) seen[#seen + 1] = event .. ":" .. tostring(value) .. (who == h and "" or "?") end)
  end
  local function last() local v = table.concat(seen, " ") seen = {} return v end
  drag(f, f, 5, 5) check("Moved", last(), "Moved:nil")
  h:Moved() check("Moved by the addon", last(), "Moved:nil")
  h:ResetSize() check("Resized", last(), "Resized:nil")
  run(h._grip, "OnMouseDown", "LeftButton") f:SetSize(150, 90) run(h._grip, "OnMouseUp", "LeftButton")
  check("Resized by the grip", last(), "Resized:nil")
  h:SetScale(1.2) check("Scaled", last(), "Scaled:1.2")
  h:SetLocked(true) h:SetLocked(true) check("Locked once", last(), "Locked:true")
  h:SetLocked(false) check("unlocked", last(), "Locked:false")
  h:Refresh() check("a refresh tells nothing", last(), "")
  h:Reset() check("Reset", last(), "Reset:nil")
  local calls = 0
  local function bad() calls = calls + 1 h:Moved() error("addon bug") end
  h:RegisterCallback("Moved", bad)
  h:Moved()
  check("its error is reported", #errors, 1) errors[1] = nil
  check("no loop", calls, 1) check("the others still ran", last(), "Moved:nil")
  h:UnregisterCallback("Moved", bad) h:Moved() check("unregistered", calls, 1)
  check("an unknown event", pcall(h.RegisterCallback, h, "Clicked", print), false)

  local on
  local _, p = new("n.preview", { preview = function(v) on = v end })
  check("preview on", p:SetPreview(true), true) check("told", on, true)
  fight(true) check("combat ends it", on, false)
  check("refused in combat", p:SetPreview(true), false) check("not told", on, false) fight(false)
  p:SetPreview(true) lib:SetArbiter(nil) check("the hub leaving ends it", on, false)
  p:SetPreview(true) p:Unregister() check("unregistering too", on, false)
  check("no preview, no preview", h:SetPreview(true), false)
end

-- The hub's lock ------------------------------------------------------------------------------------
do
  local f, h = new("k.lock") h:AddDragHandle(f)
  local own
  lib:SetArbiter({ Locked = function(_, who) if who == h then return own end end })
  own = true h:Refresh()
  check("locked by the hub", h:IsLocked(), true) check("no drag", drag(f, f, 5, 0), false)
  own = false h:SetLocked(true) check("unlocked by the hub", drag(f, f, 5, 0), true)
  lib:SetArbiter(nil)
  check("the addon's own again", h:IsLocked(), true)
end

-- The real version 0.1 first, then this one: its handles go on ---------------------------------------
do
  local kept = { stub = LibStub, lib = lib }
  LibStub = nil
  Elune.call(Elune.addon("Old", LIBSTUB_SRC, "LibStub.lua"))
  for _, file in ipairs(REV1_FILES) do Elune.call(Elune.addon("Old", file.src, file.name)) end
  local old = LibStub("LibFrameBroker-1.0")
  check("version 0.1", old.revision, 1) check("without anchors", old.GetAnchor, nil)
  local db, f, told = {}, CreateFrame("Frame", nil, UIParent), 0
  local h = old:Register({ id = "old.win", frame = f, storage = function() return db end })
  h:AddDragHandle(f) h:MakeResizable()
  local hud = CreateFrame("Frame", nil, UIParent)
  local lockedHud = old:Register({ id = "old.hud", frame = hud })
  lockedHud:AddDragHandle(hud) lockedHud:SetLocked(true, true)
  drag(f, f, 10, 0)
  local x = db.x
  load()
  check("the same library", LibStub("LibFrameBroker-1.0"), old) check("upgraded", old.revision, kept.lib.revision)
  check("the spot stays", (topleft(f)), x)
  check("its handle drags", drag(f, f, 10, 0), true) check("and saves", db.x, x + 10)
  local anchor = old:GetAnchor("old.win")
  same("has an anchor", anchor, f)
  f:SetSize(200, 90) same("that follows its size", anchor, f)
  h:RegisterCallback("Moved", function() told = told + 1 end)
  drag(f, f, 1, 0) check("and callbacks", told, 1)
  run(f, "OnDragStart") f:Hide() check("hiding still ends a drag", S[f].moving, nil) f:Show()
  lockedHud:RegisterCallback("Locked", function() told = told + 10 end)
  old:RefreshAll()
  check("still locked", lockedHud:IsLocked(), true) check("clicks still pass", S[hud].mouse, false) check("no false news", told, 2)
  lockedHud:SetLocked(false) check("unlocks", S[hud].mouse, true)
  fire("PLAYER_LOGIN") check("one login handler does", errors[1], nil)
  Elune.call(function() for _, file in ipairs(REV1_FILES) do Elune.call(Elune.addon("Old", file.src, file.name)) end end)
  check("0.1 afterwards changes nothing", old.revision, kept.lib.revision) check("nor breaks it", old:GetAnchor("old.win"), anchor)
  LibStub = kept.stub
end

-- A newer copy, then an older one -----------------------------------------------------------------
do
  local f, h = new("upgrade") h:AddDragHandle(f)
  local before, events = lib._methods.Reset, #listeners.PLAYER_LOGIN
  load(5)
  check("one library", LibStub("LibFrameBroker-1.0"), lib) check("newer revision", lib.revision, 5)
  check("newer functions", lib._methods.Reset ~= before, true)
  check("old handles still work", drag(f, f, 10, 0), true) check("moved", (topleft(f)), 460)
  check("still known", lib:Get("upgrade"), h)
  local newest = lib._methods.Reset
  load(3)
  check("an older copy changes nothing", lib._methods.Reset, newest) check("nor the revision", lib.revision, 5)
  check("one event frame", listeners.PLAYER_LOGIN[1] == listeners.PLAYER_LOGIN[events + 1], true)
end

-- Taint: the library writes no Blizzard global but its own names and the Escape list
check("InCombatLockdown is untouched", Elune.taint(_G, "InCombatLockdown"), nil)
check("UIParent is untouched", Elune.taint(_G, "UIParent"), nil)
check("no errors left", errors[1], nil)

print(fails == 0 and ("ALL PASS (" .. count .. " checks)") or (fails .. " of " .. count .. " FAILED"))
if fails > 0 then os.exit(1) end
