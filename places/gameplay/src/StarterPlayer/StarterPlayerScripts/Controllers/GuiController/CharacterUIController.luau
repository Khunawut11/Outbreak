local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local CharacterUIController = {}

local _playerGui = nil
local _screenGui = nil
local _vignetteFrame = nil
local _damageTween = nil

local _localPlayer = Players.LocalPlayer
local _character = nil
local _humanoid = nil

local function _createDamageUI()
	_screenGui = Instance.new("ScreenGui")
	_screenGui.Name = "DamageUI"
	_screenGui.ResetOnSpawn = false
	_screenGui.IgnoreGuiInset = true
	_screenGui.DisplayOrder = 5
	_screenGui.Parent = _playerGui

	_vignetteFrame = Instance.new("Frame")
	_vignetteFrame.Size = UDim2.new(1, 0, 1, 0)
	_vignetteFrame.BackgroundColor3 = Color3.fromRGB(150, 0, 0) 
	_vignetteFrame.BackgroundTransparency = 1 
	_vignetteFrame.BorderSizePixel = 0
	_vignetteFrame.Active = false
	_vignetteFrame.Parent = _screenGui

	local gradient = Instance.new("UIGradient")
	-- 🌟 แก้ตรงนี้เป็นสีขาว เพื่อให้ขอบจอเป็นสีแดงตาม BackgroundColor3 ของ Frame ด้านบน
	gradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)) 
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),      
		NumberSequenceKeypoint.new(0.3, 1),    
		NumberSequenceKeypoint.new(0.7, 1),    
		NumberSequenceKeypoint.new(1, 0)       
	})
	gradient.Rotation = 45 
	gradient.Parent = _vignetteFrame
end

local function _playDamageEffect(intensity)
	if _damageTween then _damageTween:Cancel() end

	-- ความทึบของขอบจอขึ้นอยู่กับความแรงที่โดนตี (0.8 คือทึบสุด 0.1 คือใส)
	local targetTransparency = math.clamp(1 - intensity, 0.1, 0.8)

	-- เด้งแดงขึ้นมาทันที
	_vignetteFrame.BackgroundTransparency = targetTransparency

	-- แล้วค่อยๆ เฟดจางหายไป (ใช้เวลา 1.5 วิ)
	local fadeInfo = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	_damageTween = TweenService:Create(_vignetteFrame, fadeInfo, {BackgroundTransparency = 1})
	_damageTween:Play()
end

local function _onHealthChanged(newHealth)
	if not _humanoid then return end
	local maxHealth = _humanoid.MaxHealth
	local healthPercent = newHealth / maxHealth

	-- ถ้าเลือดลด (ไม่ได้เพิ่ม) และไม่ได้ตาย
	if newHealth > 0 and newHealth < _humanoid:GetAttribute("LastHealth") then
		local damageTaken = _humanoid:GetAttribute("LastHealth") - newHealth
		local damageIntensity = math.clamp(damageTaken / 50, 0.3, 1) -- ยิ่งโดนแรง ยิ่งมืดหนัก

		_playDamageEffect(damageIntensity)
	end

	_humanoid:SetAttribute("LastHealth", newHealth)
end

function CharacterUIController.Init()
	_G.CharacterUIController = CharacterUIController
	_playerGui = _localPlayer:WaitForChild("PlayerGui")

	_createDamageUI()

	_localPlayer.CharacterAdded:Connect(function(character)
		_character = character
		_humanoid = character:WaitForChild("Humanoid")
		_humanoid:SetAttribute("LastHealth", _humanoid.Health)

		_humanoid.HealthChanged:Connect(_onHealthChanged)
	end)

	if _localPlayer.Character then
		_character = _localPlayer.Character
		_humanoid = _character:WaitForChild("Humanoid")
		_humanoid:SetAttribute("LastHealth", _humanoid.Health)

		_humanoid.HealthChanged:Connect(_onHealthChanged)
	end
end

return CharacterUIController