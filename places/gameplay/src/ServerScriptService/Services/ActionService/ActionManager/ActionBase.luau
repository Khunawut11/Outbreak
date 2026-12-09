local ActionBase = {}
ActionBase.__index = ActionBase

function ActionBase.new(config)
	local self = setmetatable({}, ActionBase)
	self.config = config
	self.actionId = config.actionId
	self._lastUseTime = 0
	self._owner = nil
	return self
end

function ActionBase:SetOwner(player)
	self._owner = player
end

function ActionBase:IsReady()
	return (tick() - self._lastUseTime) >= (self.config.cooldown or 0)
end

function ActionBase:Execute(...)
	if not self:IsReady() then return false end
	self._lastUseTime = tick()
	return true
end

function ActionBase:Destroy()
	self._owner = nil
end

return ActionBase