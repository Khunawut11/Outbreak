local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ActionBase = require(script.Parent.Parent.ActionBase)

local DashAction = setmetatable({}, { __index = ActionBase })
DashAction.__index = DashAction

function DashAction.new(config)
	local self = setmetatable(ActionBase.new(config), DashAction)
	return self
end

function DashAction:Predict(character, payload)
	if not ActionBase.Predict(self, character, payload) then return false end

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end

	local dashDir = (payload and typeof(payload.direction) == "Vector3") and payload.direction or hrp.CFrame.LookVector

	local att = Instance.new("Attachment")
	att.Name = "DashAtt"
	att.Parent = hrp

	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = 100000
	lv.VectorVelocity = dashDir * self.config.speed
	lv.Parent = hrp

	Debris:AddItem(lv, self.config.duration)
	Debris:AddItem(att, self.config.duration)

	DashAction.PlayVisuals(game.Players.LocalPlayer, payload, self.config)
	return true
end

function DashAction.PlayVisuals(caster, payload, config)
	if not caster or not caster.Character or not config then return end
	local hrp = caster.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local att = Instance.new("Attachment")
	att.Parent = hrp
	local trail = Instance.new("ParticleEmitter")
	trail.Color = ColorSequence.new(Color3.fromRGB(200, 200, 255))
	trail.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 0)})
	trail.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1)})
	trail.Lifetime = NumberRange.new(0.2, 0.4)
	trail.Speed = NumberRange.new(0)
	trail.Rate = 50
	trail.Parent = att

	task.delay(config.duration, function()
		trail.Enabled = false
		Debris:AddItem(att, 1)
	end)
end

return DashAction