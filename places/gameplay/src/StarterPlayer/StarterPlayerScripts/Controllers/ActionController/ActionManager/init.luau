local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ActionConfig = require(ReplicatedStorage.Shared.ActionConfig)

local ClassesFolder = script.Classes
local ActionManager = {}

local _classRegistry = {}
local _clientActions = {}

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

local function _getOrCreateAction(actionId)
	if _clientActions[actionId] then return _clientActions[actionId] end
	local actionClass = _classRegistry[actionId .. "Action"]
	if not actionClass then return nil end

	local config = ActionConfig.Actions[actionId]
	if not config then return nil end

	local instance = actionClass.new(config)
	_clientActions[actionId] = instance
	return instance
end

function ActionManager.ExecuteAction(actionId, character, payload)
	local actionInstance = _getOrCreateAction(actionId)
	if not actionInstance then return false end

	if _G.WeaponController then
		_G.WeaponController.CancelReload()
	end

	return actionInstance:Predict(character, payload)
end

function ActionManager.PlayReplicatedAction(caster, actionId, payload)
	local actionClass = _classRegistry[actionId .. "Action"]
	if actionClass and actionClass.PlayVisuals then
		local config = ActionConfig.Actions[actionId]
		actionClass.PlayVisuals(caster, payload, config)
	end
end

function ActionManager.Init()
	_loadClassRegistry()
end

return ActionManager