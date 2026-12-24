--!strict
-- Speedometer, fuel gauge, and Geiger counter HUD

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local TrainHUD = {}

function TrainHUD.Start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "TrainHUD"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.Name = "StatsPanel"
	panel.Size = UDim2.fromOffset(220, 100)
	panel.Position = UDim2.new(0, 20, 1, -120)
	panel.BackgroundColor3 = Color3.fromRGB(20, 22, 25)
	panel.BackgroundTransparency = 0.25
	panel.Parent = screenGui

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.Parent = panel

	local function makeLabel(text: string): TextLabel
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -16, 0, 28)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.fromRGB(235, 235, 235)
		label.Font = Enum.Font.Code
		label.TextSize = 18
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = text
		label.Parent = panel
		return label
	end

	local speedLabel = makeLabel("Speed: 0")
	local fuelLabel = makeLabel("Fuel: 100%")
	local radLabel = makeLabel("Rad: 0.0")

	Remotes.GetEvent("TrainStateUpdate").OnClientEvent:Connect(function(data)
		speedLabel.Text = string.format("Speed: %.1f", data.speed)
		fuelLabel.Text = string.format("Fuel: %.0f%%", data.fuel)
	end)

	Remotes.GetEvent("RadiationUpdate").OnClientEvent:Connect(function(rad: number)
		radLabel.Text = string.format("Rad: %.1f", rad)
	end)
end

return TrainHUD
