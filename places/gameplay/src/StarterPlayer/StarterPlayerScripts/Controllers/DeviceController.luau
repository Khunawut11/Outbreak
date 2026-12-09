local UserInputService = game:GetService("UserInputService")

local DeviceController = {}

-- ตรวจ platform ครั้งเดียวตอน require
local _isMobile  = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local _isConsole = UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
local _isPC      = not _isMobile and not _isConsole
local _platform  = _isMobile and "Mobile" or (_isConsole and "Console" or "PC")

-- ─── Public API ────────────────────────────────────────────

function DeviceController.GetPlatform()
	return _platform
end

function DeviceController.IsMobile()
	return _isMobile
end

function DeviceController.IsConsole()
	return _isConsole
end

function DeviceController.IsPC()
	return _isPC
end

function DeviceController.Init()
	_G.DeviceController = DeviceController
	print(("[DeviceController] Platform detected: %s"):format(_platform))
end


return DeviceController
