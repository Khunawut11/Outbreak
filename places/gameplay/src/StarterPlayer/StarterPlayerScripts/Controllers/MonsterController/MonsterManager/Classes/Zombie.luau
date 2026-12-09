local MonsterBase = require(script.Parent.Parent.MonsterBase)

local Zombie = setmetatable({}, { __index = MonsterBase })
Zombie.__index = Zombie

function Zombie.new(model)
	local self = setmetatable(MonsterBase.new(model), Zombie)

	self.walkTrack = self:LoadAnimationFromAsset("Walk")
	self.attackTrack = self:LoadAnimationFromAsset("Attack")
	self.crawlTrack = self:LoadAnimationFromAsset("Crawl")
	self.isCrawling = false
	self.attackGui = nil

	if self.walkTrack then
		self.walkTrack.Looped = true
		self.walkTrack:Play()
		self:_syncAnimationSpeed(self.walkTrack)
	end

	if self.crawlTrack then
		self.crawlTrack.Looped = true
	end

	self:PlaySound("Spawn")

	return self
end

function Zombie:PlayAttack(payload)
	if self.isDead then return end
	MonsterBase.PlayAttack(self, payload)
	self:PlaySound("Bite")

	local targetPart = self.isCrawling and self.model.PrimaryPart or self.model:FindFirstChild("Right Arm")

	if targetPart then
		if self.attackGui then self.attackGui:Destroy() end

		local bg = Instance.new("BillboardGui")
		bg.Size = UDim2.new(0, 30, 0, 30)
		bg.AlwaysOnTop = true
		bg.Adornee = targetPart

		if self.isCrawling then
			bg.StudsOffset = Vector3.new(0, 2, 0)
		end

		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, 0, 1, 0)
		frame.BackgroundColor3 = Color3.fromRGB(255, 150, 0)
		frame.BackgroundTransparency = 0.2

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = frame

		frame.Parent = bg
		bg.Parent = targetPart
		self.attackGui = bg

		task.spawn(function()
			task.wait(0.5)
			if frame and frame.Parent then
				frame.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
			end
			task.wait(0.3)
			if self.attackGui == bg then self.attackGui = nil end
			if bg and bg.Parent then
				bg:Destroy()
			end
		end)
	end
end

function Zombie:OnLimbBroken(payload)
	if self.isDead then return end
	local limbName = payload.limbName

	if limbName == "Left Leg" or limbName == "Right Leg" then
		if not self.isCrawling then
			self.isCrawling = true
			if self.walkTrack then
				self.walkTrack:Stop()
			end
			if self.crawlTrack then
				self.crawlTrack:Play()
				self:_syncAnimationSpeed(self.crawlTrack)
			end
		end
	end

	MonsterBase.OnLimbBroken(self, payload)
end

function Zombie:OnDeath()
	if self.attackGui then
		self.attackGui:Destroy()
		self.attackGui = nil
	end
	MonsterBase.OnDeath(self)
end

return Zombie