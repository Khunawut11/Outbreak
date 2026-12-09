local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local FastCastRedux = require(ReplicatedStorage.Util.FastCastRedux)
local MonsterBase = require(script.Parent.Parent.MonsterBase)
local MonsterStateManager = require(script.Parent.Parent.MonsterStateManager)
local GameLoopConfig = require(ReplicatedStorage.Shared.GameLoopConfig)

local Trickster = setmetatable({}, { __index = MonsterBase })
Trickster.__index = Trickster

local IDEAL_RANGE = 35
local RETREAT_RANGE = 20
local POISON_DAMAGE_TICK = 3

local function _scaleStat(s, level)
	if not s then return nil end
	local v = s.base + s.perLevel * level
	if s.max then v = math.min(s.max, v) end
	if s.min then v = math.max(s.min, v) end
	return v
end

function Trickster.new(position, difficultyLevel)
	local self = setmetatable(MonsterBase.new("Trickster", position, difficultyLevel), Trickster)
	self.attackRange = 45
	self._isRetreating = false

	local scale = GameLoopConfig.StatScale["Trickster"] and GameLoopConfig.StatScale["Trickster"].custom or {}
	self.poisonRadius   = _scaleStat(scale.poisonRadius, self.difficultyLevel) or 8
	self.poisonDuration = _scaleStat(scale.poisonDuration, self.difficultyLevel) or 6.0

	self:_initCaster()
	return self
end

function Trickster:_initCaster()
	self._caster = FastCastRedux.new()
	self._castBehavior = FastCastRedux.newBehavior()

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	local activeFolder = workspace:FindFirstChild("ActiveMonsters")
	params.FilterDescendantsInstances = {self.model, activeFolder}
	self._castBehavior.RaycastParams = params
	self._castBehavior.Acceleration = Vector3.new(0, -workspace.Gravity, 0)

	self._caster.RayHit:Connect(function(cast, result, velocity, bullet)
		if bullet then bullet:Destroy() end
		if MonsterStateManager.GetState(self.model, "IsDead") then return end
		self:_createPoisonPool(result.Position, result.Normal)
	end)
end

function Trickster:_createPoisonPool(position, normal)
	local pool = Instance.new("Part")
	pool.Name = "PoisonPool"
	pool.Shape = Enum.PartType.Cylinder
	pool.Size = Vector3.new(0.4, self.poisonRadius * 2, self.poisonRadius * 2)
	pool.Color = Color3.fromRGB(50, 255, 50)
	pool.Material = Enum.Material.Neon
	pool.Transparency = 0.6
	pool.Anchored = true
	pool.CanCollide = false
	pool.CFrame = CFrame.lookAt(position, position + normal) * CFrame.Angles(0, math.pi/2, 0)
	pool.Parent = workspace

	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Color = ColorSequence.new(Color3.fromRGB(100, 255, 100))
	bubbles.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0)})
	bubbles.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
	bubbles.Speed = NumberRange.new(2, 5)
	bubbles.Lifetime = NumberRange.new(1, 2)
	bubbles.Rate = 15
	bubbles.EmissionDirection = Enum.NormalId.Right
	bubbles.Parent = pool

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(50, 255, 50)
	light.Range = self.poisonRadius * 1.5
	light.Brightness = 2
	light.Parent = pool

	task.spawn(function()
		local timer = 0
		local hitCache = {}

		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {workspace:FindFirstChild("ActiveMonsters") or {}}

		while timer < self.poisonDuration and pool.Parent do
			local gameFolder = workspace:FindFirstChild("Game")
			if gameFolder and gameFolder:GetAttribute("IsPaused") then
				task.wait(0.5)
				continue
			end

			timer += (gameFolder and gameFolder:GetAttribute("IsSlowMotion")) and 0.05 or 0.5
			table.clear(hitCache)

			local hits = workspace:GetPartBoundsInRadius(position, self.poisonRadius, params)
			for _, hit in ipairs(hits) do
				local char = hit.Parent
				local hum = char and char:FindFirstChildOfClass("Humanoid")

				if hum and hum.Health > 0 and not hitCache[char] then
					if _G.StateManagerService and _G.StateManagerService.GetState(char, "IsInvincible") then
						continue 
					end
					hitCache[char] = true
					hum:TakeDamage(POISON_DAMAGE_TICK)
				end
			end
			task.wait(0.5)
		end

		if pool.Parent then
			bubbles.Enabled = false
			task.wait(2)
			pool:Destroy()
		end
	end)
end

function Trickster:GetMoveTarget(baseTargetPos, nearestDist, myPos)
	local targetPos = baseTargetPos

	if nearestDist < RETREAT_RANGE then
		self._isRetreating = true
		local awayVector = (myPos - baseTargetPos).Unit
		targetPos = myPos + (awayVector * 15)
	elseif nearestDist > IDEAL_RANGE then
		self._isRetreating = false
		targetPos = baseTargetPos
	else
		self._isRetreating = false
		local rightVector = CFrame.new(myPos, baseTargetPos).RightVector
		local strafeDir = math.random() > 0.5 and 1 or -1
		targetPos = myPos + (rightVector * 15 * strafeDir)
	end

	return targetPos
end

function Trickster:DoAttack()
	if not self._caster then return end
	MonsterStateManager.SetAttacking(self.model, true)

	if self.humanoid then
		self.humanoid.WalkSpeed = 0
	end

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local monsterRemote = remotes and remotes:FindFirstChild("MonsterRemote")

	if monsterRemote then
		monsterRemote:FireAllClients("PlayAttack", { model = self.model, duration = 1.47 })
	end

	task.spawn(function()
		self:_waitPauseable(1.47)

		if MonsterStateManager.GetState(self.model, "IsDead") or MonsterStateManager.GetState(self.model, "IsStunned") or not self.model.Parent then 
			MonsterStateManager.SetAttacking(self.model, false)
			return 
		end

		local myPos = self.model.PrimaryPart.Position
		local targetPos = self.target and self.target.PrimaryPart and self.target.PrimaryPart.Position

		if targetPos then
			local startPos = myPos + Vector3.new(0, 3, 0)
			local d = targetPos - startPos
			local flightTime = math.clamp(d.Magnitude / 35, 0.8, 2.5)

			local vx = d.X / flightTime
			local vz = d.Z / flightTime
			local vy = (d.Y + 0.5 * workspace.Gravity * flightTime * flightTime) / flightTime

			local velocity = Vector3.new(vx, vy, vz)
			self._caster:Fire(startPos, velocity.Unit, velocity.Magnitude, self._castBehavior)

			if monsterRemote then
				monsterRemote:FireAllClients("SpawnProjectile", {
					model = self.model,
					startPos = startPos,
					velocity = velocity
				})
			end
		end

		if self.humanoid and not MonsterStateManager.GetState(self.model, "IsStunned") then
			self.humanoid.WalkSpeed = self.walkSpeed
		end

		self:_waitPauseable(self.attackRate)
		MonsterStateManager.SetAttacking(self.model, false)
	end)
end

return Trickster