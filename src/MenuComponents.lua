local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Components = {}
local currentAccent = Color3.fromRGB(81, 194, 216)
Components.MotionEnabled = true
local buttonSetters = setmetatable({}, { __mode = "k" })
local buttonRefreshers = setmetatable({}, { __mode = "k" })
local componentStateHooks = setmetatable({}, { __mode = "k" })
local componentSetters = setmetatable({}, { __mode = "k" })

local COLORS = {
	Surface = Color3.fromRGB(25, 28, 36),
	Raised = Color3.fromRGB(34, 38, 48),
	Track = Color3.fromRGB(52, 58, 71),
	Text = Color3.fromRGB(238, 241, 247),
	Muted = Color3.fromRGB(147, 156, 174),
}

local function make(className, properties, parent)
	local instance = Instance.new(className)
	for property, value in pairs(properties) do
		instance[property] = value
	end
	instance.Parent = parent
	return instance
end

local function corner(parent, radius)
	return make("UICorner", {
		CornerRadius = UDim.new(0, radius),
	}, parent)
end

local function label(parent, text, size, color, font)
	return make("TextLabel", {
		BackgroundTransparency = 1,
		Font = font or Enum.Font.Gotham,
		Text = text,
		TextColor3 = color or COLORS.Text,
		TextSize = size or 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	}, parent)
end

local function controlRow(parent, height)
	local order = parent:GetAttribute("NextControlOrder") or 1
	parent:SetAttribute("NextControlOrder", order + 1)
	return make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height),
	}, parent)
end

local function attachButtonFeedback(button, getBaseColor, getBaseTextColor)
	local enabled = true
	local hovered = false
	local pressed = false
	local baseTextColor = button:IsA("TextButton") and button.TextColor3 or nil

	local function render()
		local color
		local state
		if not enabled then
			color = Color3.fromRGB(46, 50, 59)
			state = "Disabled"
		elseif pressed then
			color = getBaseColor():Lerp(Color3.fromRGB(0, 0, 0), 0.14)
			state = "Pressed"
		elseif hovered then
			color = getBaseColor():Lerp(Color3.fromRGB(255, 255, 255), 0.07)
			state = "Hover"
		else
			color = getBaseColor()
			state = "Normal"
		end
		button:SetAttribute("InteractionState", state)
		if Components.MotionEnabled then
			TweenService:Create(button, TweenInfo.new(0.1, Enum.EasingStyle.Quad), {
				BackgroundColor3 = color,
			}):Play()
		else
			button.BackgroundColor3 = color
		end
		if baseTextColor then
			if not enabled then
				button.TextColor3 = COLORS.Muted
			elseif button:GetAttribute("AccentRole") == "Text" then
				button.TextColor3 = currentAccent
			elseif getBaseTextColor then
				button.TextColor3 = getBaseTextColor()
			else
				button.TextColor3 = baseTextColor
			end
		end
		button.Active = enabled
		button.Selectable = enabled
	end

	button.MouseEnter:Connect(function()
		hovered = true
		render()
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		pressed = false
		render()
	end)
	button.InputBegan:Connect(function(input)
		if enabled and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			pressed = true
			render()
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pressed = false
			render()
		end
	end)

	local function setEnabled(value)
		enabled = value
		if not enabled then
			pressed = false
		end
		render()
	end

	local function refresh()
		render()
	end

	buttonSetters[button] = setEnabled
	buttonRefreshers[button] = refresh
	render()
	return refresh, function()
		return enabled
	end
end

Components.attachButtonFeedback = attachButtonFeedback

local function makeSection(parent, title, subtitle, accent)
	local section = make("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = COLORS.Surface,
		BackgroundTransparency = 0.02,
		Size = UDim2.new(1, 0, 0, 0),
	}, parent)
	section:SetAttribute("SurfaceRole", true)
	corner(section, 10)

	make("UIStroke", {
		Color = Color3.fromRGB(47, 53, 65),
		Transparency = 0.25,
		Thickness = 1,
	}, section)

	make("UIPadding", {
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 13),
	}, section)

	make("UIListLayout", {
		Padding = UDim.new(0, 7),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, section)

	local heading = make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, 37),
	}, section)

	local titleLabel = label(heading, title, 14, COLORS.Text, Enum.Font.GothamSemibold)
	titleLabel.Position = UDim2.fromOffset(0, 0)
	titleLabel.Size = UDim2.new(1, 0, 0, 18)

	local subtitleLabel = label(heading, subtitle, 11, COLORS.Muted)
	subtitleLabel.Position = UDim2.fromOffset(0, 18)
	subtitleLabel.Size = UDim2.new(1, 0, 0, 16)

	local accentBar = make("Frame", {
		BackgroundColor3 = accent,
		Position = UDim2.new(1, -3, 0, 4),
		Size = UDim2.fromOffset(3, 24),
	}, heading)
	accentBar:SetAttribute("AccentRole", "Fill")
	corner(accentBar, 2)

	return section
end

function Components.section(parent, title, subtitle, accent)
	return makeSection(parent, title, subtitle, accent)
end

function Components.toggle(parent, title, description, initialValue, onChanged, accent)
	local row = controlRow(parent, 48)
	local titleLabel = label(row, title, 12, COLORS.Text, Enum.Font.GothamMedium)
	titleLabel.Position = UDim2.fromOffset(0, 3)
	titleLabel.Size = UDim2.new(1, -74, 0, 17)

	local descriptionLabel = label(row, description, 10, COLORS.Muted)
	descriptionLabel.Position = UDim2.fromOffset(0, 22)
	descriptionLabel.Size = UDim2.new(1, -74, 0, 15)

	local switch = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = initialValue and accent or COLORS.Track,
		Position = UDim2.new(1, -48, 0.5, -12),
		Size = UDim2.fromOffset(42, 24),
		Text = "",
	}, row)
	switch:SetAttribute("AccentRole", initialValue and "Fill" or nil)
	corner(switch, 12)

	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = COLORS.Text,
		Position = initialValue and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
	}, switch)
	corner(knob, 8)

	local value = initialValue
	local refreshSwitch, switchEnabled = attachButtonFeedback(switch, function()
		return value and currentAccent or COLORS.Track
	end)
	local function setValue(nextValue)
		assert(type(nextValue) == "boolean", "Toggle value must be a boolean.")
		value = nextValue
		switch:SetAttribute("AccentRole", value and "Fill" or nil)
		local knobPosition = value and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 4, 0.5, 0)
		if Components.MotionEnabled then
			TweenService:Create(knob, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {
				Position = knobPosition,
			}):Play()
		else
			knob.Position = knobPosition
		end
		refreshSwitch()
	end
	componentSetters[row] = setValue
	switch.Activated:Connect(function()
		if not switchEnabled() then
			return
		end
		setValue(not value)
		onChanged(value)
	end)

	return row
end

function Components.slider(parent, title, minimum, maximum, initialValue, onChanged, formatter, accent)
	local row = controlRow(parent, 54)
	local titleLabel = label(row, title, 12, COLORS.Text, Enum.Font.GothamMedium)
	titleLabel.Position = UDim2.fromOffset(0, 1)
	titleLabel.Size = UDim2.new(1, -70, 0, 18)

	local valueLabel = label(row, "", 11, accent, Enum.Font.GothamMedium)
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.Position = UDim2.new(1, -68, 0, 1)
	valueLabel.Size = UDim2.fromOffset(68, 18)
	valueLabel:SetAttribute("AccentRole", "Text")

	local track = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = COLORS.Track,
		Position = UDim2.fromOffset(0, 31),
		Size = UDim2.new(1, 0, 0, 5),
		Text = "",
	}, row)
	corner(track, 3)
	local _, trackEnabled = attachButtonFeedback(track, function()
		return COLORS.Track
	end)

	local fill = make("Frame", {
		BackgroundColor3 = accent,
		Size = UDim2.new(0, 0, 1, 0),
	}, track)
	fill:SetAttribute("AccentRole", "Fill")
	corner(fill, 3)

	local thumb = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(247, 249, 255),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
	}, track)
	corner(thumb, 6)

	local value = math.clamp(initialValue, minimum, maximum)
	local dragging = false
	local dragType

	local function renderValue(nextValue, notify)
		value = math.clamp(nextValue, minimum, maximum)
		local fraction = (value - minimum) / (maximum - minimum)
		fill.Size = UDim2.new(fraction, 0, 1, 0)
		thumb.Position = UDim2.new(fraction, 0, 0.5, 0)
		valueLabel.Text = formatter and formatter(value) or tostring(math.floor(value + 0.5))
		if notify then
			onChanged(value)
		end
	end

	local function updateFromX(x)
		local width = track.AbsoluteSize.X
		if width <= 0 then
			return
		end
		local fraction = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
		renderValue(minimum + ((maximum - minimum) * fraction), true)
	end

	track.InputBegan:Connect(function(input)
		if trackEnabled() and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = true
			dragType = input.UserInputType
			updateFromX(input.Position.X)
		end
	end)

	local changedConnection = UserInputService.InputChanged:Connect(function(input)
		if dragging and trackEnabled() and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			updateFromX(input.Position.X)
		end
	end)
	local endedConnection = UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == dragType or input.UserInputType == Enum.UserInputType.MouseButton1) then
			dragging = false
			dragType = nil
		end
	end)
	componentStateHooks[row] = function(enabled)
		if not enabled then
			dragging = false
			dragType = nil
		end
	end
	row.Destroying:Connect(function()
		changedConnection:Disconnect()
		endedConnection:Disconnect()
	end)

	renderValue(value, false)
	componentSetters[row] = function(nextValue)
		assert(type(nextValue) == "number", "Slider value must be a number.")
		renderValue(nextValue, false)
	end
	return row
end

function Components.dropdown(parent, title, options, initialValue, onChanged, accent)
	local row = controlRow(parent, 54)
	row:SetAttribute("ComponentKind", "Dropdown")
	local titleLabel = label(row, title, 12, COLORS.Text, Enum.Font.GothamMedium)
	titleLabel.Name = "ControlTitle"
	titleLabel.Position = UDim2.fromOffset(0, 12)
	titleLabel.Size = UDim2.new(1, -176, 0, 20)

	local selector = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = COLORS.Raised,
		Name = "Selector",
		Position = UDim2.new(1, -164, 0, 7),
		Size = UDim2.fromOffset(164, 34),
		Text = "",
	}, row)
	local _, selectorEnabled = attachButtonFeedback(selector, function()
		return COLORS.Raised
	end)
	corner(selector, 7)
	make("UIStroke", {
		Color = Color3.fromRGB(63, 70, 84),
		Transparency = 0.2,
		Thickness = 1,
	}, selector)

	local selectedLabel = label(selector, initialValue, 11, COLORS.Text)
	selectedLabel.Position = UDim2.fromOffset(10, 0)
	selectedLabel.Size = UDim2.new(1, -34, 1, 0)
	local arrow = label(selector, "v", 11, accent, Enum.Font.GothamBold)
	arrow.Position = UDim2.new(1, -25, 0, 0)
	arrow.Size = UDim2.fromOffset(18, 34)
	arrow.TextXAlignment = Enum.TextXAlignment.Center
	arrow:SetAttribute("AccentRole", "Text")

	local popup = make("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = COLORS.Raised,
		BackgroundTransparency = 0,
		Name = "Options",
		Position = UDim2.new(1, -164, 0, 44),
		Size = UDim2.fromOffset(164, 0),
		Visible = false,
		ZIndex = 5,
	}, row)
	corner(popup, 7)
	make("UIStroke", {
		Color = Color3.fromRGB(63, 70, 84),
		Thickness = 1,
	}, popup)
	make("UIPadding", {
		PaddingBottom = UDim.new(0, 4),
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 4),
		PaddingTop = UDim.new(0, 4),
	}, popup)
	make("UIListLayout", {
		Padding = UDim.new(0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, popup)

	local expanded = false
	local optionRefreshers = {}
	local optionButtons = {}
	local function setSelected(value, notify)
		assert(table.find(options, value) ~= nil, "Dropdown value is not an available option.")
		selectedLabel.Text = value
		for _, optionButton in ipairs(optionButtons) do
			local selected = optionButton.Text == value
			optionButton.TextColor3 = selected and currentAccent or COLORS.Text
			optionButton:SetAttribute("AccentRole", selected and "Text" or nil)
		end
		for _, refreshOption in ipairs(optionRefreshers) do
			refreshOption()
		end
		expanded = false
		popup.Visible = false
		arrow.Text = "v"
		if notify then
			onChanged(value)
		end
	end
	componentStateHooks[row] = function(enabled)
		if not enabled then
			expanded = false
			popup.Visible = false
			arrow.Text = "v"
		end
	end
	selector.Activated:Connect(function()
		if not selectorEnabled() then
			return
		end
		expanded = not expanded
		popup.Visible = expanded
		arrow.Text = expanded and "^" or "v"
	end)

	for index, option in ipairs(options) do
		local optionButton = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = COLORS.Raised,
			LayoutOrder = index,
			Size = UDim2.new(1, 0, 0, 27),
			Text = option,
			TextColor3 = option == initialValue and accent or COLORS.Text,
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 6,
		}, popup)
		optionButton:SetAttribute("AccentRole", option == initialValue and "Text" or nil)
		corner(optionButton, 5)
		local refreshOption, optionEnabled = attachButtonFeedback(optionButton, function()
			return optionButton.Text == selectedLabel.Text and COLORS.Track or COLORS.Raised
		end)
		table.insert(optionRefreshers, refreshOption)
		table.insert(optionButtons, optionButton)
		make("UIPadding", {
			PaddingLeft = UDim.new(0, 8),
		}, optionButton)

		optionButton.Activated:Connect(function()
			if not optionEnabled() then
				return
			end
			setSelected(option, true)
		end)
	end

	componentSetters[row] = function(value)
		setSelected(value, false)
	end
	return row
end

function Components.keybind(parent, title, initialKey, onChanged, captureState, accent)
	local row = controlRow(parent, 44)
	row:SetAttribute("ComponentKind", "Keybind")
	local titleLabel = label(row, title, 12, COLORS.Text, Enum.Font.GothamMedium)
	titleLabel.Name = "ControlTitle"
	titleLabel.Position = UDim2.fromOffset(0, 8)
	titleLabel.Size = UDim2.new(1, -150, 0, 24)

	local keyButton = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = COLORS.Raised,
		Name = "KeyButton",
		Position = UDim2.new(1, -140, 0, 4),
		Size = UDim2.fromOffset(140, 34),
		Text = initialKey.Name,
		TextColor3 = accent,
		Font = Enum.Font.GothamSemibold,
		TextSize = 11,
	}, row)
	keyButton:SetAttribute("AccentRole", "Text")
	local refreshKeyButton, keyButtonEnabled = attachButtonFeedback(keyButton, function()
		return captureState.Active and COLORS.Track or COLORS.Raised
	end)
	corner(keyButton, 7)
	local stroke = make("UIStroke", {
		Color = accent,
		Transparency = 0.55,
		Thickness = 1,
	}, keyButton)
	stroke:SetAttribute("AccentRole", "Stroke")

	local captureConnection
	keyButton.Activated:Connect(function()
		if not keyButtonEnabled() then
			return
		end
		if captureConnection then
			captureConnection:Disconnect()
		end
		captureState.Active = true
		keyButton.Text = "Press a key..."
		refreshKeyButton()
		captureConnection = UserInputService.InputBegan:Connect(function(input)
			if not keyButtonEnabled() then
				captureState.Active = false
				captureConnection:Disconnect()
				captureConnection = nil
				refreshKeyButton()
				return
			end
			if UserInputService:GetFocusedTextBox() or input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			if input.KeyCode == Enum.KeyCode.Escape then
				keyButton.Text = initialKey.Name
			else
				initialKey = input.KeyCode
				keyButton.Text = initialKey.Name
				onChanged(initialKey)
			end
			captureState.Active = false
			captureConnection:Disconnect()
			captureConnection = nil
			refreshKeyButton()
		end)
	end)
	row.Destroying:Connect(function()
		if captureConnection then
			captureConnection:Disconnect()
		end
		captureState.Active = false
	end)
	componentStateHooks[row] = function(enabled)
		if not enabled and captureConnection then
			captureConnection:Disconnect()
			captureConnection = nil
			captureState.Active = false
			keyButton.Text = initialKey.Name
			refreshKeyButton()
		end
	end
	componentSetters[row] = function(value)
		assert(typeof(value) == "EnumItem" and value.EnumType == Enum.KeyCode, "Keybind value must be an Enum.KeyCode.")
		if captureConnection then
			captureConnection:Disconnect()
			captureConnection = nil
		end
		captureState.Active = false
		initialKey = value
		keyButton.Text = value.Name
		refreshKeyButton()
	end

	return row
end

function Components.button(parent, title, description, buttonText, onActivated, accent)
	local row = controlRow(parent, 48)
	row:SetAttribute("ComponentKind", "Button")
	local titleLabel = label(row, title, 12, COLORS.Text, Enum.Font.GothamMedium)
	titleLabel.Name = "ControlTitle"
	titleLabel.Position = UDim2.fromOffset(0, 3)
	titleLabel.Size = UDim2.new(1, -130, 0, 18)

	local descriptionLabel = label(row, description, 10, COLORS.Muted)
	descriptionLabel.Name = "ControlDescription"
	descriptionLabel.Position = UDim2.fromOffset(0, 23)
	descriptionLabel.Size = UDim2.new(1, -130, 0, 15)

	local button = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = accent,
		Name = "ActionButton",
		Position = UDim2.new(1, -116, 0.5, -16),
		Size = UDim2.fromOffset(116, 32),
		Text = buttonText,
		TextColor3 = Color3.fromRGB(17, 21, 28),
		Font = Enum.Font.GothamSemibold,
		TextSize = 11,
	}, row)
	button:SetAttribute("AccentRole", "Fill")
	local _, buttonEnabled = attachButtonFeedback(button, function()
		return currentAccent
	end)
	corner(button, 7)
	button.Activated:Connect(function()
		if buttonEnabled() then
			onActivated()
		end
	end)

	return row
end

function Components.setEnabled(root, enabled)
	local rootHook = componentStateHooks[root]
	if rootHook then
		rootHook(enabled)
	end
	if root:IsA("GuiButton") then
		local setter = buttonSetters[root]
		if setter then
			setter(enabled)
		end
	end
	for _, descendant in ipairs(root:GetDescendants()) do
		local hook = componentStateHooks[descendant]
		if hook then
			hook(enabled)
		end
		local setter = buttonSetters[descendant]
		if setter then
			setter(enabled)
		end
	end
end

function Components.setValue(row, value)
	local setter = componentSetters[row]
	assert(setter, "This UI row does not support programmatic value updates.")
	setter(value)
end

function Components.setCompactLayout(root, compact)
	for _, row in ipairs(root:GetDescendants()) do
		local kind = row:GetAttribute("ComponentKind")
		if kind == "Dropdown" then
			local title = row:FindFirstChild("ControlTitle")
			local selector = row:FindFirstChild("Selector")
			local popup = row:FindFirstChild("Options")
			if compact then
				row.Size = UDim2.new(1, 0, 0, 78)
				title.Position = UDim2.fromOffset(0, 0)
				title.Size = UDim2.new(1, 0, 0, 20)
				selector.Position = UDim2.fromOffset(0, 25)
				selector.Size = UDim2.new(1, 0, 0, 34)
				popup.Position = UDim2.new(0, 0, 0, 62)
				popup.Size = UDim2.new(1, 0, 0, 0)
			else
				row.Size = UDim2.new(1, 0, 0, 54)
				title.Position = UDim2.fromOffset(0, 12)
				title.Size = UDim2.new(1, -176, 0, 20)
				selector.Position = UDim2.new(1, -164, 0, 7)
				selector.Size = UDim2.fromOffset(164, 34)
				popup.Position = UDim2.new(1, -164, 0, 44)
				popup.Size = UDim2.fromOffset(164, 0)
			end
		elseif kind == "Keybind" then
			local title = row:FindFirstChild("ControlTitle")
			local keyButton = row:FindFirstChild("KeyButton")
			if compact then
				row.Size = UDim2.new(1, 0, 0, 64)
				title.Position = UDim2.fromOffset(0, 0)
				title.Size = UDim2.new(1, 0, 0, 20)
				keyButton.Position = UDim2.fromOffset(0, 25)
				keyButton.Size = UDim2.new(1, 0, 0, 34)
			else
				row.Size = UDim2.new(1, 0, 0, 44)
				title.Position = UDim2.fromOffset(0, 8)
				title.Size = UDim2.new(1, -150, 0, 24)
				keyButton.Position = UDim2.new(1, -140, 0, 4)
				keyButton.Size = UDim2.fromOffset(140, 34)
			end
		elseif kind == "Button" then
			local title = row:FindFirstChild("ControlTitle")
			local description = row:FindFirstChild("ControlDescription")
			local button = row:FindFirstChild("ActionButton")
			if compact then
				title.Size = UDim2.new(1, -106, 0, 18)
				description.Size = UDim2.new(1, -106, 0, 15)
				button.Position = UDim2.new(1, -96, 0.5, -16)
				button.Size = UDim2.fromOffset(96, 32)
			else
				title.Size = UDim2.new(1, -130, 0, 18)
				description.Size = UDim2.new(1, -130, 0, 15)
				button.Position = UDim2.new(1, -116, 0.5, -16)
				button.Size = UDim2.fromOffset(116, 32)
			end
		end
	end
end

function Components.applyAccent(root, accent)
	currentAccent = accent
	for _, descendant in ipairs(root:GetDescendants()) do
		local role = descendant:GetAttribute("AccentRole")
		if role == "Fill" and descendant:IsA("GuiObject") then
			descendant.BackgroundColor3 = accent
		elseif role == "Text" and (descendant:IsA("TextLabel") or descendant:IsA("TextButton")) then
			descendant.TextColor3 = accent
		elseif role == "Stroke" and descendant:IsA("UIStroke") then
			descendant.Color = accent
		end
		local refresh = buttonRefreshers[descendant]
		if refresh then
			refresh()
		end
	end
end

function Components.applySurfaceTransparency(root, transparency)
	for _, descendant in ipairs(root:GetDescendants()) do
		if descendant:GetAttribute("SurfaceRole") and descendant:IsA("GuiObject") then
			descendant.BackgroundTransparency = transparency
		end
	end
end

return Components
