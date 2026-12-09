local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local MonsterBase = require(script.Parent.Parent.MonsterBase)

local Crawler = setmetatable({}, { __index = MonsterBase })
Crawler.__index = Crawler

function Crawler.new(model)
	local self = setmetatable(MonsterBase.new(model), Crawler)

	self.walkTrack = self:LoadAnimationFromAsset("Walk")
	self.attackTrack = self:LoadAnimationFromAsset("Attack")

	if self.walkTrack then
		self.walkTrack.Looped = true
		self.walkTrack:Play()
		self:_syncAnimationSpeed(self.walkTrack)
	end

	self:PlaySound("Spawn")

	return self
end

function Crawler:PlayAttack(payload)
	if self.isDead then return end

	if self.walkTrack then
		self.walkTrack:Stop()
	end

	if self.attackTrack then
		self:_syncAnimationSpeed(self.attackTrack)
		self.attackTrack:Play()
	end

	self:PlaySound("Hiss")

	local root = self.model.PrimaryPart
	if root then
		local highlight = Instance.new("Highlight")
		highlight.Adornee = self.model
		highlight.FillColor = Color3.fromRGB(50, 255, 50)
		highlight.OutlineColor = Color3.fromRGB(0, 255, 0)
		highlight.FillTransparency = 0.2
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = root

		local tweenInfo = TweenInfo.new(1.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

		TweenService:Create(highlight, tweenInfo, {
			FillTransparency = 1,
			OutlineTransparency = 1
		}):Play()

		Debris:AddItem(highlight, 1.2)
	end

	task.spawn(function()
		task.wait(1.16)
		if not self.isDead then
			self:PlaySound("Leap")
		end
	end)

	task.spawn(function()
		if self.attackTrack then
			self.attackTrack.Stopped:Wait()
		else
			task.wait(2.0)
		end

		if not self.isDead and self.walkTrack then
			self:_syncAnimationSpeed(self.walkTrack)
			self.walkTrack:Play()
		end
	end)
end

function Crawler:OnLimbBroken(payload)
	MonsterBase.OnLimbBroken(self, payload)
end

return Crawler