local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local FastCastRedux = require(ReplicatedStorage.Util.FastCastRedux)
local PartCacheModule = require(ReplicatedStorage.Util.PartCache)
local MonsterBase = require(script.Parent.Parent.MonsterBase)

local Trickster = setmetatable({}, { __index = MonsterBase })
Trickster.__index = Trickster

local caster = nil
local behavior = nil
local partCache = nil
local classInitialized = false
local activeTricksterCasts = {}

local function _initTricksterClass()
	if classInitialized then return end
	classInitialized = true

	local template = Instance.new("Part")
	template.Size = Vector3.new(1.2, 1.2, 1.2)
	template.Shape = Enum.PartType.Ball
	template.Color = Color3.fromRGB(50, 255, 50)
	template.Material = Enum.Material.Neon
	template.Anchored = true
	template.CanCollide = false

	local att0 = Instance.new("Attachment", template)
	att0.Position = Vector3.new(0, 0.6, 0)
	local att1 = Instance.new("Attachment", template)
	att1.Position = Vector3.new(0, -0.6, 0)

	local trail = Instance.new("Trail", template)
	trail.Attachment0 = att0
	trail.Attachment1 = att1
	trail.Color = ColorSequence.new(Color3.fromRGB(100, 255, 100))
	trail.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
	trail.Lifetime = 0.4
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Enabled = false
	trail.Parent = template

	local folder = workspace:FindFirstChild("CosmeticBulletsFolder")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "CosmeticBulletsFolder"
		folder.Parent = workspace
	end

	partCache = PartCacheModule.new(template, 30, folder)
	caster = FastCastRedux.new()
	behavior = FastCastRedux.newBehavior()
	behavior.CosmeticBulletProvider = partCache
	behavior.Acceleration = Vector3.new(0, -workspace.Gravity, 0)

	caster.LengthChanged:Connect(function(cast, segOrigin, segDir, length, velocity, cosmeticBullet)
		if cosmeticBullet then
			cosmeticBullet.CFrame = CFrame.new(segOrigin, segOrigin + segDir)

			local trailObj = cosmeticBullet:FindFirstChildOfClass("Trail")
			if trailObj and not trailObj.Enabled then
				trailObj.Enabled = true
			end
		end
	end)

	caster.CastTerminating:Connect(function(cast)
		activeTricksterCasts[cast] = nil
		local bullet = cast.RayInfo.CosmeticBulletObject
		if bullet then
			local trailObj = bullet:FindFirstChildOfClass("Trail")
			if trailObj then
				trailObj.Enabled = false
			end
			partCache:ReturnPart(bullet)
		end
	end)

	task.spawn(function()
		local gameFolder = workspace:WaitForChild("Game", 10)
		if gameFolder then
			gameFolder:GetAttributeChangedSignal("IsSlowMotion"):Connect(function()
				local isSlow = gameFolder:GetAttribute("IsSlowMotion")
				for cast in pairs(activeTricksterCasts) do
					if isSlow then cast:Pause() else cast:Resume() end
				end
			end)
		end
	end)
end

function Trickster.new(model)
	_initTricksterClass()
	local self = setmetatable(MonsterBase.new(model), Trickster)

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

function Trickster:PlayAttack(payload)
	if self.isDead then return end

	if self.walkTrack then
		self.walkTrack:Stop()
	end

	if self.attackTrack then
		self:_syncAnimationSpeed(self.attackTrack)
		self.attackTrack:Play()
	end

	self:PlaySound("Cast")

	local root = self.model.PrimaryPart
	if root then
		local highlight = Instance.new("Highlight")
		highlight.Adornee = self.model
		highlight.FillColor = Color3.fromRGB(150, 0, 255)
		highlight.OutlineColor = Color3.fromRGB(180, 50, 255)
		highlight.FillTransparency = 1
		highlight.OutlineTransparency = 1
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = root

		local duration = payload.duration or 1.47
		local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		TweenService:Create(highlight, tweenInfo, {
			FillTransparency = 0.2,
			OutlineTransparency = 0
		}):Play()

		task.spawn(function()
			task.wait(duration)
			if highlight.Parent then
				local flashTween = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				TweenService:Create(highlight, flashTween, {
					FillColor = Color3.fromRGB(255, 255, 255),
					OutlineColor = Color3.fromRGB(255, 255, 255),
					FillTransparency = 0,
					OutlineTransparency = 0
				}):Play()

				task.wait(0.2)
				highlight:Destroy()
			end
		end)
	end

	task.spawn(function()
		if self.attackTrack then
			self.attackTrack.Stopped:Wait()
		else
			task.wait(2.5)
		end

		if not self.isDead and self.walkTrack then
			self:_syncAnimationSpeed(self.walkTrack)
			self.walkTrack:Play()
		end
	end)
end

function Trickster:OnSpawnProjectile(payload)
	if not caster then return end

	local startPos = payload.startPos
	local velocity = payload.velocity

	local activeCast = caster:Fire(startPos, velocity.Unit, velocity.Magnitude, behavior)
	if activeCast then
		activeCast.UserData = { trickster = self }
		activeTricksterCasts[activeCast] = true
	end
end

function Trickster:OnLimbBroken(payload)
	MonsterBase.OnLimbBroken(self, payload)
end

function Trickster:OnDeath()
	for _, obj in ipairs(self.model:GetDescendants()) do
		if obj:IsA("Highlight") then obj:Destroy() end
	end
	MonsterBase.OnDeath(self)
end

return Trickster