local PlayerDataManager = require(script.PlayerDataManager)

local PlayerDataService = {}

function PlayerDataService.Init()
	_G.PlayerDataService = PlayerDataService
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		PlayerDataManager:Cleanup(player)
	end)
end

function PlayerDataService.Get(player: Player, classType: string): number
	return PlayerDataManager:Get(player, classType)
end

function PlayerDataService.Set(player: Player, classType: string, amount: number)
	PlayerDataManager:Set(player, classType, amount)
end

function PlayerDataService.Add(player: Player, classType: string, amount: number)
	PlayerDataManager:Add(player, classType, amount)
end

function PlayerDataService.Subtract(player: Player, classType: string, amount: number)
	PlayerDataManager:Subtract(player, classType, amount)
end

return PlayerDataService