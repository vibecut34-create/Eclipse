local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Palette = require(script.Parent.Parent:WaitForChild("Palette"))

local PlayerInfo = {}
PlayerInfo.__index = PlayerInfo

local function make(className, properties, parent)
	local instance = Instance.new(className)
	for property, value in pairs(properties) do
		instance[property] = value
	end
	instance.Parent = parent
	return instance
end

local function validate(settings)
	for _, key in ipairs({ "Enabled", "Visible", "ShowNames", "ShowDistance", "ShowTeam", "ShowHealth" }) do
		assert(type(settings[key]) == "boolean", "PlayerInfo." .. key .. " must be a boolean.")
	end
	assert(type(settings.MaxDistance) == "number" and settings.MaxDistance >= 30 and settings.MaxDistance <= 500, "PlayerInfo.MaxDistance is out of range.")
	assert(Palette[settings.Accent] ~= nil, "PlayerInfo.Accent is invalid.")
end

function PlayerInfo.new(context)
	return setmetatable({
		Context = context,
		Settings = {
			Enabled = false,
			Visible = true,
			ShowNames = true,
			ShowDistance = true,
			ShowTeam = true,
			ShowHealth = true,
			MaxDistance = 250,
			Accent = "Cyan",
		},
		Rows = {},
		Started = false,
	}, PlayerInfo)
end

function PlayerInfo:GetSettings()
	return table.clone(self.Settings)
end

function PlayerInfo:SetSettings(patch)
	local updated = table.clone(self.Settings)
	for key, value in pairs(patch) do
		assert(updated[key] ~= nil, "Unknown PlayerInfo setting: " .. tostring(key))
		updated[key] = value
	end
	validate(updated)
	self.Settings = updated
	self:_render()
end

function PlayerInfo:_createRow()
	local row = make("Frame", {
		BackgroundColor3 = Color3.fromRGB(34, 38, 48),
		Size = UDim2.new(1, -8, 0, 44),
	}, self.List)
	make("UICorner", {
		CornerRadius = UDim.new(0, 7),
	}, row)

	local name = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamSemibold,
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -20, 0, 16),
		TextColor3 = Color3.fromRGB(238, 241, 247),
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	local details = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Position = UDim2.fromOffset(10, 21),
		Size = UDim2.new(1, -20, 0, 14),
		TextColor3 = Color3.fromRGB(153, 162, 179),
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	local healthTrack = make("Frame", {
		BackgroundColor3 = Color3.fromRGB(52, 58, 71),
		Position = UDim2.new(0, 10, 1, -6),
		Size = UDim2.new(1, -20, 0, 3),
	}, row)
	make("UICorner", {
		CornerRadius = UDim.new(1, 0),
	}, healthTrack)
	local healthFill = make("Frame", {
		BackgroundColor3 = Palette[self.Settings.Accent],
		Size = UDim2.fromScale(1, 1),
	}, healthTrack)
	make("UICorner", {
		CornerRadius = UDim.new(1, 0),
	}, healthFill)

	return {
		Frame = row,
		Name = name,
		Details = details,
		HealthTrack = healthTrack,
		HealthFill = healthFill,
	}
end

function PlayerInfo:_isVisible(character, targetPosition, cameraPosition)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = self.Context.Player.Character and { self.Context.Player.Character } or {}
	local result = Workspace:Raycast(cameraPosition, targetPosition - cameraPosition, params)
	return not result or result.Instance:IsDescendantOf(character)
end

function PlayerInfo:_collect()
	local localPlayer = self.Context.Player
	if not localPlayer.Team then
		return {}
	end

	local camera = Workspace.CurrentCamera
	if not camera then
		return {}
	end

	local visibleTeammates = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= localPlayer and player.Team == localPlayer.Team then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and humanoid.Health > 0 and root then
				local distance = (root.Position - camera.CFrame.Position).Magnitude
				if distance <= self.Settings.MaxDistance and self:_isVisible(character, root.Position, camera.CFrame.Position) then
					table.insert(visibleTeammates, {
						Player = player,
						Humanoid = humanoid,
						Distance = distance,
					})
				end
			end
		end
	end
	table.sort(visibleTeammates, function(a, b)
		return a.Distance < b.Distance
	end)
	return visibleTeammates
end

function PlayerInfo:_updateRow(entry, order)
	local player = entry.Player
	local row = self.Rows[player]
	if not row then
		row = self:_createRow()
		self.Rows[player] = row
	end

	local settings = self.Settings
	local humanoid = entry.Humanoid
	local healthRatio = humanoid.MaxHealth > 0 and math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1) or 0
	local details = {}
	if settings.ShowTeam and player.Team then
		table.insert(details, player.Team.Name)
	end
	if settings.ShowDistance then
		table.insert(details, string.format("%d st", math.floor(entry.Distance + 0.5)))
	end
	if settings.ShowHealth then
		table.insert(details, string.format("%d%% HP", math.floor(healthRatio * 100 + 0.5)))
	end

	row.Frame.LayoutOrder = order
	row.Name.Text = settings.ShowNames and player.DisplayName or player.Name
	row.Name.Visible = settings.ShowNames
	row.Name.TextColor3 = Palette[settings.Accent]
	row.Details.Text = table.concat(details, "  |  ")
	row.Details.Visible = #details > 0
	row.HealthTrack.Visible = settings.ShowHealth
	row.HealthFill.Size = UDim2.new(healthRatio, 0, 1, 0)
	row.HealthFill.BackgroundColor3 = Palette[settings.Accent]
end

function PlayerInfo:_render()
	if not self.Panel then
		return
	end
	self.Panel.Visible = self.Settings.Enabled and self.Settings.Visible
	if not self.Panel.Visible then
		return
	end

	local entries = self:_collect()
	local seen = {}
	for index, entry in ipairs(entries) do
		seen[entry.Player] = true
		self:_updateRow(entry, index)
	end
	for player, row in pairs(self.Rows) do
		if not seen[player] then
			row.Frame:Destroy()
			self.Rows[player] = nil
		end
	end
	self.Count.Text = string.format("TEAM ROSTER  /  %d", #entries)
	self.Count.TextColor3 = Palette[self.Settings.Accent]
	self.Empty.Visible = #entries == 0
end

function PlayerInfo:_updateLayout()
	local camera = Workspace.CurrentCamera
	if not camera or not self.Panel then
		return
	end
	local viewport = camera.ViewportSize
	local width = math.max(1, math.min(248, viewport.X - 24))
	local height = math.max(1, math.min(292, viewport.Y - 24))
	local top = math.min(94, math.max(12, viewport.Y - height - 12))
	self.Panel.Size = UDim2.fromOffset(width, height)
	self.Panel.Position = UDim2.new(1, -12, 0, top)
end

function PlayerInfo:_bindCamera()
	if self.ViewportConnection then
		self.ViewportConnection:Disconnect()
		self.ViewportConnection = nil
	end
	local camera = Workspace.CurrentCamera
	if camera then
		self:_updateLayout()
		self.ViewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			self:_updateLayout()
		end)
	end
end

function PlayerInfo:Start()
	if self.Started then
		return
	end
	self.Started = true
	local gui = make("ScreenGui", {
		DisplayOrder = 16,
		IgnoreGuiInset = true,
		Name = "EclipseTeamRoster",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, self.Context.PlayerGui)
	local panel = make("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Color3.fromRGB(19, 22, 29),
		Position = UDim2.new(1, -20, 0, 94),
		Size = UDim2.fromOffset(248, 292),
		Visible = false,
	}, gui)
	make("UICorner", {
		CornerRadius = UDim.new(0, 10),
	}, panel)
	make("UIStroke", {
		Color = Color3.fromRGB(58, 65, 79),
		Transparency = 0.2,
		Thickness = 1,
	}, panel)
	local count = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -28, 0, 20),
		Text = "TEAM ROSTER  /  0",
		TextColor3 = Palette[self.Settings.Accent],
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	local list = make("ScrollingFrame", {
		Active = true,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		Position = UDim2.fromOffset(10, 38),
		ScrollBarImageColor3 = Color3.fromRGB(85, 96, 116),
		ScrollBarThickness = 3,
		Size = UDim2.new(1, -20, 1, -48),
	}, panel)
	make("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, list)
	local empty = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Position = UDim2.fromOffset(10, 72),
		Size = UDim2.new(1, -20, 0, 40),
		Text = "Visible teammates appear here.",
		TextColor3 = Color3.fromRGB(142, 151, 169),
		TextSize = 10,
		TextWrapped = true,
	}, panel)

	self.Gui = gui
	self.Panel = panel
	self.List = list
	self.Count = count
	self.Empty = empty
	local elapsed = 0
	self.Connection = RunService.Heartbeat:Connect(function(deltaTime)
		elapsed += deltaTime
		if elapsed >= 0.25 then
			elapsed = 0
			self:_render()
		end
	end)
	self.CameraConnection = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		self:_bindCamera()
	end)
	self:_bindCamera()
	self:_render()
end

function PlayerInfo:Stop()
	if self.Connection then
		self.Connection:Disconnect()
		self.Connection = nil
	end
	if self.CameraConnection then
		self.CameraConnection:Disconnect()
		self.CameraConnection = nil
	end
	if self.ViewportConnection then
		self.ViewportConnection:Disconnect()
		self.ViewportConnection = nil
	end
	if self.Gui then
		self.Gui:Destroy()
	end
	self.Gui = nil
	self.Panel = nil
	self.List = nil
	self.Count = nil
	self.Empty = nil
	table.clear(self.Rows)
	self.Started = false
end

return PlayerInfo
