local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MonsterBase = require(script.Parent.Parent.MonsterBase)
local MonsterStateManager = require(script.Parent.Parent.MonsterStateManager)
local GameLoopConfig = require(ReplicatedStorage.Shared.GameLoopConfig)

local Charger = setmetatable({}, { __index = MonsterBase })
Charger.__index = Charger

local CHARGE_RANGE = 25
local CHARGE_SPEED_MULT = 3.5
local STUN_DURATION = 3.0

local function _scaleStat(s, level)
	if not s then return nil end
	local v = s.base + s.perLevel * level
	if s.max then v = math.min(s.max, v) end
	if s.min then v = math.max(s.min, v) end
	return v
end

function Charger.new(position, difficultyLevel)
	local self = setmetatable(MonsterBase.new("Charger", position, difficultyLevel), Charger)
	self.grabbed = {}
	self.grabCount = 0

	local scale = GameLoopConfig.StatScale["Charger"] or {}
	self.preAttackDelay = 1.5
	self.maxGrabs       = math.floor(_scaleStat(scale.maxGrabs, self.difficultyLevel) or 3)

	return self
end

function Charger:_releaseAllGrabbed(pushDir, totalImpulse)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local monsterRemote = remotes and remotes:FindFirstChild("MonsterRemote")

	for char, data in pairs(self.grabbed) do
		if data.weld then data.weld:Destroy() end

		if pushDir and data.root and totalImpulse then
			task.defer(function() data.root:ApplyImpulse(pushDir * data.mass * totalImpulse) end)
		end

		if data.hum and data.hum.Parent then
			data.hum.PlatformStand = data.oldStand
		end

		if data.monsterData and not MonsterStateManager.GetState(char, "IsDead") then
			MonsterStateManager.SetStunned(char, false)
			data.monsterData.humanoid.WalkSpeed = data.monsterData.walkSpeed
		end

		if _G.StateManagerService and data.hum and data.hum.Parent then
			_G.StateManagerService.SetStunned(data.hum.Parent, false)
			if data.chargerSetInvincible then
				_G.StateManagerService.SetInvincible(data.hum.Parent, false)
			end
		end

		if monsterRemote then
			monsterRemote:FireAllClients("GrabEnd", { model = self.model, target = char })
		end
	end

	table.clear(self.grabbed)
	self.grabCount = 0
end

function Charger:_internalAIUpdate()
	if MonsterStateManager.GetState(self.model, "IsStunned") then return 0.5 end

	local target, nearestDist, sleepTime = self:_getAITarget()
	if not target then 
		MonsterStateManager.SetIdle(self.model, true)
		return sleepTime 
	end

	if self.needParamsRefresh or self.lastKnownTarget ~= self.target then
		self.lastKnownTarget = self.target
		self.needParamsRefresh = false
		self:_refreshRayParams()
	end

	if nearestDist <= CHARGE_RANGE and not MonsterStateManager.GetState(self.model, "IsAttacking") and not MonsterStateManager.GetState(self.model, "IsCrawling") then
		MonsterStateManager.SetAttacking(self.model, true)

		self.chargeTask = task.spawn(function()
			self.humanoid.WalkSpeed = 0

			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local monsterRemote = remotes and remotes:FindFirstChild("MonsterRemote")

			if monsterRemote then
				monsterRemote:FireAllClients("Telegraph", { model = self.model, duration = self.preAttackDelay })
			end

			self:_waitPauseableOrStunned(self.preAttackDelay)

			if MonsterStateManager.GetState(self.model, "IsDead") or MonsterStateManager.GetState(self.model, "IsStunned") then 
				self.humanoid.WalkSpeed = 0
				MonsterStateManager.SetAttacking(self.model, false)
				return 
			end

			if monsterRemote then
				monsterRemote:FireAllClients("StartCharge", { model = self.model })
			end

			MonsterStateManager.SetCharging(self.model, true)
			self.humanoid.WalkSpeed = self.walkSpeed * CHARGE_SPEED_MULT

			local chargeTimer = 0
			local currentMaxDuration = 5.0
			self.grabCount = 0
			local bumpCache = {}
			local hitWall = false
			local hitWallNormal = Vector3.zero
			local hitWallPos = Vector3.zero

			local hitbox = self:_createHitbox(self.model.PrimaryPart, Vector3.new(8, 6, 8), CFrame.new(0, 0, -4))
			local overlapParams = OverlapParams.new()
			overlapParams.FilterType = Enum.RaycastFilterType.Exclude
			overlapParams.FilterDescendantsInstances = {self.model}
			hitbox.OverlapParams = overlapParams

			local hitCache = {} 

			hitbox.Touched:Connect(function(hit, hum)
				if self.isDestroyed or MonsterStateManager.GetState(self.model, "IsDead") then return end
				if hum and hum.Health > 0 then
					local char = hum.Parent
					if char and char ~= self.model and not self.grabbed[char] then

						local targetPlayer = game:GetService("Players"):GetPlayerFromCharacter(char)
						if targetPlayer and not targetPlayer:GetAttribute("IsPlaying") then
							return
						end

						if hitCache[char] then return end 
						hitCache[char] = true

						local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
						if root then
							if self.grabCount < self.maxGrabs then
								if _G.StateManagerService and _G.StateManagerService.GetState(char, "IsInvincible") then
									return
								end

								self.grabCount = self.grabCount + 1
								currentMaxDuration = currentMaxDuration + 1.5

								local grabbedMonster = _G.MonsterService and _G.MonsterService.GetMonster(char)

								if grabbedMonster then
									MonsterStateManager.SetStunned(char, true)
									if grabbedMonster.humanoid then
										grabbedMonster.humanoid.WalkSpeed = 0
									end
								end

								self.grabbed[char] = {
									root = root,
									hum = hum,
									oldStand = hum.PlatformStand,
									mass = root.AssemblyMass,
									monsterData = grabbedMonster,
									chargerSetInvincible = true
								}

								hum.PlatformStand = true
								hum:TakeDamage(self.damage)

								if _G.StateManagerService then
									_G.StateManagerService.SetStunned(char, true)
									_G.StateManagerService.SetInvincible(char, true)
									local p = game:GetService("Players"):GetPlayerFromCharacter(char)
									if p and _G.WeaponService then
										_G.WeaponService.CancelPlayerReload(p)
									end
								end

								local weld = Instance.new("Weld")
								weld.Part0 = self.model.PrimaryPart
								weld.Part1 = root
								weld.C0 = CFrame.new(0, 0, -3.5 - (self.grabCount * 0.4)) 
								weld.C1 = CFrame.Angles(0, math.pi, 0)
								weld.Parent = self.model.PrimaryPart

								self.grabbed[char].weld = weld

								if monsterRemote then
									monsterRemote:FireAllClients("GrabStart", { model = self.model, target = char })
								end
							else
								if not bumpCache[char] then
									bumpCache[char] = true
									if not (_G.StateManagerService and _G.StateManagerService.GetState(char, "IsInvincible")) then
										hum:TakeDamage(self.damage)
									end
									local bumpDir = (self.model.PrimaryPart.CFrame.LookVector + Vector3.new(0, 0.5, 0)).Unit
									task.defer(function()
										root:ApplyImpulse(bumpDir * root.AssemblyMass * 80)
									end)
								end
							end
						end
					end
				end
			end)

			hitbox:Start()

			local wallParams = RaycastParams.new()
			wallParams.FilterType = Enum.RaycastFilterType.Exclude
			local gameFolder = workspace:FindFirstChild("Game")

			while MonsterStateManager.GetState(self.model, "IsCharging") and chargeTimer < currentMaxDuration 
				and not MonsterStateManager.GetState(self.model, "IsDead")
				and not MonsterStateManager.GetState(self.model, "IsStunned") do
				table.clear(hitCache) 

				if gameFolder and gameFolder:GetAttribute("IsPaused") then
					task.wait(0.1)
					continue
				end

				chargeTimer += (gameFolder and gameFolder:GetAttribute("IsSlowMotion")) and 0.01 or 0.1

				local myCFrame = self.model.PrimaryPart.CFrame

				local flatLook = Vector3.new(myCFrame.LookVector.X, 0, myCFrame.LookVector.Z)
				if flatLook.Magnitude > 0.01 then
					flatLook = flatLook.Unit
				else
					flatLook = myCFrame.LookVector
				end

				self.humanoid:MoveTo(myCFrame.Position + (flatLook * 10))

				local excludeList = {self.model}
				for char, _ in pairs(self.grabbed) do
					table.insert(excludeList, char)
				end
				wallParams.FilterDescendantsInstances = excludeList

				local rayLength = 4.0 + (self.grabCount * 1.5)
				local wallRay = workspace:Raycast(myCFrame.Position, flatLook * rayLength, wallParams)

				if wallRay then
					local hitModel = wallRay.Instance:FindFirstAncestorOfClass("Model")
					if not (hitModel and hitModel:FindFirstChild("Humanoid")) then
						hitWall = true
						hitWallNormal = wallRay.Normal
						hitWallPos = wallRay.Position
						break
					end
				end

				task.wait(0.1)
			end

			hitbox:Stop()
			MonsterStateManager.SetCharging(self.model, false)

			if MonsterStateManager.GetState(self.model, "IsDead") or self.isDestroyed then
				return
			end

			if MonsterStateManager.GetState(self.model, "IsStunned") then
				self.humanoid.WalkSpeed = 0
				self:_releaseAllGrabbed()
				MonsterStateManager.SetAttacking(self.model, false)
				return
			end

			if not MonsterStateManager.GetState(self.model, "IsDead") then

				if monsterRemote then
					monsterRemote:FireAllClients("EndCharge", { model = self.model })
				end

				if hitWall then
					if monsterRemote and hitWallPos then
						monsterRemote:FireAllClients("WallHit", {
							model = self.model,
							position = hitWallPos,
							normal = hitWallNormal
						})
					end

					local wallSlamDamage = self.damage * 1.8
					local pushDir = (hitWallNormal + Vector3.new(0, 0.8, 0)).Unit

					for char, data in pairs(self.grabbed) do
						if data.hum then
							data.hum:TakeDamage(wallSlamDamage)
						end
					end

					self:_releaseAllGrabbed(pushDir, 100)
				else
					local pushDir = (self.model.PrimaryPart.CFrame.LookVector + Vector3.new(0, 0.5, 0)).Unit
					local totalImpulse = 150 + (self.grabCount * 120)
					local bonusDamage = self.damage * (self.grabCount * 0.5)

					for char, data in pairs(self.grabbed) do
						if data.hum and bonusDamage > 0 then
							data.hum:TakeDamage(bonusDamage)
						end
					end

					self:_releaseAllGrabbed(pushDir, totalImpulse)
				end

				self:_applyStun()
			end

			self:_waitPauseableOrStunned(self.attackRate)
			MonsterStateManager.SetAttacking(self.model, false)
		end)
	end

	if not MonsterStateManager.GetState(self.model, "IsCharging") then
		local baseTargetPos = self.target.PrimaryPart.Position
		return self:MoveTowards(baseTargetPos, baseTargetPos, nearestDist, sleepTime)
	end

	return 0.15
end

function Charger:_applyStun()
	if MonsterStateManager.GetState(self.model, "IsStunned") or MonsterStateManager.GetState(self.model, "IsDead") then return end
	MonsterStateManager.SetStunned(self.model, true)
	self.humanoid.WalkSpeed = 0

	task.spawn(function()
		self:_waitPauseable(STUN_DURATION)
		if not MonsterStateManager.GetState(self.model, "IsDead") then
			MonsterStateManager.SetStunned(self.model, false)
			self.humanoid.WalkSpeed = self.walkSpeed
		end
	end)
end

function Charger:OnDeath()
	if self.chargeTask then
		task.cancel(self.chargeTask)
		self.chargeTask = nil
	end
	self:_releaseAllGrabbed()
	MonsterBase.OnDeath(self)
end

return Charger