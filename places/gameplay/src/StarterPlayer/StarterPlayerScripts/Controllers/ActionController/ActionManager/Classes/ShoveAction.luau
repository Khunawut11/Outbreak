local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ActionConfig = require(ReplicatedStorage.Shared.ActionConfig)
local ActionBase = require(script.Parent.Parent.ActionBase)

local ShoveAction = setmetatable({}, { __index = ActionBase })
ShoveAction.__index = ShoveAction

local _shoveAnimId = "rbxassetid://82565124359960"
local _loadedAnims = {}

function ShoveAction.new()
	local self = setmetatable(ActionBase.new(ActionConfig.Actions.Shove), ShoveAction)
	return self
end

function ShoveAction:Predict(character, payload)
	if not ActionBase.Predict(self, character, payload) then return false end

	if _G.WeaponController and _G.WeaponController.GetCurrentWeaponId() then
		if _G.WeaponManager then
			_G.WeaponManager.SetActiveWeapon(character, _G.WeaponController.GetCurrentWeaponId())
		end
	end

	ShoveAction.PlayVisuals(game.Players.LocalPlayer, payload)
	return true
end

function ShoveAction.PlayVisuals(caster, payload)
	if not caster or not caster.Character then return end
	local character = caster.Character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")

	if animator then
		local animTrack = _loadedAnims[animator]
		if not animTrack then
			local anim = Instance.new("Animation")
			anim.AnimationId = _shoveAnimId
			animTrack = animator:LoadAnimation(anim)
			_loadedAnims[animator] = animTrack
		end
		animTrack:Play(0.1, 1, 1.2)
	end
end

return ShoveAction