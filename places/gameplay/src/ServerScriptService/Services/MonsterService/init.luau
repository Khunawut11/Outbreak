local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MonsterManager = require(script.MonsterManager)

local MonsterService = {}

local _monsterRemote = nil

function MonsterService.SpawnMonster(monsterId, position, difficultyLevel)
	return MonsterManager.SpawnMonster(monsterId, position, difficultyLevel)
end

function MonsterService.GetMonster(model)
	return MonsterManager.GetMonster(model)
end

function MonsterService.GetMonsterCount()
	return MonsterManager.GetMonsterCount()
end

function MonsterService.PauseAllMonsters()
	MonsterManager.PauseAllMonsters()
end

function MonsterService.SlowAllMonsters(speedMultiplier)
	MonsterManager.SlowAllMonsters(speedMultiplier)
end

function MonsterService.ResumeAllMonsters()
	MonsterManager.ResumeAllMonsters()
end

function MonsterService.ClearAllMonsters()
	MonsterManager.ClearAllMonsters()
end

function MonsterService.Init()
	_G.MonsterService = MonsterService

	MonsterManager.OnMonsterDied = function(player, expAmount)
		if _G.LevelService then _G.LevelService.AddExp(expAmount) end
		if _G.GameLoopService then _G.GameLoopService.AddKill(player) end
		if _G.ComboService then _G.ComboService.AddCombo(player) end
	end

	MonsterManager.Init()
end

return MonsterService