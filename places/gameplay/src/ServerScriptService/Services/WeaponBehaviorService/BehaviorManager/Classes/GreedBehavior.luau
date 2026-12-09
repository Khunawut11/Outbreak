local BehaviorBase = require(script.Parent.Parent.BehaviorBase)

local GreedBehavior = setmetatable({}, { __index = BehaviorBase })
GreedBehavior.__index = GreedBehavior
GreedBehavior.BehaviorKey = "greed"

function GreedBehavior.new(weapon, modifiers)
	local self = setmetatable(BehaviorBase.new(weapon, modifiers), GreedBehavior)
	self._percent = modifiers.greedPercent or 0.5
	return self
end

function GreedBehavior:UpdateModifiers(modifiers)
	if modifiers.greedPercent then
		self._percent = modifiers.greedPercent
	end
end

function GreedBehavior:OnHit(hitContext)
	local hitChar = hitContext.hitCharacter
	if not hitChar then return end

	local humanoid = hitChar:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	if humanoid.Health > 0 and (humanoid.Health - hitContext.damage) <= 0 then
		local weapon = self._weapon
		local gain = math.max(1, math.floor(hitContext.damage * self._percent))

		weapon._reserveAmmo = math.min(weapon._reserveAmmo + gain, weapon.maxAmmo)

		if weapon._onReloadCallback then
			task.spawn(function()
				weapon._onReloadCallback(weapon._owner, weapon.weaponId, weapon._currentAmmo, weapon._reserveAmmo)
			end)
		end

		local shooter = hitContext.shooter
		if shooter and shooter.Character then
			local shooterRoot = shooter.Character:FindFirstChild("HumanoidRootPart")
			if shooterRoot and hitContext.result then
				hitContext.behaviorEffect = {
					type = "greed",
					from = hitContext.result.Position,
					to = shooterRoot.Position
				}
			end
		end
	end
end

return GreedBehavior