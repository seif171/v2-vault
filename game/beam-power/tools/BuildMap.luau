-- Builds the Beam Power map, world 1 "Grassland", into Workspace.BeamMap (deletes the old one first).
-- Stud / Parts style (roblox-map-builder skill, section 5b): blocky Parts, stud texture on walkable tops,
-- chamfered and layered props (no bare boxes), labels as BillboardGuis (never letters built from Parts).
-- Run it in Studio's command bar (edit mode) or through the Studio MCP. Reads numbers from
-- ReplicatedStorage.BeamShared.Config; after changing walls or platforms there, run this again.
--
-- Layout (Roblox space: X east, Y up, front = -Z; spawn at the south entrance looking north):
--   sunken rectangular hub (x -70..70, z 0..-192) ringed by three grass terraces with voxel trees
--   entrance apron with "BEAM ZONE" painted on the floor + two fire braziers (south)
--   main paved path north to a raised stage: Fire Pad, runway gate, Rebirth altar, Worlds portal
--   (octagon ring with pink gems and a spinning glow on stepped base; walking in opens the Worlds menu)
--   training pads in two columns on the west strip, beam pedestals on a raised east strip,
--   small egg corner at the east front (3 egg stands from the pets system), lawns + lamps + flowers
--   glass track runs north from the gate on a causeway (7 sections x 10 walls)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage.BeamShared.Config)
local Format = require(ReplicatedStorage.BeamShared.Format)

local rng = Random.new(20261210)
local STUD_TEX = "rbxassetid://6372755229" -- the stud texture already used by the place's Baseplate

local C = {
	floor = Color3.fromHex("c7cde0"),
	floorEdge = Color3.fromHex("9aa3c2"),
	path = Color3.fromHex("dfe3ef"),
	lawn = Color3.fromHex("5fd14c"),
	hedge = Color3.fromHex("3c9f37"),
	grass = Color3.fromHex("62d64a"),
	grassDark = Color3.fromHex("46b33c"),
	cliff = Color3.fromHex("b98aa8"),
	cliffDark = Color3.fromHex("9a6e8e"),
	cliffLight = Color3.fromHex("cfa3bf"),
	dark = Color3.fromHex("2f3040"),
	metal = Color3.fromHex("4a4c5e"),
	lampGlow = Color3.fromHex("ffe7a1"),
	fire = Color3.fromHex("ff8a1f"),
	fireCore = Color3.fromHex("ffd23f"),
	checkA = Color3.fromHex("ff8a2b"),
	checkB = Color3.fromHex("ffb35c"),
	trunk = Color3.fromHex("7a4b2a"),
	leafA = Color3.fromHex("4cc94a"),
	leafB = Color3.fromHex("72e05a"),
	white = Color3.fromHex("f4f4f8"),
	pedTop = Color3.fromHex("e8434f"),
	purple = Color3.fromHex("8a5cff"),
	pink = Color3.fromHex("ff3d8b"),
	dirt = Color3.fromHex("8a5a3a"),
}
local FLOWERS = { Color3.fromHex("ff6fa5"), Color3.fromHex("ffe14d"), Color3.fromHex("ffffff"), Color3.fromHex("ff9f1c") }

local FLOOR_Y = 1 -- top of the hub floor
local STAGE_Y = 5 -- top of the north stage and the track
local HUB_X = 70 -- hub interior is x -70..70
local HUB_S, HUB_N = 0, -192 -- hub interior z range (south entrance .. north wall)
local TRACK_W, WALL_GAP = 40, 20
local GAP = TRACK_W / 2 + 2 -- half width of the gap in the north terraces

local map = Instance.new("Model")
map.Name = "BeamMap"

local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function studs(p, face)
	local t = Instance.new("Texture")
	t.Texture = STUD_TEX
	t.Face = face or Enum.NormalId.Top
	t.StudsPerTileU = 4
	t.StudsPerTileV = 4
	t.Transparency = 0.75
	t.Color3 = Color3.new(0, 0, 0)
	t.Parent = p
end

-- box(size, cframe or position, color, parent, opts); opts: mat, studs, name, shape, tr, collide
local function box(size, at, color, parent, opts)
	local o = opts or {}
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = if typeof(at) == "CFrame" then at else CFrame.new(at)
	p.Color = color
	p.Material = o.mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if o.shape then
		p.Shape = o.shape
	end
	if o.tr then
		p.Transparency = o.tr
	end
	if o.collide == false then
		p.CanCollide = false
	end
	p.Name = o.name or "Block"
	if o.studs then
		studs(p)
	end
	p.Parent = parent
	return p
end

-- block with wedge-bevelled top edges (the skill's chamfer_block); returns the top body part
local function chamfer(size, pos, color, parent, bevel, opts)
	local b = bevel or 0.6
	local mat = opts and opts.mat
	local core = box(Vector3.new(size.X, size.Y - b, size.Z), pos - Vector3.new(0, b / 2, 0), color, parent, { mat = mat, name = "Base" })
	local body = box(Vector3.new(size.X - 2 * b, b, size.Z - 2 * b), pos + Vector3.new(0, size.Y / 2 - b / 2, 0), color, parent, opts)
	local top = pos.Y + size.Y / 2 - b / 2
	local function wedge(len, cf)
		local w = Instance.new("WedgePart")
		w.Anchored = true
		w.Size = Vector3.new(len, b, b)
		w.CFrame = cf
		w.Color = color
		w.Material = mat or Enum.Material.SmoothPlastic
		w.Parent = parent
	end
	-- a WedgePart's slope faces local -Z (high at +Z), so each one is turned to slope down toward the outside
	wedge(size.X - 2 * b, CFrame.new(pos.X, top, pos.Z - size.Z / 2 + b / 2))
	wedge(size.X - 2 * b, CFrame.new(pos.X, top, pos.Z + size.Z / 2 - b / 2) * CFrame.Angles(0, math.pi, 0))
	wedge(size.Z - 2 * b, CFrame.new(pos.X - size.X / 2 + b / 2, top, pos.Z) * CFrame.Angles(0, math.pi / 2, 0))
	wedge(size.Z - 2 * b, CFrame.new(pos.X + size.X / 2 - b / 2, top, pos.Z) * CFrame.Angles(0, -math.pi / 2, 0))
	return body, core
end

local function cyl(height, diameter, pos, color, parent, opts)
	local o = table.clone(opts or {})
	o.shape = Enum.PartType.Cylinder
	return box(Vector3.new(height, diameter, diameter), CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), color, parent, o)
end

local function label(parent, text, offsetY, width, maxDistance, color)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(width, width * 0.42)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = maxDistance or 120
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.fromHex("12233d")
	t.Text = text
	t.Parent = gui
	gui.Parent = parent
end

local function surfaceText(part, face, text, color)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.LightInfluence = 0
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 20
	sg.Parent = part
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.fromHex("12233d")
	t.Parent = sg
end

local old = Workspace:FindFirstChild("BeamMap")
if old then
	old:Destroy()
end

-- 1. HUB FLOOR, PATHS AND LAWNS ----------------------------------------------------------------------------
local hub = folder("Hub", map)
box(Vector3.new(HUB_X * 2, 2, HUB_S - HUB_N), Vector3.new(0, FLOOR_Y - 1, (HUB_S + HUB_N) / 2), C.floor, hub, { name = "Floor", studs = true })
local function path(x0, x1, z0, z1)
	local w, l = math.abs(x1 - x0), math.abs(z1 - z0)
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	box(Vector3.new(w + 1, 0.3, l + 1), Vector3.new(cx, FLOOR_Y + 0.15, cz), C.floorEdge, hub, { name = "Kerb" })
	box(Vector3.new(w, 0.4, l), Vector3.new(cx, FLOOR_Y + 0.2, cz), C.path, hub, { name = "Path", studs = true })
end
path(-10, 10, HUB_S, -156)
path(-40, 40, -88, -100)

local lawns = folder("Lawns", hub)
local function lawn(x0, x1, z0, z1)
	local w, l = x1 - x0, z0 - z1
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	box(Vector3.new(w, 0.8, l), Vector3.new(cx, FLOOR_Y + 0.4, cz), C.lawn, lawns, { name = "Lawn", studs = true, mat = Enum.Material.Grass })
	box(Vector3.new(w, 1.6, 1), Vector3.new(cx, FLOOR_Y + 0.8, z0 - 0.5), C.hedge, lawns, { name = "Hedge" })
	box(Vector3.new(w, 1.6, 1), Vector3.new(cx, FLOOR_Y + 0.8, z1 + 0.5), C.hedge, lawns, { name = "Hedge" })
	box(Vector3.new(1, 1.6, l - 2), Vector3.new(x0 + 0.5, FLOOR_Y + 0.8, cz), C.hedge, lawns, { name = "Hedge" })
	box(Vector3.new(1, 1.6, l - 2), Vector3.new(x1 - 0.5, FLOOR_Y + 0.8, cz), C.hedge, lawns, { name = "Hedge" })
	local nearX = if math.abs(x0) < math.abs(x1) then x0 + 3.5 else x1 - 3.5
	for i = 0, math.floor((l - 12) / 14) do
		local bz = z0 - 8 - i * 14
		box(Vector3.new(3, 0.8, 8), Vector3.new(nearX, FLOOR_Y + 1.2, bz), C.dirt, lawns, { name = "Bed" })
		for k = -1, 1 do
			local col = FLOWERS[rng:NextInteger(1, #FLOWERS)]
			box(Vector3.new(0.3, 1, 0.3), Vector3.new(nearX, FLOOR_Y + 2, bz + k * 2.5), C.hedge, lawns, { name = "Stem" })
			box(Vector3.new(1.3, 1.3, 1.3), Vector3.new(nearX, FLOOR_Y + 2.8, bz + k * 2.5), col, lawns, { name = "Bloom", shape = Enum.PartType.Ball })
		end
	end
	task.wait()
end
lawn(-38, -13, -18, -84)
lawn(13, 38, -18, -84)
lawn(-38, -13, -104, -150)
lawn(13, 38, -104, -150)

local lamps = folder("Lamps", hub)
local function lamp(x, z)
	local y = FLOOR_Y
	chamfer(Vector3.new(2, 1, 2), Vector3.new(x, y + 0.5, z), C.dark, lamps, 0.3)
	cyl(7, 0.8, Vector3.new(x, y + 4.5, z), C.metal, lamps, { name = "Pole" })
	box(Vector3.new(2.2, 0.4, 2.2), Vector3.new(x, y + 8.1, z), C.dark, lamps, { name = "LampCap" })
	local glow = box(Vector3.new(1.4, 1.6, 1.4), Vector3.new(x, y + 9.1, z), C.lampGlow, lamps, { name = "Lantern", mat = Enum.Material.Neon })
	box(Vector3.new(2, 0.4, 2), Vector3.new(x, y + 10.1, z), C.dark, lamps, { name = "LampTop" })
	box(Vector3.new(0.8, 0.6, 0.8), Vector3.new(x, y + 10.6, z), C.dark, lamps, { name = "LampFinial" })
	local light = Instance.new("PointLight")
	light.Range = 14
	light.Brightness = 0.8
	light.Color = C.lampGlow
	light.Parent = glow
end
for _, z in { -20, -44, -68, -106, -130, -150 } do
	lamp(-12.5, z)
	lamp(12.5, z)
end
task.wait()

-- 2. ENTRANCE: checker apron with "BEAM ZONE" on the floor, two fire braziers ---------------------------
local entrance = folder("Entrance", map)
local TILE = 4
for ix = -10, 9 do
	for iz = 0, 3 do
		local col = if (ix + iz) % 2 == 0 then C.checkA else C.checkB
		box(Vector3.new(TILE, 2, TILE), Vector3.new(ix * TILE + TILE / 2, FLOOR_Y - 1, iz * TILE + TILE / 2), col, entrance, { name = "Checker", studs = true })
	end
end
local zoneText = box(Vector3.new(48, 0.05, 10), Vector3.new(0, FLOOR_Y + 0.03, 8), C.checkA, entrance, { name = "ZoneText", tr = 1, collide = false })
surfaceText(zoneText, Enum.NormalId.Top, "BEAM ZONE", C.white)
local function brazier(x)
	local z = 6
	chamfer(Vector3.new(9, 2, 9), Vector3.new(x, FLOOR_Y + 1, z), C.dark, entrance, 0.6)
	box(Vector3.new(7, 10, 7), Vector3.new(x, FLOOR_Y + 7, z), C.dark, entrance, { name = "Tower" })
	for _, f in { Vector3.new(3.55, 0, 0), Vector3.new(-3.55, 0, 0), Vector3.new(0, 0, 3.55), Vector3.new(0, 0, -3.55) } do
		local size = if f.X ~= 0 then Vector3.new(0.2, 2.4, 1.4) else Vector3.new(1.4, 2.4, 0.2)
		for _, dy in { 4.5, 8.5 } do
			for _, s in { -1.6, 1.6 } do
				local off = if f.X ~= 0 then Vector3.new(0, 0, s) else Vector3.new(s, 0, 0)
				box(size, Vector3.new(x, FLOOR_Y + dy, z) + f + off, C.fireCore, entrance, { name = "Window", mat = Enum.Material.Neon })
			end
		end
	end
	chamfer(Vector3.new(9, 1.4, 9), Vector3.new(x, FLOOR_Y + 12.7, z), C.fireCore, entrance, 0.5)
	box(Vector3.new(7.4, 1.2, 7.4), Vector3.new(x, FLOOR_Y + 13.6, z), C.dark, entrance, { name = "Bowl" })
	local flame = box(Vector3.new(5, 2, 5), Vector3.new(x, FLOOR_Y + 15, z), C.fire, entrance, { name = "Flame", mat = Enum.Material.Neon })
	box(Vector3.new(3, 2, 3), Vector3.new(x, FLOOR_Y + 16.5, z), C.fireCore, entrance, { name = "FlameCore", mat = Enum.Material.Neon })
	local fire = Instance.new("Fire")
	fire.Size = 8
	fire.Heat = 12
	fire.Color = C.fire
	fire.SecondaryColor = C.fireCore
	fire.Parent = flame
	local light = Instance.new("PointLight")
	light.Range = 20
	light.Brightness = 1.2
	light.Color = C.fire
	light.Parent = flame
end
brazier(-30)
brazier(30)

local spawn = Workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
for _, c in spawn:GetChildren() do
	if c:IsA("Decal") then
		c:Destroy()
	end
end
spawn.Anchored = true
spawn.Size = Vector3.new(8, 0.4, 8)
spawn.CFrame = CFrame.new(0, FLOOR_Y + 0.6, -10) -- faces -Z, toward the stage and the track
spawn.Color = C.pink
spawn.Material = Enum.Material.SmoothPlastic
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = map
task.wait()

-- 3. TRAINING: two columns of pads on the west strip -----------------------------------------------------
local training = folder("Training", map)
local nPads = #Config.Platforms
local perColumn = math.ceil(nPads / 2)
for i, p in Config.Platforms do
	local innerCol = i <= perColumn
	local row = if innerCol then i - 1 else i - perColumn - 1
	local x = if innerCol then -48 else -62
	local z = -24 - row * 15
	local t = (i - 1) / math.max(nPads - 1, 1)
	local col = Color3.fromHex("ffd23f"):Lerp(C.pink, math.min(t * 2, 1)):Lerp(C.purple, math.max(t * 2 - 1, 0))
	local model = Instance.new("Model")
	model.Name = "Platform_" .. p.Id
	chamfer(Vector3.new(11, 1.2, 11), Vector3.new(x, FLOOR_Y + 0.6, z), C.dark, model, 0.5)
	local pad = box(Vector3.new(9, 0.6, 9), Vector3.new(x, FLOOR_Y + 1.4, z), col, model,
		{ name = "Pad", mat = if i == 1 then Enum.Material.SmoothPlastic else Enum.Material.Neon })
	pad:SetAttribute("PlatformId", p.Id)
	for _, dx in { -5, 5 } do
		for _, dz in { -5, 5 } do
			box(Vector3.new(1, 2.4, 1), Vector3.new(x + dx, FLOOR_Y + 1.8, z + dz), C.metal, model, { name = "Post" })
			box(Vector3.new(1.2, 0.5, 1.2), Vector3.new(x + dx, FLOOR_Y + 3.2, z + dz), col, model, { name = "PostCap", mat = Enum.Material.Neon })
		end
	end
	local req = if p.Cost == 0 then "Free" elseif p.Rebirths == 0 then Format.short(p.Cost) .. " Wins"
		else ("%s Wins · %d rebirths"):format(Format.short(p.Cost), p.Rebirths)
	label(pad, ("+%s/s\n%s"):format(Format.short(p.Gain), req), 6, 8, 100)
	model.PrimaryPart = pad
	model.Parent = training
end
local trainSign = box(Vector3.new(1, 1, 1), Vector3.new(-55, FLOOR_Y + 1, -13), C.dark, training, { name = "TrainingSign", tr = 1, collide = false })
label(trainSign, "TRAINING", 8, 14, 160, Color3.fromHex("ffd23f"))
task.wait()

-- 4. BEAM PEDESTALS: raised east strip with steps (beam colours from rebirths; stub for now) ---------------
local shop = folder("BeamShop", map)
local SHOP_Y = FLOOR_Y + 2
box(Vector3.new(28, 2, 98), Vector3.new(56, FLOOR_Y + 1, -107), C.floorEdge, shop, { name = "ShopDeck", studs = true })
for k = 1, 2 do
	box(Vector3.new(2, k, 98), Vector3.new(41 - (2 - k) * 2, FLOOR_Y + k / 2, -107), C.floor, shop, { name = "Step", studs = true })
end
local BEAMS = {
	{ "Red Beam", "ff4d4d", 1 }, { "Orange Beam", "ff9f1c", 2 }, { "Yellow Beam", "ffe14d", 3 },
	{ "Green Beam", "4cd964", 4 }, { "Cyan Beam", "3fe0ff", 5 }, { "Blue Beam", "2f6bff", 6 },
	{ "Purple Beam", "8a5cff", 8 }, { "Pink Beam", "ff3d8b", 10 },
}
for i, b in BEAMS do
	local colIdx = (i - 1) % 2
	local row = math.floor((i - 1) / 2)
	local x = 50 + colIdx * 12
	local z = -68 - row * 22
	local beamCol = Color3.fromHex(b[2])
	local base = chamfer(Vector3.new(8, 1.6, 8), Vector3.new(x, SHOP_Y + 0.8, z), C.white, shop, 0.5, { name = "Pedestal_" .. i })
	base:SetAttribute("ComingSoon", b[1])
	box(Vector3.new(6.4, 0.3, 6.4), Vector3.new(x, SHOP_Y + 1.75, z), C.pedTop, shop, { name = "PedTop", mat = Enum.Material.Neon })
	cyl(1, 3, Vector3.new(x, SHOP_Y + 2.4, z), C.dark, shop, { name = "EmitterBase" })
	cyl(2.4, 1.8, Vector3.new(x, SHOP_Y + 4.1, z), C.metal, shop, { name = "EmitterBarrel" })
	cyl(0.6, 2.2, Vector3.new(x, SHOP_Y + 5.5, z), beamCol, shop, { name = "EmitterLens", mat = Enum.Material.Neon })
	cyl(10, 0.6, Vector3.new(x, SHOP_Y + 10.8, z), beamCol, shop, { name = "BeamShow", mat = Enum.Material.Neon, tr = 0.35, collide = false })
	label(base, ("%s\nRebirth %d"):format(b[1], b[3]), 7, 7, 90, beamCol)
end
task.wait()

-- 5. EGG CORNER (east front): small raised deck for the pets system's 3 egg stands --------------------------
local eggCorner = folder("EggCorner", map)
local EGG_Y = FLOOR_Y + 1
box(Vector3.new(22, 1, 34), Vector3.new(56, FLOOR_Y + 0.5, -33), C.floorEdge, eggCorner, { name = "EggDeck" })
box(Vector3.new(20, 0.2, 32), Vector3.new(56, EGG_Y + 0.1, -33), C.path, eggCorner, { name = "EggDeckTop", studs = true })
for _, z in { -16.5, -49.5 } do
	for x = 46, 66, 4 do
		box(Vector3.new(0.8, 3, 0.8), Vector3.new(x, EGG_Y + 1.5, z), C.white, eggCorner, { name = "FencePost" })
	end
	box(Vector3.new(20, 0.5, 0.5), Vector3.new(56, EGG_Y + 2.4, z), C.white, eggCorner, { name = "FenceRail" })
end
local eggSign = box(Vector3.new(1, 1, 1), Vector3.new(60, EGG_Y, -33), C.dark, eggCorner, { name = "EggSign", tr = 1, collide = false })
label(eggSign, "EGGS", 11, 10, 150, Color3.fromHex("bfe9ff"))

-- 6. NORTH STAGE: Fire Pad, runway gate, Rebirth altar, Worlds portal -----------------------------------------
local stage = folder("Stage", map)
box(Vector3.new(HUB_X * 2, STAGE_Y - FLOOR_Y, 34), Vector3.new(0, (STAGE_Y + FLOOR_Y) / 2, -175), C.floorEdge, stage, { name = "StageBody" })
box(Vector3.new(HUB_X * 2, 0.4, 34), Vector3.new(0, STAGE_Y + 0.2, -175), C.floor, stage, { name = "StageTop", studs = true })
for k = 1, 4 do
	box(Vector3.new(28, k, 1.5), Vector3.new(0, FLOOR_Y + k / 2, -152.75 - (k - 1) * 1.5), C.path, stage, { name = "Stair", studs = true })
end
box(Vector3.new(HUB_X * 2, 0.6, 1), Vector3.new(0, STAGE_Y + 0.3, -158.5), C.white, stage, { name = "StageTrim" })

chamfer(Vector3.new(16, 0.8, 10), Vector3.new(0, STAGE_Y + 0.8, -176), C.dark, stage, 0.4)
local firePad = box(Vector3.new(14, 0.4, 8), Vector3.new(0, STAGE_Y + 1.4, -176), C.pink, map, { name = "FirePad", mat = Enum.Material.Neon })
label(firePad, "FIRE PAD\nstand here to fire", 8, 8, 140)
box(Vector3.new(1, 1, 1), Vector3.new(0, STAGE_Y + 5, -186), C.white, map, { name = "BeamStart", tr = 1, collide = false })

local gate = folder("RunwayGate", stage)
for _, sx in { -1, 1 } do
	local x = sx * (TRACK_W / 2 + 3)
	chamfer(Vector3.new(6, 2, 6), Vector3.new(x, STAGE_Y + 1, -192), C.dark, gate, 0.5)
	box(Vector3.new(4.5, 24, 4.5), Vector3.new(x, STAGE_Y + 14, -192), C.white, gate, { name = "Pillar" })
	box(Vector3.new(5.5, 1, 5.5), Vector3.new(x, STAGE_Y + 26.5, -192), C.dark, gate, { name = "PillarCap" })
	box(Vector3.new(0.6, 20, 0.6), Vector3.new(x - sx * 2.3, STAGE_Y + 14, -189.7), C.pink, gate, { name = "PillarGlow", mat = Enum.Material.Neon })
end
box(Vector3.new(TRACK_W + 14, 4, 6), Vector3.new(0, STAGE_Y + 29, -192), C.dark, gate, { name = "Lintel" })
box(Vector3.new(TRACK_W + 10, 1, 6.4), Vector3.new(0, STAGE_Y + 29, -192), C.pink, gate, { name = "LintelGlow", mat = Enum.Material.Neon })
box(Vector3.new(TRACK_W, 22, 1), Vector3.new(0, STAGE_Y + 11, -195), C.white, gate, { name = "TrackBarrier", tr = 1 })

local altar = chamfer(Vector3.new(12, 1.4, 12), Vector3.new(-42, STAGE_Y + 0.7, -176), C.dark, map, 0.5, { name = "RebirthAltar" })
local rebirth = folder("RebirthDecor", stage)
chamfer(Vector3.new(8, 1.2, 8), Vector3.new(-42, STAGE_Y + 2, -176), C.purple, rebirth, 0.4, { mat = Enum.Material.Neon })
for k, s in { 3.4, 2.4, 1.4 } do
	box(Vector3.new(s, 2.6 - k * 0.4, s), CFrame.new(-42, STAGE_Y + 3.6 + k * 2, -176) * CFrame.Angles(0, math.rad(45), 0),
		Color3.fromHex("c9a7ff"), rebirth, { name = "Crystal", mat = Enum.Material.Neon })
end
label(altar, "REBIRTH", 11, 10, 140, Color3.fromHex("d9c2ff"))

-- Worlds portal. Everything you see lives in Stage.WorldsPortal so a Blender model can replace that folder
-- later; the game only needs BeamMap.WorldsPortalZone (invisible box in front of the glow: walking into it
-- opens the Worlds menu). The client spins Stage.WorldsPortal.Swirl if it exists.
local portal = folder("WorldsPortal", stage)
local pcx, pcz = 42, -178
local BASE_TOP = STAGE_Y + 3
local R, T, D = 8, 2.6, 3 -- ring centre-line radius, ring thickness, ring depth
local pcy = BASE_TOP + R + T / 2 - 0.4 -- the bottom side of the ring rests on the top step
local P = {
	ring = Color3.fromHex("23243a"),
	trim = Color3.fromHex("3a3c63"),
	gem = Color3.fromHex("ff4fb8"),
	glow = Color3.fromHex("a35cff"),
	glowMid = Color3.fromHex("c99bff"),
	glowLight = Color3.fromHex("f3e8ff"),
}
local centre = CFrame.new(pcx, pcy, pcz)

-- stepped dark base: three chamfered steps, each one set back from the one below; pink trim on the top step
for k, s in { { 22, 14, 2 }, { 18, 10, 1 }, { 15, 6.5, 0 } } do
	chamfer(Vector3.new(s[1], 1, s[2]), Vector3.new(pcx, STAGE_Y + k - 0.5, pcz + s[3]), if k == 2 then P.trim else P.ring, portal, 0.3)
end
box(Vector3.new(13, 0.3, 0.4), Vector3.new(pcx, BASE_TOP - 0.15, pcz + 3.3), P.gem, portal, { name = "StepGlow", mat = Enum.Material.Neon })

-- octagon ring: 8 sides with raised trim on both faces and a glowing inner lip
local side = 2 * (R + T / 2) * math.tan(math.pi / 8)
for k = 0, 7 do
	local cf = centre * CFrame.Angles(0, 0, k * math.pi / 4) * CFrame.new(R, 0, 0)
	box(Vector3.new(T, side, D), cf, P.ring, portal, { name = "RingSide" })
	for _, f in { 1, -1 } do
		box(Vector3.new(T - 0.9, side - 2, 0.3), cf * CFrame.new(0.1, 0, f * (D / 2 + 0.15)), P.trim, portal, { name = "RingTrim" })
	end
	box(Vector3.new(0.35, side * 0.82, D * 0.7), cf * CFrame.new(-T / 2 - 0.1, 0, 0), P.glow, portal,
		{ name = "InnerLip", mat = Enum.Material.Neon, collide = false })
end

-- pink gems: one in a dark setting at every corner, front and back
for k = 0, 7 do
	local a = k * math.pi / 4 + math.pi / 8
	for _, f in { 1, -1 } do
		local cf = centre * CFrame.Angles(0, 0, a) * CFrame.new(R / math.cos(math.pi / 8), 0, f * (D / 2)) * CFrame.Angles(0, 0, math.pi / 4)
		box(Vector3.new(2.8, 2.8, 0.5), cf * CFrame.new(0, 0, f * 0.25), P.trim, portal, { name = "GemSetting" })
		box(Vector3.new(1.9, 1.9, 0.9), cf * CFrame.new(0, 0, f * 0.55), P.gem, portal, { name = "Gem", mat = Enum.Material.Neon })
	end
end

-- crest on top: a chamfered dark block holding a big pink gem
local crestY = pcy + R + T / 2
chamfer(Vector3.new(6, 1.6, D + 0.6), Vector3.new(pcx, crestY + 0.6, pcz), P.ring, portal, 0.4)
box(Vector3.new(3, 3, 1.4), CFrame.new(pcx, crestY + 3, pcz) * CFrame.Angles(0, 0, math.pi / 4), P.gem, portal,
	{ name = "CrestGem", mat = Enum.Material.Neon })

-- glowing centre: layered discs (purple > light purple > white core), walk-through
local function disc(d, z, color, tr, name)
	return box(Vector3.new(0.3, d, d), centre * CFrame.new(0, 0, z) * CFrame.Angles(0, math.pi / 2, 0), color, portal,
		{ name = name, mat = Enum.Material.Neon, tr = tr, shape = Enum.PartType.Cylinder, collide = false })
end
disc(14, 0, P.glow, 0.05, "GlowOuter")
disc(10, 0.2, P.glowMid, 0.1, "GlowMid")
local core = disc(4.5, 0.4, P.glowLight, 0, "GlowCore")
local light = Instance.new("PointLight")
light.Color = P.glow
light.Range = 20
light.Brightness = 2
light.Parent = core
local sparks = Instance.new("ParticleEmitter") -- default texture (no asset id)
sparks.Color = ColorSequence.new(P.glowLight, P.glow)
sparks.LightEmission = 1
sparks.Size = NumberSequence.new(0.5, 0)
sparks.Lifetime = NumberRange.new(1, 1.6)
sparks.Speed = NumberRange.new(1.5, 3)
sparks.SpreadAngle = Vector2.new(180, 180)
sparks.Rate = 14
sparks.Parent = core

-- swirl: three spiral arms of small glowing blocks in one Model, spun by the client around its pivot
local swirl = Instance.new("Model")
swirl.Name = "Swirl"
local pivot = box(Vector3.new(0.2, 0.2, 0.2), centre * CFrame.new(0, 0, 0.6), P.glowLight, swirl, { name = "Pivot", tr = 1, collide = false })
for arm = 0, 2 do
	for i = 0, 5 do
		local a = arm * math.pi * 2 / 3 + i * 0.5
		local rad = 1.6 + i * 0.95
		local s = 1.3 - i * 0.12
		box(Vector3.new(s, s * 0.55, 0.2), centre * CFrame.Angles(0, 0, a) * CFrame.new(rad, 0, 0.6) * CFrame.Angles(0, 0, math.pi / 2),
			if i < 3 then P.glowLight else P.glowMid, swirl, { name = "SwirlBit", mat = Enum.Material.Neon, tr = 0.1 + i * 0.08, collide = false })
	end
end
swirl.PrimaryPart = pivot
swirl.Parent = portal

local portalSign = box(Vector3.new(1, 1, 1), Vector3.new(pcx, crestY + 7.5, pcz), P.ring, portal, { name = "PortalSign", tr = 1, collide = false })
label(portalSign, "🌍 WORLDS", 0, 13, 170, Color3.fromHex("eadbff"))

-- lamp posts on both sides: chamfered foot, round pole with a collar, caged purple lantern, pink finial
for _, sx in { -1, 1 } do
	local x, z = pcx + sx * 13.5, pcz + 2
	chamfer(Vector3.new(2.8, 1.2, 2.8), Vector3.new(x, STAGE_Y + 0.6, z), P.ring, portal, 0.35)
	cyl(10, 1.1, Vector3.new(x, STAGE_Y + 6, z), P.trim, portal, { name = "LampPole" })
	box(Vector3.new(1.8, 0.5, 1.8), Vector3.new(x, STAGE_Y + 6, z), P.ring, portal, { name = "LampCollar" })
	box(Vector3.new(2.8, 0.5, 2.8), Vector3.new(x, STAGE_Y + 11.2, z), P.ring, portal, { name = "LampBase" })
	local lantern = box(Vector3.new(1.6, 2.2, 1.6), Vector3.new(x, STAGE_Y + 12.55, z), P.glowMid, portal, { name = "Lantern", mat = Enum.Material.Neon })
	for _, c in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
		box(Vector3.new(0.3, 2.2, 0.3), Vector3.new(x + c[1] * 1.0, STAGE_Y + 12.55, z + c[2] * 1.0), P.ring, portal, { name = "LampCage" })
	end
	box(Vector3.new(2.8, 0.5, 2.8), Vector3.new(x, STAGE_Y + 13.9, z), P.ring, portal, { name = "LampRoof" })
	box(Vector3.new(1.8, 0.5, 1.8), Vector3.new(x, STAGE_Y + 14.4, z), P.ring, portal, { name = "LampRoof" })
	box(Vector3.new(0.9, 0.9, 0.9), Vector3.new(x, STAGE_Y + 15.1, z), P.gem, portal, { name = "LampFinial", mat = Enum.Material.Neon, shape = Enum.PartType.Ball })
	local lampLight = Instance.new("PointLight")
	lampLight.Color = P.glow
	lampLight.Range = 12
	lampLight.Parent = lantern
end

-- gameplay zone (kept outside the visual folder so the model can be swapped freely)
local zoneBottom, zoneTop = STAGE_Y + 1, pcy + R
local zone = box(Vector3.new(2 * R - 1, zoneTop - zoneBottom, 6), Vector3.new(pcx, (zoneBottom + zoneTop) / 2, pcz + 1.5), P.glow, map,
	{ name = "WorldsPortalZone", tr = 1, collide = false })
zone.CanQuery = false
zone.CanTouch = false
task.wait()

-- 7. TERRACES: three grass tiers round the hub (west, east, north) with voxel trees ------------------------
local terrain = folder("Terraces", map)
local TIERS = { { depth = 16, top = 10 }, { depth = 16, top = 20 }, { depth = 18, top = 32 } }
local trees = folder("Trees", map)
local treeSpots = {}

local function cliffBlock(x0, x1, z0, z1, top, faceDir, treeDensity)
	local xa, xb = math.min(x0, x1), math.max(x0, x1)
	local za, zb = math.min(z0, z1), math.max(z0, z1)
	local w, l = xb - xa, zb - za
	local cx, cz = (xa + xb) / 2, (za + zb) / 2
	box(Vector3.new(w, top, l), Vector3.new(cx, top / 2, cz), C.cliff, terrain, { name = "Cliff" })
	box(Vector3.new(w + 0.6, 1.4, l + 0.6), Vector3.new(cx, top + 0.3, cz), C.grass, terrain, { name = "GrassCap", mat = Enum.Material.Grass, studs = true })
	local along = if faceDir.X ~= 0 then l else w
	local n = math.max(1, math.floor(along / 9))
	for k = 0, n - 1 do
		local t = (k + rng:NextNumber(0.2, 0.8)) / n
		local h = rng:NextNumber(top * 0.35, top * 0.8)
		local slabW = rng:NextNumber(4, 8)
		local depth = rng:NextNumber(0.8, 1.8)
		local col = if rng:NextNumber() < 0.5 then C.cliffDark else C.cliffLight
		if faceDir.X ~= 0 then
			local fx = if faceDir.X > 0 then xb else xa
			local pz = zb - t * l
			box(Vector3.new(depth, h, slabW), Vector3.new(fx + faceDir.X * depth / 2, h / 2, pz), col, terrain, { name = "Slab" })
			if rng:NextNumber() < 0.6 then
				local dripH = rng:NextNumber(1.5, 3.5)
				box(Vector3.new(1, dripH, rng:NextNumber(2, 4)), Vector3.new(fx + faceDir.X * 0.5, top - dripH / 2 + 0.2, pz + 3), C.grassDark, terrain, { name = "Drip" })
			end
		else
			local fz = if faceDir.Z > 0 then zb else za
			local px = xa + t * w
			box(Vector3.new(slabW, h, depth), Vector3.new(px, h / 2, fz + faceDir.Z * depth / 2), col, terrain, { name = "Slab" })
			if rng:NextNumber() < 0.6 then
				local dripH = rng:NextNumber(1.5, 3.5)
				box(Vector3.new(rng:NextNumber(2, 4), dripH, 1), Vector3.new(px + 3, top - dripH / 2 + 0.2, fz + faceDir.Z * 0.5), C.grassDark, terrain, { name = "Drip" })
			end
		end
	end
	local nTrees = math.floor(w * l / (treeDensity or 420))
	for _ = 1, nTrees do
		table.insert(treeSpots, Vector3.new(rng:NextNumber(xa + 5, xb - 5), top + 1, rng:NextNumber(za + 5, zb - 5)))
	end
end

local northEnd = HUB_N - TIERS[1].depth - TIERS[2].depth - TIERS[3].depth
local inner = HUB_X
for k, tier in TIERS do
	local outer = inner + tier.depth
	local southZ = HUB_S + 16 - (k - 1) * 6
	cliffBlock(-outer, -inner, southZ, northEnd, tier.top, Vector3.new(1, 0, 0))
	cliffBlock(inner, outer, southZ, northEnd, tier.top, Vector3.new(-1, 0, 0))
	inner = outer
	task.wait()
end
local zIn = HUB_N
for _, tier in TIERS do
	local zOut = zIn - tier.depth
	cliffBlock(-HUB_X, -GAP, zIn, zOut, tier.top, Vector3.new(0, 0, 1))
	cliffBlock(GAP, HUB_X, zIn, zOut, tier.top, Vector3.new(0, 0, 1))
	zIn = zOut
	task.wait()
end

local placed = {}
local function farEnough(p)
	for _, q in placed do
		if (Vector2.new(p.X, p.Z) - Vector2.new(q.X, q.Z)).Magnitude < 11 then
			return false
		end
	end
	return true
end
for _, base in treeSpots do
	if farEnough(base) then
		table.insert(placed, base)
		local h = rng:NextNumber(5, 8)
		local s = rng:NextNumber(0.85, 1.25)
		local model = Instance.new("Model")
		model.Name = "Tree"
		box(Vector3.new(2 * s, h + 1, 2 * s), base + Vector3.new(0, (h + 1) / 2 - 0.5, 0), C.trunk, model, { name = "Trunk", mat = Enum.Material.Wood })
		local y = base.Y + h
		local layers = { { 9, 3, C.leafA }, { 7, 3, C.leafB }, { 4.5, 2.4, C.leafA } }
		for li, L in layers do
			local off = Vector3.new(rng:NextNumber(-0.8, 0.8), 0, rng:NextNumber(-0.8, 0.8))
			box(Vector3.new(L[1] * s, L[2], L[1] * s), Vector3.new(base.X, y + L[2] / 2, base.Z) + off, L[3], model,
				{ name = "Leaves" .. li, mat = Enum.Material.Grass, studs = li == 1 })
			y += L[2] - 0.4
		end
		for _ = 1, 3 do
			local a = rng:NextNumber(0, math.pi * 2)
			box(Vector3.new(2.4, 2.4, 2.4), Vector3.new(base.X + math.cos(a) * 4.6 * s, base.Y + h + rng:NextNumber(0, 3), base.Z + math.sin(a) * 4.6 * s),
				C.leafB, model, { name = "LeafCube", mat = Enum.Material.Grass })
		end
		model.Parent = trees
	end
end
task.wait()

-- 8. TRACK: causeway north from the gate, 7 glass sections x 10 walls -------------------------------------------
local track = folder("Track", map)
local wallsFolder = folder("Walls", track)
local gates = folder("Gates", track)
local TRACK_START = HUB_N - 2
local per = Config.WallsPerSection
local sectionLen = per * WALL_GAP
for s, section in Config.Sections do
	local z0 = TRACK_START - (s - 1) * sectionLen
	box(Vector3.new(TRACK_W, STAGE_Y, sectionLen), Vector3.new(0, STAGE_Y / 2, z0 - sectionLen / 2), section.Floor, track, { name = "Floor_" .. section.Name, studs = true })
	for _, x in { -TRACK_W / 2 - 1, TRACK_W / 2 + 1 } do
		box(Vector3.new(2, STAGE_Y + 3, sectionLen), Vector3.new(x, (STAGE_Y + 3) / 2, z0 - sectionLen / 2), section.Frame, track, { name = "Side" })
	end
	if section.Rebirths > 0 and (s == 1 or Config.Sections[s - 1].Rebirths ~= section.Rebirths) then
		local g = box(Vector3.new(TRACK_W, 26, 1), Vector3.new(0, STAGE_Y + 13, z0 - 5), C.purple, gates,
			{ name = "Gate_" .. section.Name, mat = Enum.Material.ForceField, collide = false })
		g:SetAttribute("Rebirths", section.Rebirths)
		label(g, ("REBIRTH GATE\nneeds %d rebirths"):format(section.Rebirths), 16, 16, 220)
	end
end
task.wait()
local GLASS_H = 24
for _, wall in Config.Walls do
	local section = Config.Sections[wall.Section]
	local z = TRACK_START - wall.Index * WALL_GAP + WALL_GAP / 2
	local model = Instance.new("Model")
	model.Name = "Wall_" .. wall.Index
	local glass = box(Vector3.new(TRACK_W, GLASS_H, 1.5), Vector3.new(0, STAGE_Y + GLASS_H / 2, z), section.Glass, model, { name = "Glass", mat = Enum.Material.Glass, tr = 0.35 })
	glass:SetAttribute("Power", wall.Power)
	glass:SetAttribute("Wins", wall.Wins)
	box(Vector3.new(TRACK_W + 4, 2, 2.5), Vector3.new(0, STAGE_Y + GLASS_H + 1, z), section.Frame, model, { name = "FrameTop" })
	for _, x in { -TRACK_W / 2 - 1, TRACK_W / 2 + 1 } do
		box(Vector3.new(2, GLASS_H + 2, 2.5), Vector3.new(x, STAGE_Y + (GLASS_H + 2) / 2, z), section.Frame, model, { name = "FramePost" })
	end
	label(glass, Format.short(wall.Power), GLASS_H / 2 + 4, 14, 180)
	model.PrimaryPart = glass
	model.Parent = wallsFolder
	if wall.Index % 10 == 0 then
		task.wait()
	end
end

map.Parent = Workspace

-- 9. PETS SYSTEM EGG STANDS: move the 3 stands onto the egg deck, facing the main path ----------------------
local eggs = Workspace:FindFirstChild("BeamPetEggs")
if eggs then
	local stands = {}
	for _, m in eggs:GetChildren() do
		if m:IsA("Model") then
			table.insert(stands, m)
		end
	end
	local order = { SproutEggStand = 1, MeadowEggStand = 2, GroveEggStand = 3 }
	table.sort(stands, function(a, b)
		return (order[a.Name] or 9) < (order[b.Name] or 9)
	end)
	local slots = { -24, -33, -42 }
	for i, stand in stands do
		if slots[i] then
			local cf, size = stand:GetBoundingBox()
			local pivotOffset = stand:GetPivot().Position.Y - (cf.Position.Y - size.Y / 2)
			stand:PivotTo(CFrame.new(54, EGG_Y + 0.2 + pivotOffset, slots[i]) * CFrame.Angles(0, math.rad(90), 0))
		end
	end
end

-- 10. LOOK: bright midday, grass baseplate --------------------------------------------------------------------
local base = Workspace:FindFirstChild("Baseplate")
if base and base:IsA("BasePart") then
	base.Color = C.grassDark
	base.Material = Enum.Material.Grass
end
Lighting.ClockTime = 13.5
Lighting.OutdoorAmbient = Color3.fromHex("a8a3c2")
Lighting.Ambient = Color3.fromHex("6e6a80")

print(("BeamMap (Grassland) built: %d platforms, %d walls, %d trees"):format(#Config.Platforms, #Config.Walls, #placed))
return ("built: %d trees"):format(#placed)
