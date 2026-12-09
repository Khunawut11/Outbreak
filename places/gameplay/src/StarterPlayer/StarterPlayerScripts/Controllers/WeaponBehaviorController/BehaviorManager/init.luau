local ClassesFolder = script.Classes

local BehaviorManager = {}

local _behaviorRegistry = {}
local _keys = {}

local function _loadAllBehaviors()
	for _, module in ipairs(ClassesFolder:GetChildren()) do
		if module:IsA("ModuleScript") then
			local success, result = pcall(require, module)
			if success and result.BehaviorKey then
				_behaviorRegistry[result.BehaviorKey] = result
				_keys[result.BehaviorKey] = true
			end
		end
	end
end

function BehaviorManager.Init()
	_loadAllBehaviors()
end

function BehaviorManager.CreateBehavior(key, weapon, modifiers)
	local behaviorClass = _behaviorRegistry[key]
	if behaviorClass then
		return behaviorClass.new(weapon, modifiers)
	end
	return nil
end

function BehaviorManager.IsBehaviorKey(key)
	return _keys[key] == true
end

return BehaviorManager