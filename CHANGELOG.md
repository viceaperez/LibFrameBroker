# Changelog

Versions are X.Y: X is 0 until the first stable release, Y is the library revision (LibStub `MINOR`).

## 0.4 (unreleased)
- `corner = "NEAREST"`: a window that grows keeps the screen corner nearest to it. The player moving the window chooses it again;
  growing, sizing and scaling don't.

## 0.3
- An addon that changes its frame's own scale while a hub's scale is in force gets the new one back when the hub lets go.

## 0.2 (unreleased)
- `GetAnchor(id)`: an invisible frame with a window's spot and size, for other frames to hang from. Something secure on it
  never locks the window.
- A default can sit beside another registered frame: `{ "TOPRIGHT", "Other.id", "TOPLEFT", -10, 0 }`.
- `RegisterCallback` for Moved, Resized, Scaled, Locked and Reset; `preview` and `SetPreview` for sample content.
- `GetSpot` and `GetRect`. A hub can decide the lock too (`arbiter:Locked`).
- Login clears the game's own memory of a frame again: it puts an old spot back after the files have loaded.

## 0.1 (unreleased)
- Registering a frame: default spot, the addon's own storage, the corner that stays put, fit to the screen, late frames.
- Spots that addons already saved (`GetPoint` values, left and top, keyed tables) are read as they are.
- Drag handles with an optional modifier key, a lock with click-through, resizing with a remembered size, own scale.
- `CreateWindow`: a standard window in one call. Showing and hiding work in combat; Escape closes it.
- `AfterCombat`: a shared wait for the end of combat, one entry per key.
- `SetArbiter`: the seam for a hub that lets the player override any spot.
