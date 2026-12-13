-- Detail pass on ReplicatedStorage.BeamBoss (model at origin, front = -Z). Idempotent: rebuilds "Detail" folders.
local M = game.ReplicatedStorage.BeamBoss
local R = Random.new(11)
local GLOW = Color3.fromRGB(200, 255, 100)
local moss, mossD = Color3.fromRGB(96, 140, 46), Color3.fromRGB(70, 104, 38)
local grass = { Color3.fromRGB(112, 162, 50), Color3.fromRGB(90, 136, 42), Color3.fromRGB(136, 182, 62) }
local stoneD, black = Color3.fromRGB(70, 57, 46), Color3.fromRGB(36, 32, 28)
local D = {}
for _, b in ipairs(M:GetChildren()) do
	if b:IsA("Model") then
		local old = b:FindFirstChild("Detail"); if old then old:Destroy() end
		local f = Instance.new("Model"); f.Name = "Detail"; f.Parent = b; D[b.Name] = f
	end
end
local function box(parent, name, size, cf, color, neon)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic; p.TopSurface = 0; p.BottomSurface = 0
	p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.Massless = true; p.Anchored = false
	p.CastShadow = not neon; p.Parent = parent; return p
end
local function shade(c, k) return Color3.new(math.min(c.R * k, 1), math.min(c.G * k, 1), math.min(c.B * k, 1)) end
local function P(x, y, z) return CFrame.new(x, y, z) end
-- stone chunks on the faces of a block
local FACES = { F = Vector3.new(0, 0, -1), B = Vector3.new(0, 0, 1), L = Vector3.new(-1, 0, 0), Rt = Vector3.new(1, 0, 0) }
local function chunks(part, faces, n, dst)
	local s = part.Size
	for _, fk in ipairs(faces) do
		local nrm = FACES[fk]
		for i = 1, n do
			local w, h, d = R:NextNumber(0.8, 1.8), R:NextNumber(0.7, 1.5), R:NextNumber(0.18, 0.32)
			local off
			if nrm.Z ~= 0 then
				off = Vector3.new(R:NextNumber(-s.X / 2 + w / 2, s.X / 2 - w / 2), R:NextNumber(-s.Y / 2 + h / 2, s.Y / 2 - h / 2), nrm.Z * (s.Z / 2 + d / 2 - 0.05))
				box(dst, "Chunk", Vector3.new(w, h, d), part.CFrame * CFrame.new(off), shade(part.Color, R:NextNumber(0.82, 1.14)))
			else
				off = Vector3.new(nrm.X * (s.X / 2 + d / 2 - 0.05), R:NextNumber(-s.Y / 2 + h / 2, s.Y / 2 - h / 2), R:NextNumber(-s.Z / 2 + w / 2, s.Z / 2 - w / 2))
				box(dst, "Chunk", Vector3.new(d, h, w), part.CFrame * CFrame.new(off), shade(part.Color, R:NextNumber(0.82, 1.14)))
			end
		end
	end
end
-- zigzag glowing crack on a face, points in local face (u,v) relative to part centre
local function crack(dst, origin, pts, axis)
	for i = 1, #pts - 1 do
		local a = origin * CFrame.new(axis(pts[i])); local b = origin * CFrame.new(axis(pts[i + 1]))
		local len = (b.Position - a.Position).Magnitude
		box(dst, "GlowCrack", Vector3.new(0.22, 0.22, len + 0.2), CFrame.lookAt((a.Position + b.Position) / 2, b.Position), GLOW, true)
	end
end
local function blade(dst, base, h, w, col)
	local g = Instance.new("Model"); g.Name = "Spike"; g.Parent = dst
	for _, sgn in ipairs({ -1, 1 }) do
		local p = Instance.new("WedgePart"); p.Size = Vector3.new(0.45, h, w / 2)
		p.CFrame = base * P(0, h / 2, sgn * w / 4) * (sgn > 0 and CFrame.Angles(0, math.pi, 0) or CFrame.new())
		p.Color = col; p.Material = Enum.Material.SmoothPlastic; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false
		p.Massless = true; p.Anchored = false; p.Parent = g
	end
end
local function flower(dst, x, y, z)
	box(dst, "Stem", Vector3.new(0.18, 0.7, 0.18), P(x, y + 0.35, z), mossD)
	local cols = { Color3.fromRGB(245, 245, 225), Color3.fromRGB(255, 220, 90), Color3.fromRGB(220, 250, 150) }
	local c = cols[R:NextInteger(1, 3)]
	box(dst, "Petal", Vector3.new(0.7, 0.18, 0.25), P(x, y + 0.75, z), c)
	box(dst, "Petal", Vector3.new(0.25, 0.18, 0.7), P(x, y + 0.75, z), c)
	box(dst, "Bud", Vector3.new(0.22, 0.22, 0.22), P(x, y + 0.84, z), Color3.fromRGB(255, 200, 60))
end
local function vine(dst, x, ytop, z, len)
	local y = ytop
	while len > 0 do
		local l = math.min(len, R:NextNumber(0.8, 1.3))
		box(dst, "Vine", Vector3.new(0.3, l, 0.3), P(x + R:NextNumber(-0.12, 0.12), y - l / 2, z), R:NextNumber() < 0.5 and moss or mossD)
		if R:NextNumber() < 0.55 then box(dst, "Leaf", Vector3.new(0.55, 0.3, 0.2), P(x + (R:NextNumber() < 0.5 and -0.35 or 0.35), y - l / 2, z), grass[R:NextInteger(1, 3)]) end
		y -= l; len -= l
	end
end

local function part(bone, name) return M[bone]:FindFirstChild(name) end
-- stone chunks everywhere
chunks(part("UpperTorso", "Belly"), { "F", "B", "L", "Rt" }, 4, D.UpperTorso)
chunks(part("UpperTorso", "Chest"), { "F", "B", "L", "Rt" }, 5, D.UpperTorso)
chunks(part("LowerTorso", "Main"), { "F", "B" }, 3, D.LowerTorso)
chunks(part("Head", "Main"), { "L", "Rt", "B" }, 2, D.Head)
for _, s in ipairs({ "Left", "Right" }) do
	local out = s == "Right" and "Rt" or "L"
	chunks(part(s .. "UpperArm", "Pad"), { "F", "B", out }, 3, D[s .. "UpperArm"])
	chunks(part(s .. "UpperArm", "Arm"), { "F", out }, 2, D[s .. "UpperArm"])
	chunks(part(s .. "LowerArm", "Forearm"), { "F", "B", out }, 2, D[s .. "LowerArm"])
	chunks(part(s .. "LowerArm", "Fist"), { "B", out }, 2, D[s .. "LowerArm"])
	chunks(part(s .. "UpperLeg", "Main"), { "B", out }, 2, D[s .. "UpperLeg"])
	chunks(part(s .. "LowerLeg", "Main"), { "F", "B", out }, 2, D[s .. "LowerLeg"])
	local sx = s == "Right" and 1 or -1
	-- fingers on the fist front + toes + knee cap
	local fz = -2.3
	for i = 0, 3 do
		box(D[s .. "LowerArm"], "Finger", Vector3.new(0.85, 1.5, 0.6), P(8.0 * sx + (-1.5 + i * 1.0), 3.5, fz - 0.15), shade(stoneD, R:NextNumber(0.9, 1.1)))
	end
	box(D[s .. "LowerArm"], "KnuckleTop", Vector3.new(4.1, 0.5, 0.5), P(8.0 * sx, 5.1, -2.45), stoneD)
	for i = -1, 1 do
		box(D[s .. "LowerLeg"], "Toe", Vector3.new(1.15, 0.9, 0.8), P(2.7 * sx + i * 1.4, 0.45, -3.0), shade(stoneD, R:NextNumber(0.85, 1.05)))
	end
	box(D[s .. "LowerLeg"], "KneeCap", Vector3.new(2.6, 1.4, 0.6), P(2.7 * sx, 3.3, -2.1), Color3.fromRGB(112, 92, 72))
	box(D[s .. "LowerLeg"], "KneeMoss", Vector3.new(2.8, 0.4, 0.8), P(2.7 * sx, 4.05, -2.1), moss)
	-- flowers on shoulder moss
	for i = 1, 3 do flower(D[s .. "UpperArm"], 7.5 * sx + R:NextNumber(-1.8, 1.8), 17.95, R:NextNumber(-1.9, 1.9)) end
	-- glowing angry brow stones
	box(D.Head, "BrowStone", Vector3.new(1.5, 0.45, 0.5), P(0.95 * sx, 18.75, -3.45) * CFrame.Angles(0, 0, 0.32 * sx), black)
	-- moss blades on upper arms (outer side)
	for i = 1, 3 do
		blade(D[s .. "UpperArm"], P(9.2 * sx, R:NextNumber(10.5, 13), R:NextNumber(-1, 1)) * CFrame.Angles(0, 0, -sx * 1.3), R:NextNumber(0.9, 1.5), 0.8, grass[R:NextInteger(1, 3)])
	end
end
-- glowing cracks
crack(D.UpperTorso, P(0, 0, 0), { { -5.0, 15.6 }, { -4.4, 14.6 }, { -5.1, 13.4 } }, function(p) return Vector3.new(p[1], p[2], -2.98) end)
crack(D.UpperTorso, P(0, 0, 0), { { 3.0, 12.9 }, { 2.4, 11.8 }, { 3.2, 10.6 } }, function(p) return Vector3.new(p[1], p[2], -2.68) end)
crack(D.RightLowerArm, P(0, 0, 0), { { 7.2, 9.9 }, { 8.2, 8.8 }, { 7.6, 7.7 } }, function(p) return Vector3.new(p[1], p[2], -2.0) end)
crack(D.LeftUpperArm, P(0, 0, 0), { { -6.4, 16.8 }, { -7.4, 15.6 }, { -6.8, 14.2 } }, function(p) return Vector3.new(p[1], p[2], -2.62) end)
crack(D.LeftUpperLeg, P(0, 0, 0), { { -2.0, 7.0 }, { -3.0, 6.2 }, { -2.4, 5.4 } }, function(p) return Vector3.new(p[1], p[2], -2.08) end)
crack(D.UpperTorso, P(0, 0, 0), { { -2.6, 12.8 }, { -1.6, 11.6 }, { 0.8, 11.2 }, { 1.8, 12.4 } }, function(p) return Vector3.new(p[1], p[2], 2.68) end)
-- moss beard under the jaw
for x = -1.4, 1.41, 0.45 do
	box(D.Head, "Beard", Vector3.new(0.45, R:NextNumber(0.5, 1.5), 0.4), P(x, 16.4 - 0.4, -3.15), R:NextNumber() < 0.5 and moss or mossD)
end
-- vines hanging from the belt and the chest moss
for i = 1, 5 do vine(D.LowerTorso, R:NextNumber(-3.6, 3.6), 9.2, -2.55, R:NextNumber(1.5, 3.2)) end
for i = 1, 4 do vine(D.LowerTorso, R:NextNumber(-3.6, 3.6), 9.2, 2.55, R:NextNumber(1.5, 3.0)) end
-- flowers on chest/head moss
for i = 1, 3 do flower(D.UpperTorso, R:NextNumber(-4, 4), 17.95, R:NextNumber(-1.6, 2.8)) end
flower(D.Head, -1.0, 20.2, -2.2)
-- shelf mushrooms on the back
for _, m in ipairs({ { -4.4, 13.6 }, { -3.6, 14.5 }, { 4.4, 14.0 } }) do
	box(D.UpperTorso, "Shroom", Vector3.new(1.6, 0.35, 0.9), P(m[1], m[2], 3.75), Color3.fromRGB(196, 160, 110))
	box(D.UpperTorso, "ShroomTop", Vector3.new(1.3, 0.15, 0.7), P(m[1], m[2] + 0.22, 3.8), Color3.fromRGB(222, 192, 140))
end
-- leaves on antler tips and moss rings at the base
for _, a in ipairs(M.Head:GetChildren()) do
	if a.Name == "Antler" then
		local tip = a.CFrame * CFrame.new(0, 0, -a.Size.Z / 2)
		if a.Size.X < 0.7 and R:NextNumber() < 0.75 then
			for k = 1, 2 do
				box(D.Head, "Leaf", Vector3.new(0.7, 0.18, 0.45), tip * CFrame.Angles(R:NextNumber(-1, 1), R:NextNumber(0, 6), R:NextNumber(-1, 1)) * CFrame.new(0.3, 0, 0), grass[R:NextInteger(1, 3)])
			end
		end
		if a.Size.X > 0.95 then
			box(D.Head, "AntlerMoss", Vector3.new(a.Size.X + 0.25, a.Size.Y + 0.25, 0.7), a.CFrame * CFrame.new(0, 0, a.Size.Z / 2 - 0.6), moss)
		end
	end
end
-- rebuild preview
local pv = workspace:FindFirstChild("BossPreview"); if pv then pv:Destroy() end
pv = M:Clone(); pv.Name = "BossPreview"
pv:PivotTo(CFrame.new(300, 9, 0) * CFrame.Angles(0, math.pi, 0)); pv.Parent = workspace
local n = 0 for _, d in ipairs(M:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
return "parts " .. n
