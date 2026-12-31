# LibFrameBroker-1.0

A small embeddable library that places addon windows and remembers where the player put them. An addon registers its frame
with a default spot; the library does the dragging, saving, scaling and restoring. It never touches a frame nobody registered.

```lua
local Frames = LibStub("LibFrameBroker-1.0")

-- A standard window in one call: hidden, dragged anywhere, closed with Escape, its spot remembered
local win, handle = Frames:CreateWindow({
  id = "MyAddon.settings", title = "MyAddon", width = 400, height = 300,
  storage = function() return MyAddonDB and MyAddonDB.window end, -- a table the library may fill and empty
})
handle:Toggle()

-- Or a frame of your own
local handle = Frames:Register({ id = "MyAddon.hud", kind = "hud", frame = hud, default = { "TOP", 0, -120 }, storage = ... })
handle:AddDragHandle(hud, { modifier = "SHIFT" })
handle:SetLocked(true, true) -- locked, and clicks pass through
```

- **Storage** is the addon's: a function returning a table, or `{ get = function, set = function }`. Spots saved earlier as
  `GetPoint()` values or as `left` / `top` are read as they are, so nobody loses a window by updating.
- **Saved settings load after the files.** The library places every frame again at login. An addon that loads later, or that
  switches profile, calls `handle:Refresh()`.
- **`corner`** (default `TOPLEFT`) is the part that stays put when the window changes size or scale. `"NEAREST"`: the
  screen corner nearest to the window, chosen again each time the player moves it and saved with the spot. Good for a window that
  grows with its contents, such as a bag. Needs revision 4: an older copy raises an error at `Register`, so an addon that
  doesn't embed the library checks `Frames.revision >= 4` first.
- **Scale:** use `handle:SetScale`. If the addon sets the frame's scale itself, call `handle:Refresh()` afterwards.
- **Beside another window:** `default = { "TOPRIGHT", "Other.id", "TOPLEFT", -10, 0 }` follows a registered frame until the
  player drags this one. It is in the centre while the other isn't registered, or if the two lead back to each other.
- **Attaching to a window:** hang your frame from `Frames:GetAnchor(id)`, not from the window. Whatever a secure frame hangs
  from is locked in combat: this way that is the anchor, which catches up afterwards.
- **`preview`** `= function(on)` shows sample content while the player arranges frames. Never on in combat.
- **Combat:** ordinary windows open, close and move. A frame with secure buttons waits for the end of combat.
- Offsets of `default` are in UIParent units. An `OnDragStart` / `OnDragStop` script on a drag handle belongs to the library.

| On the library | |
|---|---|
| `Register(def)`, `CreateWindow(def)` | The keys are listed above each function in the source |
| `Get(id)`, `Handles()` | One handle, or all of them sorted by id |
| `GetAnchor(id)` | A frame with that window's spot and size; nil if nobody registered the id |
| `AfterCombat(key, fn)` | Runs now, or when combat ends; the newest function per key wins |
| `SetArbiter(arbiter)`, `RefreshAll()` | For a hub addon: it can decide `Place`, `Moved` and `Locked` |

| On a handle | |
|---|---|
| `Show`, `Hide`, `Toggle`, `SetShown`, `IsShown` | Safe in combat |
| `AddDragHandle(region, opts)`, `SetLocked(on, clickThrough)`, `IsLocked` | |
| `MakeResizable(opts)`, `ResetSize`, `SetScale`, `GetScale` | A double-click on the grip resets the size |
| `Refresh`, `Reset`, `SetDefault(spot)` | |
| `RegisterCallback(event, fn)`, `UnregisterCallback` | Moved, Resized, Scaled, Locked, Reset: `fn(handle, value)` after the change |
| `SetPreview(on)` | |
| `GetSpot`, `GetRect` | The spot as it is saved; left, bottom, width and height in UIParent units. Nil when unreadable |
| `Moved` | Call it after the addon's own code moved the frame for the player |
| `SetFrame`, `GetFrame`, `SetTitle`, `Unregister` | |

Status: in development (0.x), API not stable yet.

## Tests
`cd tests && npm test` (Node; downloads the Elune Lua engine once)
