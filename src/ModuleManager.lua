local ConfigSchema = require(game:GetService("ReplicatedStorage")
	:WaitForChild("EclipseStudioShared")
	:WaitForChild("ConfigSchema"))
local modulesFolder = script.Parent:WaitForChild("Modules")

local constructors = {
	AimAssistance = require(modulesFolder:WaitForChild("AimAssistance")),
	PlayerInfo = require(modulesFolder:WaitForChild("PlayerInfo")),
	Movement = require(modulesFolder:WaitForChild("Movement")),
	Visuals = require(modulesFolder:WaitForChild("Visuals")),
	Miscellaneous = require(modulesFolder:WaitForChild("Miscellaneous")),
}

local moduleOrder = {
	"AimAssistance",
	"PlayerInfo",
	"Movement",
	"Visuals",
	"Miscellaneous",
}

local ModuleManager = {}
ModuleManager.__index = ModuleManager

function ModuleManager.new(context)
	local self = setmetatable({
		Context = context,
		Modules = {},
		Started = false,
	}, ModuleManager)
	context.ModuleManager = self

	for _, name in ipairs(moduleOrder) do
		self.Modules[name] = constructors[name].new(context, self)
	end
	return self
end

function ModuleManager:Start()
	if self.Started then
		return
	end
	self.Started = true
	for _, name in ipairs(moduleOrder) do
		self.Modules[name]:Start()
	end
end

function ModuleManager:Stop()
	if not self.Started then
		return
	end
	for index = #moduleOrder, 1, -1 do
		self.Modules[moduleOrder[index]]:Stop()
	end
	self.Started = false
end

function ModuleManager:GetModule(name)
	local module = self.Modules[name]
	assert(module, "Unknown feature module: " .. tostring(name))
	return module
end

function ModuleManager:SetSettings(name, settings)
	assert(type(settings) == "table", "Module settings must be a table.")
	return self:GetModule(name):SetSettings(settings)
end

function ModuleManager:SetEnabled(name, enabled)
	assert(type(enabled) == "boolean", "Module enabled state must be a boolean.")
	return self:SetSettings(name, { Enabled = enabled })
end

function ModuleManager:SetAllFeaturesEnabled(enabled)
	assert(type(enabled) == "boolean", "Feature module enabled state must be a boolean.")
	for _, name in ipairs({ "AimAssistance", "PlayerInfo", "Movement", "Visuals" }) do
		self:SetEnabled(name, enabled)
	end
end

function ModuleManager:Snapshot()
	local snapshot = {}
	for _, name in ipairs(moduleOrder) do
		snapshot[name] = self.Modules[name]:GetSettings()
	end
	return snapshot
end

function ModuleManager:ApplySnapshot(snapshot)
	local sanitized, reason = ConfigSchema.Validate(snapshot)
	if not sanitized then
		return false, reason
	end
	for _, name in ipairs(moduleOrder) do
		self:SetSettings(name, sanitized[name])
	end
	return true
end

return ModuleManager
