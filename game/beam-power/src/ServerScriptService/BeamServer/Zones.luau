-- Finds the map pieces the game logic needs (training pads, Fire Pad, rebirth altar)
-- and answers "is this player standing on X?" with a simple box check (more reliable than Touched).

local Workspace = game:GetService("Workspace")

local map = Workspace:WaitForChild("BeamMap")

local Zones = {}

Zones.Map = map
Zones.Pads = {} :: { [number]: BasePart } -- platform id -> pad part
Zones.FirePad = map:WaitForChild("FirePad") :: BasePart
Zones.RebirthAltar = map:WaitForChild("RebirthAltar") :: BasePart
Zones.WorldsPortal = map:WaitForChild("WorldsPortalZone") :: BasePart

for _, item in map:WaitForChild("Training"):GetChildren() do
	local pad = item:FindFirstChild("Pad")
	local id = pad and pad:GetAttribute("PlatformId")
	if pad and pad:IsA("BasePart") and type(id) == "number" then
		Zones.Pads[id] = pad
	end
end

-- true when `position` is above `part`'s top face (within `height` studs)
local function standingOn(part: BasePart, position: Vector3, height: number): boolean
	local rel = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2
	return math.abs(rel.X) <= half.X and math.abs(rel.Z) <= half.Z and rel.Y >= 0 and rel.Y <= half.Y + height
end

function Zones.rootPosition(player: Player): Vector3?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root.Position
end

function Zones.platformAt(position: Vector3): number?
	for id, pad in Zones.Pads do
		if standingOn(pad, position, 8) then
			return id
		end
	end
	return nil
end

function Zones.onFirePad(position: Vector3): boolean
	return standingOn(Zones.FirePad, position, 8)
end

-- true when `position` is anywhere inside `part`'s box
function Zones.inside(part: BasePart, position: Vector3): boolean
	local rel = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2
	return math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z
end

function Zones.near(part: BasePart, position: Vector3, distance: number): boolean
	return (part.Position - position).Magnitude <= distance
end

return Zones
