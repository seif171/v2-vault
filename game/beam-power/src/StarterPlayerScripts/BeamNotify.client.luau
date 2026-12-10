-- Shows server messages (Notify remote) as one line of text near the top of the screen,
-- e.g. "Smashed 19 walls! +639 Wins." Replace with a Folk Stud UI toast later if wanted.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:WaitForChild("BeamShared"):WaitForChild("Remotes")
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "BeamNotify"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local message = Instance.new("TextLabel")
message.AnchorPoint = Vector2.new(0.5, 0)
message.Position = UDim2.new(0.5, 0, 0, 120)
message.Size = UDim2.new(0.6, 0, 0, 26)
message.BackgroundTransparency = 1
message.Font = Enum.Font.FredokaOne
message.TextScaled = true
message.TextColor3 = Color3.fromHex("ffe46b")
message.TextStrokeTransparency = 0
message.Text = ""
message.Parent = gui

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
