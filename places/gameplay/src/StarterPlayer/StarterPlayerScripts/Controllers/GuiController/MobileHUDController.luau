local Players = game:GetService("Players")

local MobileHUDController = {}

function MobileHUDController.Init()
	_G.MobileHUDController = MobileHUDController

	if not _G.DeviceController.IsMobile() then return end

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local mobileHud = playerGui:WaitForChild("MoblieHUD")

	mobileHud.Enabled = true

	local frame = mobileHud:WaitForChild("Frame")

	local function bindButton(buttonName, actionName, holdable)
		local btn = frame:WaitForChild(buttonName)
		btn.MouseButton1Down:Connect(function()
			_G.InputController.FireAction(actionName, true)
		end)
		if holdable then
			btn.MouseButton1Up:Connect(function()
				_G.InputController.FireAction(actionName, false)
			end)
		end
	end

	bindButton("FireButton",    "WeaponShoot",   true)
	bindButton("AltFireButton", "WeaponAltFire", false)
	bindButton("ReloadButton",  "WeaponReload",  false)
	bindButton("DashButton",    "ActionDash",    false)
	bindButton("Slot1Button",   "WeaponSlot1",   false)
	bindButton("Slot2Button",   "WeaponSlot2",   false)
	bindButton("Slot3Button",   "WeaponSlot3",   false)
	bindButton("Slot4Button",   "WeaponSlot4",   false)
end

return MobileHUDController