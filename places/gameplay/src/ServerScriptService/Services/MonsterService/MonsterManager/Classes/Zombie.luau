local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MonsterBase = require(script.Parent.Parent.MonsterBase)
local MonsterStateManager = require(script.Parent.Parent.MonsterStateManager)

local Zombie = setmetatable({}, { __index = MonsterBase })
Zombie.__index = Zombie

local FLANK_SWITCH_TIME = 8 

function Zombie.new(position, difficultyLevel)
	local self = setmetatable(MonsterBase.new("Zombie", position, difficultyLevel), Zombie)
	self._flankAngle = math.random() * math.pi * 2
	self._flankRadius = math.random(4, 10)
	self._flankTimer = 0
	return self
end

function Zombie:GetMoveTarget(baseTargetPos, nearestDist, myPos)
	local now = tick()

	if now - self._flankTimer > FLANK_SWITCH_TIME then
		self._flankTimer = now
		self._flankAngle = math.random() * math.pi * 2
		self._flankRadius = math.random(4, 10)
	end

	local targetPos = baseTargetPos

	if nearestDist > 12 and nearestDist < 30 and math.abs(myPos.Y - baseTargetPos.Y) < 8 then
		targetPos = baseTargetPos + Vector3.new(
			math.cos(self._flankAngle) * self._flankRadius,
			0,
			math.sin(self._flankAngle) * self._flankRadius
		)
	end

	return targetPos
end

function Zombie:DoAttack()
	MonsterStateManager.SetAttacking(self.model, true)

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if remotes and remotes:FindFirstChild("MonsterRemote") then
		remotes.MonsterRemote:FireAllClients("PlayAttack", { model = self.model })
	end

	task.spawn(function()
		self:_waitPauseable(0.25)

		if MonsterStateManager.GetState(self.model, "IsDead") or MonsterStateManager.GetState(self.model, "IsStunned") or not self.model.Parent then 
			MonsterStateManager.SetAttacking(self.model, false)
			return 
		end

		local isCrawling = MonsterStateManager.GetState(self.model, "IsCrawling")
		local attackPart = isCrawling and self.model.PrimaryPart or self.model:FindFirstChild("Right Arm")

		if attackPart then
			local hitbox = self:_createHitbox(attackPart, Vector3.new(4, 4, 4))
			local hitCache = {} 

			hitbox.Touched:Connect(function(hit, hum)
				if hum and hum.Health > 0 then
					local char = hum.Parent
					local activeMonstersFolder = workspace:FindFirstChild("ActiveMonsters")

					if char and not char:IsDescendantOf(activeMonstersFolder or workspace) then
						if hitCache[char] then return end 
						if _G.StateManagerService and _G.StateManagerService.GetState(char, "IsInvincible") then
							return 
						end

						hitCache[char] = true 
						hum:TakeDamage(self.damage)
					end
				end
			end)

			hitbox:Start()
			self:_waitPauseable(0.4)
			hitbox:Stop()
		end

		local postAttackDelay = math.max(0.1, self.attackRate - 0.65)
		self:_waitPauseable(postAttackDelay)

		MonsterStateManager.SetAttacking(self.model, false)
	end)
end

return Zombie