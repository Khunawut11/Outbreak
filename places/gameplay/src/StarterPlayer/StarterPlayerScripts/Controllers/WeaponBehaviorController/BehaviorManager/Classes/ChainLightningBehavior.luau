local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local BehaviorBase = require(script.Parent.Parent.BehaviorBase)

local ChainLightningBehavior = setmetatable({}, { __index = BehaviorBase })
ChainLightningBehavior.__index = ChainLightningBehavior
ChainLightningBehavior.BehaviorKey = "chainLightning"

function ChainLightningBehavior.new(weapon, modifiers)
	return setmetatable(BehaviorBase.new(weapon, modifiers), ChainLightningBehavior)
end

function ChainLightningBehavior:OnCustomResponse(phase, extraData)
	if phase ~= "BehaviorEffect" then return end
	if not extraData.effect or extraData.effect.type ~= "chainLightning" then return end

	local points = extraData.effect.points
	if not points or #points < 2 then return end

	for i = 1, #points - 1 do
		local p1 = points[i]
		local p2 = points[i+1]
		local dist = (p2 - p1).Magnitude

		local segments = math.clamp(math.floor(dist / 4), 2, 5)
		local prevPoint = p1

		for j = 1, segments do
			local nextPoint
			if j == segments then
				nextPoint = p2
			else
				local fraction = j / segments
				local basePoint = p1:Lerp(p2, fraction)
				local offset = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.5
				nextPoint = basePoint + offset
			end

			local segDist = (nextPoint - prevPoint).Magnitude
			local part = Instance.new("Part")
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.Material = Enum.Material.Neon
			part.Color = Color3.new(0.8, 0.9, 1)
			part.Size = Vector3.new(0.15, 0.15, segDist)
			part.CFrame = CFrame.lookAt(prevPoint, nextPoint) * CFrame.new(0, 0, -segDist / 2)
			part.Parent = workspace.Terrain

			local tween = TweenService:Create(part, TweenInfo.new(0.2, Enum.EasingStyle.Linear), {Transparency = 1, Size = Vector3.new(0, 0, segDist)})
			tween:Play()
			Debris:AddItem(part, 0.2)

			prevPoint = nextPoint
		end
	end
end

return ChainLightningBehavior