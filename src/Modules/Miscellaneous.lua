local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Miscellaneous = {}
Miscellaneous.__index = Miscellaneous

function Miscellaneous.new(context, manager)
	return setmetatable({
		Context = context,
		Manager = manager,
		Settings = {
			Enabled = true,
		},
		ConfigRemote = nil,
		Started = false,
	}, Miscellaneous)
end

function Miscellaneous:GetSettings()
	return table.clone(self.Settings)
end

function Miscellaneous:SetSettings(patch)
	local updated = table.clone(self.Settings)
	for key, value in pairs(patch) do
		assert(key == "Enabled", "Unknown Miscellaneous setting: " .. tostring(key))
		assert(type(value) == "boolean", "Miscellaneous.Enabled must be a boolean.")
		updated[key] = value
	end
	self.Settings = updated
end

function Miscellaneous:Start()
	if self.Started then
		return
	end
	self.Started = true
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("EclipseStudioRemotes", 15)
		local remote = folder and folder:FindFirstChild("Configuration")
		if remote and remote:IsA("RemoteFunction") then
			self.ConfigRemote = remote
		else
			warn("Eclipse configuration service is unavailable. Install src/server/EclipseAuthority.server.lua.")
		end
	end)
end

function Miscellaneous:SaveConfiguration()
	if not self.Settings.Enabled then
		return false, "Module management is disabled."
	end
	if not self.ConfigRemote then
		return false, "Configuration service is not ready."
	end
	local requestOk, accepted, message = pcall(function()
		return self.ConfigRemote:InvokeServer("Save", self.Manager:Snapshot())
	end)
	if not requestOk then
		warn("Eclipse configuration save request failed: " .. tostring(accepted))
		return false, "Save failed: " .. tostring(accepted)
	end
	if not accepted then
		return false, tostring(message or "The server rejected the configuration.")
	end
	return true, tostring(message or "Configuration saved.")
end

function Miscellaneous:LoadConfiguration()
	if not self.Settings.Enabled then
		return false, "Module management is disabled."
	end
	if not self.ConfigRemote then
		return false, "Configuration service is not ready."
	end
	local requestOk, accepted, configuration = pcall(function()
		return self.ConfigRemote:InvokeServer("Load")
	end)
	if not requestOk then
		warn("Eclipse configuration load request failed: " .. tostring(accepted))
		return false, "Load failed: " .. tostring(accepted)
	end
	if not accepted then
		return false, tostring(configuration or "The server rejected the load request.")
	end
	local applied, reason = self.Manager:ApplySnapshot(configuration)
	if not applied then
		return false, tostring(reason)
	end
	return true, "Configuration loaded."
end

function Miscellaneous:Stop()
	self.ConfigRemote = nil
	self.Started = false
end

return Miscellaneous
