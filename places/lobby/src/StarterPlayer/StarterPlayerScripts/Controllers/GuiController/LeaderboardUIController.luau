local TweenService      = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local Constants         = require(ReplicatedStorage.Shared.LeaderboardConstants)

local LeaderboardUIController = {}
local _boards    = {}
local _tweenInfo = TweenInfo.new(Constants.TweenDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function _findBoards()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local sourceGui
	for _, child in ipairs(playerGui:GetChildren()) do
		if child:IsA("SurfaceGui") and string.find(child.Name, "LeaderboardGui") then
			sourceGui = child
			break
		end
	end

	if not sourceGui then return end

	local leaderboardFolder = workspace:WaitForChild("LeaderBoard")

	for _, boardFolder in ipairs(leaderboardFolder:GetChildren()) do
		local key = boardFolder:GetAttribute("CategoryKey")
		if not key then continue end

		pcall(function()
			local part = boardFolder:WaitForChild("Board")

			local gui       = sourceGui:Clone()
			gui.Name        = "LeaderboardGui_" .. key
			gui.Adornee     = part
			gui.Parent      = playerGui

			local mainFrame         = gui:WaitForChild("MainFrame")
			local sub               = mainFrame:WaitForChild("SubFrame")
			local templateContainer = sub:WaitForChild("ContainerTemplateFrame")
			local container         = sub:WaitForChild("ContainerFrame")
			local templateFrame     = container:WaitForChild("TemplateFolder"):WaitForChild("TemplateFrame")

			local markers = {}
			for _, f in ipairs(templateContainer:GetChildren()) do
				if f:IsA("Frame") then table.insert(markers, f) end
			end
			table.sort(markers, function(a, b) return a.Name < b.Name end)

			_boards[key] = {
				container         = container,
				templateContainer = templateContainer,
				templateFrame     = templateFrame,
				markers           = markers,
			}
		end)
	end
end

local function _clearEntries(container)
	for _, child in ipairs(container:GetChildren()) do
		if child.Name ~= "TemplateFolder" then child:Destroy() end
	end
end

local function _spawnEntries(board, entries, catConfig)
	local container         = board.container
	local template          = board.templateFrame
	local markers           = board.markers
	local templateContainer = board.templateContainer

	local refAbsPos  = templateContainer.AbsolutePosition
	local refAbsSize = templateContainer.AbsoluteSize

	for i, entry in ipairs(entries) do
		local marker = markers[i]
		if not marker then break end

		local relX = (marker.AbsolutePosition.X - refAbsPos.X) / refAbsSize.X
		local relY = (marker.AbsolutePosition.Y - refAbsPos.Y) / refAbsSize.Y
		local relW = marker.AbsoluteSize.X / refAbsSize.X
		local relH = marker.AbsoluteSize.Y / refAbsSize.Y

		local clone       = template:Clone()
		clone.Position    = UDim2.fromScale(relX, relY)
		clone.Size        = UDim2.fromScale(relW, relH)
		clone.AnchorPoint = Vector2.new(0, 0)
		clone.Visible     = true
		clone.Parent      = container

		clone.RankText.Text  = "#" .. entry.Rank
		clone.NameText.Text  = entry.DisplayName .. " [" .. entry.Name .. "]"
		clone.ScoreText.Text = string.format(entry.Value)
	end
end

local function _tweenX(container, xScale)
	local y      = container.Position.Y
	local target = UDim2.new(xScale, 0, y.Scale, y.Offset)
	local tween  = TweenService:Create(container, _tweenInfo, { Position = target })
	tween:Play()
	tween.Completed:Wait()
end

local function _getOnscreenX(board)
	return board.templateContainer.Position.X.Scale
end

local function _runBoardLoop(key, board)
	local catConfig
	for _, c in ipairs(Constants.Categories) do
		if c.Key == key then catConfig = c break end
	end

	if not catConfig then return end

	while true do
		local snapshot = _G.LeaderboardController and _G.LeaderboardController.GetSnapshot() or {}
		local fullList = snapshot[key] or {}

		if #fullList == 0 then
			task.wait(5)
			continue
		end

		local pages = {
			{ table.unpack(fullList, 1, Constants.PageSize) },
			{ table.unpack(fullList, Constants.PageSize + 1, Constants.TopN) },
		}

		local onscreenX = _getOnscreenX(board)

		for pageIndex, page in ipairs(pages) do
			if #page == 0 then continue end

			local y = board.container.Position.Y
			board.container.Position = UDim2.new(1.5, 0, y.Scale, y.Offset)

			_spawnEntries(board, page, catConfig)
			_tweenX(board.container, onscreenX)
			task.wait(Constants.PageHoldTime)
			_tweenX(board.container, -0.5)
			_clearEntries(board.container)
		end
	end
end

function LeaderboardUIController.OnSnapshotUpdated()
end

function LeaderboardUIController.Init()
	_G.LeaderboardUIController = LeaderboardUIController
	task.wait(1)
	_findBoards()

	for key, board in pairs(_boards) do
		task.spawn(_runBoardLoop, key, board)
	end
end

return LeaderboardUIController