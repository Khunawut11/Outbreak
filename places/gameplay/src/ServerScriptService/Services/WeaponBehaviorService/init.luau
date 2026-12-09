local BehaviorManager = require(script.BehaviorManager)

local WeaponBehaviorService = {}

function WeaponBehaviorService.Init()
	_G.WeaponBehaviorService = WeaponBehaviorService
	BehaviorManager.Init()
end

function WeaponBehaviorService.CreateBehavior(key, weapon, modifiers)
	return BehaviorManager.CreateBehavior(key, weapon, modifiers)
end

function WeaponBehaviorService.IsBehaviorKey(key)
	return BehaviorManager.IsBehaviorKey(key)
end

return WeaponBehaviorService