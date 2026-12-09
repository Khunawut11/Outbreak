local BehaviorBase = require(script.Parent.Parent.BehaviorBase)

local LifestealBehavior = setmetatable({}, { __index = BehaviorBase })
LifestealBehavior.__index = LifestealBehavior
LifestealBehavior.BehaviorKey = "lifesteal"

function LifestealBehavior.new(weapon, modifiers)
	local self = setmetatable(BehaviorBase.new(weapon, modifiers), LifestealBehavior)
	self._percent = modifiers.lifestealPercent or 0.15
	return self
end

function LifestealBehavior:UpdateModifiers(modifiers)
	if modifiers.lifestealPercent then
		self._percent = modifiers.lifestealPercent
	end
end

function LifestealBehavior:OnHit(hitContext)
	local hitChar = hitContext.hitCharacter
	if not hitChar then return end

	local humanoid = hitChar:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	if humanoid.Health > 0 and (humanoid.Health - hitContext.damage) <= 0 then
		local shooter = hitContext.shooter
		if shooter and shooter.Character then
			local shooterHum = shooter.Character:FindFirstChildOfClass("Humanoid")
			local shooterRoot = shooter.Character:FindFirstChild("HumanoidRootPart")
			if shooterHum and shooterHum.Health > 0 then
				local healAmount = hitContext.damage * self._percent
				shooterHum.Health = math.min(shooterHum.Health + healAmount, shooterHum.MaxHealth)

				if shooterRoot and hitContext.result then
					hitContext.behaviorEffect = {
						type = "lifesteal",
						from = hitContext.result.Position,
						to = shooterRoot.Position
					}
				end
			end
		end
	end
end

return LifestealBehavior