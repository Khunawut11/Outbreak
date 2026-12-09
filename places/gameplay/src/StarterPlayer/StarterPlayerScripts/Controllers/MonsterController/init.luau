local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local MonsterManager = require(script.MonsterManager)
local GoreUtil = require(ReplicatedStorage.Util.GoreUtil)

local MonsterController = {}

local _monsterRemote = nil
local _localPlayer = Players.LocalPlayer
local _gameContainer = workspace:WaitForChild("Game", 10)

local function _onClientEvent(action, payload)
	if typeof(action) ~= "string" then return end

	if typeof(payload) ~= "table" or not payload.model then return end

	local monster = MonsterManager.GetMonster(payload.model)
	if not monster then return end

	local method = monster[action] or monster["On" .. action]
	if type(method) == "function" then
		method(monster, payload)
	end
end

function MonsterController.GetActiveMonsters()
	return MonsterManager.GetActiveMonsters()
end

function MonsterController.TriggerHit(model, hitPart)
	local monster = MonsterManager.GetMonster(model)
	if monster and monster.OnHit then
		monster:OnHit(hitPart)
	end
end

function MonsterController.Init()
	_G.MonsterController = MonsterController

	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)
	if remotesFolder then
		_monsterRemote = remotesFolder:WaitForChild("MonsterRemote", 5)
		if _monsterRemote then
			_monsterRemote.OnClientEvent:Connect(_onClientEvent)
		end
	end

	if _gameContainer then
		_gameContainer:GetAttributeChangedSignal("IsPaused"):Connect(function()
			if _gameContainer:GetAttribute("IsPaused") then
				MonsterManager.PauseAll()
			else
				MonsterManager.ResumeAll()
			end
		end)

		_gameContainer:GetAttributeChangedSignal("IsSlowMotion"):Connect(function()
			if _gameContainer:GetAttribute("IsSlowMotion") then
				MonsterManager.SlowAll(0.1)
			else
				if not _gameContainer:GetAttribute("IsPaused") then
					MonsterManager.ResumeAll()
				end
			end
		end)
	end

	GoreUtil.Init()
	MonsterManager.Init()
end

return MonsterController