local ClassesFolder = script.Classes
local MonsterManager = {}
MonsterManager.OnMonsterDied = nil

local _classRegistry  = {}
local _activeMonsters = {}
local _monsterList    = {}

local function _loadClassRegistry()
	for _, ms in ipairs(ClassesFolder:GetChildren()) do
		if ms:IsA("ModuleScript") then
			local ok, cls = pcall(require, ms)
			if ok then _classRegistry[ms.Name] = cls end
		end
	end
end

local function _removeFromList(instance)
	for i = #_monsterList, 1, -1 do
		if _monsterList[i] == instance then
			_monsterList[i] = _monsterList[#_monsterList]
			_monsterList[#_monsterList] = nil
			return
		end
	end
end

function MonsterManager.SpawnMonster(monsterId, position, difficultyLevel)
	local cls = _classRegistry[monsterId]
	if not cls then return nil end

	local instance = cls.new(position, difficultyLevel or 0)
	if instance and instance.model then
		_activeMonsters[instance.model] = instance
		table.insert(_monsterList, instance)

		instance.onDiedCallback = function(player, expAmount)
			if MonsterManager.OnMonsterDied then
				MonsterManager.OnMonsterDied(player, expAmount)
			end
		end

		instance.model.Destroying:Connect(function()
			_removeFromList(instance)
			_activeMonsters[instance.model] = nil
		end)
	end

	return instance
end

function MonsterManager.GetMonster(model)
	return _activeMonsters[model]
end

function MonsterManager.GetMonsterCount()
	return #_monsterList
end

function MonsterManager.PauseAllMonsters()
	for _, instance in ipairs(_monsterList) do
		if instance.humanoid then
			instance.humanoid.WalkSpeed = 0
		end
		local pp = instance.model and instance.model.PrimaryPart
		if pp then
			pp.AssemblyLinearVelocity  = Vector3.zero
			pp.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

function MonsterManager.SlowAllMonsters(mult)
	mult = mult or 0.1
	for _, instance in ipairs(_monsterList) do
		if instance.humanoid then
			instance.humanoid.WalkSpeed = (instance.walkSpeed or 12) * mult
		end
	end
end

function MonsterManager.ResumeAllMonsters()
	for _, instance in ipairs(_monsterList) do
		if instance.humanoid then
			instance.humanoid.WalkSpeed = instance.walkSpeed or 12
		end
	end
end

function MonsterManager.ClearAllMonsters()
	local snapshot = {table.unpack(_monsterList)}
	for _, instance in ipairs(snapshot) do
		if instance and instance.Destroy then
			instance:Destroy()
		end
	end
	table.clear(_monsterList)
	table.clear(_activeMonsters)
end

function MonsterManager.Init()
	_loadClassRegistry()
end

return MonsterManager