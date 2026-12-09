local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MonsterBase = require(script.Parent.Parent.MonsterBase)

local Dummy = setmetatable({}, { __index = MonsterBase })
Dummy.__index = Dummy

function Dummy.new(position)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local monsterFolder = assets and assets:FindFirstChild("Monster")
	local dummyFolder = monsterFolder and monsterFolder:FindFirstChild("Dummy")
	local modelFolder = dummyFolder and dummyFolder:FindFirstChild("Model")
	local template = modelFolder and modelFolder:FindFirstChild("Rig")

	local model
	if template then
		model = template:Clone()
		model.Name = "Dummy"
	else
		model = Instance.new("Model")
		model.Name = "Dummy"
		local part = Instance.new("Part")
		part.Name = "HumanoidRootPart"
		part.Size = Vector3.new(4, 6, 2)
		part.Position = position or Vector3.new(0, 5, 0)
		part.Anchored = true
		part.Parent = model

		local hum = Instance.new("Humanoid")
		hum.Parent = model
	end

	if not model.PrimaryPart then
		model.PrimaryPart = model:FindFirstChild("HumanoidRootPart")
	end

	if position and model.PrimaryPart then
		model:PivotTo(CFrame.new(position))
	end
	model.Parent = workspace

	local config = { maxHealth = 99999 }
	local self = setmetatable(MonsterBase.new(model, config), Dummy)

	if self.humanoid then
		self.humanoid.WalkSpeed = 0
	end

	self._originalColors = {}
	self._isFlashing = false
	for _, part in ipairs(self.model:GetDescendants()) do
		if part:IsA("BasePart") then
			self._originalColors[part] = part.Color
		end
	end

	return self
end

function Dummy:OnDamaged(damageAmount)
	MonsterBase.OnDamaged(self, damageAmount)

	if self._isFlashing then return end
	self._isFlashing = true

	if self.model then
		for part, _ in pairs(self._originalColors) do
			if part and part.Parent then
				part.Color = Color3.fromRGB(255, 50, 50)
			end
		end

		task.delay(0.08, function()
			if self.model then
				for part, origColor in pairs(self._originalColors) do
					if part and part.Parent then
						part.Color = origColor
					end
				end
			end
			self._isFlashing = false
		end)
	end
end

function Dummy:OnDeath()
	self.isDead = true
	task.delay(0.5, function()
		if self.humanoid then
			self.humanoid.Health = self.maxHealth
			self.currentHealth = self.maxHealth
			self.isDead = false
		end
	end)
end

return Dummy