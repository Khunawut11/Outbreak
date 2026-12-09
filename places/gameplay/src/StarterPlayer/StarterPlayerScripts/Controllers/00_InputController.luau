local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InputConfig = require(ReplicatedStorage.Shared.InputConfig)

local InputController = {}
local _callbacks = {}

function InputController.Bind(actionName, callback)
	_callbacks[actionName] = callback
	local keys = InputConfig[actionName]
	if not keys then return end

	ContextActionService:BindAction(actionName, function(name, state, input)
		if state == Enum.UserInputState.Begin then
			callback(true, input)
		elseif state == Enum.UserInputState.End then
			callback(false, input)
		end
		return Enum.ContextActionResult.Pass
	end, false, table.unpack(keys))
end

function InputController.Unbind(actionName)
	_callbacks[actionName] = nil
	ContextActionService:UnbindAction(actionName)
end

function InputController.FireAction(actionName, isPressed)
	local cb = _callbacks[actionName]
	if cb then
		cb(isPressed)
	end
end

function InputController.Init()
	_G.InputController = InputController
end

return InputController