--!strict
-- Centralized RemoteEvent / RemoteFunction setup

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"

local REMOTE_EVENTS = {
	"SetThrottle",      -- Client -> Server: number (-1 to 1)
	"ToggleDoors",      -- Client -> Server: no args
	"ToggleDrive",      -- Client -> Server: enter/exit train
	"DriveStateUpdate", -- Server -> Client: boolean (isDriving)
	"TrainStateUpdate", -- Server -> Client: { speed, fuel, throttle }
	"RadiationUpdate",  -- Server -> Client: number (0 to MaxRadiation)
}

local Remotes = {}

local function getOrCreateFolder(): Folder
	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end

	if RunService:IsServer() then
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
		return folder
	else
		return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
	end
end

function Remotes.Init()
	local folder = getOrCreateFolder()

	if RunService:IsServer() then
		for _, name in ipairs(REMOTE_EVENTS) do
			if not folder:FindFirstChild(name) then
				local event = Instance.new("RemoteEvent")
				event.Name = name
				event.Parent = folder
			end
		end
	end
end

function Remotes.GetEvent(name: string): RemoteEvent
	local folder = getOrCreateFolder()
	return folder:WaitForChild(name) :: RemoteEvent
end

return Remotes
