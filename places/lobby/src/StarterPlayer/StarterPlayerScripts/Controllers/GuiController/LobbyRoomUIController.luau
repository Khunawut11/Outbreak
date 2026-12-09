local Players = game:GetService("Players")
local LobbyRoomUIController = {}

local _playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local _mainFrame = nil
local _titleText = nil
local _sizeText = nil
local _minusButton = nil
local _plusButton = nil
local _startButton = nil
local _cancelButton = nil
local _roomSize = 1

local function _createMockUI()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "LobbyRoomGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = _playerGui

	_mainFrame = Instance.new("Frame")
	_mainFrame.Size = UDim2.new(0, 300, 0, 270)
	_mainFrame.Position = UDim2.new(0.5, -150, 0.5, -135)
	_mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
	_mainFrame.Visible = false
	_mainFrame.Parent = screenGui
	Instance.new("UICorner", _mainFrame).CornerRadius = UDim.new(0, 10)

	_titleText = Instance.new("TextLabel")
	_titleText.Size = UDim2.new(1, 0, 0, 50)
	_titleText.BackgroundTransparency = 1
	_titleText.TextColor3 = Color3.fromRGB(255, 255, 255)
	_titleText.TextSize = 24
	_titleText.Font = Enum.Font.GothamBold
	_titleText.Parent = _mainFrame

	local sizeRow = Instance.new("Frame")
	sizeRow.Size = UDim2.new(1, 0, 0, 44)
	sizeRow.Position = UDim2.new(0, 0, 0, 58)
	sizeRow.BackgroundTransparency = 1
	sizeRow.Parent = _mainFrame

	_minusButton = Instance.new("TextButton")
	_minusButton.Size = UDim2.new(0, 36, 0, 36)
	_minusButton.Position = UDim2.new(0, 16, 0.5, -18)
	_minusButton.BackgroundColor3 = Color3.fromRGB(80, 80, 90)
	_minusButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	_minusButton.Text = "-"
	_minusButton.TextSize = 22
	_minusButton.Font = Enum.Font.GothamBold
	_minusButton.Parent = sizeRow
	Instance.new("UICorner", _minusButton).CornerRadius = UDim.new(0, 6)

	_sizeText = Instance.new("TextLabel")
	_sizeText.Size = UDim2.new(1, -104, 1, 0)
	_sizeText.Position = UDim2.new(0, 60, 0, 0)
	_sizeText.BackgroundTransparency = 1
	_sizeText.TextColor3 = Color3.fromRGB(200, 200, 200)
	_sizeText.Text = "Room Size: 1"
	_sizeText.TextSize = 18
	_sizeText.Font = Enum.Font.GothamMedium
	_sizeText.Parent = sizeRow

	_plusButton = Instance.new("TextButton")
	_plusButton.Size = UDim2.new(0, 36, 0, 36)
	_plusButton.Position = UDim2.new(1, -52, 0.5, -18)
	_plusButton.BackgroundColor3 = Color3.fromRGB(80, 80, 90)
	_plusButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	_plusButton.Text = "+"
	_plusButton.TextSize = 22
	_plusButton.Font = Enum.Font.GothamBold
	_plusButton.Parent = sizeRow
	Instance.new("UICorner", _plusButton).CornerRadius = UDim.new(0, 6)

	_startButton = Instance.new("TextButton")
	_startButton.Size = UDim2.new(0, 200, 0, 50)
	_startButton.Position = UDim2.new(0.5, -100, 1, -120)
	_startButton.BackgroundColor3 = Color3.fromRGB(40, 200, 100)
	_startButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	_startButton.Text = "START GAME"
	_startButton.TextSize = 20
	_startButton.Font = Enum.Font.GothamBold
	_startButton.Parent = _mainFrame
	Instance.new("UICorner", _startButton).CornerRadius = UDim.new(0, 8)

	_cancelButton = Instance.new("TextButton")
	_cancelButton.Size = UDim2.new(0, 200, 0, 40)
	_cancelButton.Position = UDim2.new(0.5, -100, 1, -60)
	_cancelButton.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
	_cancelButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	_cancelButton.Text = "CANCEL"
	_cancelButton.TextSize = 16
	_cancelButton.Font = Enum.Font.GothamBold
	_cancelButton.Parent = _mainFrame
	Instance.new("UICorner", _cancelButton).CornerRadius = UDim.new(0, 8)

	_minusButton.MouseButton1Click:Connect(function()
		if _roomSize > 1 then
			_roomSize = _roomSize - 1
			_sizeText.Text = "Room Size: " .. _roomSize
		end
	end)

	_plusButton.MouseButton1Click:Connect(function()
		if _roomSize < 4 then
			_roomSize = _roomSize + 1
			_sizeText.Text = "Room Size: " .. _roomSize
		end
	end)

	_startButton.MouseButton1Click:Connect(function()
		_startButton.Visible = false
		_cancelButton.Visible = false
		_sizeText.Text = "Starting in 10..."
		if _G.LobbyRoomController then
			_G.LobbyRoomController.StartGame(_roomSize)
		end
	end)

	_cancelButton.MouseButton1Click:Connect(function()
		if _G.LobbyRoomController then
			_G.LobbyRoomController.LeaveRoom()
		end
	end)
end

function LobbyRoomUIController.ShowUI(roomName)
	if not _mainFrame then return end
	_roomSize = 1
	_titleText.Text = "Settings: " .. roomName
	_sizeText.Text = "Room Size: 1"
	_startButton.Visible = true
	_cancelButton.Visible = true
	_mainFrame.Visible = true
end

function LobbyRoomUIController.HideUI()
	if not _mainFrame then return end
	_mainFrame.Visible = false
end

function LobbyRoomUIController.UpdateTimer(timeValue)
	if not _mainFrame then return end
	if type(timeValue) == "number" then
		_sizeText.Text = "Starting in " .. timeValue .. "..."
	else
		_sizeText.Text = timeValue
	end
end

function LobbyRoomUIController.Init()
	_G.LobbyRoomUIController = LobbyRoomUIController
	_createMockUI()
end

return LobbyRoomUIController