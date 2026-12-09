local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local FastCastRedux = require(ReplicatedStorage.Util.FastCastRedux)
local PartCacheModule = require(ReplicatedStorage.Util.PartCache)
local WeaponConfig = require(ReplicatedStorage.Shared.WeaponConfig)
local Spring = require(ReplicatedStorage.Util.Spring)

local ClassesFolder = script.Classes
local WeaponManager = {}

local _camera = workspace.CurrentCamera
local _castBehaviors = {}
local _classRegistry = {}
local _clientWeapons = {}
local _partCaches = {}
local _clientActiveCasts = {}
local _isTimeStopped = false

local _rng = Random.new()
local _tau = math.pi * 2
local _recoilSpring = Spring.new(5, 50, 4, 4)
local _activeWeaponId = nil

local _loadoutIds = {}
local _ammoState = {}
local _fireSequences = {}
local _ackSequences = {}
local _currentFireToken = 0
local _lastFireTime = 0
local _isReloadPending = false

local function _loadClassRegistry()
	for _, m in ipairs(ClassesFolder:GetChildren()) do
		if m:IsA("ModuleScript") then
			local ok, cls = pcall(require, m)
			if ok then _classRegistry[m.Name] = cls end
		end
	end
end

local function _setupClientCaster(weaponInst, weaponId)
	if weaponInst._caster then return end

	local caster = FastCastRedux.new()
	local oldFire = caster.Fire
	caster.Fire = function(c_self, ...)
		local cast = oldFire(c_self, ...)
		if cast then
			_clientActiveCasts[cast] = true
			if _isTimeStopped then cast:Pause() end
		end
		return cast
	end

	caster.LengthChanged:Connect(function(cast, lastPoint, rayDir, rayDisplacement, segmentVelocity, cosmeticBullet)
		if weaponInst._callHook then
			weaponInst:_callHook("OnLengthChanged", cast, lastPoint, rayDir, rayDisplacement, segmentVelocity)
		end

		if not cosmeticBullet then return end
		local halfZ = cosmeticBullet.Size.Z / 2
		cosmeticBullet.CFrame = CFrame.new(lastPoint, lastPoint + rayDir) * CFrame.new(0, 0, -(rayDisplacement - halfZ))
		local trail = cosmeticBullet:FindFirstChildOfClass("Trail")
		if trail and not trail.Enabled then trail.Enabled = true end
	end)

	caster.RayHit:Connect(function(cast, result)
		local wId = cast.UserData and cast.UserData.weaponId
		local isSpecial = cast.UserData and cast.UserData.isSpecial

		local hitPart = result.Instance
		if hitPart then
			local hitModel = hitPart:FindFirstAncestorOfClass("Model")
			local activeMonsters = workspace:FindFirstChild("ActiveMonsters")
			if hitModel and activeMonsters and hitModel:IsDescendantOf(activeMonsters) then
				if _G.MonsterController and _G.MonsterController.TriggerHit then
					_G.MonsterController.TriggerHit(hitModel, hitPart)
				end
			end
		end

		if wId then
			WeaponManager.FireImpact(wId, result.Position, result.Normal, isSpecial)
		end
	end)

	caster.CastTerminating:Connect(function(cast)
		_clientActiveCasts[cast] = nil
		if weaponInst._callHook then
			weaponInst:_callHook("OnCastTerminated", cast)
		end

		local bullet = cast.RayInfo.CosmeticBulletObject
		local wId = cast.UserData and cast.UserData.weaponId
		if bullet then
			local trail = bullet:FindFirstChildOfClass("Trail")
			if trail then trail.Enabled = false end
			if wId and _partCaches[wId] then
				_partCaches[wId]:ReturnPart(bullet)
			else
				bullet:Destroy()
			end
		end
	end)

	weaponInst._caster = caster
end

local function _getOrCreateWeaponInstance(weaponId)
	if _clientWeapons[weaponId] then return _clientWeapons[weaponId] end
	local cls = _classRegistry[weaponId]
	if not cls then return nil end
	local config = WeaponConfig.Weapons[weaponId]
	local inst = cls.new(config)

	_setupClientCaster(inst, weaponId)

	_clientWeapons[weaponId] = inst
	return inst
end

local function _buildBulletTemplate(weaponId)
	local inst = _getOrCreateWeaponInstance(weaponId)
	local cfg = inst and inst:GetBulletConfig(false) or {
		size = Vector3.new(0.055, 0.055, 2.6),
		color = Color3.fromRGB(255, 240, 180),
		trailColors = ColorSequence.new(Color3.fromRGB(255, 200, 80)),
		trailAlpha = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		trailWidth = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 0) }),
		trailLife = 0.09,
		dotColor = nil,
	}

	local template = Instance.new("Part")
	template.Material = Enum.Material.Neon
	template.Color = cfg.color
	template.CanCollide = false
	template.Anchored = true
	template.CastShadow = false
	template.Size = cfg.size

	if cfg.dotColor then
		local gui = Instance.new("BillboardGui", template)
		gui.Size = cfg.dotSize or UDim2.new(0, 6, 0, 6)
		gui.AlwaysOnTop = true

		local dot = Instance.new("Frame", gui)
		dot.Name = "Dot"
		dot.Size = UDim2.new(1, 0, 1, 0)
		dot.BackgroundColor3 = cfg.dotColor
		dot.BorderSizePixel = 0
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
	end

	local att0 = Instance.new("Attachment", template)
	att0.Position = Vector3.new(0, 0, template.Size.Z * 0.5)
	local att1 = Instance.new("Attachment", template)
	att1.Position = Vector3.new(0, 0, -template.Size.Z * 0.5)

	local trail = Instance.new("Trail", template)
	trail.Attachment0 = att0
	trail.Attachment1 = att1
	trail.Color = cfg.trailColors
	trail.Transparency = cfg.trailAlpha
	trail.WidthScale = cfg.trailWidth
	trail.Lifetime = cfg.trailLife
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.FaceCamera = true
	trail.Enabled = false

	return template
end

local function _getOrCreatePartCache(weaponId)
	if _partCaches[weaponId] then return _partCaches[weaponId] end

	local folder = workspace:FindFirstChild("CosmeticBulletsFolder")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "CosmeticBulletsFolder"
		folder.Parent = workspace
	end

	local template = _buildBulletTemplate(weaponId)
	local cache = PartCacheModule.new(template, 100, folder)
	_partCaches[weaponId] = cache
	return cache
end

local function _buildCastBehavior(weaponId, character)
	local weapon = _getOrCreateWeaponInstance(weaponId)
	if not weapon then return nil end

	local behavior = FastCastRedux.newBehavior()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude

	local ignoreList = { workspace:FindFirstChild("CosmeticBulletsFolder") }
	if character then table.insert(ignoreList, character) end
	if weapon.viewmodel then table.insert(ignoreList, weapon.viewmodel) end
	rp.FilterDescendantsInstances = ignoreList

	behavior.RaycastParams = rp
	behavior.MaxDistance = weapon.range
	behavior.Acceleration = Vector3.new(0, 0, 0)
	behavior.CosmeticBulletProvider = _getOrCreatePartCache(weaponId)
	return behavior
end

function WeaponManager.ApplyKick(weaponId)
	local config = WeaponConfig.Weapons[weaponId]
	if not config then return end
	local kickX = _rng:NextNumber(-config.recoilKick.Y, config.recoilKick.Y)
	local kickY = config.recoilKick.X
	local kickZ = _rng:NextNumber(-config.recoilKick.Z, config.recoilKick.Z)
	local shake = config.cameraShake
	local shakeV = Vector3.new(
		_rng:NextNumber(-shake, shake),
		_rng:NextNumber(-shake, shake),
		_rng:NextNumber(-shake, shake)
	)
	_recoilSpring:Shove(Vector3.new(kickX, kickY, kickZ) * 5 + shakeV)
end

function WeaponManager.GetRecoilAngles(dt)
	local v = _recoilSpring:Update(dt)
	if v.Magnitude < 0.001 then return CFrame.new() end
	return CFrame.Angles(math.rad(v.Y), math.rad(v.X), math.rad(v.Z))
end

function WeaponManager.GetActiveWeapon()
	return _activeWeaponId and _clientWeapons[_activeWeaponId]
end

local function _applyAimAssist(camOrigin, direction)
	if not _G.DeviceController then return direction end
	local dev = _G.DeviceController
	local aimAssistEnabled = dev.IsMobile() or dev.IsConsole()
	--local aimAssistEnabled = true
	if not aimAssistEnabled then return direction end
	if not (_G.MonsterController and _G.MonsterController.GetActiveMonsters) then return direction end

	local CONE_ANGLE = math.rad(4) -- ±4 องศา
	local HEAD_BONUS = math.rad(1) -- หัวรับ cone กว้างกว่านิดหน่อย
	local bestPart, bestAngle = nil, CONE_ANGLE

	for _, m in ipairs(_G.MonsterController.GetActiveMonsters()) do
		local parts = {
			{ part = m.model:FindFirstChild("Head"),             bonus = HEAD_BONUS },
			{ part = m.model:FindFirstChild("UpperTorso"),       bonus = 0 },
			{ part = m.model:FindFirstChild("HumanoidRootPart"), bonus = 0 },
		}
		for _, entry in ipairs(parts) do
			local part = entry.part
			if part and part.Parent then
				local toTarget = (part.Position - camOrigin).Unit
				local angle = math.acos(math.clamp(direction:Dot(toTarget), -1, 1))
				if angle < bestAngle + entry.bonus then
					bestAngle = angle - entry.bonus
					bestPart = part
				end
			end
		end
	end

	return bestPart and (bestPart.Position - camOrigin).Unit or direction
end

function WeaponManager.GetFireOriginAndDirection()
	local hitPoint = Vector3.zero
	if _G.CharacterController and _G.CharacterController.GetAimPoint then
		hitPoint = _G.CharacterController.GetAimPoint()
	end

	local camOrigin = _camera.CFrame.Position
	local direction = _applyAimAssist(camOrigin, (hitPoint - camOrigin).Unit)
	local visualOrigin = camOrigin

	local activeWeapon = WeaponManager.GetActiveWeapon()
	if activeWeapon and activeWeapon.viewmodel then
		local muzzle = activeWeapon.viewmodel:FindFirstChild("MuzzlePoint", true)
		if muzzle and muzzle:IsA("Attachment") then
			visualOrigin = muzzle.WorldPosition
		end
	end

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ignoreList = { workspace:FindFirstChild("CosmeticBulletsFolder") }
	local localChar = game.Players.LocalPlayer.Character
	if localChar then table.insert(ignoreList, localChar) end
	if activeWeapon and activeWeapon.viewmodel then table.insert(ignoreList, activeWeapon.viewmodel) end
	rp.FilterDescendantsInstances = ignoreList

	local dist = (visualOrigin - camOrigin).Magnitude
	local muzzleHit = workspace:Raycast(camOrigin, (visualOrigin - camOrigin).Unit * dist, rp)
	if muzzleHit then visualOrigin = camOrigin end

	return visualOrigin, direction
end

function WeaponManager.SetActiveWeapon(character, weaponId)
	if _activeWeaponId and _clientWeapons[_activeWeaponId] then
		_clientWeapons[_activeWeaponId]:OnUnequip()
	end
	_activeWeaponId = weaponId
	if _activeWeaponId and _clientWeapons[_activeWeaponId] then
		_clientWeapons[_activeWeaponId]:OnEquip(character)
	end
end

function WeaponManager.RebuildAllBehaviors(character, loadoutIds)
	_loadoutIds = loadoutIds
	for _, weaponId in ipairs(loadoutIds or {}) do
		_getOrCreateWeaponInstance(weaponId)
		_castBehaviors[weaponId] = _buildCastBehavior(weaponId, character)
	end
end

function WeaponManager.SpawnVisualBullet(weaponId, origin, direction, isLocal, isSpecial, targetPart, spreadSeed)
	local behavior = _castBehaviors[weaponId]
	local activeWeapon = _clientWeapons[weaponId]
	if not behavior or not activeWeapon then return end

	local bulletCfg = activeWeapon:GetBulletConfig(isSpecial)
	local rng = spreadSeed and Random.new(spreadSeed) or _rng

	task.spawn(function()
		for b = 1, activeWeapon.burstCount do
			if b > 1 then task.wait(activeWeapon.burstDelay) end

			local currentOrigin = origin
			if activeWeapon.GetFireOrigin then
				currentOrigin = activeWeapon:GetFireOrigin(b, origin, direction)
			end

			if isLocal then
				activeWeapon:OnFire(currentOrigin, direction, isSpecial)
				WeaponManager.ApplyKick(weaponId)
			else
				local assets = ReplicatedStorage:FindFirstChild("Assets")
				local gunFolder = assets and assets:FindFirstChild("Gun")
				local weaponFolder = gunFolder and gunFolder:FindFirstChild(weaponId)
				local soundFolder = weaponFolder and weaponFolder:FindFirstChild("Sounds")
				local shootSound = soundFolder and soundFolder:FindFirstChild("Shoot")
				if shootSound then
					local att = Instance.new("Attachment")
					att.Position = currentOrigin
					att.Parent = workspace.Terrain
					local snd = shootSound:Clone()
					snd.RollOffMaxDistance = 150
					snd.Parent = att
					snd:Play()
					game:GetService("Debris"):AddItem(att, math.max(snd.TimeLength, 2))
				end
			end

			local caster = activeWeapon._caster
			if not caster then return end

			local directionalCF = CFrame.new(Vector3.zero, direction)

			for _ = 1, activeWeapon.pelletCount do
				local spreadDir = direction
				if activeWeapon.spread > 0 then
					local spreadCF = CFrame.fromOrientation(0, 0, rng:NextNumber(0, _tau))
						* CFrame.fromOrientation(math.rad(rng:NextNumber(0, activeWeapon.spread)), 0, 0)
					spreadDir = (directionalCF * spreadCF).LookVector
				end

				local activeCast = caster:Fire(
					currentOrigin,
					spreadDir,
					spreadDir * activeWeapon.projectileSpeed,
					behavior
				)

				if activeCast then
					activeCast.UserData = { weaponId = weaponId, isSpecial = isSpecial, targetPart = targetPart }

					if activeWeapon._callHook then
						activeWeapon:_callHook("OnFire", currentOrigin, spreadDir, activeCast)
					end

					local bullet = activeCast.RayInfo.CosmeticBulletObject
					if bullet then
						bullet.Color = bulletCfg.color
						bullet.Size = bulletCfg.size

						local trail = bullet:FindFirstChildOfClass("Trail")
						if trail then
							trail.Color = bulletCfg.trailColors
							trail.Transparency = bulletCfg.trailAlpha
							trail.WidthScale = bulletCfg.trailWidth
							trail.Lifetime = bulletCfg.trailLife
						end

						local gui = bullet:FindFirstChildOfClass("BillboardGui")
						if gui then
							local dot = gui:FindFirstChild("Dot")
							if bulletCfg.dotColor then
								if dot then dot.BackgroundColor3 = bulletCfg.dotColor end
								if bulletCfg.dotSize then gui.Size = bulletCfg.dotSize end
								gui.Enabled = true
							else
								gui.Enabled = false
							end
						end
					end
				end
			end
		end
	end)
end

function WeaponManager.FireImpact(weaponId, position, normal, isSpecial)
	local inst = _clientWeapons[weaponId]
	if not inst then return end
	if isSpecial then
		inst:OnSpecialImpact(position, normal)
	else
		inst:OnImpact(position, normal)
	end
end

function WeaponManager.HandleServerResponse(weaponId, extraData, isLocalPlayer)
	if type(extraData) ~= "table" then return end
	local phase = extraData.Phase

	if phase == "Fire" then
		if isLocalPlayer then return end
		WeaponManager.SpawnVisualBullet(weaponId, extraData.origin, extraData.direction, false, extraData.isSpecial, nil, extraData.spreadSeed)
	elseif phase == "Impact" then
		if not isLocalPlayer then
			WeaponManager.FireImpact(weaponId, extraData.position, extraData.normal, extraData.isSpecial)
		end

		if isLocalPlayer and extraData.hitEnemy then
			if _G.CrosshairUIController then
				_G.CrosshairUIController.ShowHitMarker(extraData.isHeadshot)
			end
		end
	else
		local inst = _clientWeapons[weaponId]
		if inst then
			if inst.OnCustomResponse then
				inst:OnCustomResponse(phase, extraData)
			end
			if inst._behaviors then
				for _, behavior in pairs(inst._behaviors) do
					if behavior.OnCustomResponse then
						behavior:OnCustomResponse(phase, extraData)
					end
				end
			end
		end
	end
end

function WeaponManager.ConsumeSpecialShot(weaponId)
	local inst = _clientWeapons[weaponId]
	if inst and inst.ConsumeSpecial then
		return inst:ConsumeSpecial()
	end
	return false
end

function WeaponManager.PlayReloadAnim(weaponId)
	local inst = _clientWeapons[weaponId]
	if inst then inst:OnReload() end
end

function WeaponManager.ApplyModifiers(weaponId, modifiers)
	local inst = _getOrCreateWeaponInstance(weaponId)
	if inst then inst:ApplyModifiers(modifiers) end
end

function WeaponManager.ApplyBehaviors(weaponId, behaviors)
	local inst = _getOrCreateWeaponInstance(weaponId)
	if inst then
		for key, mods in pairs(behaviors) do
			inst:AttachBehavior(key, mods)
		end
	end
end

function WeaponManager.HandleAltFireRequestLocally(weaponId)
	local inst = _clientWeapons[weaponId]
	if inst and inst.OnAltFire then
		inst:OnAltFire()
	end
end

function WeaponManager.CanAltFire(weaponId)
	local inst = _clientWeapons[weaponId]
	if inst and inst.CanAltFire then
		return inst:CanAltFire()
	end
	return false
end

function WeaponManager.CanReload(weaponId)
	local activeWeapon = _clientWeapons[weaponId]
	if not activeWeapon then return false end
	local ammo = _ammoState[weaponId]
	if not ammo then return false end
	return ammo.current < activeWeapon.magazineSize and ammo.reserve > 0
end

function WeaponManager.AttemptFire(weaponId, origin, direction, spreadSeed)
	local activeWeapon = _clientWeapons[weaponId]
	if not activeWeapon then return false end

	local now = tick()
	if now - _lastFireTime < activeWeapon.fireRate then return false end

	local ammo = _ammoState[weaponId]
	if not ammo or ammo.current <= 0 then return false end

	_lastFireTime = now

	local isSpecial = WeaponManager.ConsumeSpecialShot(weaponId)
	WeaponManager.SpawnVisualBullet(weaponId, origin, direction, true, isSpecial, nil, spreadSeed)

	local seq = (_fireSequences[weaponId] or 0) + 1
	_fireSequences[weaponId] = seq

	ammo.current = math.max(0, ammo.current - 1)

	return true, seq, isSpecial
end

function WeaponManager.ResetFireState()
	_lastFireTime = 0
end

function WeaponManager.IncrementFireToken()
	_currentFireToken = _currentFireToken + 1
end

function WeaponManager.GetCurrentFireToken()
	return _currentFireToken
end

function WeaponManager.IsReloadPending()
	return _isReloadPending
end

function WeaponManager.SetReloadPending(state)
	_isReloadPending = state
end

function WeaponManager.GetAmmoState(weaponId)
	local ammo = _ammoState[weaponId]
	if not ammo then return 0, 0 end
	return ammo.current, ammo.reserve
end

function WeaponManager.SetAllAmmoStates(states)
	for wId, ammo in pairs(states) do
		_ammoState[wId] = { current = ammo.current, reserve = ammo.reserve }
	end
end

function WeaponManager.UpdateAmmoStateFromNetwork(payload)
	local targetId = payload.weaponId or _activeWeaponId
	if not targetId then return end

	local currentSeq = _fireSequences[targetId] or 0
	if payload.ackSequence then
		_ackSequences[targetId] = math.max(_ackSequences[targetId] or 0, payload.ackSequence)
	else
		_ackSequences[targetId] = currentSeq
	end

	local unacked = math.max(0, currentSeq - (_ackSequences[targetId] or 0))
	local predictedAmmo = math.max(0, payload.current - unacked)

	_ammoState[targetId] = { current = predictedAmmo, reserve = payload.reserve }
end

function WeaponManager.GetLoadoutIds()
	return _loadoutIds
end

function WeaponManager.Init()
	_loadClassRegistry()

	task.spawn(function()
		local gameFolder = workspace:WaitForChild("Game", 10)
		if gameFolder then
			gameFolder:GetAttributeChangedSignal("IsSlowMotion"):Connect(function()
				_isTimeStopped = gameFolder:GetAttribute("IsSlowMotion") or false
				for cast in pairs(_clientActiveCasts) do
					if _isTimeStopped then cast:Pause() else cast:Resume() end
				end
			end)
			_isTimeStopped = gameFolder:GetAttribute("IsSlowMotion") or false
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		local scaledDt = _isTimeStopped and (dt * 0.1) or dt
		for _, inst in pairs(_clientWeapons) do
			if inst._altFireCooldownTimer and inst._altFireCooldownTimer > 0 then
				inst._altFireCooldownTimer = math.max(0, inst._altFireCooldownTimer - scaledDt)
			end
		end
	end)
end

return WeaponManager