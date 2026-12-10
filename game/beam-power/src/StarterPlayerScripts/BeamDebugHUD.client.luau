-- TEMPORARY test HUD: plain text at the top of the screen with Power, Wins, Rebirths, gain and messages.
-- Delete this script once the real Folk Stud UI HUD is in. It makes its own ScreenGui named "BeamDebugHUD".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage:WaitForChild("BeamShared"):WaitForChild("Format"))
local remotes = ReplicatedStorage.BeamShared:WaitForChild("Remotes")
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "BeamDebugHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function text(y: number, size: number): TextLabel
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.new(0.5, 0, 0, y)
	t.Size = UDim2.new(0.6, 0, 0, size)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.Text = ""
	t.Parent = gui
	return t
end

local statsLine = text(8, 28)
local infoLine = text(38, 20)
local message = text(64, 24)
message.TextColor3 = Color3.fromHex("ffe46b")

local stats = player:WaitForChild("leaderstats")
local power = stats:WaitForChild("Power") :: NumberValue
local wins = stats:WaitForChild("Wins") :: NumberValue
local rebirths = stats:WaitForChild("Rebirths") :: NumberValue

local function refresh()
	statsLine.Text = ("Power %s   Wins %s   Rebirths %d"):format(Format.short(power.Value), Format.short(wins.Value), rebirths.Value)
	local pps = player:GetAttribute("PowerPerSecond") or 0
	local cost = player:GetAttribute("RebirthCost") or 0
	local info
	if player:GetAttribute("AtMaxPower") then
		info = "MAX! Rebirth to grow stronger"
	elseif pps > 0 then
		info = ("Training: +%s/s"):format(Format.short(pps))
	else
		info = "Stand on a training platform to grow your power"
	end
	infoLine.Text = ("%s   ·   Rebirth at %s"):format(info, Format.short(cost))
end

for _, v in { power, wins, rebirths } do
	v.Changed:Connect(refresh)
end
player.AttributeChanged:Connect(refresh)
refresh()

local token = 0
remotes:WaitForChild("Notify").OnClientEvent:Connect(function(msg)
	if type(msg) ~= "string" then
		return
	end
	token += 1
	local mine = token
	message.Text = msg
	task.delay(4, function()
		if token == mine then
			message.Text = ""
		end
	end)
end)
