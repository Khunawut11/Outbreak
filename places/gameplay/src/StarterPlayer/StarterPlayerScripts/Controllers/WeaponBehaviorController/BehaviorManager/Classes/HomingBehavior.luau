local BehaviorBase = require(script.Parent.Parent.BehaviorBase)

local HomingBehavior = setmetatable({}, { __index = BehaviorBase })
HomingBehavior.__index = HomingBehavior
HomingBehavior.BehaviorKey = "homing"

function HomingBehavior.new(weapon, modifiers)
	local self = setmetatable(BehaviorBase.new(weapon, modifiers), HomingBehavior)
	self._strength = modifiers.homingStrength or 10.0
	self._range = modifiers.homingRange or 150
	return self
end

function HomingBehavior:UpdateModifiers(modifiers)
	if modifiers.homingStrength then self._strength = modifiers.homingStrength end
	if modifiers.homingRange then self._range = modifiers.homingRange end
end

function HomingBehavior:_findTarget(origin, direction)
	local bestTarget = nil
	local bestScore = math.huge
	local activeFolder = workspace:FindFirstChild("ActiveMonsters")
	if not activeFolder then return nil end

	local searchRadius = self._range * 10 

	for _, model in ipairs(activeFolder:GetChildren()) do
		local hum = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart

		if hum and hum.Health > 0 and root then
			local toMonster = root.Position - origin
			local dist = toMonster.Magnitude

			if dist <= searchRadius then
				local dot = math.clamp(direction:Dot(toMonster.Unit), -1, 1)
				local angle = math.acos(dot)

				if angle < math.rad(90) then
					local score = angle * dist
					if score < bestScore then
						bestScore = score
						bestTarget = model
					end
				end
			end
		end
	end
	return bestTarget
end

function HomingBehavior:OnFire(origin, direction, cast)
	if not cast.UserData then cast.UserData = {} end

	local target = self:_findTarget(origin, direction)
	cast.UserData.homingTarget = target

	local conn = self._weapon._caster.LengthChanged:Connect(function(activeCast, lastPoint, rayDir, rayDisplacement, segmentVelocity, cosmeticBullet)
		if activeCast ~= cast then return end
		self:OnLengthChanged(activeCast, lastPoint, rayDir, rayDisplacement, segmentVelocity)
	end)
	self._connections[cast] = conn
end

function HomingBehavior:OnLengthChanged(cast, lastPoint, rayDir, rayDisplacement, segmentVelocity)
	if not cast.UserData then cast.UserData = {} end

	local targetModel = cast.UserData.homingTarget
	local hum = targetModel and targetModel:FindFirstChildOfClass("Humanoid")

	local currentPos = lastPoint + (rayDir * rayDisplacement)

	if not targetModel or not hum or hum.Health <= 0 then
		targetModel = self:_findTarget(currentPos, rayDir)
		cast.UserData.homingTarget = targetModel
	end

	if not targetModel then return end

	local root = targetModel:FindFirstChild("HumanoidRootPart") or targetModel.PrimaryPart
	if not root then return end

	local targetPos = root.Position + Vector3.new(0, 0.5, 0)
	local currentSpeed = segmentVelocity.Magnitude
	if currentSpeed < 0.001 then return end

	local dt = rayDisplacement / currentSpeed
	local toTarget = (targetPos - currentPos).Unit

	local lerpAlpha = math.clamp(self._strength * dt * 30, 0, 1)
	local newDir = rayDir:Lerp(toTarget, lerpAlpha).Unit

	cast:SetVelocity(newDir * currentSpeed)
end

return HomingBehavior