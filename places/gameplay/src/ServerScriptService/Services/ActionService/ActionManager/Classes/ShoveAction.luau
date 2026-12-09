local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ActionBase = require(script.Parent.Parent.ActionBase)

local MuchachoHitbox = require(ReplicatedStorage.Util.MuchachoHitbox)

local ShoveAction = setmetatable({}, { __index = ActionBase })
ShoveAction.__index = ShoveAction

function ShoveAction.new(config)
	local self = setmetatable(ActionBase.new(config), ShoveAction)
	return self
end

function ShoveAction:Execute()
	if not ActionBase.Execute(self) then return false end

	local character = self._owner.Character
	if not character then return false end

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end

	if _G.StateManagerService then
		_G.StateManagerService.SetActing(character, true)
		task.delay(0.4, function()
			if character then _G.StateManagerService.SetActing(character, false) end
		end)
	end

	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.FilterDescendantsInstances = {character, workspace:FindFirstChild("CosmeticBulletsFolder")}

	local hitbox = MuchachoHitbox.CreateHitbox()
	hitbox.CFrame = hrp 
	hitbox.Offset = CFrame.new(0, 0, -self.config.range)
	hitbox.Size = self.config.hitboxSize
	hitbox.OverlapParams = overlapParams
	hitbox.DetectionMode = "Default"
	hitbox.Visualizer = false

	local hitChars = {}

	hitbox.Touched:Connect(function(hit, humanoid)
		local hitChar = humanoid.Parent
		if hitChar and not hitChars[hitChar] then
			local targetHrp = hitChar:FindFirstChild("HumanoidRootPart")

			if humanoid.Health > 0 and targetHrp then
				hitChars[hitChar] = true
				humanoid:TakeDamage(self.config.damage)

				humanoid:ChangeState(Enum.HumanoidStateType.Physics)

				local mass = targetHrp.AssemblyMass
				local impulseVector = ((hrp.CFrame.LookVector * self.config.knockbackForce) + Vector3.new(0, 10, 0)) * mass
				targetHrp:ApplyImpulse(impulseVector)

				task.delay(0.3, function()
					if humanoid and humanoid.Parent and humanoid.Health > 0 then
						humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
					end
				end)
			end
		end
	end)

	hitbox:Start()

	task.delay(0.25, function()
		hitbox:Stop()
	end)

	return true
end

return ShoveAction