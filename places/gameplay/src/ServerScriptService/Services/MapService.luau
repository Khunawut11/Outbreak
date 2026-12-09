local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapService = {}

local _activeMap = nil
local _playerSpawns = {}
local _monsterSpawns = {}

function MapService.LoadMap(mapName)
	MapService.UnloadMap()

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local mapsFolder = assets and assets:FindFirstChild("Maps")
	local mapTemplate = mapsFolder and mapsFolder:FindFirstChild(mapName)

	if not mapTemplate then return false end

	_activeMap = mapTemplate:Clone()
	_activeMap.Name = "ActiveMap"
	_activeMap.Parent = workspace

	local spawnFolder = _activeMap:FindFirstChild("Spawnpoints")
	if spawnFolder then
		for _, part in ipairs(spawnFolder:GetChildren()) do
			if part:IsA("BasePart") then
				table.insert(_playerSpawns, part.Position)
				part.Transparency = 1
				part.CanCollide = false
			end
		end
	end

	local monsterSpawnFolder = _activeMap:FindFirstChild("MonsterSpawnpoints")
	if monsterSpawnFolder then
		for _, part in ipairs(monsterSpawnFolder:GetChildren()) do
			if part:IsA("BasePart") then
				table.insert(_monsterSpawns, part.Position)
				part.Transparency = 1
				part.CanCollide = false
			end
		end
	end

	if #_playerSpawns == 0 then
		table.insert(_playerSpawns, Vector3.new(0, 5, 0))
	end
	if #_monsterSpawns == 0 then
		table.insert(_monsterSpawns, Vector3.new(0, 5, 0))
	end

	return true
end

function MapService.GetRandomPlayerSpawn()
	if #_playerSpawns == 0 then return Vector3.new(0, 5, 0) end
	return _playerSpawns[math.random(1, #_playerSpawns)]
end

function MapService.GetRandomMonsterSpawn()
	if #_monsterSpawns == 0 then return Vector3.new(0, 5, 0) end
	return _monsterSpawns[math.random(1, #_monsterSpawns)]
end

function MapService.UnloadMap()
	if _activeMap then
		_activeMap:Destroy()
		_activeMap = nil
	end
	table.clear(_playerSpawns)
	table.clear(_monsterSpawns)
end

function MapService.Init()
	_G.MapService = MapService
end

return MapService