local ActionBase = {}
ActionBase.__index = ActionBase

function ActionBase.new(config)
	local self = setmetatable({}, ActionBase)
	self.config = config
	self.actionId = config.actionId
	self._lastUseTime = 0
	return self
end

function ActionBase:IsReady()
	return (tick() - self._lastUseTime) >= (self.config.cooldown or 0)
end

function ActionBase:Predict(character, payload)
	if not self:IsReady() then return false end
	self._lastUseTime = tick()
	return true
end

function ActionBase.PlayVisuals(caster, payload, config)
end

return ActionBase