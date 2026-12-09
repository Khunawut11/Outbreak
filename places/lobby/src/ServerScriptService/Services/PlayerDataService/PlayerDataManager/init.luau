local PlayerDataManager = {
	_loadedClasses = {},
	_playerInstances = {}
}

local classesFolder = script:FindFirstChild("Classes")
if classesFolder then
	for _, module in ipairs(classesFolder:GetChildren()) do
		if module:IsA("ModuleScript") then
			PlayerDataManager._loadedClasses[module.Name] = require(module)
		end
	end
end

local function getInstance(self, player: Player, className: string)
	local classModule = self._loadedClasses[className]
	if not classModule then return nil end

	if not self._playerInstances[player] then
		self._playerInstances[player] = {}
	end
	if not self._playerInstances[player][className] then
		self._playerInstances[player][className] = classModule.new(player)
	end

	return self._playerInstances[player][className]
end

function PlayerDataManager:Get(player: Player, className: string): number
	local instance = getInstance(self, player, className)
	return instance and instance:Get() or 0
end

function PlayerDataManager:Set(player: Player, className: string, amount: number)
	local instance = getInstance(self, player, className)
	if instance then instance:Set(amount) end
end

function PlayerDataManager:Add(player: Player, className: string, amount: number)
	local instance = getInstance(self, player, className)
	if instance then instance:Add(amount) end
end

function PlayerDataManager:Subtract(player: Player, className: string, amount: number)
	local instance = getInstance(self, player, className)
	if instance then instance:Subtract(amount) end
end

function PlayerDataManager:Cleanup(player: Player)
	self._playerInstances[player] = nil
end

return PlayerDataManager