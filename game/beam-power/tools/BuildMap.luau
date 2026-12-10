-- Builds the grey-box Beam Power map into Workspace.BeamMap (deletes the old one first).
-- Run it in Studio's command bar (edit mode) or through the Studio MCP. Reads numbers from
-- ReplicatedStorage.BeamShared.Config, so after changing walls or platforms there, run this again.
-- Layout (map concept v2): rectangle hub, spawn at the BEAM ZONE banner (south), training column on the
-- left, beam-shop pedestals on the right, eggs in the middle, Fire Pad + Rebirth altar at the north end,
-- then one straight track north (-Z) with 7 glass sections x 10 walls.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.BeamShared.Config)
local Format = require(ReplicatedStorage.BeamShared.Format)

local HUB_W, HUB_L = 120, 185 -- hub runs from z = 0 (entrance) to z = -185 (track start)
local TRACK_W, WALL_GAP = 40, 20
local TRACK_START = -HUB_L

local old = Workspace:FindFirstChild("BeamMap")
if old then
	old:Destroy()
end

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local function label(parent: Instance, text: string, offsetY: number, size: number, maxDistance: number?)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(size, size * 0.4)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = maxDistance or 120
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.Text = text
	t.Parent = gui
	gui.Parent = parent
end

local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local map = Instance.new("Model")
map.Name = "BeamMap"

-- HUB ------------------------------------------------------------------------------------------
local hub = folder("Hub", map)
part({ Name = "Floor", Size = Vector3.new(HUB_W, 1, HUB_L), Position = Vector3.new(0, 0.5, -HUB_L / 2),
	Color = Color3.fromHex("f4f1ea"), Material = Enum.Material.Plastic, Parent = hub })
part({ Name = "Path", Size = Vector3.new(20, 0.2, HUB_L), Position = Vector3.new(0, 1.1, -HUB_L / 2),
	Color = Color3.fromHex("7fd3ff"), Parent = hub })
for _, x in { -HUB_W / 2 - 1, HUB_W / 2 + 1 } do
	part({ Name = "SideWall", Size = Vector3.new(2, 6, HUB_L), Position = Vector3.new(x, 4, -HUB_L / 2),
		Color = Color3.fromHex("d8d1c2"), Parent = hub })
end
-- north wall with an opening for the track
for _, x in { -(HUB_W / 2 + TRACK_W / 2) / 2 - 0.5, (HUB_W / 2 + TRACK_W / 2) / 2 + 0.5 } do
	part({ Name = "NorthWall", Size = Vector3.new(HUB_W / 2 - TRACK_W / 2 + 1, 6, 2),
		Position = Vector3.new(x, 4, -HUB_L - 1), Color = Color3.fromHex("d8d1c2"), Parent = hub })
end
-- invisible barrier so players stay in the hub (only the beam goes down the track)
part({ Name = "TrackBarrier", Size = Vector3.new(TRACK_W, 20, 1), Position = Vector3.new(0, 11, -HUB_L - 3),
	Transparency = 1, Parent = hub })

-- entrance banner "BEAM ZONE" with two torches
local banner = part({ Name = "Banner", Size = Vector3.new(40, 6, 2), Position = Vector3.new(0, 16, 1),
	Color = Color3.fromHex("ffb02e"), Parent = hub })
for _, face in { Enum.NormalId.Back, Enum.NormalId.Front } do
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.Parent = banner
	local st = Instance.new("TextLabel")
	st.Size = UDim2.fromScale(1, 1)
	st.BackgroundTransparency = 1
	st.Font = Enum.Font.FredokaOne
	st.TextScaled = true
	st.Text = "BEAM ZONE"
	st.TextColor3 = Color3.fromHex("12233d")
	st.Parent = sg
end
for _, x in { -18, 18 } do
	part({ Name = "BannerPost", Size = Vector3.new(2, 18, 2), Position = Vector3.new(x, 10, 1),
		Color = Color3.fromHex("12233d"), Parent = hub })
	part({ Name = "Torch", Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), Position = Vector3.new(x, 20.5, 1),
		Color = Color3.fromHex("bfe9ff"), Material = Enum.Material.Neon, Parent = hub })
end

-- spawn (reuse the place's SpawnLocation if there is one)
local spawn = Workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
for _, c in spawn:GetChildren() do
	if c:IsA("Decal") then
		c:Destroy()
	end
end
spawn.Anchored = true
spawn.Size = Vector3.new(8, 1, 8)
spawn.CFrame = CFrame.new(0, 1.5, -10) -- default orientation faces -Z, toward the track
spawn.Color = Color3.fromHex("ff3d8b")
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = map

-- TRAINING column (left side) -----------------------------------------------------------------
local training = folder("Training", map)
local n = #Config.Platforms
for i, p in Config.Platforms do
	local model = Instance.new("Model")
	model.Name = "Platform_" .. p.Id
	local t = (i - 1) / math.max(n - 1, 1)
	local pad = part({ Name = "Pad", Size = Vector3.new(9, 1, 9),
		Position = Vector3.new(-45, 1.1, -16 - (i - 1) * 11),
		Color = Color3.fromHex("ffd23f"):Lerp(Color3.fromHex("8a5cff"), t),
		Material = if i == 1 then Enum.Material.SmoothPlastic else Enum.Material.Neon, Parent = model })
	pad:SetAttribute("PlatformId", p.Id)
	local req = if p.Cost == 0 then "Free" elseif p.Rebirths == 0 then Format.short(p.Cost) .. " Wins"
		else ("%s Wins · %d rebirths"):format(Format.short(p.Cost), p.Rebirths)
	label(pad, ("+%s/s\n%s"):format(Format.short(p.Gain), req), 5, 8, 90)
	model.PrimaryPart = pad
	model.Parent = training
end

-- BEAM SHOP pedestals (right side, stubs) ---------------------------------------------------------
local shop = folder("BeamShop", map)
for i = 1, 6 do
	local ped = part({ Name = "Pedestal_" .. i, Size = Vector3.new(6, 3, 6), Position = Vector3.new(45, 2.5, -30 - (i - 1) * 22),
		Color = Color3.fromHex("e04f5f"), Parent = shop })
	ped:SetAttribute("ComingSoon", "Beam Shop")
	label(ped, "Beam " .. i .. "\n???", 5, 7, 80)
end

-- EGGS: built by the pets system (Workspace.BeamPetEggs, row at z = -90), not here.

-- FIRE PAD and REBIRTH altar (north end, by the track gate) --------------------------------------
local firePad = part({ Name = "FirePad", Size = Vector3.new(14, 1, 8), Position = Vector3.new(0, 1.2, -175),
	Color = Color3.fromHex("ff3d8b"), Material = Enum.Material.Neon, Parent = map })
label(firePad, "FIRE PAD\nstand here to fire", 9, 8, 120)
part({ Name = "BeamStart", Size = Vector3.new(1, 1, 1), Position = Vector3.new(0, 6, -180), Transparency = 1,
	CanCollide = false, Parent = map })
local altar = part({ Name = "RebirthAltar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 10, 10),
	CFrame = CFrame.new(30, 2, -165) * CFrame.Angles(0, 0, math.rad(90)),
	Color = Color3.fromHex("8a5cff"), Material = Enum.Material.Neon, Parent = map })
label(altar, "REBIRTH", 6, 10, 120)

-- TRACK -------------------------------------------------------------------------------------------
local track = folder("Track", map)
local wallsFolder = folder("Walls", track)
local gates = folder("Gates", track)
local per = Config.WallsPerSection
local sectionLen = per * WALL_GAP
for s, section in Config.Sections do
	local z0 = TRACK_START - (s - 1) * sectionLen
	part({ Name = "Floor_" .. section.Name, Size = Vector3.new(TRACK_W, 1, sectionLen),
		Position = Vector3.new(0, 0.5, z0 - sectionLen / 2), Color = section.Floor, Parent = track })
	for _, x in { -TRACK_W / 2 - 1, TRACK_W / 2 + 1 } do
		part({ Name = "Side", Size = Vector3.new(2, 4, sectionLen), Position = Vector3.new(x, 3, z0 - sectionLen / 2),
			Color = section.Frame, Parent = track })
	end
	if section.Rebirths > 0 and (s == 1 or Config.Sections[s - 1].Rebirths ~= section.Rebirths) then
		local gate = part({ Name = "Gate_" .. section.Name, Size = Vector3.new(TRACK_W, 26, 1),
			Position = Vector3.new(0, 14, z0 - 5), Color = Color3.fromHex("8a5cff"), Material = Enum.Material.ForceField,
			CanCollide = false, Parent = gates })
		gate:SetAttribute("Rebirths", section.Rebirths)
		label(gate, ("REBIRTH GATE\nneeds %d rebirths"):format(section.Rebirths), 16, 16, 200)
	end
	task.wait()
end

local GLASS_H = 24
for _, wall in Config.Walls do
	local section = Config.Sections[wall.Section]
	local z = TRACK_START - wall.Index * WALL_GAP + WALL_GAP / 2
	local model = Instance.new("Model")
	model.Name = "Wall_" .. wall.Index
	local glass = part({ Name = "Glass", Size = Vector3.new(TRACK_W, GLASS_H, 1.5), Position = Vector3.new(0, 1 + GLASS_H / 2, z),
		Color = section.Glass, Material = Enum.Material.Glass, Transparency = 0.35, Parent = model })
	glass:SetAttribute("Power", wall.Power)
	glass:SetAttribute("Wins", wall.Wins)
	part({ Name = "FrameTop", Size = Vector3.new(TRACK_W + 4, 2, 2.5), Position = Vector3.new(0, 2 + GLASS_H, z),
		Color = section.Frame, Parent = model })
	for _, x in { -TRACK_W / 2 - 1, TRACK_W / 2 + 1 } do
		part({ Name = "FramePost", Size = Vector3.new(2, GLASS_H + 2, 2.5), Position = Vector3.new(x, 1 + (GLASS_H + 2) / 2, z),
			Color = section.Frame, Parent = model })
	end
	label(glass, Format.short(wall.Power), GLASS_H / 2 + 4, 14, 160)
	model.PrimaryPart = glass
	model.Parent = wallsFolder
	if wall.Index % 10 == 0 then
		task.wait()
	end
end

map.Parent = Workspace
local base = Workspace:FindFirstChild("Baseplate")
if base and base:IsA("BasePart") then
	base.Color = Color3.fromHex("8fd17a")
end
print(("BeamMap built: %d platforms, %d walls"):format(#Config.Platforms, #Config.Walls))
