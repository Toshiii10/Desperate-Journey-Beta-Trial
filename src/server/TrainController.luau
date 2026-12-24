--!strict
-- Handles train movement, throttle input, fuel consumption, and entering/exiting the train (hidden driver)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local TrainController = {}

local state = {
	speed = 0,
	throttle = 0, -- -1 to 1
	fuel = Config.Train.MaxFuel,
	positionZ = 0,
}

local trainModel: Model? = nil
local basePivot: CFrame = CFrame.new()
local currentDriver: Player? = nil
local savedTransparencies: { [BasePart]: number } = {}

local ENTER_TRAIN_DIST = 25 -- studs

local function setupTrainModel()
	local found = workspace:FindFirstChild("Train") or workspace:FindFirstChild("Subway Train")
	if not found or not found:IsA("Model") then
		warn("[TrainController] Could not find 'Train' or 'Subway Train' model in Workspace")
		return
	end

	trainModel = found
	basePivot = found:GetPivot()

	-- Anchor all parts so PivotTo moves the whole train cleanly without derailing
	for _, desc in ipairs(found:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = true
		end
	end
end

local function setCharacterHidden(character: Model, hidden: boolean)
	if hidden then
		table.clear(savedTransparencies)
		for _, desc in ipairs(character:GetDescendants()) do
			if desc:IsA("BasePart") then
				savedTransparencies[desc] = desc.Transparency
				desc.Transparency = 1
				desc.CanCollide = false
			elseif desc:IsA("Decal") then
				desc.Transparency = 1
			end
		end
	else
		for _, desc in ipairs(character:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.Transparency = savedTransparencies[desc] or 0
				if desc.Name ~= "HumanoidRootPart" then
					desc.CanCollide = true
				end
			elseif desc:IsA("Decal") then
				desc.Transparency = 0
			end
		end
		table.clear(savedTransparencies)
	end
end

local function exitTrain(player: Player, driveStateEvent: RemoteEvent)
	if currentDriver ~= player then
		return
	end
	currentDriver = nil

	local character = player.Character
	if character then
		setCharacterHidden(character, false)
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if root and trainModel then
			root.Anchored = false
			-- Place the player safely beside the train
			root.CFrame = trainModel:GetPivot() * CFrame.new(10, 2, 0)
		end
		if humanoid then
			humanoid.PlatformStand = false
			humanoid.WalkSpeed = 16
			humanoid.JumpPower = 50
			humanoid.AutoRotate = true
		end
	end

	driveStateEvent:FireClient(player, false)
end

local function enterTrain(player: Player, driveStateEvent: RemoteEvent)
	if currentDriver ~= nil or not trainModel then
		return
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not humanoid or humanoid.Health <= 0 then
		return
	end

	-- Must be close enough to the train to board
	local dist = (root.Position - trainModel:GetPivot().Position).Magnitude
	if dist > ENTER_TRAIN_DIST then
		return
	end

	currentDriver = player
	humanoid.PlatformStand = true
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.AutoRotate = false
	root.Anchored = true
	root.CFrame = trainModel:GetPivot()
	setCharacterHidden(character, true)

	driveStateEvent:FireClient(player, true)
end

function TrainController.GetState()
	return state
end

function TrainController.Refuel(amount: number)
	state.fuel = math.clamp(state.fuel + amount, 0, Config.Train.MaxFuel)
end

function TrainController.Start()
	setupTrainModel()

	local setThrottleEvent = Remotes.GetEvent("SetThrottle")
	local toggleDriveEvent = Remotes.GetEvent("ToggleDrive")
	local driveStateEvent = Remotes.GetEvent("DriveStateUpdate")
	local stateUpdateEvent = Remotes.GetEvent("TrainStateUpdate")

	setThrottleEvent.OnServerEvent:Connect(function(player: Player, throttle: number)
		-- Only the current driver can change throttle
		if currentDriver ~= player then
			return
		end
		if typeof(throttle) == "number" then
			state.throttle = math.clamp(throttle, -1, 1)
		end
	end)

	toggleDriveEvent.OnServerEvent:Connect(function(player: Player)
		if currentDriver == player then
			exitTrain(player, driveStateEvent)
		else
			enterTrain(player, driveStateEvent)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		if currentDriver == player then
			currentDriver = nil
		end
	end)

	local broadcastAccumulator = 0

	RunService.Heartbeat:Connect(function(dt: number)
		-- Fuel consumption
		if state.fuel > 0 then
			local burn = Config.Train.IdleFuelBurn + math.abs(state.throttle) * Config.Train.ThrottleFuelBurn
			state.fuel = math.max(0, state.fuel - burn * dt)
		else
			state.throttle = 0
		end

		-- Speed update
		local targetSpeed = if state.throttle >= 0
			then state.throttle * Config.Train.MaxSpeed
			else state.throttle * math.abs(Config.Train.MinSpeed)

		local rate = if math.abs(targetSpeed) > math.abs(state.speed)
			then Config.Train.Acceleration
			else Config.Train.Braking

		if state.speed < targetSpeed then
			state.speed = math.min(targetSpeed, state.speed + rate * dt)
		elseif state.speed > targetSpeed then
			state.speed = math.max(targetSpeed, state.speed - rate * dt)
		end

		state.positionZ += state.speed * dt
		state.positionZ = math.clamp(state.positionZ, 0, Config.World.MaxTrackLength)
		if state.positionZ == 0 or state.positionZ == Config.World.MaxTrackLength then
			state.speed = 0
		end

		-- Move the 3D train model forward in WORLD +Z (matching WorldGenerator)
		if trainModel then
			local newPivot = CFrame.new(0, 0, state.positionZ) * basePivot
			trainModel:PivotTo(newPivot)

			-- Keep the hidden driver's root inside the train so their camera follows it
			if currentDriver and currentDriver.Character then
				local root = currentDriver.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					root.CFrame = newPivot
				end
			end
		end

		-- Broadcast state at ~10 Hz
		broadcastAccumulator += dt
		if broadcastAccumulator >= 0.1 then
			broadcastAccumulator = 0
			stateUpdateEvent:FireAllClients({
				speed = state.speed,
				fuel = state.fuel,
				throttle = state.throttle,
			})
		end
	end)
end

return TrainController
