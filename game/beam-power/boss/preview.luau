-- Preview: cycles the Grasslands Guardian's animations in Play. Delete this model any time.
local Boss = require(game:GetService("ReplicatedStorage"):WaitForChild("BeamBossAnimator"))
local model = script.Parent
model:WaitForChild("HumanoidRootPart"); model:WaitForChild("RightFoot"); task.wait(1)
local b = Boss.new(model)
local head = model:WaitForChild("Head"):WaitForChild("Main")
local gui = Instance.new("BillboardGui")
gui.Size = UDim2.fromOffset(240, 50); gui.StudsOffset = Vector3.new(0, 11, 0); gui.AlwaysOnTop = true; gui.Adornee = head
local label = Instance.new("TextLabel")
label.Size = UDim2.fromScale(1, 1); label.BackgroundTransparency = 1; label.Font = Enum.Font.FredokaOne; label.TextScaled = true
label.TextColor3 = Color3.fromRGB(200, 255, 100); label.TextStrokeTransparency = 0; label.Parent = gui
gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local seq = { { "Idle", 4 }, { "Walk", 4.8 }, { "GroundSlam", 3 }, { "Idle", 2 }, { "GroundSlam", 3 }, { "Hit", 1 }, { "Hit", 1.2 }, { "Defeated", 5 } }
while true do
	for _, s in ipairs(seq) do
		label.Text = s[1]
		b:Play(s[1])
		task.wait(s[2])
	end
	b:Reset()
end
