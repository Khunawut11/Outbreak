local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local GoreUtil = require(ReplicatedStorage.Util.GoreUtil)

local MonsterBase = {}
MonsterBase.__index = MonsterBase

local BLEED_OFFSETS = {
	["Left Arm"] = CFrame.new(-1, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
	["Right Arm"] = CFrame.new(1, 0.5, 0) * CFrame.Angles(0, 0, math.rad(-90)),
	["Left Leg"] = CFrame.new(-0.5, -1, 0) * CFrame.Angles(math.rad(180), 0, 0),
	["Right Leg"] = CFrame.new(0.5, -1, 0) * CFrame.Angles(math.rad(180), 0, 0),
	["Head"] = CFrame.new(0, 1, 0)
}

local SOUND_COOLDOWNS = {
	Impact = 0.05,
	Bite   = 0.1,
	Roar   = 0.3,
	Spawn  = 0,
	Charge = 0,
}

local MAX_OVERLAP = {
	Impact = 6,
	default = 4,
}

local _gameContainer = workspace:WaitForChild("Game", 10)

function MonsterBase.new(model)
	local self = setmetatable({}, MonsterBase)
	self.model = model
	self.humanoid = model:WaitForChild("Humanoid", 5)
	self.animator = nil
	self._loadedAnims = {}
	self._soundAtt = nil
	self.isDead = false
	self._isSlowed = false
	self._slowMult = 1
	self._partOriginalColors = {}
	self._hitRestoreTokens = {}
	self._activeBleedCount = 0

	if self.humanoid then
		self.animator = self.humanoid:FindFirstChildOfClass("Animator")
		if not self.animator then
			self.animator = Instance.new("Animator")
			self.animator.Parent = self.humanoid
		end

		self.humanoid.Died:Connect(function()
			self:OnDeath()
		end)
	end

	task.defer(function()
		if not self.model then return end
		for _, part in ipairs(self.model:GetDescendants()) do
			if part:IsA("BasePart") then
				self._partOriginalColors[part] = part.Color
			end
		end
	end)

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local monsterFolder = assets and assets:FindFirstChild("Monster")
	local specificFolder = monsterFolder and monsterFolder:FindFirstChild(model.Name)
	local soundFolder = specificFolder and (specificFolder:FindFirstChild("Sound") or specificFolder:FindFirstChild("Sounds"))

	if soundFolder then
		local sounds = soundFolder:GetChildren()
		if #sounds > 0 then
			task.spawn(function()
				game:GetService("ContentProvider"):PreloadAsync(sounds)
			end)
		end
	end

	return self
end

function MonsterBase:_syncAnimationSpeed(track)
	if _gameContainer and _gameContainer:GetAttribute("IsPaused") then
		track:AdjustSpeed(0)
	elseif _gameContainer and _gameContainer:GetAttribute("IsSlowMotion") then
		self._isSlowed = true
		self._slowMult = 0.1
		track:AdjustSpeed(0.1)
	else
		track:AdjustSpeed(1)
	end
end

function MonsterBase:LoadAnimationFromAsset(animName)
	if not self.animator then return nil end
	if self._loadedAnims[animName] then return self._loadedAnims[animName] end

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local monsterFolder = assets and assets:FindFirstChild("Monster")
	local specificFolder = monsterFolder and monsterFolder:FindFirstChild(self.model.Name)
	local animFolder = specificFolder and specificFolder:FindFirstChild("Animations")

	if animFolder then
		local animObj = animFolder:FindFirstChild(animName)
		if animObj and animObj:IsA("Animation") and animObj.AnimationId ~= "" then
			local ok, track = pcall(function()
				return _G.AssetController.GetAnimationTrack(self.animator, animObj)
			end)

			if ok and track then
				self._loadedAnims[animName] = track
				return track
			end
		end
	end

	return nil
end

function MonsterBase:_getOrCreateSoundAtt()
	if self._soundAtt and self._soundAtt.Parent then
		return self._soundAtt
	end

	local pp = self.model and self.model.PrimaryPart
	if pp then
		self._soundAtt = Instance.new("Attachment")
		self._soundAtt.Name = "SFXAttachment"
		self._soundAtt.Parent = pp
	end

	return self._soundAtt
end

function MonsterBase:PlaySound(soundName)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local monsterFolder = assets and assets:FindFirstChild("Monster")
	local specificFolder = monsterFolder and monsterFolder:FindFirstChild(self.model.Name)
	local soundFolder = specificFolder and (specificFolder:FindFirstChild("Sound") or specificFolder:FindFirstChild("Sounds"))

	local att = self:_getOrCreateSoundAtt()
	if not (soundFolder and att) then return end

	local soundTemplate = soundFolder:FindFirstChild(soundName)
	if not soundTemplate then return end

	local cooldown = SOUND_COOLDOWNS[soundName]
	if cooldown and cooldown > 0 then
		self._lastSoundTime = self._lastSoundTime or {}
		local now = tick()
		if self._lastSoundTime[soundName] and (now - self._lastSoundTime[soundName]) < cooldown then
			return
		end
		self._lastSoundTime[soundName] = now
	end

	local maxOverlap = MAX_OVERLAP[soundName] or MAX_OVERLAP.default
	local playedSound = _G.AssetController.PlaySoundFromPool(att, soundTemplate, maxOverlap)
	if playedSound then
		if self._isSlowed then
			playedSound.PlaybackSpeed = soundTemplate.PlaybackSpeed * self._slowMult
		else
			playedSound.PlaybackSpeed = soundTemplate.PlaybackSpeed
		end
	end
end

function MonsterBase:PlayAttack(payload)
	local attackTrack = self._loadedAnims["Attack"] or self:LoadAnimationFromAsset("Attack")
	if attackTrack then
		self:_syncAnimationSpeed(attackTrack)
		attackTrack:Play()
	end
end

function MonsterBase:OnHit(hitPart)
	self:PlaySound("Impact")

	if hitPart and hitPart:IsA("BasePart") then
		local originalColor = self._partOriginalColors[hitPart]
		if not originalColor then return end

		local oldToken = self._hitRestoreTokens[hitPart]
		if oldToken then
			task.cancel(oldToken)
		end

		hitPart.Color = Color3.fromRGB(150, 0, 0)

		self._hitRestoreTokens[hitPart] = task.delay(0.08, function()
			self._hitRestoreTokens[hitPart] = nil
			if hitPart and hitPart.Parent then
				hitPart.Color = originalColor
			end
		end)
	end
end

function MonsterBase:OnLimbBroken(payload)
	if self.isDead then return end
	local limbName = payload.limbName

	local offsetCF = BLEED_OFFSETS[limbName]
	local torso = self.model:FindFirstChild("Torso")
	if not torso or not offsetCF then return end

	local limbPos = torso.CFrame * offsetCF.Position
	GoreUtil.SpawnGoreChunks(limbPos, math.random(3, 6), limbName)

	local att = Instance.new("Attachment")
	att.Name = "BleedPoint_" .. limbName
	att.CFrame = offsetCF
	att.Parent = torso

	local bloodStream = Instance.new("ParticleEmitter")
	bloodStream.Name = "BloodStream"
	bloodStream.Color = ColorSequence.new(Color3.fromRGB(150, 0, 0))
	bloodStream.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(1, 0.1)
	})
	bloodStream.Transparency = NumberSequence.new(0)
	bloodStream.Speed = NumberRange.new(15, 25)
	bloodStream.Acceleration = Vector3.new(0, -50, 0)
	bloodStream.SpreadAngle = Vector2.new(30, 30)
	bloodStream.Lifetime = NumberRange.new(0.8, 1.2)
	bloodStream.Rate = 150
	bloodStream.ZOffset = 1
	bloodStream.Parent = att

	task.spawn(function()
		local MAX_BLEED_LOOPS = 3
		if self._activeBleedCount >= MAX_BLEED_LOOPS then return end
		self._activeBleedCount = self._activeBleedCount + 1

		local rng = Random.new()
		while self.model and self.model.Parent and not self.isDead do
			task.wait(0.15 + rng:NextNumber(0, 0.05))

			if _gameContainer and _gameContainer:GetAttribute("IsPaused") then continue end

			if not att or not att.Parent then break end
			GoreUtil.SpawnBloodPool(att.WorldPosition, self.model)
		end

		self._activeBleedCount = self._activeBleedCount - 1
	end)
end

function MonsterBase:OnGrabStart(payload)
end

function MonsterBase:OnGrabEnd(payload)
end

function MonsterBase:PauseAnimations()
	for _, track in pairs(self._loadedAnims) do
		track:AdjustSpeed(0)
	end
end

function MonsterBase:SlowAnimations(mult)
	self._isSlowed = true
	self._slowMult = mult
	for _, track in pairs(self._loadedAnims) do
		track:AdjustSpeed(mult)
	end
end

function MonsterBase:ResumeAnimations()
	self._isSlowed = false
	self._slowMult = 1
	for _, track in pairs(self._loadedAnims) do
		track:AdjustSpeed(1)
	end
end

function MonsterBase:OnDeath()
	self.isDead = true
	for _, track in pairs(self._loadedAnims) do
		track:Stop()
	end

	for part, token in pairs(self._hitRestoreTokens) do
		task.cancel(token)
		if part and part.Parent and self._partOriginalColors[part] then
			part.Color = self._partOriginalColors[part]
		end
	end
	table.clear(self._hitRestoreTokens)
end

function MonsterBase:Destroy()
	self.isDead = true
	for _, track in pairs(self._loadedAnims) do
		track:Stop()
	end
	table.clear(self._loadedAnims)

	for part, token in pairs(self._hitRestoreTokens) do
		task.cancel(token)
		if part and part.Parent and self._partOriginalColors[part] then
			part.Color = self._partOriginalColors[part]
		end
	end
	table.clear(self._hitRestoreTokens)

	if self._soundAtt then
		self._soundAtt:Destroy()
	end
end

return MonsterBase