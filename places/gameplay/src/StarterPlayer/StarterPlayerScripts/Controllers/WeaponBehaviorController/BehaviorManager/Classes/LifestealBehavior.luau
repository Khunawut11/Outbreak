local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local BehaviorBase = require(script.Parent.Parent.BehaviorBase)

local LifestealBehavior = setmetatable({}, { __index = BehaviorBase })
LifestealBehavior.__index = LifestealBehavior
LifestealBehavior.BehaviorKey = "lifesteal"

function LifestealBehavior.new(weapon, modifiers)
	return setmetatable(BehaviorBase.new(weapon, modifiers), LifestealBehavior)
end

function LifestealBehavior:OnCustomResponse(phase, extraData)
	if phase ~= "BehaviorEffect" then return end
	if not extraData.effect or extraData.effect.type ~= "lifesteal" then return end

	local fromPos = extraData.effect.from
	local toPos = extraData.effect.to
	if not fromPos or not toPos then return end

	local distance = (toPos - fromPos).Magnitude
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(255, 0, 0)
	part.Size = Vector3.new(0.2, 0.2, distance)
	part.CFrame = CFrame.lookAt(fromPos, toPos) * CFrame.new(0, 0, -distance / 2)
	part.Parent = workspace.Terrain

	local tween = TweenService:Create(part, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 1, Size = Vector3.new(0, 0, distance)})
	tween:Play()
	Debris:AddItem(part, 0.5)
end

return LifestealBehavior