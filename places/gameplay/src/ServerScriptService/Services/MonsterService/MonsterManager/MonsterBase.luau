local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local Debris = game:GetService("Debris")

local MonsterConfig = require(ReplicatedStorage.Shared.MonsterConfig)
local GameLoopConfig = require(ReplicatedStorage.Shared.GameLoopConfig)
local MonsterStateManager = require(script.Parent.MonsterStateManager)
local MuchachoHitbox = require(
	ReplicatedStorage:FindFirstChild("MuchachoHitbox", true)
		or ReplicatedStorage.Util:FindFirstChild("MuchachoHitbox")
)

local MonsterBase = {}
MonsterBase.__index = MonsterBase

local JOINT_MAP = {
	["Left Arm"] = "Left Shoulder",
	["Right Arm"] = "Right Shoulder",
	["Left Leg"] = "Left Hip",
	["Right Leg"] = "Right Hip",
	["Head"] = "Neck",
}

local LOD_NEAR = 30
local LOD_MID = 80
local LOD_FAR = 200
local SIGHT_RANGE = 9999
local DIRECT_MOVE_RANGE = 20
local PATH_RECOMPUTE_MIN = 1.2
local STUCK_CHECK_EVERY = 1.5

local inCameraSet = {}
local _playerTargetCount = {}
local activeMonstersFolder = nil
local isInitialized = false

local function _incrementTarget(player)
	local id = player and player.UserId
	if id then _playerTargetCount[id] = (_playerTargetCount[id] or 0) + 1 end
end

local function _decrementTarget(player)
	local id = player and player.UserId
	if id then
		_playerTargetCount[id] = math.max(0, (_playerTargetCount[id] or 1) - 1)
	end
end

local function _getTargetCount(player)
	return player and (_playerTargetCount[player.UserId] or 0) or 0
end

function MonsterBase.Init()
	if isInitialized then return end
	isInitialized = true

	Players.PlayerRemoving:Connect(function(player)
		_playerTargetCount[player.UserId] = nil
	end)

	Players.PlayerAdded:Connect(function(player)
		_playerTargetCount[player.UserId] = 0
	end)

	task.spawn(function()
		local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)
		if not remotesFolder then return end

		local camRemote = remotesFolder:FindFirstChild("CameraLODRemote")
		if not camRemote then
			camRemote = Instance.new("RemoteEvent")
			camRemote.Name = "CameraLODRemote"
			camRemote.Parent = remotesFolder
		end

		camRemote.OnServerEvent:Connect(function(_player, visibleModels)
			if typeof(visibleModels) ~= "table" then return end
			for _, model in ipairs(visibleModels) do
				if typeof(model) == "Instance" then
					inCameraSet[model] = true
				end
			end
		end)

		local activeFolder = workspace:WaitForChild("ActiveMonsters")
		if activeFolder then
			activeFolder.ChildRemoved:Connect(function(child)
				inCameraSet[child] = nil
			end)
		end

		while true do
			task.wait(0.25)
			table.clear(inCameraSet)
		end
	end)

	activeMonstersFolder = workspace:FindFirstChild("ActiveMonsters")
	workspace.ChildAdded:Connect(function(child)
		if child.Name == "ActiveMonsters" then
			activeMonstersFolder = child
		end
	end)
end

local function _makeExcludeParams()
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	return p
end

local function _scaleStat(s, level)
	if not s then return nil end
	local v = s.base + s.perLevel * level
	if s.max then v = math.min(s.max, v) end
	if s.min then v = math.max(s.min, v) end
	return v
end

function MonsterBase.new(monsterName, position, difficultyLevel)
	if not isInitialized then
		MonsterBase.Init()
	end

	local self = setmetatable({}, MonsterBase)

	self.difficultyLevel = difficultyLevel or 0
	self.isDestroyed = false
	self.activeHitboxes = {}

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local monsterFolder = assets and assets:FindFirstChild("Monster")
	local specificFolder = monsterFolder and monsterFolder:FindFirstChild(monsterName)
	local modelFolder = specificFolder and specificFolder:FindFirstChild("Model")
	local template = modelFolder and modelFolder:FindFirstChild("Rig")

	if template then
		self.model = template:Clone()
		self.model.Name = monsterName
	else
		self.model = Instance.new("Model")
		self.model.Name = monsterName
		local part = Instance.new("Part")
		part.Name = "HumanoidRootPart"
		part.Size = Vector3.new(2, 2, 1)
		part.Position = position or Vector3.new(0, 5, 0)
		part.Anchored = false
		part.Parent = self.model
		local hum = Instance.new("Humanoid")
		hum.RigType = Enum.HumanoidRigType.R6
		hum.Parent = self.model
	end

	if not self.model.PrimaryPart then
		self.model.PrimaryPart = self.model:FindFirstChild("HumanoidRootPart")
	end

	if position and self.model.PrimaryPart then
		self.model:PivotTo(CFrame.new(position))
		task.spawn(function()
			task.wait()
			if self.model.PrimaryPart then
				self.model.PrimaryPart.Anchored = false
				if self.model.PrimaryPart:CanSetNetworkOwnership() then
					self.model.PrimaryPart:SetNetworkOwner(nil)
				end
			end
		end)
	end

	if not activeMonstersFolder then
		activeMonstersFolder = Instance.new("Folder")
		activeMonstersFolder.Name = "ActiveMonsters"
		activeMonstersFolder.Parent = workspace
	end
	self.model.Parent = activeMonstersFolder

	MonsterStateManager.SetDead(self.model, false)
	MonsterStateManager.SetStunned(self.model, false)
	MonsterStateManager.SetAttacking(self.model, false)
	MonsterStateManager.SetCrawling(self.model, false)
	MonsterStateManager.SetIdle(self.model, true)

	local configData = MonsterConfig.Monsters[monsterName]
	self.config = configData or {}

	local scale = GameLoopConfig.StatScale[monsterName] or {}
	local level = self.difficultyLevel

	self.maxHealth = _scaleStat(scale.maxHealth, level) or self.config.maxHealth or 100
	self.walkSpeed = _scaleStat(scale.walkSpeed, level) or self.config.walkSpeed or 12
	self.damage = _scaleStat(scale.damage, level) or self.config.damage or 10
	self.attackRate = _scaleStat(scale.attackRate, level) or self.config.attackRate or 1.5
	self.attackRange = _scaleStat(scale.attackRange, level) or self.config.attackRange or 4.5
	self.expReward = self.config.expReward or 1
	self.currentHealth = self.maxHealth

	self.limbHealth = {}
	if self.config.limbHealth then
		for k, v in pairs(self.config.limbHealth) do
			self.limbHealth[k] = v
		end
	end

	self.target = nil
	self.lastDamager = nil
	self.lastKnownTarget = nil
	self.lastComputeTime = 0
	self.nextComputeTime = tick()
	self.lastTargetPos = Vector3.zero
	self.waypoints = {}
	self.currentWpIndex = 1
	self.lastPos = position or Vector3.zero
	self.stuckTime = 0

	self.losParams = _makeExcludeParams()
	self.kneeParams = _makeExcludeParams()
	self.needParamsRefresh = true

	self.path = PathfindingService:CreatePath({
		AgentRadius = 1.5,
		AgentHeight = 5,
		AgentCanJump = true,
		AgentCanClimb = true,
		WaypointSpacing = 4,
	})

	self.humanoid = self.model:FindFirstChildOfClass("Humanoid")
	if self.humanoid then
		self.humanoid.MaxHealth = self.maxHealth
		self.humanoid.Health = self.maxHealth
		self.humanoid.BreakJointsOnDeath = false

		self.humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		self.humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff

		local gameFolder = workspace:FindFirstChild("Game")
		local isPaused = _G.GameLoopService and _G.GameLoopService.IsPaused()
		local isSlow = gameFolder and gameFolder:GetAttribute("IsSlowMotion")

		self.humanoid.WalkSpeed = isPaused and 0 or (isSlow and self.walkSpeed * 0.1) or self.walkSpeed

		self.humanoid.HealthChanged:Connect(function(newHealth)
			if newHealth < self.currentHealth then
				self:OnDamaged(self.currentHealth - newHealth)
			end
			self.currentHealth = newHealth
			if self.currentHealth <= 0 and not MonsterStateManager.GetState(self.model, "IsDead") then
				self:OnDeath()
			end
		end)
	end

	self.aiRoutine = task.spawn(function()
		task.wait(math.random() * 0.3)
		while not MonsterStateManager.GetState(self.model, "IsDead") do
			if self.isDestroyed then break end
			local sleepTime = self:_internalAIUpdate()
			task.wait(sleepTime or 0.15)
		end
	end)

	return self
end

function MonsterBase:ApplyDifficultyScaling(level)
end

function MonsterBase:_waitPauseable(duration)
	local gameFolder = workspace:FindFirstChild("Game")
	local timer = 0
	while timer < duration do
		task.wait(0.1)
		if self.isDestroyed then break end
		if gameFolder and gameFolder:GetAttribute("IsPaused") then continue end
		timer += gameFolder and gameFolder:GetAttribute("IsSlowMotion") and 0.01 or 0.1
	end
end

function MonsterBase:_waitPauseableOrStunned(duration)
	local gameFolder = workspace:FindFirstChild("Game")
	local timer = 0
	while timer < duration do
		task.wait(0.1)
		if self.isDestroyed then break end
		if MonsterStateManager.GetState(self.model, "IsStunned") then break end
		if gameFolder and gameFolder:GetAttribute("IsPaused") then continue end
		timer += gameFolder and gameFolder:GetAttribute("IsSlowMotion") and 0.01 or 0.1
	end
end

function MonsterBase:_refreshRayParams()
	self.needParamsRefresh = false

	local excludeBase = {self.model}
	if activeMonstersFolder then
		table.insert(excludeBase, activeMonstersFolder)
	end

	local losExclude = {table.unpack(excludeBase)}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then table.insert(losExclude, p.Character) end
	end
	self.losParams.FilterDescendantsInstances = losExclude

	local kneeExclude = {table.unpack(excludeBase)}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character and p.Character ~= self.target then
			table.insert(kneeExclude, p.Character)
		end
	end
	self.kneeParams.FilterDescendantsInstances = kneeExclude
end

function MonsterBase:_getLODSleep(dist)
	if inCameraSet[self.model] then return 0.10 end
	if dist < LOD_NEAR then return 0.10 end
	if dist < LOD_MID then return 0.20 end
	if dist < LOD_FAR then return 0.40 end
	return 1.0
end

function MonsterBase:_getAITarget()
	if _G.GameLoopService and _G.GameLoopService.IsPaused() then return nil, 0, 0.5 end
	if not self.humanoid or not self.model.PrimaryPart then return nil, 0, 0.5 end

	local gameFolder = workspace:FindFirstChild("Game")
	if gameFolder and gameFolder:GetAttribute("IsSlowMotion") then return nil, 0, 0.5 end

	local players = Players:GetPlayers()
	local myPos = self.model.PrimaryPart.Position

	local DIST_WEIGHT = 1.0
	local TARGET_WEIGHT = 40
	local bestScore = math.huge
	local bestChar = nil
	local bestDist = SIGHT_RANGE + 1

	for _, player in ipairs(players) do
		if player:GetAttribute("IsPlaying") then
			local char = player.Character
			if char and char.PrimaryPart then
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					local dist = (char.PrimaryPart.Position - myPos).Magnitude
					if dist <= SIGHT_RANGE then
						local load = _getTargetCount(player)
						local score = dist * DIST_WEIGHT + load * TARGET_WEIGHT
						if score < bestScore then
							bestScore = score
							bestChar = char
							bestDist = dist
						end
					end
				end
			end
		end
	end

	local sleepTime = self:_getLODSleep(bestDist)

	if self.target ~= bestChar then
		if self.target then
			local oldPlayer = Players:GetPlayerFromCharacter(self.target)
			_decrementTarget(oldPlayer)
		end
		self.target = bestChar
		if bestChar then
			local newPlayer = Players:GetPlayerFromCharacter(bestChar)
			_incrementTarget(newPlayer)
		end
	end

	if self.target and self.target.PrimaryPart then
		if self.needParamsRefresh or self.lastKnownTarget ~= self.target then
			self.lastKnownTarget = self.target
			self.needParamsRefresh = false
			self:_refreshRayParams()
		end
		return self.target, bestDist, sleepTime
	end

	return nil, bestDist, sleepTime
end

function MonsterBase:GetMoveTarget(baseTargetPos, nearestDist, myPos)
	return baseTargetPos
end

function MonsterBase:MoveTowards(baseTargetPos, targetPos, nearestDist, sleepTime)
	local myPos = self.model.PrimaryPart.Position
	local moveTarget = baseTargetPos

	local toTarget = targetPos - myPos
	local toTargetDist = toTarget.Magnitude
	local hasLOS = false

	if toTargetDist > 0.1 then
		local ray = workspace:Raycast(myPos, toTarget.Unit * toTargetDist, self.losParams)
		hasLOS = (ray == nil)
	end

	local safeFloor = true
	if hasLOS and toTargetDist > 3 then
		local checkAhead = myPos + toTarget.Unit * 3
		local floorRay = workspace:Raycast(checkAhead, Vector3.new(0, -7, 0), self.kneeParams)
		if not floorRay then
			safeFloor = false 
		end
	end

	if nearestDist < DIRECT_MOVE_RANGE and hasLOS and safeFloor and math.abs(myPos.Y - targetPos.Y) < 4 then
		self.waypoints = {}
		moveTarget = targetPos
	else
		local now = tick()
		local targetMoved = (self.lastTargetPos - baseTargetPos).Magnitude
		local shouldRecompute = (now >= self.nextComputeTime)
			or (targetMoved > 6 and (now - self.lastComputeTime) > PATH_RECOMPUTE_MIN)

		if shouldRecompute then
			self.lastComputeTime = now
			self.nextComputeTime = now + PATH_RECOMPUTE_MIN + (math.random() * 1.2)
			self.lastTargetPos = baseTargetPos

			local ok = pcall(function()
				self.path:ComputeAsync(myPos, targetPos)
			end)

			if ok and self.path.Status == Enum.PathStatus.Success then
				self.waypoints = self.path:GetWaypoints()
				self.currentWpIndex = 2
			else
				self.waypoints = {}
			end
		end

		if #self.waypoints > 0 then
			while self.currentWpIndex <= #self.waypoints do
				local wp = self.waypoints[self.currentWpIndex]
				local flatMy = Vector3.new(myPos.X, 0, myPos.Z)
				local flatWp = Vector3.new(wp.Position.X, 0, wp.Position.Z)
				if (flatMy - flatWp).Magnitude < 3 then
					self.currentWpIndex += 1
				else
					break
				end
			end

			local wp = self.waypoints[self.currentWpIndex]
			if wp then
				moveTarget = wp.Position
				if wp.Action == Enum.PathWaypointAction.Jump then
					self.humanoid.Jump = true
				end
			else
				self.waypoints = {}
				self.nextComputeTime = 0
			end
		end
	end

	local isMoving = (moveTarget - myPos).Magnitude > 2
	if isMoving and sleepTime > 0.2 then sleepTime = 0.2 end

	self.humanoid:MoveTo(moveTarget)

	local moveDir = moveTarget - myPos
	local flatDir = Vector3.new(moveDir.X, 0, moveDir.Z)
	if flatDir.Magnitude > 0.1 then
		local kneeHit = workspace:Raycast(myPos - Vector3.new(0, 1.5, 0), flatDir.Unit * 3, self.kneeParams)
		if kneeHit then self.humanoid.Jump = true end
	end

	local now = tick()
	if now - self.stuckTime > STUCK_CHECK_EVERY then
		self.stuckTime = now
		local flatMy = Vector3.new(myPos.X, 0, myPos.Z)
		local flatLast = Vector3.new(self.lastPos.X, 0, self.lastPos.Z)
		if (flatMy - flatLast).Magnitude < 0.5 then
			self.humanoid.Jump = true
		end
		self.lastPos = myPos
	end

	return sleepTime
end

function MonsterBase:DoAttack()
end

function MonsterBase:_createHitbox(cframePart, size, offset)
	local hitbox = MuchachoHitbox.CreateHitbox()
	hitbox.CFrame = cframePart
	hitbox.Size = size
	hitbox.Offset = offset or CFrame.new(0, 0, 0)
	hitbox.Visualizer = false
	hitbox.AutoDestroy = true
	hitbox.DetectionMode = "Default"

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	local excl = {self.model}
	if activeMonstersFolder then table.insert(excl, activeMonstersFolder) end
	params.FilterDescendantsInstances = excl
	hitbox.OverlapParams = params

	self.activeHitboxes[hitbox] = true

	local originalStop = hitbox.Stop
	hitbox.Stop = function(hbSelf)
		self.activeHitboxes[hbSelf] = nil
		if originalStop then
			originalStop(hbSelf)
		end
	end

	return hitbox
end

function MonsterBase:_internalAIUpdate()
	if MonsterStateManager.GetState(self.model, "IsStunned") then return 0.5 end

	local target, nearestDist, sleepTime = self:_getAITarget()
	if not target then 
		MonsterStateManager.SetChasing(self.model, false)
		MonsterStateManager.SetIdle(self.model, true)
		return sleepTime 
	end

	MonsterStateManager.SetIdle(self.model, false)

	if nearestDist <= self.attackRange and not MonsterStateManager.GetState(self.model, "IsAttacking") then
		MonsterStateManager.SetChasing(self.model, false)
		self:DoAttack()
	else
		if not MonsterStateManager.GetState(self.model, "IsAttacking") then
			MonsterStateManager.SetChasing(self.model, true)
		end
	end

	local baseTargetPos = target.PrimaryPart.Position
	local myPos = self.model.PrimaryPart.Position
	local targetPos = self:GetMoveTarget(baseTargetPos, nearestDist, myPos)

	return self:MoveTowards(baseTargetPos, targetPos, nearestDist, sleepTime)
end

function MonsterBase:OnDamaged(damageAmount)
end

function MonsterBase:OnHitPart(part, hitContext)
	if MonsterStateManager.GetState(self.model, "IsDead") then return end

	local damageAmount = hitContext.damage

	if hitContext.shooter and hitContext.shooter:IsA("Player") then
		self.lastDamager = hitContext.shooter
	end

	if self.limbHealth[part.Name] then
		self.limbHealth[part.Name] -= damageAmount
		if self.limbHealth[part.Name] <= 0 then
			self:_internalBreakLimb(part.Name, hitContext)
		end
	end
end

function MonsterBase:_internalBreakLimb(limbName, hitContext)
	local jointName = JOINT_MAP[limbName]
	if not jointName then return end

	local torso = self.model:FindFirstChild("Torso")
	if not torso then return end

	local joint = torso:FindFirstChild(jointName)
	if not joint then return end

	joint:Destroy()

	local limb = self.model:FindFirstChild(limbName)
	if limb then
		limb.CanCollide = true
		limb.Massless = false

		local pushDir = Vector3.new(0, 1, 0)
		local shooter = hitContext.shooter
		local hitResult = hitContext.result

		if hitResult and shooter and shooter.Character and shooter.Character.PrimaryPart then
			local sPos = shooter.Character.PrimaryPart.Position
			pushDir = ((hitResult.Position - sPos).Unit + Vector3.new(0, 0.8, 0)).Unit
		elseif hitResult then
			pushDir = (-hitResult.Normal + Vector3.new(0, 0.8, 0)).Unit
		end

		limb:ApplyImpulse(pushDir * limb.AssemblyMass * 50)
		limb:ApplyAngularImpulse(
			Vector3.new(math.random(-40, 40), math.random(-40, 40), math.random(-40, 40)) * limb.AssemblyMass
		)
		Debris:AddItem(limb, 3)
	end

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if remotes and remotes:FindFirstChild("MonsterRemote") then
		remotes.MonsterRemote:FireAllClients("LimbBroken", {
			model = self.model,
			limbName = limbName,
		})
	end

	if limbName == "Head" then
		if self.humanoid then self.humanoid.Health = 0 end
	elseif limbName == "Left Leg" or limbName == "Right Leg" then
		self.walkSpeed = math.max(2, self.walkSpeed - 10)
		MonsterStateManager.SetCrawling(self.model, true)
		if self.humanoid then
			local gameFolder = workspace:FindFirstChild("Game")
			local isPaused = _G.GameLoopService and _G.GameLoopService.IsPaused()
			local isSlow = gameFolder and gameFolder:GetAttribute("IsSlowMotion")
			self.humanoid.WalkSpeed = isPaused and 0 or (isSlow and self.walkSpeed * 0.1) or self.walkSpeed
		end
	end

	self.needParamsRefresh = true
end

function MonsterBase:OnDeath()
	MonsterStateManager.SetDead(self.model, true)

	if self.lastDamager and self.lastDamager:IsA("Player") then
		if self.onDiedCallback then
			self.onDiedCallback(self.lastDamager, self.expReward)
		end
	end

	if self.aiRoutine then
		task.cancel(self.aiRoutine)
		self.aiRoutine = nil
	end

	local modelRef = self.model
	task.defer(function()
		if modelRef and modelRef.Parent then
			for _, part in ipairs(modelRef:GetDescendants()) do
				if part:IsA("BasePart") then
					part.CanCollide = false
				end
			end
		end
	end)

	task.delay(3, function()
		self:Destroy()
	end)
end

function MonsterBase:Destroy()
	if self.isDestroyed then return end
	self.isDestroyed = true

	if self.target then
		local player = Players:GetPlayerFromCharacter(self.target)
		_decrementTarget(player)
		self.target = nil
	end

	if self.aiRoutine then
		task.cancel(self.aiRoutine)
		self.aiRoutine = nil
	end

	if not MonsterStateManager.GetState(self.model, "IsDead") then
		self:OnDeath()
	end

	if self.activeHitboxes then
		for hb, _ in pairs(self.activeHitboxes) do
			pcall(function() hb:Stop() end)
		end
		table.clear(self.activeHitboxes)
	end

	if self.model then
		self.model:Destroy()
	end
end

return MonsterBase