local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ActionConfig = require(ReplicatedStorage.Shared.ActionConfig)

local ClassesFolder = script.Classes
local ActionManager = {}

local _playerActions = {}
local _classRegistry = {}

local function _loadClassRegistry()
	for _, moduleScript in ipairs(ClassesFolder:GetChildren()) do
		if moduleScript:IsA("ModuleScript") then
			local success, actionClass = pcall(require, moduleScript)
			if success then
				_classRegistry[moduleScript.Name] = actionClass
			end
		end
	end
end

local function _createActionInstance(actionId)
	local actionClass = _classRegistry[actionId .. "Action"]
	if not actionClass then return nil end
	return actionClass.new(ActionConfig.Actions[actionId])
end

function ActionManager.AssignActions(player, actionIds)
	if _playerActions[player] then
		ActionManager.RemoveActions(player)
	end

	local actions = {}
	for _, actionId in ipairs(actionIds) do
		local instance = _createActionInstance(actionId)
		if instance then
			instance:SetOwner(player)
			actions[actionId] = instance
		end
	end

	_playerActions[player] = actions
end

function ActionManager.RemoveActions(player)
	local actions = _playerActions[player]
	if not actions then return end

	for _, instance in pairs(actions) do
		instance:Destroy()
	end
	_playerActions[player] = nil
end

function ActionManager.HandleActionRequest(player, actionId, payload)
	local actions = _playerActions[player]
	if not actions then return false end

	local actionInstance = actions[actionId]
	if not actionInstance then return false end

	if _G.WeaponService then
		_G.WeaponService.CancelPlayerReload(player)
	end

	return actionInstance:Execute(payload)
end

function ActionManager.Init()
	_loadClassRegistry()
end

return ActionManager