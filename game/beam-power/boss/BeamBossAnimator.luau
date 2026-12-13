--[[ BeamBossAnimator: plays the Grasslands Guardian's animations and FX without uploading anything.
	local Boss = require(ReplicatedStorage.BeamBossAnimator)
	local b = Boss.new(bossModel)          -- sets up glowing eyes
	b:Play("GroundSlam", function() b:Play("Idle") end)
	Anims: Idle, Walk (loop) | GroundSlam, Hit, Defeated (one-shot).
	b.OnMarker = function(name) end         -- optional: SlamCharge, Impact, Step, Hit, Kneel, Fall, Fade
	Best run on the client (smooth). Moves Motor6D.C0, so the model needs no Humanoid or Animator. ]]
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Boss = {}
Boss.__index = Boss
local GLOW = Color3.fromRGB(200, 255, 100)
local LIME = Color3.fromRGB(150, 235, 70)
local DUST = Color3.fromRGB(150, 128, 100)
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local JOINTS = { R = "Root", W = "Waist", N = "Neck", LS = "LeftShoulder", LE = "LeftElbow", RS = "RightShoulder", RE = "RightElbow", LH = "LeftHip", LK = "LeftKnee", RH = "RightHip", RK = "RightKnee", LA = "LeftAnkle", RA = "RightAnkle" }

-- ===== animation data: pose = { rx, ry, rz (degrees), px, py, pz (studs) } per joint =====
local function M(base, over) local t = table.clone(base); for k, v in pairs(over) do t[k] = v end; return t end
local S = { R = { 0, 0, 0, 0, -0.03, 0 }, LH = { 5 }, RH = { 5 }, LK = { -5 }, RK = { -5 }, W = { -4 }, N = { 4 }, LS = { 0, 0, -6 }, RS = { 0, 0, 6 }, LE = { 10 }, RE = { 10 } }
local walkA = M(S, { R = { 0, -6, -3, 0, -0.3, 0 }, RH = { 28 }, RK = { -8 }, LH = { -18 }, LK = { -22 }, RS = { -20, 0, 6 }, LS = { 20, 0, -6 }, W = { -6, 8, 0 } })
local walkB = M(S, { R = { 0, 0, 0, 0, 0.5, 0 }, RH = { 2 }, RK = { -6 }, LH = { 22 }, LK = { -55 }, W = { -6 } })
local walkC = M(S, { R = { 0, 6, 3, 0, -0.3, 0 }, LH = { 28 }, LK = { -8 }, RH = { -18 }, RK = { -22 }, LS = { -20, 0, -6 }, RS = { 20, 0, 6 }, W = { -6, -8, 0 } })
local walkD = M(S, { R = { 0, 0, 0, 0, 0.5, 0 }, LH = { 2 }, LK = { -6 }, RH = { 22 }, RK = { -55 }, W = { -6 } })
local slamUp = M(S, { R = { 0, 0, 0, 0, 0.6, 0.8 }, W = { 14 }, N = { 10 }, LS = { 165 }, RS = { 165 }, LE = { 25 }, RE = { 25 }, LH = { 0 }, RH = { 0 }, LK = { -6 }, RK = { -6 } })
local slamDown = M(S, { R = { 0, 0, 0, 0, -1.8, -1.2 }, W = { -38 }, N = { 18 }, LS = { 62 }, RS = { 62 }, LE = { 3 }, RE = { 3 }, LH = { 27 }, RH = { 27 }, LK = { -78 }, RK = { -78 } })
local hitP = M(S, { R = { 0, 0, 0, 0, -0.3, 0.9 }, W = { 16, 6, 0 }, N = { 18 }, LS = { -15, 0, -18 }, RS = { -15, 0, 18 }, LE = { 25 }, RE = { 25 } })
local dStag = M(S, { W = { 20, 0, 6 }, N = { 24 }, R = { 0, 0, 4, 0, -0.2, 1 }, LS = { -10, 0, -20 }, RS = { -10, 0, 20 } })
local dKneel = M(S, { R = { 0, 0, 0, 0, -3.6, -0.5 }, LH = { 85 }, RH = { 85 }, LK = { -95 }, RK = { -95 }, W = { -15 }, N = { -20 }, LS = { 5, 0, -14 }, RS = { 5, 0, 14 }, LE = { 70 }, RE = { 70 } })
local dKneel2 = M(dKneel, { W = { -25 }, N = { -30 } })
local dFall = M(S, { R = { -80, 0, 0, 0, -6.3, -3 }, W = { -5 }, N = { -10 }, LS = { -20, 0, -25 }, RS = { -20, 0, 25 }, LE = { 5 }, RE = { 5 }, LH = { -12 }, RH = { -12 }, LK = { -10 }, RK = { -10 } })
local dBounce = M(dFall, { R = { -77, 0, 0, 0, -5.9, -3 } })

Boss.Anims = {
	Idle = { length = 3.2, loop = true, keys = { { 0, S }, { 1.6, M(S, { R = { 0, 0, 0, 0, -0.25, 0 }, W = { -1 }, N = { 1, 6, 0 }, LS = { 0, 0, -9 }, RS = { 0, 0, 9 }, LE = { 14 }, RE = { 14 }, LK = { -8 }, RK = { -8 }, LH = { 8 }, RH = { 8 } }) }, { 3.2, S } } },
	Walk = { length = 1.6, loop = true, keys = { { 0, walkA }, { 0.4, walkB }, { 0.8, walkC }, { 1.2, walkD }, { 1.6, walkA } }, markers = { { 0.05, "Step" }, { 0.85, "Step" } } },
	GroundSlam = { length = 2.4, keys = { { 0, S }, { 0.75, slamUp, "out" }, { 0.9, M(slamUp, { W = { 17 } }) }, { 1.05, slamDown, "in" }, { 1.5, M(slamDown, { R = { 0, 0, 0, 0, -1.6, -1.2 }, LH = { 24 }, RH = { 24 }, LK = { -70 }, RK = { -70 } }) }, { 2.4, S } }, markers = { { 0.6, "SlamCharge" }, { 1.05, "Impact" } } },
	Hit = { length = 0.7, keys = { { 0, S }, { 0.1, hitP, "out" }, { 0.7, S } }, markers = { { 0, "Hit" } } },
	Defeated = { length = 3.2, keys = { { 0, S }, { 0.35, dStag, "out" }, { 1.0, dKneel, "in" }, { 1.4, dKneel2 }, { 2.2, dFall, "in" }, { 2.45, dBounce, "out" }, { 2.8, dFall } }, markers = { { 0, "Hit" }, { 1.0, "Kneel" }, { 2.2, "Fall" }, { 2.4, "Fade" } } },
}

-- ===== sampling =====
local function ease(a, mode)
	if mode == "in" then return a * a * a elseif mode == "out" then return 1 - (1 - a) ^ 3 elseif mode == "lin" then return a end
	return 0.5 - math.cos(a * math.pi) / 2
end
local function val(p, i) return p and p[i] or 0 end
function Boss.Sample(anim, t)
	local keys = anim.keys
	local k1, k2 = keys[1], keys[#keys]
	for i = 1, #keys - 1 do
		if t >= keys[i][1] and t <= keys[i + 1][1] then k1, k2 = keys[i], keys[i + 1]; break end
	end
	local span = k2[1] - k1[1]
	local a = span > 0 and ease(math.clamp((t - k1[1]) / span, 0, 1), k2[3]) or 1
	local out = {}
	for j in pairs(JOINTS) do
		local p1, p2 = k1[2][j], k2[2][j]
		local v = {}
		for i = 1, 6 do v[i] = val(p1, i) + (val(p2, i) - val(p1, i)) * a end
		out[j] = v
	end
	return out
end

-- ===== FX helpers =====
local function fxFolder()
	local f = workspace:FindFirstChild("BossFX")
	if not f then f = Instance.new("Folder"); f.Name = "BossFX"; f.Parent = workspace end
	return f
end
local function fxPart(size, cf, color, shape)
	local p = Instance.new("Part")
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = Enum.Material.Neon; p.Color = color; p.Size = size; p.CFrame = cf
	if shape then p.Shape = shape end
	p.Parent = fxFolder(); return p
end
local function tween(i, t, props, style, dir)
	local tw = TweenService:Create(i, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play(); return tw
end
local function emitter(parent, o)
	local e = Instance.new("ParticleEmitter")
	e.Texture = o.tex or SMOKE; e.Color = ColorSequence.new(o.color or DUST)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.size0 or 1), NumberSequenceKeypoint.new(1, o.size1 or 3) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.t0 or 0.3), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(o.life or 0.6, (o.life or 0.6) * 1.6); e.Speed = NumberRange.new(o.speed or 8, (o.speed or 8) * 1.8)
	e.SpreadAngle = o.spread or Vector2.new(180, 180); e.Acceleration = o.acc or Vector3.new(0, -4, 0)
	e.Rotation = NumberRange.new(0, 360); e.RotSpeed = NumberRange.new(-90, 90); e.Drag = o.drag or 2
	e.LightEmission = o.light or 0; e.Rate = o.rate or 0; e.Enabled = o.rate ~= nil; e.Parent = parent
	return e
end
local function burst(pos, n, o)
	local p = fxPart(Vector3.new(0.1, 0.1, 0.1), CFrame.new(pos), DUST); p.Transparency = 1
	local e = emitter(p, o); e:Emit(n)
	Debris:AddItem(p, 4)
end
local function light(pos, color, brightness, range, t)
	local p = fxPart(Vector3.new(0.1, 0.1, 0.1), CFrame.new(pos), color); p.Transparency = 1
	local l = Instance.new("PointLight"); l.Color = color; l.Brightness = brightness; l.Range = range; l.Parent = p
	tween(l, t, { Brightness = 0 }); Debris:AddItem(p, t + 0.1)
end
local function shake(pos, power, dur)
	if not RunService:IsClient() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local dist = (cam.CFrame.Position - pos).Magnitude
	if dist > 140 then return end
	local amp = power * (1 - dist / 140)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local e = os.clock() - t0
		if e > dur then conn:Disconnect(); return end
		local a = amp * (1 - e / dur)
		cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * a, (math.random() - 0.5) * a, 0)
	end)
end

-- ===== instance =====
function Boss.new(model, opts)
	opts = opts or {}
	local self = setmetatable({ model = model, motors = {}, base = {}, current = nil, fx = opts.fx ~= false, eyes = {} }, Boss)
	for short, name in pairs(JOINTS) do
		local m = model:FindFirstChild(name, true)
		if m and m:IsA("Motor6D") then
			self.motors[short] = m
			self.base[short] = m:GetAttribute("BaseC0") or m.C0
		end
	end
	self.root = model:WaitForChild("HumanoidRootPart", 10) or model.PrimaryPart
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "Eye" then
			local l = d:FindFirstChild("EyeLight") or Instance.new("PointLight")
			l.Name = "EyeLight"; l.Color = GLOW; l.Range = 5; l.Brightness = 1.2; l.Parent = d
			local e = d:FindFirstChild("EyeSparks") or emitter(d, { tex = SPARK, color = GLOW, size0 = 0.35, size1 = 0, t0 = 0.1, life = 0.5, speed = 1.5, spread = Vector2.new(25, 25), acc = Vector3.new(0, 3, 0), light = 0.6, rate = 8, drag = 0 })
			e.Name = "EyeSparks"; e.Enabled = self.fx
			table.insert(self.eyes, { part = d, light = l, sparks = e, color = d.Color })
		end
	end
	self.pose = Boss.Sample(Boss.Anims.Idle, 0)
	self:_apply(self.pose)
	self.conn = RunService.Heartbeat:Connect(function(dt) self:_step(dt) end)
	return self
end

function Boss:_apply(pose)
	for j, m in pairs(self.motors) do
		local v = pose[j]
		local rx = v[1]
		if j == "LA" then rx -= pose.LH[1] + pose.LK[1] elseif j == "RA" then rx -= pose.RH[1] + pose.RK[1] end -- keep feet flat
		m.C0 = self.base[j] * CFrame.new(v[4], v[5], v[6]) * CFrame.Angles(math.rad(rx), math.rad(v[2]), math.rad(v[3]))
	end
end

function Boss:Play(name, onDone, fade)
	local anim = Boss.Anims[name]
	assert(anim, "no boss anim " .. tostring(name))
	self.current = { name = name, anim = anim, t = 0, onDone = onDone, from = self.pose, fade = fade or 0.2, lastT = -1 }
end
function Boss:Stop() self.current = nil end
function Boss:IsPlaying(name) return self.current ~= nil and (name == nil or self.current.name == name) end

function Boss:_step(dt)
	self.clock = (self.clock or 0) + dt
	if not self.dead then
		for _, e in ipairs(self.eyes) do e.light.Brightness = (self.flare or 1.2) + 0.4 * math.sin(self.clock * 3) end
	end
	local c = self.current
	if not c then return end
	local prev = c.t
	c.t += dt
	local anim = c.anim
	-- markers
	if anim.markers then
		for _, mk in ipairs(anim.markers) do
			if (mk[1] > prev or (prev == 0 and mk[1] == 0 and c.lastT < 0)) and mk[1] <= c.t then self:_marker(mk[2]) end
		end
	end
	c.lastT = c.t
	if c.t >= anim.length then
		if anim.loop then
			c.t -= anim.length
			if anim.markers then for _, mk in ipairs(anim.markers) do if mk[1] <= c.t then self:_marker(mk[2]) end end end
		else
			c.t = anim.length
		end
	end
	local pose = Boss.Sample(anim, c.t)
	if c.from and c.t < c.fade and c.fade > 0 then
		local a = ease(c.t / c.fade)
		for j, v in pairs(pose) do
			local f = c.from[j]
			if f then for i = 1, 6 do v[i] = f[i] + (v[i] - f[i]) * a end end
		end
	else
		c.from = nil
	end
	self.pose = pose
	self:_apply(pose)
	if not anim.loop and c.t >= anim.length then
		self.current = nil
		if c.onDone then task.spawn(c.onDone) end
	end
end

function Boss:_marker(name)
	if self.OnMarker then task.spawn(self.OnMarker, name) end
	if self.fx and self["FX_" .. name] then task.spawn(self["FX_" .. name], self) end
end

function Boss:Reset()
	self.dead = false; self.flare = nil
	for _, e in ipairs(self.eyes) do e.part.Color = e.color; e.part.Material = Enum.Material.Neon; e.sparks.Enabled = self.fx end
	self:Play("Idle", nil, 0.5)
end

function Boss:Destroy()
	if self.conn then self.conn:Disconnect() end
	self.current = nil
end

-- ===== FX per marker =====
local function groundY(self, pos)
	local params = RaycastParams.new(); params.FilterDescendantsInstances = { self.model, fxFolder() }; params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), params)
	return hit and hit.Position.Y or (self.root.Position.Y - 9 * self.model:GetScale())
end
local function part(self, bone, name) local b = self.model:FindFirstChild(bone); return b and b:FindFirstChild(name) end
local function scale(self) return self.model:GetScale() end

function Boss.FX_Step(self)
	local a, b = part(self, "LeftLowerLeg", "Foot"), part(self, "RightLowerLeg", "Foot")
	if not a or not b then return end
	local f = a.Position.Y < b.Position.Y and a or b
	local s = scale(self)
	burst(Vector3.new(f.Position.X, groundY(self, f.Position) + 0.3, f.Position.Z), 8, { size0 = 1.2 * s, size1 = 3 * s, speed = 6 * s, life = 0.5, spread = Vector2.new(80, 80), acc = Vector3.new(0, 2, 0) })
	shake(f.Position, 0.25 * s, 0.15)
end

function Boss.FX_SlamCharge(self)
	self.flare = 4
	for _, side in ipairs({ "LeftLowerArm", "RightLowerArm" }) do
		local fist = part(self, side, "Fist")
		if fist then
			local e = emitter(fist, { tex = SPARK, color = LIME, size0 = 0.8, size1 = 0, life = 0.4, speed = 3, light = 0.5, rate = 40, drag = 1, acc = Vector3.new(0, 0, 0) })
			Debris:AddItem(e, 0.5)
		end
	end
	task.delay(0.6, function() self.flare = nil end)
end

function Boss.FX_Impact(self)
	local s = scale(self)
	local l, r = part(self, "LeftLowerArm", "Fist"), part(self, "RightLowerArm", "Fist")
	local c = (l.Position + r.Position) / 2
	local gy = groundY(self, c)
	local pos = Vector3.new(c.X, gy + 0.2, c.Z)
	for i, col in ipairs({ LIME, GLOW }) do
		task.delay((i - 1) * 0.1, function()
			local ring = fxPart(Vector3.new(0.4, 3 * s, 3 * s), CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), col, Enum.PartType.Cylinder)
			ring.Transparency = 0.1
			tween(ring, 0.65, { Size = Vector3.new(0.3, 48 * s, 48 * s), Transparency = 1 })
			Debris:AddItem(ring, 0.7)
		end)
	end
	-- glowing ground cracks
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2 + math.random() * 0.4
		local len = (6 + math.random() * 6) * s
		local cr = fxPart(Vector3.new(0.5 * s, 0.15, len), CFrame.new(pos) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -len / 2), LIME)
		tween(cr, 1.4, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(cr, 1.5)
	end
	-- rocks
	for i = 1, 12 do
		local rock = Instance.new("Part")
		local sz = (0.6 + math.random() * 1.2) * s
		rock.Size = Vector3.new(sz, sz, sz); rock.Color = Color3.fromRGB(100 + math.random(-15, 15), 84, 66)
		rock.Material = Enum.Material.SmoothPlastic; rock.CFrame = CFrame.new(pos + Vector3.new(math.random(-3, 3), 1, math.random(-3, 3)))
		rock.CanQuery = false; rock.CanTouch = false; rock.CollisionGroup = "Default"; rock.Parent = fxFolder()
		local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
		rock.AssemblyLinearVelocity = dir * (12 + math.random() * 14) * s + Vector3.new(0, (22 + math.random() * 18) * math.sqrt(s), 0)
		rock.AssemblyAngularVelocity = Vector3.new(math.random() * 10, math.random() * 10, math.random() * 10)
		Debris:AddItem(rock, 2.2)
	end
	burst(pos + Vector3.new(0, 1, 0), 30, { size0 = 2 * s, size1 = 7 * s, speed = 22 * s, life = 0.8, spread = Vector2.new(70, 70), acc = Vector3.new(0, 3, 0), drag = 4 })
	burst(pos + Vector3.new(0, 1, 0), 25, { tex = SPARK, color = LIME, size0 = 1 * s, size1 = 0, speed = 25 * s, life = 0.6, light = 0.5, spread = Vector2.new(60, 60), acc = Vector3.new(0, -20, 0) })
	light(pos + Vector3.new(0, 3, 0), LIME, 8, 40 * s, 0.6)
	shake(pos, 1.6 * s, 0.45)
end

function Boss.FX_Hit(self)
	local h = Instance.new("Highlight")
	h.FillColor = Color3.new(1, 1, 1); h.FillTransparency = 0.25; h.OutlineTransparency = 1; h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = self.model
	tween(h, 0.3, { FillTransparency = 1 }); Debris:AddItem(h, 0.35)
	local chest = part(self, "UpperTorso", "Chest")
	if chest then burst(chest.Position + self.root.CFrame.LookVector * 3, 10, { color = Color3.fromRGB(110, 160, 50), size0 = 0.8, size1 = 0.4, t0 = 0, speed = 14, life = 0.6, spread = Vector2.new(50, 50), acc = Vector3.new(0, -25, 0) }) end
end

function Boss.FX_Kneel(self)
	local s = scale(self)
	burst(self.root.Position - Vector3.new(0, 8 * s, 0), 20, { size0 = 2 * s, size1 = 6 * s, speed = 12 * s, life = 0.8, spread = Vector2.new(80, 80), acc = Vector3.new(0, 2, 0) })
	shake(self.root.Position, 0.8 * s, 0.25)
end

function Boss.FX_Fall(self)
	local s = scale(self)
	local p = self.root.Position + self.root.CFrame.LookVector * 6 * s - Vector3.new(0, 8 * s, 0)
	burst(p, 40, { size0 = 3 * s, size1 = 9 * s, speed = 18 * s, life = 1.1, spread = Vector2.new(85, 85), acc = Vector3.new(0, 2, 0), drag = 3 })
	burst(p + Vector3.new(0, 2, 0), 30, { color = Color3.fromRGB(110, 160, 50), size0 = 0.7 * s, size1 = 0.4 * s, t0 = 0, speed = 20 * s, life = 1.2, spread = Vector2.new(70, 70), acc = Vector3.new(0, -20, 0) })
	shake(p, 1.4 * s, 0.4)
end

function Boss.FX_Fade(self)
	self.dead = true
	for _, e in ipairs(self.eyes) do
		e.sparks.Enabled = false
		tween(e.light, 1.2, { Brightness = 0 })
		tween(e.part, 1.2, { Color = Color3.fromRGB(40, 45, 30) })
	end
end

return Boss
