local BehaviorBase = {}
BehaviorBase.__index = BehaviorBase

function BehaviorBase.new(weapon, modifiers)
	local self = setmetatable({}, BehaviorBase)
	self._weapon = weapon
	self._connections = {}
	return self
end

function BehaviorBase:UpdateModifiers(modifiers) end
function BehaviorBase:OnFire(origin, direction, cast) end
function BehaviorBase:OnLengthChanged(cast, lastPoint, rayDir, rayDisplacement, segmentVelocity) end
function BehaviorBase:OnHit(hitContext) end
function BehaviorBase:OnCustomResponse(phase, extraData) end

function BehaviorBase:OnCastTerminated(cast)
	if self._connections[cast] then
		self._connections[cast]:Disconnect()
		self._connections[cast] = nil
	end
end

function BehaviorBase:OnUnequip(character)
	return nil
end

function BehaviorBase:Destroy()
	for _, conn in pairs(self._connections) do
		conn:Disconnect()
	end
	table.clear(self._connections)
	self._weapon = nil
end

return BehaviorBase