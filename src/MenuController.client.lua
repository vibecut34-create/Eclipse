local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Components = require(script.Parent:WaitForChild("MenuComponents"))
local ModuleManager = require(script.Parent:WaitForChild("ModuleManager"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local paletteOptions = {
	Ocean = Color3.fromRGB(81, 194, 216),
	Violet = Color3.fromRGB(166, 132, 255),
	Amber = Color3.fromRGB(237, 177, 86),
}

local settings = {
	AccentName = "Ocean",
	Scale = 1,
	SurfaceTransparency = 0.02,
	CompactHeader = false,
	ReduceMotion = false,
	ShowStatusBadge = true,
	ShowHelpTips = true,
	MenuKey = Enum.KeyCode.F4,
}

local captureState = { Active = false }
local motionEnabled = true
local accent = paletteOptions[settings.AccentName]

local function make(className, properties, parent)
	local instance = Instance.new(className)
	for property, value in pairs(properties) do
		instance[property] = value
	end
	instance.Parent = parent
	return instance
end

local function addCorner(parent, radius)
	return make("UICorner", {
		CornerRadius = UDim.new(0, radius),
	}, parent)
end

local function addLabel(parent, text, properties)
	local defaults = {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = text,
		TextColor3 = Color3.fromRGB(236, 240, 247),
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	}
	for property, value in pairs(properties or {}) do
		defaults[property] = value
	end
	return make("TextLabel", defaults, parent)
end

local screenGui = make("ScreenGui", {
	DisplayOrder = 20,
	IgnoreGuiInset = true,
	Name = "EclipseStudioMenu",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local window = make("Frame", {
	Active = true,
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(19, 22, 29),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(850, 560),
}, screenGui)
window:SetAttribute("SurfaceRole", true)
addCorner(window, 12)
make("UIStroke", {
	Color = Color3.fromRGB(58, 65, 79),
	Transparency = 0.2,
	Thickness = 1,
}, window)
local uiScale = make("UIScale", {
	Scale = settings.Scale,
}, window)

local header = make("Frame", {
	Active = true,
	BackgroundColor3 = Color3.fromRGB(24, 28, 36),
	Size = UDim2.new(1, 0, 0, 62),
}, window)
addCorner(header, 12)
local headerMask = make("Frame", {
	BackgroundColor3 = header.BackgroundColor3,
	BorderSizePixel = 0,
	Position = UDim2.new(0, 0, 1, -12),
	Size = UDim2.new(1, 0, 0, 12),
}, header)

local logo = make("Frame", {
	BackgroundColor3 = accent,
	Position = UDim2.fromOffset(18, 14),
	Size = UDim2.fromOffset(34, 34),
}, header)
logo:SetAttribute("AccentRole", "Fill")
addCorner(logo, 9)
addLabel(logo, "E", {
	Font = Enum.Font.GothamBold,
	Size = UDim2.fromScale(1, 1),
	TextColor3 = Color3.fromRGB(17, 21, 28),
	TextSize = 18,
	TextXAlignment = Enum.TextXAlignment.Center,
})

local brand = addLabel(header, "ECLIPSE", {
	Font = Enum.Font.GothamBold,
	Position = UDim2.fromOffset(64, 13),
	Size = UDim2.fromOffset(170, 20),
	TextSize = 14,
})
local brandSubtitle = addLabel(header, "STUDIO TOOLKIT  /  LOCAL UI", {
	Font = Enum.Font.GothamMedium,
	Position = UDim2.fromOffset(64, 33),
	Size = UDim2.fromOffset(230, 15),
	TextColor3 = Color3.fromRGB(133, 144, 164),
	TextSize = 9,
})

local badge = make("Frame", {
	BackgroundColor3 = Color3.fromRGB(32, 54, 53),
	Position = UDim2.new(1, -137, 0, 18),
	Size = UDim2.fromOffset(91, 26),
}, header)
addCorner(badge, 13)
local badgeDot = make("Frame", {
	BackgroundColor3 = Color3.fromRGB(102, 220, 167),
	Position = UDim2.fromOffset(10, 9),
	Size = UDim2.fromOffset(8, 8),
}, badge)
addCorner(badgeDot, 4)
addLabel(badge, "LOCAL", {
	Font = Enum.Font.GothamSemibold,
	Position = UDim2.fromOffset(25, 0),
	Size = UDim2.new(1, -30, 1, 0),
	TextColor3 = Color3.fromRGB(164, 226, 197),
	TextSize = 9,
})

local closeButton = make("TextButton", {
	AutoButtonColor = false,
	BackgroundColor3 = Color3.fromRGB(40, 45, 56),
	Position = UDim2.new(1, -38, 0, 18),
	Size = UDim2.fromOffset(22, 26),
	Text = "x",
	TextColor3 = Color3.fromRGB(183, 191, 207),
	Font = Enum.Font.GothamSemibold,
	TextSize = 12,
}, header)
addCorner(closeButton, 6)
local _, closeButtonEnabled = Components.attachButtonFeedback(closeButton, function()
	return Color3.fromRGB(40, 45, 56)
end)

local reopenButton = make("TextButton", {
	AutoButtonColor = false,
	AnchorPoint = Vector2.new(1, 1),
	BackgroundColor3 = Color3.fromRGB(34, 39, 49),
	Position = UDim2.new(1, -18, 1, -18),
	Size = UDim2.fromOffset(132, 42),
	Text = "Open menu",
	TextColor3 = Color3.fromRGB(238, 241, 247),
	Font = Enum.Font.GothamSemibold,
	TextSize = 12,
	Visible = false,
	ZIndex = 30,
}, screenGui)
addCorner(reopenButton, 9)
local reopenStroke = make("UIStroke", {
	Color = accent,
	Transparency = 0.1,
	Thickness = 1,
}, reopenButton)
reopenStroke:SetAttribute("AccentRole", "Stroke")
local _, reopenButtonEnabled = Components.attachButtonFeedback(reopenButton, function()
	return Color3.fromRGB(34, 39, 49)
end)

local body = make("Frame", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, 62),
	Size = UDim2.new(1, 0, 1, -62),
}, window)

local sidebar = make("Frame", {
	BackgroundColor3 = Color3.fromRGB(22, 25, 32),
	Size = UDim2.new(0, 180, 1, 0),
}, body)
local navigation = make("ScrollingFrame", {
	Active = true,
	AutomaticCanvasSize = Enum.AutomaticSize.XY,
	BackgroundTransparency = 1,
	CanvasSize = UDim2.new(),
	Position = UDim2.fromOffset(12, 20),
	ScrollBarImageTransparency = 1,
	ScrollBarThickness = 0,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	Size = UDim2.new(1, -24, 1, -54),
}, sidebar)
local navigationLayout = make("UIListLayout", {
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
	FillDirection = Enum.FillDirection.Vertical,
}, navigation)

local workspaceCaption = addLabel(navigation, "WORKSPACE", {
	Font = Enum.Font.GothamBold,
	LayoutOrder = 0,
	Size = UDim2.new(1, 0, 0, 20),
	TextColor3 = Color3.fromRGB(102, 113, 132),
	TextSize = 9,
})

local pageHost = make("Frame", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 180, 0, 0),
	Size = UDim2.new(1, -180, 1, 0),
}, body)

local pages = {}
local tabButtons = {}
local tabRefreshers = {}
local currentTab = "Overview"
local showToast
local toast
local responsiveCompact = false
local smallScreen = false

local function createPage(name)
	local page = make("ScrollingFrame", {
		Active = true,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		ScrollBarImageColor3 = Color3.fromRGB(85, 96, 116),
		ScrollBarThickness = 3,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
	}, pageHost)
	make("UIPadding", {
		PaddingBottom = UDim.new(0, 18),
		PaddingLeft = UDim.new(0, 20),
		PaddingRight = UDim.new(0, 20),
		PaddingTop = UDim.new(0, 20),
	}, page)
	make("UIListLayout", {
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, page)
	pages[name] = page
	return page
end

local function selectTab(name)
	currentTab = name
	for tabName, page in pairs(pages) do
		if tabName == name then
			page.Visible = true
			page.CanvasPosition = Vector2.zero
			if Components.MotionEnabled then
				page.Position = UDim2.fromOffset(8, 0)
				TweenService:Create(page, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {
					Position = UDim2.fromOffset(0, 0),
				}):Play()
			else
				page.Position = UDim2.fromOffset(0, 0)
			end
		else
			page.Visible = false
			page.Position = UDim2.fromOffset(0, 0)
		end
	end
	for tabName, button in pairs(tabButtons) do
		local selected = tabName == name
		button:SetAttribute("Selected", selected)
		local marker = button:FindFirstChild("Marker")
		if marker then
			marker.Visible = selected and not responsiveCompact
			marker.BackgroundColor3 = accent
		end
		tabRefreshers[tabName]()
	end
	if settings.ShowHelpTips and name ~= "Overview" then
		showToast("Tip: press " .. settings.MenuKey.Name .. " to hide or show this menu.")
	end
end

local function makeTab(name, index)
	local button = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(22, 25, 32),
		LayoutOrder = index,
		Size = UDim2.new(1, 0, 0, 40),
		Text = "   " .. name,
		TextColor3 = Color3.fromRGB(152, 161, 179),
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, navigation)
	addCorner(button, 7)
	local marker = make("Frame", {
		BackgroundColor3 = accent,
		Name = "Marker",
		Position = UDim2.new(0, 0, 0, 9),
		Size = UDim2.fromOffset(3, 22),
		Visible = false,
	}, button)
	marker:SetAttribute("AccentRole", "Fill")
	addCorner(marker, 2)
	tabButtons[name] = button
	button:SetAttribute("Selected", false)
	local refresh, isEnabled = Components.attachButtonFeedback(button, function()
		return button:GetAttribute("Selected") and Color3.fromRGB(35, 43, 55) or Color3.fromRGB(22, 25, 32)
	end, function()
		return button:GetAttribute("Selected") and Color3.fromRGB(239, 242, 248) or Color3.fromRGB(152, 161, 179)
	end)
	tabRefreshers[name] = refresh
	button.Activated:Connect(function()
		if isEnabled() then
			selectTab(name)
		end
	end)
	return button
end

makeTab("Overview", 1)
makeTab("Features", 2)
makeTab("Appearance", 3)
makeTab("Misc", 4)
makeTab("About", 5)

local sidebarFooter = addLabel(sidebar, "ECLIPSE  /  v1.0", {
	Font = Enum.Font.GothamSemibold,
	Position = UDim2.new(0, 0, 1, -20),
	Size = UDim2.new(1, 0, 0, 16),
	TextColor3 = Color3.fromRGB(90, 101, 120),
	TextSize = 9,
})

local function applyViewportLayout(viewportSize)
	local scale = settings.Scale
	local availableWidth = math.max(1, viewportSize.X - 24)
	local availableHeight = math.max(1, viewportSize.Y - 24)
	window.Size = UDim2.fromOffset(
		math.min(850, availableWidth / scale),
		math.min(560, availableHeight / scale)
	)
	window.Position = UDim2.fromScale(0.5, 0.5)
	uiScale.Scale = scale

	responsiveCompact = viewportSize.X < 720
	smallScreen = viewportSize.X < 460
	sidebar.Size = responsiveCompact and UDim2.new(1, 0, 0, 42) or UDim2.new(0, 180, 1, 0)
	navigation.Position = responsiveCompact and UDim2.fromOffset(8, 0) or UDim2.fromOffset(12, 20)
	navigation.Size = responsiveCompact and UDim2.new(1, -16, 1, 0) or UDim2.new(1, -24, 1, -54)
	navigationLayout.FillDirection = responsiveCompact and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
	navigationLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	navigationLayout.VerticalAlignment = responsiveCompact and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top
	navigationLayout.Padding = UDim.new(0, responsiveCompact and 4 or 6)
	navigation.ScrollingDirection = responsiveCompact and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y
	navigation.CanvasPosition = Vector2.zero
	workspaceCaption.Visible = not responsiveCompact
	workspaceCaption.Size = responsiveCompact and UDim2.fromOffset(0, 0) or UDim2.new(1, 0, 0, 20)
	sidebarFooter.Visible = not responsiveCompact
	badge.Visible = settings.ShowStatusBadge and not smallScreen
	brand.Size = UDim2.fromOffset(smallScreen and 125 or 170, 20)
	brandSubtitle.Visible = not settings.CompactHeader and not smallScreen
	pageHost.Position = responsiveCompact and UDim2.new(0, 0, 0, 42) or UDim2.new(0, 180, 0, 0)
	pageHost.Size = responsiveCompact and UDim2.new(1, 0, 1, -42) or UDim2.new(1, -180, 1, 0)

	local compactNames = {
		Overview = "Home",
		Features = "Features",
		Appearance = "Style",
		Misc = "Misc",
		About = "About",
	}
	for name, button in pairs(tabButtons) do
		local marker = button:FindFirstChild("Marker")
		button.Size = responsiveCompact and UDim2.fromOffset(78, 36) or UDim2.new(1, 0, 0, 40)
		button.Text = responsiveCompact and compactNames[name] or "   " .. name
		button.TextSize = responsiveCompact and 10 or 12
		button.TextXAlignment = responsiveCompact and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
		tabRefreshers[name]()
		if marker then
			marker.Visible = not responsiveCompact and name == currentTab
		end
	end
	if toast then
		toast.Size = UDim2.fromOffset(math.min(300, math.max(160, window.Size.X.Offset - 36)), 42)
	end
	Components.setCompactLayout(screenGui, viewportSize.X < 460)
end

local moduleManager = ModuleManager.new({
	Player = Players.LocalPlayer,
	PlayerGui = playerGui,
	ApplyMenuScale = function(scale)
		settings.Scale = scale
		local camera = Workspace.CurrentCamera
		if camera then
			applyViewportLayout(camera.ViewportSize)
		else
			uiScale.Scale = scale
		end
	end,
})
moduleManager:Start()

local moduleControlRows = {}
local masterFeatureToggle
local configActionRows = {}
local featureModuleNames = { "AimAssistance", "PlayerInfo", "Movement", "Visuals" }

local function areFeatureModulesEnabled()
	for _, name in ipairs(featureModuleNames) do
		if not moduleManager:GetModule(name):GetSettings().Enabled then
			return false
		end
	end
	return true
end

local function refreshMasterFeatureToggle()
	if masterFeatureToggle then
		Components.setValue(masterFeatureToggle, areFeatureModulesEnabled())
	end
end

local function registerModuleControl(moduleName, settingName, row)
	moduleControlRows[moduleName] = moduleControlRows[moduleName] or {}
	moduleControlRows[moduleName][settingName] = row
	return row
end

local function syncModuleControls()
	for moduleName, rows in pairs(moduleControlRows) do
		local values = moduleManager:GetModule(moduleName):GetSettings()
		for settingName, row in pairs(rows) do
			Components.setValue(row, values[settingName])
		end
	end
	local configEnabled = moduleManager:GetModule("Miscellaneous"):GetSettings().Enabled
	for _, row in ipairs(configActionRows) do
		Components.setEnabled(row, configEnabled)
	end
	refreshMasterFeatureToggle()
end

toast = make("TextLabel", {
	AnchorPoint = Vector2.new(1, 1),
	BackgroundColor3 = Color3.fromRGB(36, 42, 53),
	BackgroundTransparency = 1,
	Position = UDim2.new(1, -18, 1, -18),
	Size = UDim2.fromOffset(300, 38),
	Text = "",
	TextColor3 = Color3.fromRGB(236, 240, 247),
	TextTransparency = 1,
	Font = Enum.Font.GothamMedium,
	TextSize = 11,
	TextWrapped = true,
	Visible = false,
	ZIndex = 20,
}, window)
addCorner(toast, 8)
make("UIStroke", {
	Color = Color3.fromRGB(63, 72, 89),
	Transparency = 0.2,
	Thickness = 1,
}, toast)

local toastGeneration = 0
showToast = function(message, force)
	if not force and not settings.ShowHelpTips then
		return
	end
	toastGeneration += 1
	local generation = toastGeneration
	toast.Text = message
	toast.Visible = true
	if motionEnabled then
		TweenService:Create(toast, TweenInfo.new(0.18), {
			BackgroundTransparency = 0.05,
			TextTransparency = 0,
		}):Play()
	else
		toast.BackgroundTransparency = 0.05
		toast.TextTransparency = 0
	end
	task.delay(2.2, function()
		if not toast.Parent or generation ~= toastGeneration then
			return
		end
		if motionEnabled then
			local fade = TweenService:Create(toast, TweenInfo.new(0.2), {
				BackgroundTransparency = 1,
				TextTransparency = 1,
			})
			fade:Play()
			fade.Completed:Once(function()
				if generation == toastGeneration then
					toast.Visible = false
				end
			end)
		else
			toast.Visible = false
		end
	end)
end

local function infoCard(parent, title, bodyText, accentColor, order)
	local card = make("Frame", {
		BackgroundColor3 = Color3.fromRGB(26, 30, 39),
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 105),
	}, parent)
	addCorner(card, 10)
	make("UIStroke", {
		Color = Color3.fromRGB(47, 53, 65),
		Transparency = 0.25,
		Thickness = 1,
	}, card)
	local stripe = make("Frame", {
		BackgroundColor3 = accentColor,
		Position = UDim2.fromOffset(14, 17),
		Size = UDim2.fromOffset(3, 24),
	}, card)
	stripe:SetAttribute("AccentRole", "Fill")
	addCorner(stripe, 2)
	addLabel(card, title, {
		Font = Enum.Font.GothamSemibold,
		Position = UDim2.fromOffset(27, 13),
		Size = UDim2.new(1, -42, 0, 22),
		TextSize = 13,
	})
	addLabel(card, bodyText, {
		Position = UDim2.fromOffset(27, 40),
		Size = UDim2.new(1, -42, 0, 50),
		TextColor3 = Color3.fromRGB(151, 160, 178),
		TextSize = 11,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	return card
end

local overviewPage = createPage("Overview")
local welcome = Components.section(overviewPage, "A calmer workspace", "A compact settings surface for your own Studio experience.", accent)
addLabel(welcome, "A native Studio menu with optional, server-authorized training and teammate features.", {
	LayoutOrder = 1,
	Size = UDim2.new(1, 0, 0, 42),
	TextColor3 = Color3.fromRGB(190, 198, 211),
	TextSize = 12,
	TextWrapped = true,
})
infoCard(overviewPage, "Unified feature controls", "Aim, teammate information, authorized movement, and visuals are grouped together on one scrollable page.", accent, 2)
infoCard(overviewPage, "Local and server-authorized", "No executor APIs, unauthorized player targeting, or client-authoritative speed changes.", accent, 3)
infoCard(overviewPage, "Configuration", "Save validated module settings through the supplied server script and Roblox DataStore.", accent, 4)

local featuresPage = createPage("Features")
local aimSettings = moduleManager:GetModule("AimAssistance"):GetSettings()
local aimSection = Components.section(featuresPage, "Training target assist", "Camera assistance is restricted to tagged, non-player training NPCs.", accent)
registerModuleControl("AimAssistance", "Enabled", Components.toggle(aimSection, "Enable training assist", "Smoothly guide the camera toward an eligible NPC.", aimSettings.Enabled, function(value)
	moduleManager:SetSettings("AimAssistance", { Enabled = value })
	refreshMasterFeatureToggle()
end, accent))
registerModuleControl("AimAssistance", "Sensitivity", Components.slider(aimSection, "Aim sensitivity", 0.05, 1, aimSettings.Sensitivity, function(value)
	moduleManager:SetSettings("AimAssistance", { Sensitivity = value })
end, function(value)
	return string.format("%d%%", math.floor(value * 100 + 0.5))
end, accent))
registerModuleControl("AimAssistance", "Fov", Components.slider(aimSection, "Field of view", 50, 400, aimSettings.Fov, function(value)
	moduleManager:SetSettings("AimAssistance", { Fov = value })
end, function(value)
	return string.format("%d px", math.floor(value + 0.5))
end, accent))
registerModuleControl("AimAssistance", "TargetSelection", Components.dropdown(aimSection, "Target priority", { "Center", "Nearest" }, aimSettings.TargetSelection, function(value)
	moduleManager:SetSettings("AimAssistance", { TargetSelection = value })
end, accent))
registerModuleControl("AimAssistance", "TeamCheck", Components.toggle(aimSection, "Skip matching teams", "Ignore tagged NPCs whose TeamId matches yours.", aimSettings.TeamCheck, function(value)
	moduleManager:SetSettings("AimAssistance", { TeamCheck = value })
end, accent))
registerModuleControl("AimAssistance", "TargetPart", Components.dropdown(aimSection, "Target body part", { "Head", "HumanoidRootPart" }, aimSettings.TargetPart, function(value)
	moduleManager:SetSettings("AimAssistance", { TargetPart = value })
end, accent))
registerModuleControl("AimAssistance", "MaxTargetDistance", Components.slider(aimSection, "Maximum NPC distance", 50, 1500, aimSettings.MaxTargetDistance, function(value)
	moduleManager:SetSettings("AimAssistance", { MaxTargetDistance = value })
end, function(value)
	return string.format("%d st", math.floor(value + 0.5))
end, accent))
registerModuleControl("AimAssistance", "ShowFovCircle", Components.toggle(aimSection, "Show FOV guide", "Show or hide the on-screen radius without disabling assistance.", aimSettings.ShowFovCircle, function(value)
	moduleManager:SetSettings("AimAssistance", { ShowFovCircle = value })
end, accent))
registerModuleControl("AimAssistance", "FovCircleColor", Components.dropdown(aimSection, "FOV guide color", { "Cyan", "Violet", "Amber" }, aimSettings.FovCircleColor, function(value)
	moduleManager:SetSettings("AimAssistance", { FovCircleColor = value })
end, accent))
addLabel(aimSection, "Tag NPC Models with EclipseTrainingTarget. Player characters are excluded, and no shots or inputs are automated.", {
	LayoutOrder = 99,
	Size = UDim2.new(1, 0, 0, 38),
	TextColor3 = Color3.fromRGB(151, 160, 178),
	TextSize = 10,
	TextWrapped = true,
})

local playerInfoSection = Components.section(featuresPage, "Teammate roster", "Displays only living teammates that are in view and within the selected distance.", accent)
local playerInfoSettings = moduleManager:GetModule("PlayerInfo"):GetSettings()
registerModuleControl("PlayerInfo", "Enabled", Components.toggle(playerInfoSection, "Enable teammate panel", "Show the local roster panel.", playerInfoSettings.Enabled, function(value)
	moduleManager:SetSettings("PlayerInfo", { Enabled = value })
	refreshMasterFeatureToggle()
end, accent))
registerModuleControl("PlayerInfo", "Visible", Components.toggle(playerInfoSection, "Panel visible", "Hide or show the panel without changing its feature settings.", playerInfoSettings.Visible, function(value)
	moduleManager:SetSettings("PlayerInfo", { Visible = value })
end, accent))
registerModuleControl("PlayerInfo", "ShowNames", Components.toggle(playerInfoSection, "Player names", "Include teammate display names.", playerInfoSettings.ShowNames, function(value)
	moduleManager:SetSettings("PlayerInfo", { ShowNames = value })
end, accent))
registerModuleControl("PlayerInfo", "ShowDistance", Components.toggle(playerInfoSection, "Distance", "Include approximate camera distance.", playerInfoSettings.ShowDistance, function(value)
	moduleManager:SetSettings("PlayerInfo", { ShowDistance = value })
end, accent))
registerModuleControl("PlayerInfo", "ShowTeam", Components.toggle(playerInfoSection, "Team identification", "Include the teammate's Roblox Team name.", playerInfoSettings.ShowTeam, function(value)
	moduleManager:SetSettings("PlayerInfo", { ShowTeam = value })
end, accent))
registerModuleControl("PlayerInfo", "ShowHealth", Components.toggle(playerInfoSection, "Health indicator", "Include health percentage and a bar.", playerInfoSettings.ShowHealth, function(value)
	moduleManager:SetSettings("PlayerInfo", { ShowHealth = value })
end, accent))
registerModuleControl("PlayerInfo", "MaxDistance", Components.slider(playerInfoSection, "Maximum distance", 30, 500, playerInfoSettings.MaxDistance, function(value)
	moduleManager:SetSettings("PlayerInfo", { MaxDistance = value })
end, function(value)
	return string.format("%d st", math.floor(value + 0.5))
end, accent))
registerModuleControl("PlayerInfo", "Accent", Components.dropdown(playerInfoSection, "Roster color", { "Cyan", "Violet", "Amber" }, playerInfoSettings.Accent, function(value)
	moduleManager:SetSettings("PlayerInfo", { Accent = value })
end, accent))

local movementSection = Components.section(featuresPage, "Authorized sprint", "The server checks permission and applies a bounded preset speed.", accent)
local movementSettings = moduleManager:GetModule("Movement"):GetSettings()
registerModuleControl("Movement", "Enabled", Components.toggle(movementSection, "Enable movement module", "Allow this module to request sprint while the key is held.", movementSettings.Enabled, function(value)
	moduleManager:SetSettings("Movement", { Enabled = value })
	refreshMasterFeatureToggle()
end, accent))
registerModuleControl("Movement", "SprintEnabled", Components.toggle(movementSection, "Sprint", "Enable the configured sprint key.", movementSettings.SprintEnabled, function(value)
	moduleManager:SetSettings("Movement", { SprintEnabled = value })
end, accent))
registerModuleControl("Movement", "SprintKey", Components.dropdown(movementSection, "Sprint key", { "LeftShift", "RightShift", "LeftControl", "RightControl", "R" }, movementSettings.SprintKey, function(value)
	moduleManager:SetSettings("Movement", { SprintKey = value })
end, accent))
registerModuleControl("Movement", "SprintPreset", Components.dropdown(movementSection, "Movement preset", { "Balanced", "Agile", "Heavy" }, movementSettings.SprintPreset, function(value)
	moduleManager:SetSettings("Movement", { SprintPreset = value })
end, accent))
registerModuleControl("Movement", "SprintFov", Components.slider(movementSection, "Sprint camera field of view", 65, 100, movementSettings.SprintFov, function(value)
	moduleManager:SetSettings("Movement", { SprintFov = value })
end, function(value)
	return string.format("%d deg", math.floor(value + 0.5))
end, accent))
addLabel(movementSection, "The server script requires a server-set CanSprint = true player attribute. Client-side settings cannot grant sprint permission.", {
	LayoutOrder = 99,
	Size = UDim2.new(1, 0, 0, 38),
	TextColor3 = Color3.fromRGB(151, 160, 178),
	TextSize = 10,
	TextWrapped = true,
})

local visualsSection = Components.section(featuresPage, "Local presentation", "These controls affect only this client's crosshair, camera color, and menu scale.", accent)
local visualSettings = moduleManager:GetModule("Visuals"):GetSettings()
registerModuleControl("Visuals", "Enabled", Components.toggle(visualsSection, "Enable visuals module", "Allow local presentation effects.", visualSettings.Enabled, function(value)
	moduleManager:SetSettings("Visuals", { Enabled = value })
	refreshMasterFeatureToggle()
end, accent))
registerModuleControl("Visuals", "CrosshairEnabled", Components.toggle(visualsSection, "Custom crosshair", "Show a screen-centered four-part crosshair.", visualSettings.CrosshairEnabled, function(value)
	moduleManager:SetSettings("Visuals", { CrosshairEnabled = value })
end, accent))
registerModuleControl("Visuals", "CrosshairSize", Components.slider(visualsSection, "Crosshair size", 3, 20, visualSettings.CrosshairSize, function(value)
	moduleManager:SetSettings("Visuals", { CrosshairSize = value })
end, function(value)
	return string.format("%d px", math.floor(value + 0.5))
end, accent))
registerModuleControl("Visuals", "CrosshairGap", Components.slider(visualsSection, "Crosshair center gap", 2, 24, visualSettings.CrosshairGap, function(value)
	moduleManager:SetSettings("Visuals", { CrosshairGap = value })
end, function(value)
	return string.format("%d px", math.floor(value + 0.5))
end, accent))
registerModuleControl("Visuals", "CrosshairThickness", Components.slider(visualsSection, "Crosshair thickness", 1, 4, visualSettings.CrosshairThickness, function(value)
	moduleManager:SetSettings("Visuals", { CrosshairThickness = value })
end, function(value)
	return string.format("%.1f px", value)
end, accent))
registerModuleControl("Visuals", "CrosshairColor", Components.dropdown(visualsSection, "Crosshair color", { "Cyan", "Violet", "Amber" }, visualSettings.CrosshairColor, function(value)
	moduleManager:SetSettings("Visuals", { CrosshairColor = value })
end, accent))
registerModuleControl("Visuals", "CenterDot", Components.toggle(visualsSection, "Center dot", "Add a small dot to the crosshair center.", visualSettings.CenterDot, function(value)
	moduleManager:SetSettings("Visuals", { CenterDot = value })
end, accent))
registerModuleControl("Visuals", "CameraEffectsEnabled", Components.toggle(visualsSection, "Camera color effect", "Apply a subtle local color correction effect.", visualSettings.CameraEffectsEnabled, function(value)
	moduleManager:SetSettings("Visuals", { CameraEffectsEnabled = value })
end, accent))
registerModuleControl("Visuals", "CameraEffectStrength", Components.slider(visualsSection, "Camera effect strength", 0, 1, visualSettings.CameraEffectStrength, function(value)
	moduleManager:SetSettings("Visuals", { CameraEffectStrength = value })
end, function(value)
	return string.format("%d%%", math.floor(value * 100 + 0.5))
end, accent))
registerModuleControl("Visuals", "CameraEffectColor", Components.dropdown(visualsSection, "Camera effect tint", { "Cyan", "Violet", "Amber" }, visualSettings.CameraEffectColor, function(value)
	moduleManager:SetSettings("Visuals", { CameraEffectColor = value })
end, accent))
registerModuleControl("Visuals", "UiScale", Components.slider(visualsSection, "Menu UI scale", 0.85, 1.15, visualSettings.UiScale, function(value)
	moduleManager:SetSettings("Visuals", { UiScale = value })
end, function(value)
	return string.format("%d%%", math.floor(value * 100 + 0.5))
end, accent))

local appearancePage = createPage("Appearance")
local appearanceSection = Components.section(appearancePage, "Visual preferences", "Changes apply only to this menu in your current client session.", accent)

Components.slider(appearanceSection, "Surface transparency", 0, 0.22, settings.SurfaceTransparency, function(value)
	settings.SurfaceTransparency = value
	window.BackgroundTransparency = value
	Components.applySurfaceTransparency(window, value)
end, function(value)
	return string.format("%d%%", math.floor(value * 100 + 0.5))
end, accent)

Components.dropdown(appearanceSection, "Accent color", { "Ocean", "Violet", "Amber" }, settings.AccentName, function(value)
	settings.AccentName = value
	accent = paletteOptions[value]
	Components.applyAccent(screenGui, accent)
	for tabName, button in pairs(tabButtons) do
		if tabName == currentTab then
			local marker = button:FindFirstChild("Marker")
			if marker then
				marker.BackgroundColor3 = accent
			end
		end
	end
end, accent)

Components.toggle(appearanceSection, "Compact header", "Use a shorter title bar.", settings.CompactHeader, function(value)
	settings.CompactHeader = value
	header.Size = UDim2.new(1, 0, 0, value and 52 or 62)
	headerMask.Position = UDim2.new(0, 0, 1, -12)
	body.Position = UDim2.fromOffset(0, value and 52 or 62)
	body.Size = UDim2.new(1, 0, 1, -(value and 52 or 62))
	brandSubtitle.Visible = not value and not smallScreen
	brand.Position = UDim2.fromOffset(64, value and 16 or 13)
end, accent)

Components.toggle(appearanceSection, "Reduce motion", "Use instant transitions for menu feedback.", settings.ReduceMotion, function(value)
	settings.ReduceMotion = value
	motionEnabled = not value
	Components.MotionEnabled = motionEnabled
end, accent)

local interactionPage = createPage("Misc")
local interactionSection = Components.section(interactionPage, "Menu behavior", "These options control the menu and configuration tools.", accent)

Components.keybind(interactionSection, "Show / hide menu", settings.MenuKey, function(key)
	settings.MenuKey = key
	showToast("Menu key set to " .. key.Name .. ".")
end, captureState, accent)

Components.toggle(interactionSection, "Local status badge", "Show the LOCAL indicator in the title bar.", settings.ShowStatusBadge, function(value)
	settings.ShowStatusBadge = value
	badge.Visible = value and not smallScreen
end, accent)

Components.toggle(interactionSection, "Help tips", "Show brief tips when opening menu tabs.", settings.ShowHelpTips, function(value)
	settings.ShowHelpTips = value
	if value then
		showToast("Help tips enabled.")
	else
		toast.Visible = false
	end
end, accent)

Components.button(interactionSection, "Center menu", "Move the panel back to the middle of the screen.", "Center", function()
	window.Position = UDim2.fromScale(0.5, 0.5)
	showToast("Menu centered.")
end, accent)

local moduleManagementSection = Components.section(interactionPage, "Feature management", "Pause or restore all four feature modules together.", accent)
masterFeatureToggle = Components.toggle(moduleManagementSection, "All feature modules", "Enable or disable Aim, Team Info, Movement, and Visuals.", areFeatureModulesEnabled(), function(value)
	moduleManager:SetAllFeaturesEnabled(value)
	syncModuleControls()
end, accent)

local configurationSettings = moduleManager:GetModule("Miscellaneous"):GetSettings()
local configurationSection = Components.section(interactionPage, "Configuration", "Save and load validated module settings for your Roblox account.", accent)
registerModuleControl("Miscellaneous", "Enabled", Components.toggle(configurationSection, "Configuration tools", "Allow DataStore save and load requests.", configurationSettings.Enabled, function(value)
	moduleManager:SetSettings("Miscellaneous", { Enabled = value })
	syncModuleControls()
end, accent))
local configurationModule = moduleManager:GetModule("Miscellaneous")
local saveConfigurationRow = Components.button(configurationSection, "Save module settings", "Store the current feature module settings.", "Save", function()
	local _, message = configurationModule:SaveConfiguration()
	showToast(message, true)
end, accent)
local loadConfigurationRow = Components.button(configurationSection, "Load module settings", "Apply the stored feature module settings.", "Load", function()
	local succeeded, message = configurationModule:LoadConfiguration()
	if succeeded then
		syncModuleControls()
	end
	showToast(message, true)
end, accent)
table.insert(configActionRows, saveConfigurationRow)
table.insert(configActionRows, loadConfigurationRow)
syncModuleControls()

local aboutPage = createPage("About")
local aboutSection = Components.section(aboutPage, "About this project", "A small, native Roblox Studio interface.", accent)
addLabel(aboutSection, "Eclipse Studio Menu is built from native Roblox UI objects and supported client/server APIs for a place you own.", {
	LayoutOrder = 1,
	Size = UDim2.new(1, 0, 0, 54),
	TextColor3 = Color3.fromRGB(190, 198, 211),
	TextSize = 12,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
})
addLabel(aboutSection, "Training aim is limited to tagged NPCs. Player information is a line-of-sight teammate roster. Sprint speed is checked and applied by the server.", {
	LayoutOrder = 2,
	Size = UDim2.new(1, 0, 0, 48),
	TextColor3 = Color3.fromRGB(151, 160, 178),
	TextSize = 11,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
})

local function applyAccentToTabs()
	for tabName, button in pairs(tabButtons) do
		local marker = button:FindFirstChild("Marker")
		if marker then
			marker.BackgroundColor3 = accent
			marker.Visible = tabName == currentTab and not responsiveCompact
		end
		tabRefreshers[tabName]()
	end
end

local function updateAccent()
	Components.applyAccent(screenGui, accent)
	applyAccentToTabs()
end

local menuTargetVisible = true
local visibilityTween
local function setMenuVisible(visible)
	if menuTargetVisible == visible then
		return
	end
	menuTargetVisible = visible
	if visibilityTween then
		visibilityTween:Cancel()
		visibilityTween = nil
	end
	if not motionEnabled then
		window.Visible = visible
		reopenButton.Visible = not visible
		uiScale.Scale = settings.Scale
		return
	end
	if visible then
		window.Visible = true
		reopenButton.Visible = false
		uiScale.Scale = settings.Scale * 0.96
		visibilityTween = TweenService:Create(uiScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {
			Scale = settings.Scale,
		})
		local openingTween = visibilityTween
		openingTween.Completed:Connect(function()
			if visibilityTween == openingTween then
				visibilityTween = nil
			end
		end)
		openingTween:Play()
	else
		reopenButton.Visible = false
		visibilityTween = TweenService:Create(uiScale, TweenInfo.new(0.13, Enum.EasingStyle.Quad), {
			Scale = settings.Scale * 0.96,
		})
		local closingTween = visibilityTween
		closingTween.Completed:Connect(function(playbackState)
			if playbackState == Enum.PlaybackState.Completed and visibilityTween == closingTween and not menuTargetVisible then
				window.Visible = false
				reopenButton.Visible = true
				uiScale.Scale = settings.Scale
				visibilityTween = nil
			end
		end)
		closingTween:Play()
	end
end

closeButton.Activated:Connect(function()
	if closeButtonEnabled() then
		setMenuVisible(false)
	end
end)
reopenButton.Activated:Connect(function()
	if reopenButtonEnabled() then
		setMenuVisible(true)
	end
end)

local inputConnection = UserInputService.InputBegan:Connect(function(input)
	if captureState.Active or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == settings.MenuKey then
		setMenuVisible(not menuTargetVisible)
	end
end)

local dragging = false
local dragStart
local startPosition
local dragConnection = header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPosition = window.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

local moveConnection = UserInputService.InputChanged:Connect(function(input)
	if not dragging then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		local delta = input.Position - dragStart
		window.Position = UDim2.new(
			startPosition.X.Scale,
			startPosition.X.Offset + delta.X,
			startPosition.Y.Scale,
			startPosition.Y.Offset + delta.Y
		)
	end
end)

local viewportConnection
local function bindViewport()
	if viewportConnection then
		viewportConnection:Disconnect()
		viewportConnection = nil
	end
	local camera = Workspace.CurrentCamera
	if camera then
		applyViewportLayout(camera.ViewportSize)
		viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			applyViewportLayout(camera.ViewportSize)
		end)
	end
end

local cameraConnection = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindViewport)

screenGui.Destroying:Connect(function()
	inputConnection:Disconnect()
	dragConnection:Disconnect()
	moveConnection:Disconnect()
	cameraConnection:Disconnect()
	moduleManager:Stop()
	if viewportConnection then
		viewportConnection:Disconnect()
	end
end)

bindViewport()
selectTab("Overview")
updateAccent()
