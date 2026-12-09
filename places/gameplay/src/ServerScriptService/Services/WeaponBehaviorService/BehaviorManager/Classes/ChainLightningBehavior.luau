local BehaviorBase = require(script.Parent.Parent.BehaviorBase)

local ChainLightningBehavior = setmetatable({}, { __index = BehaviorBase })
ChainLightningBehavior.__index = ChainLightningBehavior
ChainLightningBehavior.BehaviorKey = "chainLightning"

function ChainLightningBehavior.new(weapon, modifiers)
	local self = setmetatable(BehaviorBase.new(weapon, modifiers), ChainLightningBehavior)
	self._chainDamagePercent = modifiers.chainDamagePercent or 0.5
	self._chainRange = modifiers.chainRange or 20
	self._chainCount = modifiers.chainCount or 1
	return self
end

function ChainLightningBehavior:UpdateModifiers(modifiers)
	if modifiers.chainDamagePercent then self._chainDamagePercent = modifiers.chainDamagePercent end
	if modifiers.chainRange then self._chainRange = modifiers.chainRange end
	if modifiers.chainCount then self._chainCount = modifiers.chainCount end
end

function ChainLightningBehavior:OnHit(hitContext)
	local hitChar = hitContext.hitCharacter
	if not hitChar then return end

	local humanoid = hitChar:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	if humanoid.Health > 0 and (humanoid.Health - hitContext.damage) <= 0 then
		local activeFolder = workspace:FindFirstChild("ActiveMonsters")
		if not activeFolder then return end

		local currentPos = hitContext.result.Position
		local points = {currentPos}
		local damagedChars = { [hitChar] = true }
		local jumpsLeft = self._chainCount
		local weapon = self._weapon

		while jumpsLeft > 0 do
			local bestTarget = nil
			local bestDist = self._chainRange

			for _, model in ipairs(activeFolder:GetChildren()) do
				if not damagedChars[model] then
					local hum = model:FindFirstChildOfClass("Humanoid")
					local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
					if hum and hum.Health > 0 and root then
						local dist = (root.Position - currentPos).Magnitude
						if dist <= bestDist then
							bestDist = dist
							bestTarget = model
						end
					end
				end
			end

			if bestTarget then
				local targetRoot = bestTarget:FindFirstChild("HumanoidRootPart") or bestTarget.PrimaryPart
				damagedChars[bestTarget] = true

				currentPos = targetRoot.Position
				table.insert(points, currentPos)

				if weapon and weapon._onHitCallback then
					local chainHitContext = {
						shooter = hitContext.shooter,
						weaponId = hitContext.weaponId,
						result = { Position = currentPos },
						hitCharacter = bestTarget,
						damage = hitContext.damage * self._chainDamagePercent,
						isHeadshot = false,
						skillTags = hitContext.skillTags or {}
					}
					weapon._onHitCallback(chainHitContext)
				end

				jumpsLeft = jumpsLeft - 1
			else
				break
			end
		end

		if #points > 1 then
			hitContext.behaviorEffect = {
				type = "chainLightning",
				points = points
			}
		end
	end
end

return ChainLightningBehavior