local ClassesFolder = script.Classes

local MonsterManager = {}

local classRegistry = {}
local activeMonsters = {}

local function _loadClassRegistry()
	for _, moduleScript in ipairs(ClassesFolder:GetChildren()) do
		if moduleScript:IsA("ModuleScript") then
			local success, monsterClass = pcall(require, moduleScript)
			if success then
				classRegistry[moduleScript.Name] = monsterClass
			end
		end
	end
end

local function _onMonsterRemoved(model)
	local instance = activeMonsters[model]
	if instance then
		for part, token in pairs(instance._hitRestoreTokens or {}) do
			task.cancel(token)
			if part and part.Parent and instance._partOriginalColors and instance._partOriginalColors[part] then
				part.Color = instance._partOriginalColors[part]
			end
		end
		activeMonsters[model] = nil
		instance:Destroy()
	end
end

local function _onMonsterAdded(model)
	if activeMonsters[model] then return end

	local monsterId = model.Name
	local monsterClass = classRegistry[monsterId]

	if monsterClass then
		local instance = monsterClass.new(model)
		activeMonsters[model] = instance

		model.Destroying:Connect(function()
			_onMonsterRemoved(model)
		end)
	end
end

function MonsterManager.GetActiveMonsters()
	local list = {}
	for model, instance in pairs(activeMonsters) do
		if model and model.Parent then
			table.insert(list, { model = model, instance = instance })
		end
	end
	return list
end

function MonsterManager.GetMonster(model)
	return activeMonsters[model]
end

function MonsterManager.PauseAll()
	for _, monster in pairs(activeMonsters) do
		if monster.PauseAnimations then
			monster:PauseAnimations()
		end
	end
end

function MonsterManager.SlowAll(mult)
	mult = mult or 0.1
	for _, monster in pairs(activeMonsters) do
		if monster.SlowAnimations then
			monster:SlowAnimations(mult)
		end
	end
end

function MonsterManager.ResumeAll()
	for _, monster in pairs(activeMonsters) do
		if monster.ResumeAnimations then
			monster:ResumeAnimations()
		end
	end
end

function MonsterManager.Init()
	_loadClassRegistry()

	task.spawn(function()
		local activeMonstersFolder = workspace:WaitForChild("ActiveMonsters")

		for _, model in ipairs(activeMonstersFolder:GetChildren()) do
			_onMonsterAdded(model)
		end

		activeMonstersFolder.ChildAdded:Connect(_onMonsterAdded)
		activeMonstersFolder.ChildRemoved:Connect(_onMonsterRemoved)
	end)
end

return MonsterManager