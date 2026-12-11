local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")

local DEFAULTS = {
	AimAssistance = {
		Enabled = false,
		Sensitivity = 0.25,
		Fov = 180,
		TargetSelection = "Center",
		TeamCheck = true,
		TargetPart = "Head",
		MaxTargetDistance = 500,
		ShowFovCircle = true,
		FovCircleColor = "Cyan",
	},
	PlayerInfo = {
		Enabled = false,
		Visible = true,
		ShowNames = true,
		ShowDistance = true,
		ShowTeam = true,
		ShowHealth = true,
		MaxDistance = 250,
		Accent = "Cyan",
	},
	Movement = {
		Enabled = true,
		SprintEnabled = false,
		SprintKey = "LeftShift",
		SprintPreset = "Balanced",
		SprintFov = 78,
	},
	Visuals = {
		Enabled = true,
		CrosshairEnabled = false,
		CrosshairSize = 8,
		CrosshairGap = 5,
		CrosshairThickness = 2,
		CrosshairColor = "Cyan",
		CenterDot = false,
		CameraEffectsEnabled = false,
		CameraEffectStrength = 0.5,
		CameraEffectColor = "Cyan",
		UiScale = 1,
	},
	Miscellaneous = {
		Enabled = true,
	},
}

local COLORS = {
	Cyan = Color3.fromRGB(81, 194, 216),
	Violet = Color3.fromRGB(166, 132, 255),
	Amber = Color3.fromRGB(237, 177, 86),
}

local RANGES = {
	["AimAssistance.Sensitivity"] = { 0.05, 1 },
	["AimAssistance.Fov"] = { 50, 400 },
	["AimAssistance.MaxTargetDistance"] = { 50, 1500 },
	["PlayerInfo.MaxDistance"] = { 30, 500 },
	["Movement.SprintFov"] = { 65, 100 },
	["Visuals.CrosshairSize"] = { 3, 20 },
	["Visuals.CrosshairGap"] = { 2, 24 },
	["Visuals.CrosshairThickness"] = { 1, 4 },
	["Visuals.CameraEffectStrength"] = { 0, 1 },
	["Visuals.UiScale"] = { 0.85, 1.15 },
}

local CHOICES = {
	["AimAssistance.TargetSelection"] = { Center = true, Nearest = true },
	["AimAssistance.TargetPart"] = { Head = true, HumanoidRootPart = true },
	["AimAssistance.FovCircleColor"] = COLORS,
	["PlayerInfo.Accent"] = COLORS,
	["Movement.SprintKey"] = {
		LeftShift = true,
		RightShift = true,
		LeftControl = true,
		RightControl = true,
		R = true,
	},
	["Movement.SprintPreset"] = { Balanced = true, Agile = true, Heavy = true },
	["Visuals.CrosshairColor"] = COLORS,
	["Visuals.CameraEffectColor"] = COLORS,
}

local function copyDefaults()
	local result = {}
	for moduleName, settings in pairs(DEFAULTS) do
		result[moduleName] = table.clone(settings)
	end
	return result
end

local function validateConfiguration(payload)
	if type(payload) ~= "table" then
		return nil, "Configuration must be a table."
	end
	local clean = copyDefaults()
	for moduleName, settings in pairs(payload) do
		local defaults = DEFAULTS[moduleName]
		if not defaults or type(settings) ~= "table" then
			return nil, "Unknown module or invalid settings: " .. tostring(moduleName)
		end
		for settingName, value in pairs(settings) do
			if defaults[settingName] == nil then
				return nil, "Unknown setting: " .. tostring(moduleName) .. "." .. tostring(settingName)
			end
			local key = moduleName .. "." .. settingName
			local range = RANGES[key]
			local choices = CHOICES[key]
			if type(defaults[settingName]) == "boolean" then
				if type(value) ~= "boolean" then
					return nil, "Invalid boolean: " .. key
				end
			elseif range then
				if type(value) ~= "number" or value ~= value or value < range[1] or value > range[2] then
					return nil, "Invalid number: " .. key
				end
			elseif choices then
				if type(value) ~= "string" or not choices[value] then
					return nil, "Invalid option: " .. key
				end
			else
				return nil, "No validator for setting: " .. key
			end
			clean[moduleName][settingName] = value
		end
	end
	return clean
end

local function ensureChild(parent, className, name)
	local child = parent:FindFirstChild(name)
	if child then
		assert(child:IsA(className), name .. " must be a " .. className .. ".")
		return child
	end
	child = Instance.new(className)
	child.Name = name
	child.Parent = parent
	return child
end

if RunService:IsServer() then
	local remotes = ensureChild(ReplicatedStorage, "Folder", "EclipseStudioRemotes")
	local sprintRemote = ensureChild(remotes, "RemoteEvent", "RequestSprint")
	local configRemote = ensureChild(remotes, "RemoteFunction", "Configuration")
	local profileStore = DataStoreService:GetDataStore("EclipseStudioProfiles_v1")
	local sprintStates = {}
	local lastSprintRequest = {}
	local lastConfigRequest = {}
	local sprintPresets = { Balanced = 1.35, Agile = 1.5, Heavy = 1.2 }

	local function stopSprint(player)
		local state = sprintStates[player]
		if not state then
			return
		end
		if state.Humanoid and state.Humanoid.Parent and state.BaseSpeed and state.SprintSpeed
			and math.abs(state.Humanoid.WalkSpeed - state.SprintSpeed) < 0.001
		then
			state.Humanoid.WalkSpeed = state.BaseSpeed
		end
		state.Humanoid = nil
		state.BaseSpeed = nil
		state.SprintSpeed = nil
		player:SetAttribute("EclipseSprinting", false)
	end

	local function bindPlayer(player)
		player:SetAttribute("EclipseSprinting", false)
		player:GetAttributeChangedSignal("CanSprint"):Connect(function()
			if player:GetAttribute("CanSprint") ~= true then
				stopSprint(player)
			end
		end)
		player.CharacterAdded:Connect(function()
			stopSprint(player)
		end)
	end

	Players.PlayerAdded:Connect(bindPlayer)
	Players.PlayerRemoving:Connect(function(player)
		stopSprint(player)
		sprintStates[player] = nil
		lastSprintRequest[player] = nil
		lastConfigRequest[player] = nil
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		bindPlayer(player)
	end

	sprintRemote.OnServerEvent:Connect(function(player, requested, preset)
		if type(requested) ~= "boolean" then
			return
		end
		if not requested then
			stopSprint(player)
			return
		end
		local now = os.clock()
		if now - (lastSprintRequest[player] or 0) < 0.12 then
			return
		end
		lastSprintRequest[player] = now
		if player:GetAttribute("CanSprint") ~= true or not sprintPresets[preset] then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return
		end
		local state = sprintStates[player]
		if state and state.Humanoid == humanoid then
			if math.abs(humanoid.WalkSpeed - state.SprintSpeed) >= 0.001 then
				stopSprint(player)
				return
			end
			state.SprintSpeed = math.min(math.min(state.BaseSpeed, 22) * sprintPresets[preset], 28)
			humanoid.WalkSpeed = state.SprintSpeed
			return
		end
		local baseSpeed = humanoid.WalkSpeed
		if baseSpeed ~= baseSpeed or baseSpeed <= 0 or baseSpeed == math.huge then
			return
		end
		state = { Humanoid = humanoid, BaseSpeed = baseSpeed }
		state.SprintSpeed = math.min(math.min(baseSpeed, 22) * sprintPresets[preset], 28)
		sprintStates[player] = state
		humanoid.WalkSpeed = state.SprintSpeed
		player:SetAttribute("EclipseSprinting", true)
	end)

	configRemote.OnServerInvoke = function(player, action, payload)
		local now = os.clock()
		if now - (lastConfigRequest[player] or 0) < 0.75 then
			return false, "Please wait before saving or loading again."
		end
		lastConfigRequest[player] = now
		local key = "Player_" .. player.UserId
		if action == "Save" then
			local clean, reason = validateConfiguration(payload)
			if not clean then
				return false, reason
			end
			local ok, err = pcall(function()
				profileStore:SetAsync(key, clean)
			end)
			if not ok then
				warn("Eclipse save failed: " .. tostring(err))
				return false, "Save failed. Check DataStore access."
			end
			return true, "Settings saved."
		elseif action == "Load" then
			local ok, stored = pcall(function()
				return profileStore:GetAsync(key)
			end)
			if not ok then
				warn("Eclipse load failed: " .. tostring(stored))
				return false, "Load failed. Check DataStore access."
			end
			if type(stored) ~= "table" then
				return false, "No saved settings were found."
			end
			local clean, reason = validateConfiguration(stored)
			if not clean then
				warn("Eclipse stored settings were rejected: " .. tostring(reason))
				return false, "Saved settings are invalid."
			end
			return true, clean
		end
		return false, "Unsupported configuration action."
	end
	return
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local remotes = ReplicatedStorage:WaitForChild("EclipseStudioRemotes")
local sprintRemote = remotes:WaitForChild("RequestSprint")
local configRemote = remotes:WaitForChild("Configuration")
local config = copyDefaults()
local controlRefreshers = {}
local sprinting = false
local refreshSprintFov

local function make(className, properties, parent)
	local instance = Instance.new(className)
	for property, value in pairs(properties) do
		instance[property] = value
	end
	instance.Parent = parent
	return instance
end

local function rounded(parent, radius)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function label(parent, text, size, color, properties)
	local defaults = {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = text,
		TextColor3 = color or Color3.fromRGB(230, 235, 244),
		TextSize = size or 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	}
	for key, value in pairs(properties or {}) do
		defaults[key] = value
	end
	return make("TextLabel", defaults, parent)
end

local gui = make("ScreenGui", {
	Name = "EclipseUnifiedMenu",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 20,
}, playerGui)
local scale = make("UIScale", { Scale = 1 }, nil)
local window = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(19, 22, 29),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(650, 590),
}, gui)
scale.Parent = window
rounded(window, 12)
local header = make("Frame", {
	BackgroundColor3 = Color3.fromRGB(25, 29, 38),
	Size = UDim2.new(1, 0, 0, 48),
}, window)
rounded(header, 12)
label(header, "ECLIPSE  /  STUDIO", 14, COLORS.Cyan, {
	Font = Enum.Font.GothamBold,
	Position = UDim2.fromOffset(16, 0),
	Size = UDim2.new(1, -64, 1, 0),
})
local close = make("TextButton", {
	AutoButtonColor = false,
	BackgroundColor3 = Color3.fromRGB(48, 53, 65),
	Position = UDim2.new(1, -40, 0, 10),
	Size = UDim2.fromOffset(28, 28),
	Text = "×",
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 16,
}, header)
rounded(close, 7)
local content = make("ScrollingFrame", {
	Active = true,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	CanvasSize = UDim2.new(),
	Position = UDim2.fromOffset(0, 50),
	ScrollBarThickness = 3,
	Size = UDim2.new(1, 0, 1, -50),
}, window)
make("UIPadding", {
	PaddingBottom = UDim.new(0, 14),
	PaddingLeft = UDim.new(0, 14),
	PaddingRight = UDim.new(0, 14),
	PaddingTop = UDim.new(0, 8),
}, content)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, content)

local function section(title, help)
	local box = make("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(26, 30, 39),
		Size = UDim2.new(1, -8, 0, 0),
	}, content)
	rounded(box, 9)
	make("UIPadding", {
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 9),
	}, box)
	make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, box)
	label(box, title, 13, COLORS.Cyan, { LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 20), Font = Enum.Font.GothamBold })
	label(box, help, 10, Color3.fromRGB(150, 160, 177), { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 28), TextWrapped = true })
	return box
end

local function updateSetting(moduleName, settingName, value)
	config[moduleName][settingName] = value
end

local function toggleRow(parent, moduleName, settingName, title, description)
	local row = make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = 2 + (parent:GetAttribute("Rows") or 0),
		Size = UDim2.new(1, 0, 0, 40),
	}, parent)
	parent:SetAttribute("Rows", (parent:GetAttribute("Rows") or 0) + 1)
	label(row, title, 11, Color3.fromRGB(229, 234, 242), {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, -82, 0, 18),
		Font = Enum.Font.GothamMedium,
	})
	label(row, description, 9, Color3.fromRGB(145, 155, 173), {
		Position = UDim2.fromOffset(0, 18),
		Size = UDim2.new(1, -82, 0, 17),
	})
	local button = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(51, 57, 70),
		Position = UDim2.new(1, -68, 0, 5),
		Size = UDim2.fromOffset(68, 30),
		Text = "",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 10,
		Font = Enum.Font.GothamSemibold,
	}, row)
	rounded(button, 7)
	local function render()
		local value = config[moduleName][settingName]
		button.Text = value and "ON" or "OFF"
		button.BackgroundColor3 = value and COLORS.Cyan or Color3.fromRGB(51, 57, 70)
		button.TextColor3 = value and Color3.fromRGB(18, 24, 30) or Color3.fromRGB(220, 225, 233)
	end
	table.insert(controlRefreshers, render)
	button.Activated:Connect(function()
		updateSetting(moduleName, settingName, not config[moduleName][settingName])
		render()
		if moduleName == "Movement" and (settingName == "Enabled" or settingName == "SprintEnabled")
			and not config.Movement[settingName]
		then
			sprintRemote:FireServer(false, config.Movement.SprintPreset)
		end
	end)
	render()
	return row
end

local function sliderRow(parent, moduleName, settingName, title, minimum, maximum, formatter)
	local row = make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = 2 + (parent:GetAttribute("Rows") or 0),
		Size = UDim2.new(1, 0, 0, 48),
	}, parent)
	parent:SetAttribute("Rows", (parent:GetAttribute("Rows") or 0) + 1)
	local titleLabel = label(row, title, 11, Color3.fromRGB(229, 234, 242), {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, -75, 0, 18),
	})
	local valueLabel = label(row, "", 10, COLORS.Cyan, {
		Position = UDim2.new(1, -72, 0, 0),
		Size = UDim2.fromOffset(72, 18),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local track = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(54, 60, 73),
		Position = UDim2.fromOffset(0, 29),
		Size = UDim2.new(1, 0, 0, 8),
		Text = "",
	}, row)
	rounded(track, 4)
	local fill = make("Frame", {
		BackgroundColor3 = COLORS.Cyan,
		Size = UDim2.new(0, 0, 1, 0),
	}, track)
	rounded(fill, 4)
	local dragging = false
	local function render(value)
		local clamped = math.clamp(value, minimum, maximum)
		updateSetting(moduleName, settingName, clamped)
		local fraction = (clamped - minimum) / (maximum - minimum)
		fill.Size = UDim2.new(fraction, 0, 1, 0)
		valueLabel.Text = formatter(clamped)
		if moduleName == "Movement" and settingName == "SprintFov" and sprinting and refreshSprintFov then
			refreshSprintFov()
		end
	end
	table.insert(controlRefreshers, function()
		render(config[moduleName][settingName])
	end)
	local function fromPosition(x)
		local width = track.AbsoluteSize.X
		if width > 0 then
			render(minimum + math.clamp((x - track.AbsolutePosition.X) / width, 0, 1) * (maximum - minimum))
		end
	end
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromPosition(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			fromPosition(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	render(config[moduleName][settingName])
	return row
end

local function dropdownRow(parent, moduleName, settingName, title, options)
	local row = make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = 2 + (parent:GetAttribute("Rows") or 0),
		Size = UDim2.new(1, 0, 0, 38),
	}, parent)
	parent:SetAttribute("Rows", (parent:GetAttribute("Rows") or 0) + 1)
	label(row, title, 11, Color3.fromRGB(229, 234, 242), {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, -145, 1, 0),
	})
	local button = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(47, 53, 65),
		Position = UDim2.new(1, -140, 0, 2),
		Size = UDim2.fromOffset(140, 34),
		TextColor3 = Color3.fromRGB(230, 235, 244),
		TextSize = 10,
		Font = Enum.Font.GothamMedium,
	}, row)
	rounded(button, 7)
	local function render()
		button.Text = tostring(config[moduleName][settingName])
	end
	table.insert(controlRefreshers, render)
	button.Activated:Connect(function()
		local currentIndex = table.find(options, config[moduleName][settingName]) or 0
		if moduleName == "Movement" and settingName == "SprintKey" then
			sprintRemote:FireServer(false, config.Movement.SprintPreset)
		end
		updateSetting(moduleName, settingName, options[currentIndex % #options + 1])
		if moduleName == "Movement" and settingName == "SprintPreset" and sprinting then
			sprintRemote:FireServer(true, config.Movement.SprintPreset)
		end
		render()
	end)
	render()
	return row
end

local function actionButton(parent, title, callback)
	local button = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = COLORS.Cyan,
		LayoutOrder = 2 + (parent:GetAttribute("Rows") or 0),
		Size = UDim2.new(1, 0, 0, 36),
		Text = title,
		TextColor3 = Color3.fromRGB(18, 24, 30),
		TextSize = 11,
		Font = Enum.Font.GothamBold,
	}, parent)
	parent:SetAttribute("Rows", (parent:GetAttribute("Rows") or 0) + 1)
	rounded(button, 7)
	button.Activated:Connect(callback)
	return button
end

local function addModuleToggle(parent, moduleName, title, description)
	return toggleRow(parent, moduleName, "Enabled", title, description)
end

local aim = section("AIM ASSIST  /  TRAINING NPCs", "Only tagged EclipseTrainingTarget NPC models are eligible. Player characters are excluded; nothing is fired or automated.")
addModuleToggle(aim, "AimAssistance", "Enable training camera assist", "Smoothly guides the camera to an eligible NPC.")
sliderRow(aim, "AimAssistance", "Sensitivity", "Aim sensitivity", 0.05, 1, function(v) return string.format("%d%%", v * 100) end)
sliderRow(aim, "AimAssistance", "Fov", "Aim field of view", 50, 400, function(v) return string.format("%d px", v) end)
dropdownRow(aim, "AimAssistance", "TargetSelection", "Target priority", { "Center", "Nearest" })
dropdownRow(aim, "AimAssistance", "TargetPart", "Target body part", { "Head", "HumanoidRootPart" })
sliderRow(aim, "AimAssistance", "MaxTargetDistance", "Maximum distance", 50, 1500, function(v) return string.format("%d st", v) end)
toggleRow(aim, "AimAssistance", "TeamCheck", "Skip matching teams", "Uses TeamId attributes set by your own game.")
toggleRow(aim, "AimAssistance", "ShowFovCircle", "Show FOV guide", "Display the on-screen target radius.")
dropdownRow(aim, "AimAssistance", "FovCircleColor", "FOV guide color", { "Cyan", "Violet", "Amber" })

local roster = section("TEAM INFO  /  LOCAL ROSTER", "Only living, visible teammates within range are shown. This is not an enemy overlay.")
addModuleToggle(roster, "PlayerInfo", "Enable teammate panel", "Display the teammate roster.")
toggleRow(roster, "PlayerInfo", "Visible", "Panel visibility", "Hide or show the roster panel.")
toggleRow(roster, "PlayerInfo", "ShowNames", "Player names", "Include teammate display names.")
toggleRow(roster, "PlayerInfo", "ShowDistance", "Distance", "Include approximate distance.")
toggleRow(roster, "PlayerInfo", "ShowTeam", "Team name", "Include the Roblox Team name.")
toggleRow(roster, "PlayerInfo", "ShowHealth", "Health", "Include health percentage.")
sliderRow(roster, "PlayerInfo", "MaxDistance", "Maximum distance", 30, 500, function(v) return string.format("%d st", v) end)
dropdownRow(roster, "PlayerInfo", "Accent", "Roster color", { "Cyan", "Violet", "Amber" })

local movement = section("MOVEMENT  /  SERVER AUTHORIZED", "Server requires CanSprint = true and applies a bounded preset. This client cannot set WalkSpeed.")
addModuleToggle(movement, "Movement", "Enable movement module", "Allow configured sprint input.")
toggleRow(movement, "Movement", "SprintEnabled", "Sprint", "Enable sprint key behavior.")
dropdownRow(movement, "Movement", "SprintKey", "Sprint key", { "LeftShift", "RightShift", "LeftControl", "RightControl", "R" })
dropdownRow(movement, "Movement", "SprintPreset", "Sprint preset", { "Balanced", "Agile", "Heavy" })
sliderRow(movement, "Movement", "SprintFov", "Sprint camera field of view", 65, 100, function(v) return string.format("%d deg", v) end)

local visuals = section("VISUALS  /  LOCAL ONLY", "Crosshair and camera settings affect only this client. UI scale fits the current viewport.")
addModuleToggle(visuals, "Visuals", "Enable visuals", "Allow local presentation effects.")
toggleRow(visuals, "Visuals", "CrosshairEnabled", "Custom crosshair", "Show a four-part center crosshair.")
sliderRow(visuals, "Visuals", "CrosshairSize", "Crosshair size", 3, 20, function(v) return string.format("%d px", v) end)
sliderRow(visuals, "Visuals", "CrosshairGap", "Crosshair center gap", 2, 24, function(v) return string.format("%d px", v) end)
sliderRow(visuals, "Visuals", "CrosshairThickness", "Crosshair thickness", 1, 4, function(v) return string.format("%.1f px", v) end)
dropdownRow(visuals, "Visuals", "CrosshairColor", "Crosshair color", { "Cyan", "Violet", "Amber" })
toggleRow(visuals, "Visuals", "CenterDot", "Center dot", "Add a dot in the crosshair center.")
toggleRow(visuals, "Visuals", "CameraEffectsEnabled", "Camera color effect", "Apply a subtle local tint.")
sliderRow(visuals, "Visuals", "CameraEffectStrength", "Camera effect strength", 0, 1, function(v) return string.format("%d%%", v * 100) end)
dropdownRow(visuals, "Visuals", "CameraEffectColor", "Camera tint", { "Cyan", "Violet", "Amber" })
sliderRow(visuals, "Visuals", "UiScale", "Menu scale", 0.85, 1.15, function(v) return string.format("%d%%", v * 100) end)

local misc = section("SETTINGS  /  CONFIGURATION", "F4 toggles the menu. Configuration uses server validation and Roblox DataStore.")
local menuKey = Enum.KeyCode.F4
local keyCapturedThisInput
local refreshClientEffects
local keyRow = make("Frame", { BackgroundTransparency = 1, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 38) }, misc)
misc:SetAttribute("Rows", 1)
label(keyRow, "Menu toggle key", 11, Color3.fromRGB(229, 234, 242), { Size = UDim2.new(1, -145, 1, 0) })
local keyButton = make("TextButton", {
	AutoButtonColor = false,
	BackgroundColor3 = Color3.fromRGB(47, 53, 65),
	Position = UDim2.new(1, -140, 0, 2),
	Size = UDim2.fromOffset(140, 34),
	Text = menuKey.Name,
	TextColor3 = Color3.fromRGB(230, 235, 244),
	TextSize = 10,
}, keyRow)
rounded(keyButton, 7)
local capturingKey = false
keyButton.Activated:Connect(function()
	capturingKey = true
	keyButton.Text = "Press a key"
end)
UserInputService.InputBegan:Connect(function(input)
	if capturingKey and input.UserInputType == Enum.UserInputType.Keyboard then
		capturingKey = false
		if input.KeyCode ~= Enum.KeyCode.Escape then
			menuKey = input.KeyCode
		end
		keyButton.Text = menuKey.Name
		keyCapturedThisInput = input.KeyCode
	end
end)
local status = label(misc, "", 10, Color3.fromRGB(145, 155, 173), {
	LayoutOrder = 10,
	Size = UDim2.new(1, 0, 0, 28),
	TextWrapped = true,
})
actionButton(misc, "SAVE CONFIGURATION", function()
	if not config.Miscellaneous.Enabled then
		status.Text = "Enable configuration tools first."
		return
	end
	local ok, accepted, message = pcall(function()
		return configRemote:InvokeServer("Save", config)
	end)
	status.Text = ok and tostring(message) or ("Save failed: " .. tostring(accepted))
end)
actionButton(misc, "LOAD CONFIGURATION", function()
	if not config.Miscellaneous.Enabled then
		status.Text = "Enable configuration tools first."
		return
	end
	local ok, accepted, result = pcall(function()
		return configRemote:InvokeServer("Load")
	end)
	if not ok then
		status.Text = "Load failed: " .. tostring(accepted)
	elseif not accepted then
		status.Text = tostring(result)
	else
		if sprinting then
			sprintRemote:FireServer(false, config.Movement.SprintPreset)
		end
		for moduleName, settings in pairs(result) do
			for settingName, value in pairs(settings) do
				config[moduleName][settingName] = value
			end
		end
		for _, refresh in ipairs(controlRefreshers) do
			refresh()
		end
		refreshClientEffects()
		status.Text = "Settings loaded."
	end
end)
toggleRow(misc, "Miscellaneous", "Enabled", "Configuration enabled", "Allow server-backed saving and loading.")

local fovGui = make("ScreenGui", { Name = "EclipseAimGuide", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 12 }, playerGui)
local fovCircle = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(config.AimAssistance.Fov * 2, config.AimAssistance.Fov * 2),
	Visible = false,
}, fovGui)
rounded(fovCircle, 1000)
local fovStroke = make("UIStroke", { Color = COLORS.Cyan, Transparency = 0.35, Thickness = 1 }, fovCircle)

local visualGui = make("ScreenGui", { Name = "EclipseLocalVisuals", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 14 }, playerGui)
local crosshairCenter = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(0, 0),
}, visualGui)
local crosshairLines = {}
for _, name in ipairs({ "Top", "Bottom", "Left", "Right" }) do
	local line = make("Frame", { BorderSizePixel = 0, Visible = false }, crosshairCenter)
	rounded(line, 4)
	crosshairLines[name] = line
end
local centerDot = make("Frame", { BorderSizePixel = 0, Visible = false }, crosshairCenter)
rounded(centerDot, 4)
local effect = make("ColorCorrectionEffect", { Name = "EclipseLocalCameraEffect", Enabled = false }, Lighting)

local rosterGui = make("ScreenGui", { Name = "EclipseTeammateRoster", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 16 }, playerGui)
local rosterPanel = make("Frame", {
	BackgroundColor3 = Color3.fromRGB(19, 22, 29),
	Position = UDim2.new(1, -250, 0, 72),
	Size = UDim2.fromOffset(232, 250),
	Visible = false,
}, rosterGui)
rounded(rosterPanel, 10)
local rosterText = label(rosterPanel, "VISIBLE TEAMMATES", 10, COLORS.Cyan, {
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.new(1, -24, 0, 20),
	Font = Enum.Font.GothamBold,
	TextYAlignment = Enum.TextYAlignment.Top,
})
local rosterList = make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(12, 30),
	Size = UDim2.new(1, -24, 1, -40),
	Text = "No visible teammates.",
	TextColor3 = Color3.fromRGB(215, 222, 233),
	TextSize = 10,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
}, rosterPanel)

refreshClientEffects = function()
	local aimSettings = config.AimAssistance
	fovCircle.Size = UDim2.fromOffset(aimSettings.Fov * 2, aimSettings.Fov * 2)
	fovCircle.Visible = aimSettings.Enabled and aimSettings.ShowFovCircle
	fovStroke.Color = COLORS[aimSettings.FovCircleColor]

	local visualSettings = config.Visuals
	local visible = visualSettings.Enabled and visualSettings.CrosshairEnabled
	local length = visualSettings.CrosshairSize
	local gap = visualSettings.CrosshairGap
	local thickness = visualSettings.CrosshairThickness
	local crossColor = COLORS[visualSettings.CrosshairColor]
	local dimensions = {
		Top = { -thickness / 2, -gap - length, thickness, length },
		Bottom = { -thickness / 2, gap, thickness, length },
		Left = { -gap - length, -thickness / 2, length, thickness },
		Right = { gap, -thickness / 2, length, thickness },
	}
	for name, values in pairs(dimensions) do
		local line = crosshairLines[name]
		line.Position = UDim2.fromOffset(values[1], values[2])
		line.Size = UDim2.fromOffset(values[3], values[4])
		line.BackgroundColor3 = crossColor
		line.Visible = visible
	end
	local dotSize = math.clamp(thickness + 1, 2, 6)
	centerDot.Position = UDim2.fromOffset(-dotSize / 2, -dotSize / 2)
	centerDot.Size = UDim2.fromOffset(dotSize, dotSize)
	centerDot.BackgroundColor3 = crossColor
	centerDot.Visible = visible and visualSettings.CenterDot

	local strength = visualSettings.CameraEffectStrength
	effect.Enabled = visualSettings.Enabled and visualSettings.CameraEffectsEnabled and strength > 0
	effect.Brightness = 0.015 * strength
	effect.Contrast = 0.04 * strength
	effect.Saturation = 0.05 * strength
	effect.TintColor = Color3.new(1, 1, 1):Lerp(COLORS[visualSettings.CameraEffectColor], strength * 0.25)
	scale.Scale = visualSettings.UiScale
	local camera = Workspace.CurrentCamera
	if camera then
		local viewport = camera.ViewportSize
		window.Size = UDim2.fromOffset(math.min(650, math.max(300, viewport.X - 24)), math.min(590, math.max(280, viewport.Y - 24)))
		rosterPanel.Position = UDim2.new(1, -math.min(250, viewport.X - 12), 0, 72)
	end
end

local function targetPosition(model)
	local part = model:FindFirstChild(config.AimAssistance.TargetPart)
	if part and part:IsA("BasePart") then
		return part.Position
	end
	local fallback = model:FindFirstChild(config.AimAssistance.TargetPart == "Head" and "HumanoidRootPart" or "Head")
	return fallback and fallback:IsA("BasePart") and fallback.Position or nil
end

local function findTrainingTarget(camera)
	local settings = config.AimAssistance
	local origin = camera.CFrame.Position
	local center = camera.ViewportSize * 0.5
	local best, bestScore
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = player.Character and { player.Character } or {}
	for _, model in ipairs(CollectionService:GetTagged("EclipseTrainingTarget")) do
		if model:IsA("Model") and not Players:GetPlayerFromCharacter(model) then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local position = targetPosition(model)
			if humanoid and humanoid.Health > 0 and position then
				local sameTeam = settings.TeamCheck
					and player:GetAttribute("TeamId") ~= nil
					and player:GetAttribute("TeamId") == model:GetAttribute("TeamId")
				local distance = (position - origin).Magnitude
				local screen, onScreen = camera:WorldToViewportPoint(position)
				local offset = (Vector2.new(screen.X, screen.Y) - center).Magnitude
				if not sameTeam and distance <= settings.MaxTargetDistance and onScreen and screen.Z > 0 and offset <= settings.Fov then
					local hit = Workspace:Raycast(origin, position - origin, params)
					if not hit or hit.Instance:IsDescendantOf(model) then
						local score = settings.TargetSelection == "Center" and offset or distance
						if not bestScore or score < bestScore then
							best = position
							bestScore = score
						end
					end
				end
			end
		end
	end
	return best
end

local function updateRoster()
	local settings = config.PlayerInfo
	rosterPanel.Visible = settings.Enabled and settings.Visible
	if not rosterPanel.Visible then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local entries = {}
	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = player.Character and { player.Character } or {}
	for _, teammate in ipairs(Players:GetPlayers()) do
		if teammate ~= player and player.Team and teammate.Team == player.Team then
			local character = teammate.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and humanoid.Health > 0 and root then
				local distance = (root.Position - camera.CFrame.Position).Magnitude
				local ray = Workspace:Raycast(camera.CFrame.Position, root.Position - camera.CFrame.Position, raycastParams)
				if distance <= settings.MaxDistance and (not ray or ray.Instance:IsDescendantOf(character)) then
					table.insert(entries, { Player = teammate, Humanoid = humanoid, Distance = distance, Position = root.Position })
				end
			end
		end
	end
	table.sort(entries, function(a, b) return a.Distance < b.Distance end)
	local lines = {}
	for _, entry in ipairs(entries) do
		local parts = {}
		if settings.ShowNames then table.insert(parts, entry.Player.DisplayName) end
		if settings.ShowTeam and entry.Player.Team then table.insert(parts, entry.Player.Team.Name) end
		if settings.ShowDistance then table.insert(parts, string.format("%d st", entry.Distance)) end
		if settings.ShowHealth then
			table.insert(parts, string.format("%d%% HP", math.floor(entry.Humanoid.Health / math.max(entry.Humanoid.MaxHealth, 1) * 100)))
		end
		table.insert(lines, table.concat(parts, "  |  "))
	end
	rosterText.Text = string.format("VISIBLE TEAMMATES  /  %d", #entries)
	rosterText.TextColor3 = COLORS[settings.Accent]
	rosterList.Text = #lines > 0 and table.concat(lines, "\n") or "No visible teammates."
end

local baseFovByCamera = setmetatable({}, { __mode = "k" })
refreshSprintFov = function()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	if sprinting and not baseFovByCamera[camera] then
		baseFovByCamera[camera] = camera.FieldOfView
	end
	local targetFov = sprinting and config.Movement.SprintFov or baseFovByCamera[camera] or 70
	TweenService:Create(camera, TweenInfo.new(0.18), { FieldOfView = targetFov }):Play()
end
player:GetAttributeChangedSignal("EclipseSprinting"):Connect(function()
	sprinting = player:GetAttribute("EclipseSprinting") == true
	refreshSprintFov()
end)
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(refreshSprintFov)

local menuOpen = true
local reopen = make("TextButton", {
	AnchorPoint = Vector2.new(1, 1),
	BackgroundColor3 = Color3.fromRGB(31, 37, 47),
	Position = UDim2.new(1, -16, 1, -16),
	Size = UDim2.fromOffset(128, 40),
	Text = "OPEN ECLIPSE",
	TextColor3 = Color3.fromRGB(235, 240, 248),
	TextSize = 11,
	Visible = false,
}, gui)
rounded(reopen, 8)
local function setOpen(value)
	menuOpen = value
	window.Visible = value
	reopen.Visible = not value
end
close.Activated:Connect(function() setOpen(false) end)
reopen.Activated:Connect(function() setOpen(true) end)
UserInputService.InputBegan:Connect(function(input)
	if keyCapturedThisInput == input.KeyCode then
		keyCapturedThisInput = nil
		return
	end
	if capturingKey or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == menuKey then
		setOpen(not menuOpen)
	elseif input.KeyCode == Enum.KeyCode[config.Movement.SprintKey]
		and config.Movement.Enabled
		and config.Movement.SprintEnabled
		and player:GetAttribute("CanSprint") == true
	then
		local camera = Workspace.CurrentCamera
		if camera and not sprinting then
			baseFovByCamera[camera] = camera.FieldOfView
		end
		sprintRemote:FireServer(true, config.Movement.SprintPreset)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode[config.Movement.SprintKey] then
		sprintRemote:FireServer(false, config.Movement.SprintPreset)
	end
end)

RunService.RenderStepped:Connect(function(deltaTime)
	if config.AimAssistance.Enabled then
		local camera = Workspace.CurrentCamera
		local position = camera and findTrainingTarget(camera)
		if position and camera then
			local desired = CFrame.lookAt(camera.CFrame.Position, position)
			local alpha = 1 - math.pow(1 - config.AimAssistance.Sensitivity, deltaTime * 60)
			camera.CFrame = camera.CFrame:Lerp(desired, math.clamp(alpha, 0, 1))
		end
	end
	refreshClientEffects()
end)
local rosterElapsed = 0
RunService.Heartbeat:Connect(function(deltaTime)
	rosterElapsed += deltaTime
	if rosterElapsed >= 0.3 then
		rosterElapsed = 0
		updateRoster()
	end
end)

refreshClientEffects()
