--!strict
-- Spawns track chunks, ruins, and loot ahead of the train

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local TrainController = require(script.Parent:WaitForChild("TrainController"))

local WorldGenerator = {}

local chunksFolder: Folder
local activeChunks: { [number]: Model } = {}
local trackTemplate: Model? = nil
local chunkLength: number = Config.World.ChunkLength
local basePivot: CFrame = CFrame.new(0, 0.5, 0)

local function spawnChunk(chunkIndex: number)
	if activeChunks[chunkIndex] then
		return
	end

	local model: Model
	if trackTemplate then
		model = trackTemplate:Clone()
		model.Name = "Chunk_" .. tostring(chunkIndex)
		-- Place each cloned TrackChunk end-to-end in WORLD +Z (matching TrainController)
		model:PivotTo(CFrame.new(0, 0, chunkIndex * chunkLength) * basePivot)
	else
		-- Fallback placeholder if ReplicatedStorage.TrackChunk is not added yet
		model = Instance.new("Model")
		model.Name = "Chunk_" .. tostring(chunkIndex)

		local track = Instance.new("Part")
		track.Name = "Track"
		track.Anchored = true
		track.Size = Vector3.new(16, 1, chunkLength)
		track.Position = Vector3.new(0, 0.5, chunkIndex * chunkLength)
		track.Color = Color3.fromRGB(90, 90, 95)
		track.Material = Enum.Material.Metal
		track.Parent = model
	end

	model.Parent = chunksFolder
	activeChunks[chunkIndex] = model
end

local function despawnChunk(chunkIndex: number)
	local model = activeChunks[chunkIndex]
	if model then
		model:Destroy()
		activeChunks[chunkIndex] = nil
	end
end

function WorldGenerator.Start()
	chunksFolder = Instance.new("Folder")
	chunksFolder.Name = "WorldChunks"
	chunksFolder.Parent = workspace

	-- Look for your custom TrackChunk model in ReplicatedStorage
	local found = ReplicatedStorage:FindFirstChild("TrackChunk")
	if found and found:IsA("Model") then
		trackTemplate = found
		chunkLength = found:GetExtentsSize().Z
		basePivot = found:GetPivot()
	end

	RunService.Heartbeat:Connect(function()
		local trainState = TrainController.GetState()
		local currentChunk = math.floor(trainState.positionZ / chunkLength)

		local maxChunkIndex = math.floor(Config.World.MaxTrackLength / chunkLength)
		local minChunk = math.max(0, currentChunk - Config.World.ChunksBehind)
		local maxChunk = math.min(maxChunkIndex, currentChunk + Config.World.ChunksAhead)

		for i = minChunk, maxChunk do
			spawnChunk(i)
		end

		for chunkIndex in pairs(activeChunks) do
			if chunkIndex < minChunk or chunkIndex > maxChunk then
				despawnChunk(chunkIndex)
			end
		end
	end)
end

return WorldGenerator