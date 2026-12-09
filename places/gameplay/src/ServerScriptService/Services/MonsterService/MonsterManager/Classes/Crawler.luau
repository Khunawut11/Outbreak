local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MonsterBase = require(script.Parent.Parent.MonsterBase)
local MonsterStateManager = require(script.Parent.Parent.MonsterStateManager)
local GameLoopConfig = require(ReplicatedStorage.Shared.GameLoopConfig)

local Crawler = setmetatable({}, { __index = MonsterBase })
Crawler.__index = Crawler

local function _scaleStat(s, level)
	if not s then return nil end
	local v = s.base + s.perLevel * level
	if s.max then v = math.min(s.max, v) end
	if s.min then v = math.max(s.min, v) end
	return v
end

function Crawler.new(position, difficultyLevel)
	local self = setmetatable(MonsterBase.new("Crawler", position, difficultyLevel), Crawler)

	local scale = GameLoopConfig.StatScale["Crawler"] and GameLoopConfig.StatScale["Crawler"].custom or {}
	self.leapForce = _scaleStat(scale.leapForce, self.difficultyLevel) or 40

	return self
end

function Crawler:DoAttack()
	MonsterStateManager.SetAttacking(self.model, true)

	if self.humanoid then
		self.humanoid.WalkSpeed = 0
	end

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local monsterRemote = remotes and remotes:FindFirstChild("MonsterRemote")

	if monsterRemote then
		monsterRemote:FireAllClients("PlayAttack", { model = self.model })
	end

	task.spawn(function()
		self:_waitPauseable(1.16)

		if MonsterStateManager.GetState(self.model, "IsDead") or MonsterStateManager.GetState(self.model, "IsStunned") or not self.model.Parent then 
			MonsterStateManager.SetAttacking(self.model, false)
			return 
		end

		local myPos = self.model.PrimaryPart.Position
		local targetPos = self.target and self.target.PrimaryPart and self.target.PrimaryPart.Position or myPos
		local direction = (targetPos - myPos).Unit

		self.humanoid.Jump = true
		self.model.PrimaryPart:ApplyImpulse(Vector3.new(direction.X * self.leapForce, 25, direction.Z * self.leapForce) * self.model.PrimaryPart.AssemblyMass)

		local hitbox = self:_createHitbox(self.model.PrimaryPart, Vector3.new(5, 5, 5), CFrame.new(0, 0, -2))
		local hitCache = {}

		hitbox.Touched:Connect(function(hit, hum)
			if hum and hum.Health > 0 then
				local char = hum.Parent
				if char and char ~= self.model then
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
		self:_waitPauseable(0.84)
		hitbox:Stop()

		if self.humanoid and not MonsterStateManager.GetState(self.model, "IsStunned") then
			self.humanoid.WalkSpeed = self.walkSpeed
		end

		self:_waitPauseable(self.attackRate)
		MonsterStateManager.SetAttacking(self.model, false)
	end)
end

return Crawler