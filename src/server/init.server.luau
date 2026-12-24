--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

Remotes.Init()

local TrainController = require(script:WaitForChild("TrainController"))
local WorldGenerator = require(script:WaitForChild("WorldGenerator"))
local HazardManager = require(script:WaitForChild("HazardManager"))

TrainController.Start()
WorldGenerator.Start()
HazardManager.Start()
