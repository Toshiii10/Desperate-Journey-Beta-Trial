--!strict
-- Plays Geiger counter clicks with frequency scaled by radiation level

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local GeigerAudio = {}

local currentRadiation = 0

function GeigerAudio.Start()
	local clickSound = Instance.new("Sound")
	clickSound.Name = "GeigerClick"
	clickSound.SoundId = "" -- Replace with your Geiger click SoundId (e.g. "rbxassetid://123456789")
	clickSound.Volume = 0.5
	clickSound.Parent = SoundService

	Remotes.GetEvent("RadiationUpdate").OnClientEvent:Connect(function(rad: number)
		currentRadiation = rad
	end)

	local timeSinceClick = 0

	RunService.RenderStepped:Connect(function(dt: number)
		if currentRadiation <= 0 then
			return
		end

		local ratio = math.clamp(currentRadiation / Config.Hazards.MaxRadiation, 0, 1)
		local clicksPerSec = math.max(0.5, ratio * Config.Hazards.GeigerMaxClickRate)
		local interval = 1 / clicksPerSec

		timeSinceClick += dt
		if timeSinceClick >= interval then
			timeSinceClick = 0
			if clickSound.SoundId ~= "" then
				clickSound:Play()
			end
		end
	end)
end

return GeigerAudio
