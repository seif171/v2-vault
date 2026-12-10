# +1 Beam Power: first version (grey box)

Very early build. Numbers come from the design doc "+1 Beam Power: progression and map (v1)".
The Studio place is seif's file `D:/new game/beam.rbxl`; this folder is a copy of the code in it.

## Where things go in Studio

| File here | In Studio |
|---|---|
| `src/ReplicatedStorage/BeamShared/Config.luau` | `ReplicatedStorage.BeamShared.Config` (all game numbers) |
| `src/ReplicatedStorage/BeamShared/Format.luau` | `ReplicatedStorage.BeamShared.Format` (1.2K, 5M ...) |
| `src/ServerScriptService/BeamServer/Main.server.luau` | `ServerScriptService.BeamServer` (Script) |
| `src/ServerScriptService/BeamServer/*.luau` | ModuleScripts inside `BeamServer` |
| `src/StarterPlayerScripts/*.client.luau` | LocalScripts in `StarterPlayer.StarterPlayerScripts` |
| `tools/BuildMap.luau` | run once in the command bar to (re)build `Workspace.BeamMap` (Grassland hub + track) |

Other threads own: `StarterGui` + `ReplicatedStorage.FolkStudUI` + `FolkStudClient` (menus/HUD),
`ServerScriptService.BeamPets` + `ReplicatedStorage.BeamPets` + `Workspace.BeamPetEggs` (pets).

## Map (world 1: Grassland)

Sunken stud-style hub ringed by three grass terraces with voxel trees. South: "BEAM ZONE" entrance with two fire
braziers and the spawn. West: 15 training pads in two columns. East front: small fenced egg corner (the pets system's
3 stands). East: raised deck with 8 beam pedestals (stubs). Centre: paved paths, lawns, flower beds, lamp posts.
North: raised stage with the Fire Pad, the runway gate, the Rebirth altar (west) and the Worlds portal (east: dark
octagon ring with pink gems, spinning purple glow, stepped base, two lamp posts). The glass track runs north from the gate.

Placeholder models: almost everything visual will be remade in Blender. Each piece sits in its own folder
(for example `BeamMap.Stage.WorldsPortal`), and the game logic only uses a few named parts kept outside those
folders (`FirePad`, `RebirthAltar`, `BeamStart`, `Training/*/Pad`, `WorldsPortalZone`), so a folder can be swapped
for a new model without touching scripts.

## How it plays

- Power only grows while you stand on an unlocked training platform (no passive gain, no clicking).
  Gain = platform +N/s x 1.6^rebirths x pets x Fast Training pass. Power stops at 2x the next rebirth cost.
- Stand on the pink Fire Pad: the beam fires every 4 s, breaks every wall your power beats, pays Wins.
- Locked platforms: hold E on them to unlock with Wins (some also need rebirths).
- Rebirth altar (purple, west of the Fire Pad): hold E when Power >= rebirth cost (40K, then x2.5 each).
- Rebirth Gates on the track need 1 / 5 / 10 / 15 / 20 rebirths.
- Walk into the Worlds portal: the Worlds menu opens. Only Grassland exists so far; other worlds say "Coming soon!".

## Codes and daily rewards

Codes and the 7 daily rewards are set in `Config.Codes` / `Config.DailyRewards` (codes: BEAMLAUNCH = x2 power 15 min,
GLASS = 100 Wins). Daily: one claim per 20 h, in order; miss 48 h and it starts again at day 1.

## Testing faster

Set `Config.StudioGainBoost` to 1000 (Studio only), press Play, then set it back to 1.

## For other systems

leaderstats: `Power`, `Wins`, `Rebirths` (display copies; the save lives in `PlayerData`).
Player attributes: `PowerPerSecond`, `PowerMultiplier`, `PowerCap`, `AtMaxPower`, `RebirthCost`,
`OwnedPlatforms` ("1,2"), `OnPlatform`, `SavingOff`, `World` ("Grassland"), `BoostUntil` (os.time), `DailyNext` (1..7), `DailyReadyAt` (os.time, 0 = now). Pets set `PetMultiplier`.
Remotes in `ReplicatedStorage.BeamShared.Remotes`: `RequestRebirth()`, `RequestFire()`,
`RequestUnlockPlatform(id)`, RemoteFunctions `RedeemCode(code)`, `ClaimDaily("day1".."day7")` and
`TravelWorld(worldName)` (all return ok, message), server to client `Notify(text)`, `BeamFired(player, broken, stopAt)`,
`OpenWorlds()` (fired when the player walks into the portal; the menus open the Worlds window).

Saving uses DataStore `BeamPower_v1` (Studio: `BeamPower_Studio_v1`) with a session lease. It is off until the
place is published and "Enable Studio Access to API Services" is on.
