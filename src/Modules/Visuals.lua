local Lighting = game:GetService("Lighting")
local Palette = require(script.Parent.Parent:WaitForChild("Palette"))

local Visuals = {}
Visuals.__index = Visuals

local function make(className, properties, parent)
	local instance = Instance.new(className)
	for property, value in pairs(properties) do
		instance[property] = value
	end
	instance.Parent = parent
	return instance
end

local function validate(settings)
	for _, key in ipairs({ "Enabled", "CrosshairEnabled", "CenterDot", "CameraEffectsEnabled" }) do
		assert(type(settings[key]) == "boolean", "Visuals." .. key .. " must be a boolean.")
	end
	assert(type(settings.CrosshairSize) == "number" and settings.CrosshairSize == settings.CrosshairSize and settings.CrosshairSize >= 3 and settings.CrosshairSize <= 20, "Visuals.CrosshairSize is out of range.")
	assert(type(settings.CrosshairGap) == "number" and settings.CrosshairGap == settings.CrosshairGap and settings.CrosshairGap >= 2 and settings.CrosshairGap <= 24, "Visuals.CrosshairGap is out of range.")
	assert(type(settings.CrosshairThickness) == "number" and settings.CrosshairThickness == settings.CrosshairThickness and settings.CrosshairThickness >= 1 and settings.CrosshairThickness <= 4, "Visuals.CrosshairThickness is out of range.")
	assert(Palette[settings.CrosshairColor] ~= nil, "Visuals.CrosshairColor is invalid.")
	assert(type(settings.CameraEffectStrength) == "number" and settings.CameraEffectStrength == settings.CameraEffectStrength and settings.CameraEffectStrength >= 0 and settings.CameraEffectStrength <= 1, "Visuals.CameraEffectStrength is out of range.")
	assert(Palette[settings.CameraEffectColor] ~= nil, "Visuals.CameraEffectColor is invalid.")
	assert(type(settings.UiScale) == "number" and settings.UiScale == settings.UiScale and settings.UiScale >= 0.85 and settings.UiScale <= 1.15, "Visuals.UiScale is out of range.")
end

function Visuals.new(context)
	return setmetatable({
		Context = context,
		Settings = {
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
		Lines = {},
		Dot = nil,
		Started = false,
	}, Visuals)
end

function Visuals:GetSettings()
	return table.clone(self.Settings)
end

function Visuals:_refresh()
	local settings = self.Settings
	local visible = settings.Enabled and settings.CrosshairEnabled
	local size = settings.CrosshairSize
	local gap = settings.CrosshairGap
	local thickness = settings.CrosshairThickness
	local color = Palette[settings.CrosshairColor]
	local placements = {
		Top = { -thickness / 2, -gap - size, thickness, size },
		Bottom = { -thickness / 2, gap, thickness, size },
		Left = { -gap - size, -thickness / 2, size, thickness },
		Right = { gap, -thickness / 2, size, thickness },
	}
	for name, values in pairs(placements) do
		local line = self.Lines[name]
		if line then
			line.Position = UDim2.fromOffset(values[1], values[2])
			line.Size = UDim2.fromOffset(values[3], values[4])
			line.BackgroundColor3 = color
			line.Visible = visible
		end
	end
	if self.Dot then
		local dotSize = math.clamp(thickness + 1, 2, 6)
		self.Dot.Size = UDim2.fromOffset(dotSize, dotSize)
		self.Dot.Position = UDim2.fromOffset(-dotSize / 2, -dotSize / 2)
		self.Dot.BackgroundColor3 = color
		self.Dot.Visible = visible and settings.CenterDot
	end
	if self.Effect then
		local strength = settings.CameraEffectStrength
		self.Effect.Enabled = settings.Enabled and settings.CameraEffectsEnabled and strength > 0
		self.Effect.Brightness = 0.015 * strength
		self.Effect.Contrast = 0.04 * strength
		self.Effect.Saturation = 0.05 * strength
		self.Effect.TintColor = Color3.new(1, 1, 1):Lerp(Palette[settings.CameraEffectColor], strength * 0.25)
	end
end

function Visuals:SetSettings(patch)
	local updated = table.clone(self.Settings)
	for key, value in pairs(patch) do
		assert(updated[key] ~= nil, "Unknown Visuals setting: " .. tostring(key))
		updated[key] = value
	end
	validate(updated)
	local scaleChanged = updated.UiScale ~= self.Settings.UiScale
	self.Settings = updated
	self:_refresh()
	if scaleChanged and self.Context.ApplyMenuScale then
		self.Context.ApplyMenuScale(updated.UiScale)
	end
end

function Visuals:Start()
	if self.Started then
		return
	end
	self.Started = true
	local gui = make("ScreenGui", {
		DisplayOrder = 14,
		IgnoreGuiInset = true,
		Name = "EclipseVisuals",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, self.Context.PlayerGui)
	local center = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
	}, gui)
	for _, name in ipairs({ "Top", "Bottom", "Left", "Right" }) do
		local line = make("Frame", {
			BackgroundColor3 = Palette[self.Settings.CrosshairColor],
			BorderSizePixel = 0,
			Visible = false,
		}, center)
		make("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}, line)
		self.Lines[name] = line
	end
	local dot = make("Frame", {
		BackgroundColor3 = Palette[self.Settings.CrosshairColor],
		BorderSizePixel = 0,
		Visible = false,
	}, center)
	make("UICorner", {
		CornerRadius = UDim.new(1, 0),
	}, dot)

	local effect = make("ColorCorrectionEffect", {
		Brightness = 0.015,
		Contrast = 0.04,
		Saturation = 0.05,
		TintColor = Color3.new(1, 1, 1),
		Enabled = false,
		Name = "EclipseCameraTone",
	}, Lighting)
	self.Gui = gui
	self.Center = center
	self.Dot = dot
	self.Effect = effect
	self:_refresh()
	if self.Context.ApplyMenuScale then
		self.Context.ApplyMenuScale(self.Settings.UiScale)
	end
end

function Visuals:Stop()
	if self.Gui then
		self.Gui:Destroy()
	end
	if self.Effect then
		self.Effect:Destroy()
	end
	table.clear(self.Lines)
	self.Gui = nil
	self.Center = nil
	self.Dot = nil
	self.Effect = nil
	self.Started = false
end

return Visuals
