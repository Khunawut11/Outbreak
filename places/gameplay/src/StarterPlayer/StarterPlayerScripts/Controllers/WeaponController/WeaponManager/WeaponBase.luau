local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponBase = {}
WeaponBase.__index = WeaponBase

function WeaponBase.new(config)
	local self = setmetatable({}, WeaponBase)
	self.config = config
	self.weaponId = config.weaponId
	self.damage = config.damage or 0
	self.pelletCount = config.pelletCount
	self.burstCount = config.burstCount or 1
	self.burstDelay = config.burstDelay or 0.08
	self.fireRate = config.fireRate
	self.spread = config.spread
	self.range = config.range
	self.projectileSpeed = config.projectileSpeed
	self.magazineSize = config.magazineSize
	self.reloadTime = config.reloadTime

	self.viewmodel = nil
	self._currentVMWeapon = nil
	self._soundPool = {}
	self._localSoundAtt = nil

	self._behaviors = {}
	self._altFireCooldownTimer = 0

	return self
end

function WeaponBase:CanFire()
	return true
end

function WeaponBase:AttachBehavior(key, modifiers)
	if self._behaviors[key] then return end
	if _G.WeaponBehaviorController and _G.WeaponBehaviorController.IsBehaviorKey(key) then
		local behaviorInst = _G.WeaponBehaviorController.CreateBehavior(key, self, modifiers or {})
		if behaviorInst then
			self._behaviors[key] = behaviorInst
		end
	end
end

function WeaponBase:DetachBehavior(key)
	local b = self._behaviors[key]
	if b then
		if b.Destroy then b:Destroy() end
		self._behaviors[key] = nil
	end
end

function WeaponBase:_callHook(hookName, ...)
	for _, behavior in pairs(self._behaviors) do
		if behavior[hookName] then
			behavior[hookName](behavior, ...)
		end
	end
end

function WeaponBase:ApplyModifiers(modifiers)
	if modifiers.damage then self.damage = self.damage + modifiers.damage end
	if modifiers.pelletCount then self.pelletCount = self.pelletCount + modifiers.pelletCount end
	if modifiers.burstCount then self.burstCount = self.burstCount + modifiers.burstCount end
	if modifiers.fireRateMult then self.fireRate = self.fireRate * modifiers.fireRateMult end
	if modifiers.magazineSize then self.magazineSize = self.magazineSize + modifiers.magazineSize end
	if modifiers.reloadTimeMult then self.reloadTime = self.reloadTime * modifiers.reloadTimeMult end
	if modifiers.spreadMult then self.spread = self.spread * modifiers.spreadMult end
	if modifiers.spread then self.spread = self.spread + modifiers.spread end
end

function WeaponBase:ApplyBehaviors(behaviors)
	for key, mods in pairs(behaviors) do
		if _G.WeaponBehaviorController and _G.WeaponBehaviorController.IsBehaviorKey(key) then
			self:AttachBehavior(key, mods)
		end
	end
end

function WeaponBase:GetBulletConfig(isSpecial)
	return {
		size  = Vector3.new(0.055, 0.055, 2.6),
		color = Color3.fromRGB(255, 240, 180),
		trailColors = ColorSequence.new({
			ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 255, 240)),
			ColorSequenceKeypoint.new(0.3, Color3.fromRGB(255, 200, 80)),
			ColorSequenceKeypoint.new(1,   Color3.fromRGB(180, 100, 20)),
		}),
		trailAlpha = NumberSequence.new({
			NumberSequenceKeypoint.new(0,   0),
			NumberSequenceKeypoint.new(0.4, 0.2),
			NumberSequenceKeypoint.new(1,   1),
		}),
		trailWidth = NumberSequence.new({
			NumberSequenceKeypoint.new(0,   2.2),
			NumberSequenceKeypoint.new(0.5, 1.0),
			NumberSequenceKeypoint.new(1,   0),
		}),
		trailLife = 0.09,
		dotColor  = nil,
	}
end

function WeaponBase:OnImpact(position, normal)
	local att = Instance.new("Attachment")
	att.CFrame = CFrame.new(position, position + normal)
	att.Parent = workspace.Terrain

	local sparks = Instance.new("ParticleEmitter")
	sparks.Parent = att
	sparks.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 255, 220)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 160, 40)),
		ColorSequenceKeypoint.new(1,   Color3.fromRGB(100, 60,  10)),
	})
	sparks.LightEmission  = 1
	sparks.LightInfluence = 0
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.3, 0.03), NumberSequenceKeypoint.new(1, 0) })
	sparks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
	sparks.Speed        = NumberRange.new(10, 22)
	sparks.SpreadAngle  = Vector2.new(55, 55)
	sparks.Lifetime     = NumberRange.new(0.07, 0.18)
	sparks.RotSpeed     = NumberRange.new(-360, 360)
	sparks.Rotation     = NumberRange.new(0, 360)
	sparks.Rate         = 0
	sparks:Emit(12)

	local light = Instance.new("PointLight")
	light.Brightness = 4
	light.Range      = 8
	light.Color      = Color3.fromRGB(255, 200, 100)
	light.Parent     = att
	task.defer(function() if light.Parent then light.Brightness = 0 end end)

	Debris:AddItem(att, 0.6)
end

function WeaponBase:OnSpecialImpact(position, normal)
	self:OnImpact(position, normal)
end

function WeaponBase:GetAnimation(animName)
	local assets      = ReplicatedStorage:FindFirstChild("Assets")
	local gunFolder   = assets and assets:FindFirstChild("Gun")
	local weaponFolder = gunFolder and gunFolder:FindFirstChild(self.weaponId)
	local animFolder  = weaponFolder and weaponFolder:FindFirstChild("Animations")
	return animFolder and animFolder:FindFirstChild(animName)
end

function WeaponBase:PlayVMAnimation(animName, looping, priority)
	if not self.viewmodel    then return nil end
	if not _G.AssetController then return nil end

	local animController = self.viewmodel:FindFirstChildOfClass("AnimationController") or self.viewmodel:FindFirstChildOfClass("Humanoid")
	if not animController then return nil end

	local animator = animController:FindFirstChildOfClass("Animator")
	if not animator then return nil end

	local animObj = self:GetAnimation(animName)
	if not animObj then return nil end

	local track = _G.AssetController.GetAnimationTrack(animator, animObj)
	if track then
		if priority  then track.Priority = priority end
		if looping ~= nil then track.Looped = looping end
		track:Play()
	end
	return track
end

function WeaponBase:PlayLocalSound(soundName, allowOverlap)
	local pool = self._soundPool[soundName]
	if not pool or #pool == 0 then return end

	if allowOverlap then
		for _, snd in ipairs(pool) do
			if not snd.IsPlaying then snd:Play() return end
		end
		pool[1]:Stop()
		pool[1]:Play()
	else
		for _, snd in ipairs(pool) do snd:Stop() end
		pool[1]:Play()
	end
end

function WeaponBase:OnEquip(character)
	self:OnUnequip()

	local assets       = ReplicatedStorage:FindFirstChild("Assets")
	local gunFolder    = assets and assets:FindFirstChild("Gun")
	local weaponFolder = gunFolder and gunFolder:FindFirstChild(self.weaponId)
	local vmTemplate   = weaponFolder and weaponFolder:FindFirstChild("Viewmodel")
	if not vmTemplate then return end

	local vm = vmTemplate:Clone()
	vm.Name = "CurrentViewmodel"

	local cameraBone = vm:FindFirstChild("CameraBone")
	if cameraBone then vm.PrimaryPart = cameraBone end
	if vm.PrimaryPart then vm.PrimaryPart.Anchored = true end

	local animController = vm:FindFirstChildOfClass("AnimationController") or vm:FindFirstChildOfClass("Humanoid")
	if animController then
		local brokenAnimator = animController:FindFirstChildOfClass("Animator")
		if brokenAnimator then brokenAnimator:Destroy() end
		Instance.new("Animator", animController).Name = "Animator"
	end

	for _, p in ipairs(vm:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Transparency          = 0
			p.LocalTransparencyModifier = 0
			p.CanCollide            = false
			p.Massless              = true
		end
	end

	if character then
		local bodyColors = character:FindFirstChildOfClass("BodyColors")
		if bodyColors then
			local old = vm:FindFirstChildOfClass("BodyColors")
			if old then old:Destroy() end
			bodyColors:Clone().Parent = vm

			local ra = vm:FindFirstChild("RightArm") or vm:FindFirstChild("Right Arm")
			local la = vm:FindFirstChild("LeftArm")  or vm:FindFirstChild("Left Arm")
			if ra then ra.Color = bodyColors.RightArmColor3 end
			if la then la.Color = bodyColors.LeftArmColor3  end
		end

		local realShirt = character:FindFirstChildOfClass("Shirt")
		if realShirt then
			local ra = vm:FindFirstChild("RightArm") or vm:FindFirstChild("Right Arm")
			local la = vm:FindFirstChild("LeftArm")  or vm:FindFirstChild("Left Arm")
			if ra and ra:IsA("MeshPart") then ra.TextureID = realShirt.ShirtTemplate end
			if la and la:IsA("MeshPart") then la.TextureID = realShirt.ShirtTemplate end
		end

		for _, obj in ipairs(character:GetChildren()) do
			if obj:IsA("Shirt") or obj:IsA("ShirtGraphic") or obj:IsA("CharacterMesh") then
				obj:Clone().Parent = vm
			end
		end
	end

	vm.Parent = workspace.CurrentCamera
	self.viewmodel       = vm
	self._currentVMWeapon = vm:FindFirstChild(self.config.toolName) or vm

	local originPart = workspace.CurrentCamera
	if self._currentVMWeapon then
		local muzzle = self._currentVMWeapon:FindFirstChild("MuzzlePoint", true)
		if muzzle and muzzle:IsA("Attachment") then
			originPart = muzzle.Parent
		else
			originPart = self._currentVMWeapon:FindFirstChild("Handle") or workspace.CurrentCamera
		end
	end

	self._localSoundAtt        = Instance.new("Attachment")
	self._localSoundAtt.Name   = "SoundPoolAtt"
	self._localSoundAtt.Parent = originPart

	local soundFolder = weaponFolder and weaponFolder:FindFirstChild("Sounds")
	if soundFolder then
		for _, sndObj in ipairs(soundFolder:GetChildren()) do
			self._soundPool[sndObj.Name] = {}
			local poolSize = (sndObj.Name == "Shoot") and 10 or 2
			for _ = 1, poolSize do
				local s = sndObj:Clone()
				s.RollOffMaxDistance = 150
				s.RollOffMinDistance = 5
				s.Parent             = self._localSoundAtt
				table.insert(self._soundPool[sndObj.Name], s)
			end
		end
	end

	if _G.CharacterController then
		_G.CharacterController.RegisterViewmodel(self.viewmodel)
	end
end

function WeaponBase:OnUnequip()
	if self.viewmodel then self.viewmodel:Destroy() end
	self.viewmodel        = nil
	self._currentVMWeapon = nil

	if self._localSoundAtt then
		self._localSoundAtt:Destroy()
		self._localSoundAtt = nil
	end
	table.clear(self._soundPool)

	if _G.CharacterController then
		_G.CharacterController.RegisterViewmodel(nil)
	end
end

function WeaponBase:ConsumeSpecial()
	if self._isNextSpecial then
		self._isNextSpecial = false
		self:OnSpecialConsumed()
		return true
	end
	return false
end

function WeaponBase:OnSpecialConsumed() end
function WeaponBase:OnFire(origin, direction, isSpecial) end
function WeaponBase:OnReload() end
function WeaponBase:OnCustomResponse(phase, extraData) end

function WeaponBase:Destroy()
	self:OnUnequip()
	for key, _ in pairs(self._behaviors) do
		self:DetachBehavior(key)
	end
end

return WeaponBase