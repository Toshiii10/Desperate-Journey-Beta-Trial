--!strict
-- Shared configuration for train physics, fuel, world generation, and radiation/anomalies

local Config = {}

Config.Train = {
	MaxSpeed = 150,            -- studs per second
	MinSpeed = -50,           -- reverse speed
	Acceleration = 15,        -- studs/s^2 at full throttle
	Braking = 25,             -- studs/s^2 when decelerating
	MaxFuel = 100,
	IdleFuelBurn = 0.03,      -- fuel/sec while idling
	ThrottleFuelBurn = 0.4,   -- additional fuel/sec at 100% throttle
}

Config.World = {
	ChunkLength = 120,
	ChunksAhead = 6,
	ChunksBehind = 2,
	MaxTrackLength = 80000, -- stop spawning tracks after 80,000 studs
}

Config.Hazards = {
	MaxRadiation = 100,
	RadiationDamagePerSec = 5,   -- HP/sec at max radiation
	AnomalyRadius = 18,          -- studs
	AnomalyDamage = 35,
	GeigerMaxClickRate = 20,     -- clicks/sec at max radiation
}

return Config
