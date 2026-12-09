local BehaviorManager = require(script.BehaviorManager)

local WeaponBehaviorController = {}

function WeaponBehaviorController.Init()
	_G.WeaponBehaviorController = WeaponBehaviorController
	BehaviorManager.Init()
end

function WeaponBehaviorController.CreateBehavior(key, weapon, modifiers)
	return BehaviorManager.CreateBehavior(key, weapon, modifiers)
end

function WeaponBehaviorController.IsBehaviorKey(key)
	return BehaviorManager.IsBehaviorKey(key)
end

return WeaponBehaviorController