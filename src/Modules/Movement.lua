local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Movement = {}
Movement.__index = Movement

local allowedKeys = {
	LeftShift = true,
	RightShift = true,
	LeftControl = true,
	RightControl = true,
	R = true,
}

local allowedPresets = {
	Balanced = true,
	Agile = true,
	Heavy = true,
}

local function validate(settings)
	assert(type(settings.Enabled) == "boolean", "Movement.Enabled must be a boolean.")
	assert(type(settings.SprintEnabled) == "boolean", "Movement.SprintEnabled must be a boolean.")
	assert(allowedKeys[settings.SprintKey] == true, "Movement.SprintKey is invalid.")
	assert(allowedPresets[settings.SprintPreset] == true, "Movement.SprintPreset is invalid.")
	assert(type(settings.SprintFov) == "number" and settings.SprintFov >= 65 and settings.SprintFov <= 100, "Movement.SprintFov is out of range.")
end

function Movement.new(context)
	return setmetatable({
		Context = context,
		Settings = {
			Enabled = true,
			SprintEnabled = false,
			SprintKey = "LeftShift",
			SprintPreset = "Balanced",
			SprintFov = 78,
		},
		Started = false,
		Sprinting = false,
		Remote = nil,
	}, Movement)
end

function Movement:GetSettings()
	return table.clone(self.Settings)
end

function Movement:_setCameraFov(sprinting)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local targetFov = sprinting and self.Settings.SprintFov or self.BaseFov
	if not targetFov then
		return
	end
	local tween = TweenService:Create(camera, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {
		FieldOfView = targetFov,
	})
	tween:Play()
end

function Movement:_bindCamera(camera)
	if self.CameraFovConnection then
		self.CameraFovConnection:Disconnect()
		self.CameraFovConnection = nil
	end
	if not camera then
		return
	end
	self.BaseFov = camera.FieldOfView
	local sprinting = self.Context.Player:GetAttribute("EclipseSprinting") == true
	self.CameraFovConnection = camera:GetPropertyChangedSignal("FieldOfView"):Connect(function()
		if self.Context.Player:GetAttribute("EclipseSprinting") ~= true then
			self.BaseFov = camera.FieldOfView
		end
	end)
	if sprinting then
		self:_setCameraFov(true)
	end
end

function Movement:_sendSprint(enabled)
	if self.Remote then
		self.Remote:FireServer(enabled, self.Settings.SprintPreset)
	elseif not self.MissingRemoteWarned then
		self.MissingRemoteWarned = true
		warn("Eclipse Movement could not find RequestSprint. Install the server authority script from src/server.")
	end
end

function Movement:_setSprinting(enabled)
	if self.Sprinting == enabled then
		return
	end
	self.Sprinting = enabled
	self:_sendSprint(enabled)
end

function Movement:SetSettings(patch)
	local updated = table.clone(self.Settings)
	for key, value in pairs(patch) do
		assert(updated[key] ~= nil, "Unknown Movement setting: " .. tostring(key))
		updated[key] = value
	end
	validate(updated)

	local wasSprinting = self.Sprinting
	local presetChanged = updated.SprintPreset ~= self.Settings.SprintPreset
	local keyChanged = updated.SprintKey ~= self.Settings.SprintKey
	local fovChanged = updated.SprintFov ~= self.Settings.SprintFov
	self.Settings = updated
	if not updated.Enabled or not updated.SprintEnabled then
		self:_setSprinting(false)
	elseif keyChanged and wasSprinting then
		self:_setSprinting(false)
	elseif wasSprinting and presetChanged then
		self:_sendSprint(true)
	end
	if fovChanged and self.Context.Player:GetAttribute("EclipseSprinting") == true then
		self:_setCameraFov(true)
	end
end

function Movement:Start()
	if self.Started then
		return
	end
	self.Started = true
	local camera = Workspace.CurrentCamera
	self.BaseFov = camera and camera.FieldOfView or 70
	self:_bindCamera(camera)

	self.InputBeganConnection = UserInputService.InputBegan:Connect(function(input)
		if not self.Settings.Enabled
			or not self.Settings.SprintEnabled
			or self.Context.Player:GetAttribute("CanSprint") ~= true
			or UserInputService:GetFocusedTextBox()
		then
			return
		end
		if input.KeyCode == Enum.KeyCode[self.Settings.SprintKey] then
			self:_setSprinting(true)
		end
	end)
	self.InputEndedConnection = UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode[self.Settings.SprintKey] then
			self:_setSprinting(false)
		end
	end)
	self.AttributeConnection = self.Context.Player:GetAttributeChangedSignal("EclipseSprinting"):Connect(function()
		self:_setCameraFov(self.Context.Player:GetAttribute("EclipseSprinting") == true)
	end)
	self.CameraConnection = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		self:_bindCamera(Workspace.CurrentCamera)
	end)
	self:_setCameraFov(self.Context.Player:GetAttribute("EclipseSprinting") == true)

	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("EclipseStudioRemotes", 15)
		local remote = folder and folder:FindFirstChild("RequestSprint")
		if remote and remote:IsA("RemoteEvent") then
			self.Remote = remote
			if self.Sprinting and self.Settings.Enabled and self.Settings.SprintEnabled then
				self:_sendSprint(true)
			end
		else
			self.MissingRemoteWarned = true
			warn("Eclipse Movement server authority is unavailable. Install src/server/EclipseAuthority.server.lua.")
		end
	end)
end

function Movement:Stop()
	if self.InputBeganConnection then
		self.InputBeganConnection:Disconnect()
		self.InputBeganConnection = nil
	end
	if self.InputEndedConnection then
		self.InputEndedConnection:Disconnect()
		self.InputEndedConnection = nil
	end
	if self.AttributeConnection then
		self.AttributeConnection:Disconnect()
		self.AttributeConnection = nil
	end
	if self.CameraConnection then
		self.CameraConnection:Disconnect()
		self.CameraConnection = nil
	end
	if self.CameraFovConnection then
		self.CameraFovConnection:Disconnect()
		self.CameraFovConnection = nil
	end
	self:_setSprinting(false)
	self:_setCameraFov(false)
	self.Started = false
end

return Movement
