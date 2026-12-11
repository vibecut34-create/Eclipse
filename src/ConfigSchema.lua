local function boolean()
	return function(value)
		return type(value) == "boolean"
	end
end

local function number(minimum, maximum)
	return function(value)
		return type(value) == "number"
			and value == value
			and value > -math.huge
			and value < math.huge
			and value >= minimum
			and value <= maximum
	end
end

local function choice(...)
	local options = {}
	for _, value in ipairs({ ... }) do
		options[value] = true
	end
	return function(value)
		return type(value) == "string" and options[value] == true
	end
end

local fields = {
	AimAssistance = {
		Enabled = boolean(),
		Sensitivity = number(0.05, 1),
		Fov = number(50, 400),
		TargetSelection = choice("Center", "Nearest"),
		TeamCheck = boolean(),
		TargetPart = choice("Head", "HumanoidRootPart"),
		MaxTargetDistance = number(50, 1500),
		ShowFovCircle = boolean(),
		FovCircleColor = choice("Cyan", "Violet", "Amber"),
	},
	PlayerInfo = {
		Enabled = boolean(),
		Visible = boolean(),
		ShowNames = boolean(),
		ShowDistance = boolean(),
		ShowTeam = boolean(),
		ShowHealth = boolean(),
		MaxDistance = number(30, 500),
		Accent = choice("Cyan", "Violet", "Amber"),
	},
	Movement = {
		Enabled = boolean(),
		SprintEnabled = boolean(),
		SprintKey = choice("LeftShift", "RightShift", "LeftControl", "RightControl", "R"),
		SprintPreset = choice("Balanced", "Agile", "Heavy"),
		SprintFov = number(65, 100),
	},
	Visuals = {
		Enabled = boolean(),
		CrosshairEnabled = boolean(),
		CrosshairSize = number(3, 20),
		CrosshairGap = number(2, 24),
		CrosshairThickness = number(1, 4),
		CrosshairColor = choice("Cyan", "Violet", "Amber"),
		CenterDot = boolean(),
		CameraEffectsEnabled = boolean(),
		CameraEffectStrength = number(0, 1),
		CameraEffectColor = choice("Cyan", "Violet", "Amber"),
		UiScale = number(0.85, 1.15),
	},
	Miscellaneous = {
		Enabled = boolean(),
	},
}

local migrationDefaults = {
	AimAssistance = {
		TargetPart = "Head",
		MaxTargetDistance = 500,
		ShowFovCircle = true,
		FovCircleColor = "Cyan",
	},
	Visuals = {
		CrosshairGap = 5,
		CrosshairThickness = 2,
		CenterDot = false,
		CameraEffectStrength = 0.5,
		CameraEffectColor = "Cyan",
	},
}

local ConfigSchema = {}

function ConfigSchema.Validate(config)
	if type(config) ~= "table" then
		return nil, "Configuration must be a table."
	end

	local sanitized = {}
	for moduleName, values in pairs(config) do
		local moduleFields = fields[moduleName]
		if not moduleFields then
			return nil, "Unknown configuration module: " .. tostring(moduleName)
		end
		if type(values) ~= "table" then
			return nil, "Settings for " .. moduleName .. " must be a table."
		end

		local sanitizedValues = {}
		for settingName, value in pairs(values) do
			local validate = moduleFields[settingName]
			if not validate then
				return nil, "Unknown setting " .. tostring(settingName) .. " for " .. moduleName .. "."
			end
			if not validate(value) then
				return nil, "Invalid value for " .. moduleName .. "." .. settingName .. "."
			end
			sanitizedValues[settingName] = value
		end
		sanitized[moduleName] = sanitizedValues
	end

	for moduleName, moduleFields in pairs(fields) do
		local sanitizedValues = sanitized[moduleName]
		if not sanitizedValues then
			return nil, "Missing configuration module: " .. moduleName
		end
		for settingName in pairs(moduleFields) do
			if sanitizedValues[settingName] == nil then
				local defaultValue = migrationDefaults[moduleName] and migrationDefaults[moduleName][settingName]
				if defaultValue == nil then
					return nil, "Missing setting " .. moduleName .. "." .. settingName .. "."
				end
				sanitizedValues[settingName] = defaultValue
			end
		end
	end

	return sanitized
end

return ConfigSchema
