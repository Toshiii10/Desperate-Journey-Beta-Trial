--!strict
-- Manages radiation zones and S.T.A.L.K.E.R.-style anomalies

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local HazardManager = {}

type RadiationZone = {
	position: Vector3,
	radius: number,
	intensity: number, -- 0 to MaxRadiation
}

local radiationZones: { RadiationZone } = {}

function HazardManager.AddRadiationZone(position: Vector3, radius: number, intensity: number)
	table.insert(radiationZones, {
		position = position,
		radius = radius,
		intensity = math.clamp(intensity, 0, Config.Hazards.MaxRadiation),
	})
end

local function getRadiationAt(position: Vector3): number
	local total = 0
	for _, zone in ipairs(radiationZones) do
		local dist = (position - zone.position).Magnitude
		if dist < zone.radius then
			local falloff = 1 - (dist / zone.radius)
			total += zone.intensity * falloff
		end
	end
	return math.clamp(total, 0, Config.Hazards.MaxRadiation)
end

function HazardManager.Start()
	local radiationEvent = Remotes.GetEvent("RadiationUpdate")
	local accumulator = 0

	RunService.Heartbeat:Connect(function(dt: number)
		accumulator += dt
		if accumulator < 0.25 then
			return
		end
		local step = accumulator
		accumulator = 0

		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")

			if root and humanoid and humanoid.Health > 0 then
				local rad = getRadiationAt(root.Position)
				radiationEvent:FireClient(player, rad)

				if rad > 0 then
					local ratio = rad / Config.Hazards.MaxRadiation
					humanoid:TakeDamage(Config.Hazards.RadiationDamagePerSec * ratio * step)
				end
			end
		end
	end)
end

return HazardManager
