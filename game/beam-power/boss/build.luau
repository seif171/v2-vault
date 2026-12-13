-- Grasslands Guardian builder (voxel Parts). Front = -Z, feet at y=0.
local R = Random.new(7)
local C = {
	stone = Color3.fromRGB(112, 92, 72), stone2 = Color3.fromRGB(94, 77, 61), stoneD = Color3.fromRGB(70, 57, 46),
	black = Color3.fromRGB(36, 32, 28), moss = Color3.fromRGB(96, 140, 46), mossD = Color3.fromRGB(70, 104, 38),
	grass = { Color3.fromRGB(112, 162, 50), Color3.fromRGB(90, 136, 42), Color3.fromRGB(136, 182, 62) },
	wood = Color3.fromRGB(112, 88, 64), woodD = Color3.fromRGB(84, 66, 50), glow = Color3.fromRGB(200, 255, 100),
}
local model = Instance.new("Model"); model.Name = "BeamBoss"
local bones = {}
local function bone(name)
	local f = Instance.new("Model"); f.Name = name; f.Parent = model; bones[name] = f; return f
end
local function box(parent, name, size, cf, color, kind)
	local p = Instance.new(kind or "Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = Enum.Material.SmoothPlastic; p.TopSurface = 0; p.BottomSurface = 0
	p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.Massless = true; p.Anchored = false
	p.CastShadow = true; p.Parent = parent; return p
end
local function P(x, y, z) return CFrame.new(x, y, z) end
-- a pointed blade: two wedges back to back
local function spike(parent, base, h, w, d, color)
	local g = Instance.new("Model"); g.Name = "Spike"; g.Parent = parent
	box(g, "A", Vector3.new(d, h, w / 2), base * P(0, h / 2, -w / 4), color, "WedgePart")
	box(g, "B", Vector3.new(d, h, w / 2), base * P(0, h / 2, w / 4) * CFrame.Angles(0, math.pi, 0), color, "WedgePart")
end
-- tuft of grass blades on a top surface (cx,cz centre, sx,sz extent, y top), lean outward from (ox,oz)
local function tuft(parent, cx, y, cz, sx, sz, n, hmin, hmax, ox, oz)
	for i = 1, n do
		local x = cx + R:NextNumber(-sx / 2, sx / 2); local z = cz + R:NextNumber(-sz / 2, sz / 2)
		local h = R:NextNumber(hmin, hmax)
		local dx, dz = x - (ox or cx), z - (oz or cz)
		local lean = CFrame.Angles(-dz * 0.12, 0, dx * 0.12)
		local base = P(x, y - 0.15, z) * lean * CFrame.Angles(R:NextNumber(-0.15, 0.15), R:NextNumber(0, math.pi), R:NextNumber(-0.15, 0.15))
		spike(parent, base, h, R:NextNumber(1.0, 1.6), 0.55, C.grass[R:NextInteger(1, 3)])
	end
end
-- moss cap on a block: slab on top + uneven drips down the sides
local function mossCap(parent, cx, top, cz, sx, sz, drip)
	box(parent, "Moss", Vector3.new(sx + 0.3, 0.6, sz + 0.3), P(cx, top + 0.15, cz), C.moss)
	local step = 0.7
	for _, side in ipairs({ -1, 1 }) do
		for x = cx - sx / 2 + step / 2, cx + sx / 2 - step / 2 + 0.01, step do
			local l = R:NextNumber(0.3, drip)
			box(parent, "Drip", Vector3.new(step, l, 0.3), P(x, top - l / 2, cz + side * (sz / 2 + 0.05)), R:NextNumber() < 0.5 and C.moss or C.mossD)
		end
		for z = cz - sz / 2 + step / 2, cz + sz / 2 - step / 2 + 0.01, step do
			local l = R:NextNumber(0.3, drip)
			box(parent, "Drip", Vector3.new(0.3, l, step), P(cx + side * (sx / 2 + 0.05), top - l / 2, z), R:NextNumber() < 0.5 and C.moss or C.mossD)
		end
	end
end
local function band(parent, cx, y, cz, sx, h, sz, n, hmin, hmax)
	box(parent, "MossBand", Vector3.new(sx, h, sz), P(cx, y, cz), C.moss)
	tuft(parent, cx, y + h / 2, cz, sx * 0.95, sz * 0.95, n, hmin, hmax)
end

-- ROOT
local root = box(model, "HumanoidRootPart", Vector3.new(6, 8, 4), P(0, 9, 0), C.stone)
root.Transparency = 1; root.Anchored = true
model.PrimaryPart = root

-- LEGS
for _, s in ipairs({ -1, 1 }) do
	local side = s > 0 and "Right" or "Left"
	local x = 2.7 * s
	local ul = bone(side .. "UpperLeg")
	box(ul, "Main", Vector3.new(3.4, 4.2, 3.4), P(x, 5.7, 0), C.stone2)
	box(ul, "Plate", Vector3.new(3.0, 2.0, 0.4), P(x, 6.2, -1.8), C.stone)
	local ll = bone(side .. "LowerLeg")
	box(ll, "Main", Vector3.new(3.8, 3.6, 3.8), P(x, 2.0, 0), C.stone)
	box(ll, "Foot", Vector3.new(4.4, 1.2, 4.8), P(x, 0.6, -0.3), C.stoneD)
	box(ll, "Toes", Vector3.new(4.0, 0.8, 0.6), P(x, 0.4, -2.95), C.black)
	band(ll, x, 2.3, 0, 4.4, 1.2, 4.4, 9, 0.9, 2.0)
end

-- PELVIS + TORSO
local pel = bone("LowerTorso")
box(pel, "Main", Vector3.new(7.8, 2.6, 4.6), P(0, 8.9, 0), C.stoneD)
box(pel, "Belt", Vector3.new(8.2, 0.9, 4.9), P(0, 9.6, 0), C.black)
local tor = bone("UpperTorso")
box(tor, "Belly", Vector3.new(8.4, 3.4, 5.2), P(0, 11.6, 0), C.stone)
box(tor, "Chest", Vector3.new(11.2, 4.6, 6.2), P(0, 15.3, 0.2), C.stone2)
box(tor, "Hump", Vector3.new(8.0, 2.0, 3.2), P(0, 17.2, 1.4), C.stone2)
mossCap(tor, 0, 17.6, 0.8, 9.6, 5.2, 1.4)
tuft(tor, 0, 18.2, 1.8, 8.5, 3.0, 12, 1.2, 2.6, 0, -2)
-- V-shaped moss drape on chest front and back
for i, w in ipairs({ 9.6, 8.2, 6.8, 5.4, 4.0, 2.6, 1.2 }) do
	local y = 17.2 - i * 0.7
	box(tor, "ChestMoss", Vector3.new(w, 0.72, 0.4), P(0, y, -3.05), i % 2 == 0 and C.mossD or C.moss)
	box(tor, "BackMoss", Vector3.new(w, 0.72, 0.4), P(0, y, 3.45), i % 2 == 0 and C.mossD or C.moss)
end
box(tor, "Crack", Vector3.new(0.3, 1.6, 0.2), P(-2.6, 12.0, -2.65), C.black)
box(tor, "Crack2", Vector3.new(1.4, 0.3, 0.2), P(2.4, 11.0, -2.65), C.black)

-- HEAD
local hd = bone("Head")
box(hd, "Main", Vector3.new(3.8, 3.4, 3.8), P(0, 18.2, -1.2), C.stone)
box(hd, "Brow", Vector3.new(4.1, 0.8, 0.9), P(0, 19.0, -3.0), C.stoneD)
box(hd, "Jaw", Vector3.new(3.2, 1.2, 0.7), P(0, 17.0, -3.1), C.stone2)
box(hd, "Mouth", Vector3.new(2.0, 0.25, 0.2), P(0, 17.25, -3.5), C.black)
box(hd, "EyeSocket", Vector3.new(3.2, 0.9, 0.3), P(0, 18.25, -3.0), C.black)
for _, s in ipairs({ -1, 1 }) do
	local e = box(hd, "Eye", Vector3.new(0.95, 0.45, 0.2), P(0.85 * s, 18.25, -3.2) * CFrame.Angles(0, 0, -0.25 * s), C.glow)
	e.Material = Enum.Material.Neon
end
mossCap(hd, 0, 19.9, -1.2, 3.8, 3.8, 0.6)
tuft(hd, 0, 20.2, -0.8, 2.6, 2.2, 5, 0.5, 1.1)
-- antlers (segments from point list, mirrored)
local function seg(parent, a, b, t, col)
	local len = (b - a).Magnitude
	box(parent, "Antler", Vector3.new(t, t, len + t * 0.6), CFrame.lookAt((a + b) / 2, b), col)
end
local ant = {
	{ { 1.3, 19.8 }, { 2.3, 21.6 }, 0.75 }, { { 2.3, 21.6 }, { 3.9, 22.6 }, 0.65 }, { { 3.9, 22.6 }, { 4.9, 24.6 }, 0.55 },
	{ { 2.3, 21.6 }, { 2.1, 23.6 }, 0.5 }, { { 3.9, 22.6 }, { 3.5, 24.6 }, 0.48 }, { { 3.9, 22.6 }, { 5.9, 23.0 }, 0.45 },
	{ { 4.9, 24.6 }, { 5.3, 25.6 }, 0.4 }, { { 2.1, 23.6 }, { 1.7, 24.5 }, 0.38 },
}
for _, s in ipairs({ -1, 1 }) do
	for i, a in ipairs(ant) do
		local p1 = Vector3.new(a[1][1] * s, a[1][2], -0.6 + (a[1][2] - 19.8) * 0.12)
		local p2 = Vector3.new(a[2][1] * s, a[2][2], -0.6 + (a[2][2] - 19.8) * 0.12)
		seg(hd, p1, p2, a[3] * 1.35, i <= 3 and C.wood or C.woodD)
	end
end

-- ARMS
for _, s in ipairs({ -1, 1 }) do
	local side = s > 0 and "Right" or "Left"
	local ua = bone(side .. "UpperArm")
	box(ua, "Pad", Vector3.new(4.6, 4.2, 4.8), P(7.5 * s, 15.6, 0.1), C.stone2)
	box(ua, "Arm", Vector3.new(2.9, 4.0, 2.9), P(7.7 * s, 12.0, 0), C.stoneD)
	mossCap(ua, 7.5 * s, 17.7, 0.1, 4.6, 4.8, 1.8)
	tuft(ua, 7.6 * s, 18.0, 0.1, 4.4, 4.6, 16, 1.4, 3.0, 5.0 * s, 0)
	local la = bone(side .. "LowerArm")
	box(la, "Forearm", Vector3.new(3.8, 3.8, 3.8), P(7.9 * s, 8.3, 0), C.stone)
	box(la, "Fist", Vector3.new(4.3, 3.6, 4.4), P(8.0 * s, 4.6, -0.1), C.stone2)
	box(la, "Knuckles", Vector3.new(4.0, 1.4, 0.4), P(8.0 * s, 4.2, -2.4), C.stoneD)
	box(la, "Thumb", Vector3.new(0.4, 1.6, 1.4), P((8.0 - 2.25) * s, 5.0, -1.0), C.stoneD)
	box(la, "WristMoss", Vector3.new(4.4, 1.2, 4.4), P(7.9 * s, 6.9, 0), C.moss)
	box(la, "ElbowMoss", Vector3.new(4.0, 1.4, 1.2), P(7.9 * s, 9.2, 1.4), C.mossD)
	for i = 1, 6 do -- side blades sticking out of the wrist
		local z = R:NextNumber(-1.8, 1.8); local y = R:NextNumber(6.6, 7.6)
		spike(la, P(7.9 * s + 2.1 * s, y, z) * CFrame.Angles(0, 0, -s * R:NextNumber(1.1, 1.5)), R:NextNumber(1.2, 2.2), 1.1, 0.5, C.grass[R:NextInteger(1, 3)])
	end
	tuft(la, 7.9 * s, 7.5, 0, 3.6, 3.6, 5, 0.6, 1.2)
end

return model
