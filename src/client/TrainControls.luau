--!strict
-- Keyboard controls for entering/exiting and driving the train

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local TrainControls = {}

local isDriving = false
local throttle = 0
local THROTTLE_STEP = 0.25

function TrainControls.Start()
	local setThrottleEvent = Remotes.GetEvent("SetThrottle")
	local toggleDriveEvent = Remotes.GetEvent("ToggleDrive")
	local driveStateEvent = Remotes.GetEvent("DriveStateUpdate")

	driveStateEvent.OnClientEvent:Connect(function(driving: boolean)
		isDriving = driving
		if not driving then
			throttle = 0
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end

		-- Press E near the train to enter/exit
		if input.KeyCode == Enum.KeyCode.E then
			toggleDriveEvent:FireServer()
			return
		end

		if not isDriving then
			return
		end

		if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.Up then
			throttle = math.clamp(throttle + THROTTLE_STEP, -1, 1)
			setThrottleEvent:FireServer(throttle)
		elseif input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.Down then
			throttle = math.clamp(throttle - THROTTLE_STEP, -1, 1)
			setThrottleEvent:FireServer(throttle)
		elseif input.KeyCode == Enum.KeyCode.X then
			throttle = 0
			setThrottleEvent:FireServer(throttle)
		end
	end)
end

return TrainControls
