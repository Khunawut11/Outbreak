local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local MonsterBase = require(script.Parent.Parent.MonsterBase)

local Charger = setmetatable({}, { __index = MonsterBase })
Charger.__index = Charger

function Charger.new(model)
	local self = setmetatable(MonsterBase.new(model), Charger)

	self.walkTrack   = self:LoadAnimationFromAsset("Walk")
	self.idleTrack   = self:LoadAnimationFromAsset("Idle")
	self.chargeTrack = self:LoadAnimationFromAsset("Attack")
	self.swipeTrack  = self:LoadAnimationFromAsset("Attack2")

	self.highlight   = nil

	if self.walkTrack then
		self.walkTrack.Looped = true
		self.walkTrack:Play()
		self:_syncAnimationSpeed(self.walkTrack)
	end

	self.model:GetAttributeChangedSignal("IsStunned"):Connect(function()
		if self.model:GetAttribute("IsStunned") and self.highlight then
			self.highlight:Destroy()
			self.highlight = nil
		end
	end)

	self:PlaySound("Spawn")

	return self
end

function Charger:OnTelegraph(payload)
	if self.isDead then return end

	if self.walkTrack then self.walkTrack:Stop() end
	if self.idleTrack then
		self:_syncAnimationSpeed(self.idleTrack)
		self.idleTrack:Play()
	end
	self:PlaySound("Roar")

	local rightArm = self.model:FindFirstChild("Right Arm")
	if rightArm then
		if self.highlight then self.highlight:Destroy() end

		self.highlight = Instance.new("Highlight")
		self.highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		self.highlight.Adornee = rightArm
		self.highlight.FillColor = Color3.fromRGB(255, 60, 0)
		self.highlight.OutlineColor = Color3.fromRGB(255, 0, 0)
		self.highlight.FillTransparency = 1
		self.highlight.OutlineTransparency = 1
		self.highlight.Parent = rightArm

		local duration = payload.duration or 1
		local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Cubic, Enum.EasingDirection.In)
		TweenService:Create(self.highlight, tweenInfo, {
			FillTransparency = 0.2,
			OutlineTransparency = 0
		}):Play()
	end
end

function Charger:OnStartCharge(payload)
	if self.isDead then return end

	if self.idleTrack then self.idleTrack:Stop() end
	if self.chargeTrack then
		self:_syncAnimationSpeed(self.chargeTrack)
		self.chargeTrack:Play()
	end

	self:PlaySound("Charge")
end

function Charger:OnEndCharge(payload)
	if self.isDead then return end

	if self.chargeTrack then self.chargeTrack:Stop() end

	if self.highlight then
		self.highlight:Destroy()
		self.highlight = nil
	end

	if self.swipeTrack then
		self:_syncAnimationSpeed(self.swipeTrack)
		self.swipeTrack:Play()

		task.spawn(function()
			self.swipeTrack.Stopped:Wait()
			if not self.isDead and self.walkTrack then
				self:_syncAnimationSpeed(self.walkTrack)
				self.walkTrack:Play()
			end
		end)
	else
		if not self.isDead and self.walkTrack then
			self:_syncAnimationSpeed(self.walkTrack)
			self.walkTrack:Play()
		end
	end
end

function Charger:OnWallHit(payload)
	local pos = payload.position
	local normal = payload.normal

	self:PlaySound("Charge") 

	local debrisFolder = workspace:FindFirstChild("DebrisFolder")
	if not debrisFolder then
		debrisFolder = Instance.new("Folder")
		debrisFolder.Name = "DebrisFolder"
		debrisFolder.Parent = workspace
	end

	local att = Instance.new("Attachment")
	att.CFrame = CFrame.lookAt(pos, pos + normal)
	att.Parent = workspace.Terrain

	local smoke = Instance.new("ParticleEmitter")
	smoke.Color = ColorSequence.new(Color3.fromRGB(150, 150, 150))
	smoke.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 8)})
	smoke.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1)})
	smoke.Speed = NumberRange.new(15, 30)
	smoke.Lifetime = NumberRange.new(0.5, 1)
	smoke.SpreadAngle = Vector2.new(45, 45)
	smoke.EmissionDirection = Enum.NormalId.Front
	smoke.Parent = att
	smoke:Emit(25)

	game:GetService("Debris"):AddItem(att, 2)

	local debrisCount = math.random(5, 10)
	for i = 1, debrisCount do
		local part = Instance.new("Part")
		local size = math.random(3, 8) * 0.1
		part.Size = Vector3.new(size, size, size)
		part.Position = pos + (normal * 0.5)
		part.Material = Enum.Material.Concrete
		part.Color = Color3.fromRGB(120, 120, 120)
		part.CanCollide = false
		part.Parent = debrisFolder

		local bounceDir = (normal + Vector3.new(math.random(-5,5) * 0.1, math.random(2,8) * 0.1, math.random(-5,5) * 0.1)).Unit
		part.AssemblyLinearVelocity = bounceDir * math.random(40, 80)
		part.AssemblyAngularVelocity = Vector3.new(math.random(-30,30), math.random(-30,30), math.random(-30,30))

		game:GetService("Debris"):AddItem(part, math.random(15, 30) * 0.1)
	end
end

function Charger:OnLimbBroken(payload)
	MonsterBase.OnLimbBroken(self, payload)
end

function Charger:OnGrabStart(payload)
	if payload.target == Players.LocalPlayer.Character then
		if _G.CharacterController then
			_G.CharacterController.SetThirdPerson(true)
			_G.CharacterController.UnlockMouse()
		end
	end
end

function Charger:OnGrabEnd(payload)
	if payload.target == Players.LocalPlayer.Character then
		if _G.CharacterController then
			task.delay(1, function()
				local isPlaying = Players.LocalPlayer:GetAttribute("IsPlaying")

				local gameContainer = workspace:FindFirstChild("Game")
				local state = gameContainer and gameContainer:GetAttribute("GameState") or "Waiting"

				if isPlaying and state == "Playing" then
					_G.CharacterController.SetThirdPerson(false)
					_G.CharacterController.LockMouse()
				end
			end)
		end
	end
end

function Charger:OnDeath()
	if self.highlight then
		self.highlight:Destroy()
		self.highlight = nil
	end
	MonsterBase.OnDeath(self)
end

return Charger