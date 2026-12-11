local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Palette = require(script.Parent.Parent:WaitForChild("Palette"))

local AimAssistance = {}
AimAssistance.__index = AimAssistance

local function make(className, properties, parent)
	local instance = Instance.new(className)
	for property, value in pairs(properties) do
		instance[property] = value
	end
	instance.Parent = parent
	return instance
end

local function validateSettings(settings)
	assert(type(settings.Enabled) == "boolean", "Aim.Enabled must be a boolean.")
	assert(type(settings.TeamCheck) == "boolean", "Aim.TeamCheck must be a boolean.")
	assert(type(settings.ShowFovCircle) == "boolean", "Aim.ShowFovCircle must be a boolean.")
	assert(type(settings.Sensitivity) == "number" and settings.Sensitivity == settings.Sensitivity and settings.Sensitivity >= 0.05 and settings.Sensitivity <= 1, "Aim.Sensitivity is out of range.")
	assert(type(settings.Fov) == "number" and settings.Fov == settings.Fov and settings.Fov >= 50 and settings.Fov <= 400, "Aim.Fov is out of range.")
	assert(type(settings.MaxTargetDistance) == "number" and settings.MaxTargetDistance == settings.MaxTargetDistance and settings.MaxTargetDistance >= 50 and settings.MaxTargetDistance <= 1500, "Aim.MaxTargetDistance is out of range.")
	assert(settings.TargetSelection == "Center" or settings.TargetSelection == "Nearest", "Aim.TargetSelection is invalid.")
	assert(settings.TargetPart == "Head" or settings.TargetPart == "HumanoidRootPart", "Aim.TargetPart is invalid.")
	assert(Palette[settings.FovCircleColor] ~= nil, "Aim.FovCircleColor is invalid.")
end

function AimAssistance.new(context)
	return setmetatable({
		Context = context,
		Settings = {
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
		Started = false,
	}, AimAssistance)
end

function AimAssistance:GetSettings()
	return table.clone(self.Settings)
end

function AimAssistance:_updateCircle()
	if not self.Circle then
		return
	end
	self.Circle.Size = UDim2.fromOffset(self.Settings.Fov * 2, self.Settings.Fov * 2)
	self.Circle.Visible = self.Settings.Enabled and self.Settings.ShowFovCircle
	if self.CircleStroke then
		self.CircleStroke.Color = Palette[self.Settings.FovCircleColor]
	end
end

function AimAssistance:SetSettings(patch)
	local updated = table.clone(self.Settings)
	for key, value in pairs(patch) do
		assert(updated[key] ~= nil, "Unknown AimAssistance setting: " .. tostring(key))
		updated[key] = value
	end
	validateSettings(updated)
	self.Settings = updated
	self:_updateCircle()
end

function AimAssistance:_getTargetPosition(model)
	local preferredPart = model:FindFirstChild(self.Settings.TargetPart)
	if preferredPart and preferredPart:IsA("BasePart") then
		return preferredPart.Position
	end
	local fallbackName = self.Settings.TargetPart == "Head" and "HumanoidRootPart" or "Head"
	local fallbackPart = model:FindFirstChild(fallbackName)
	if fallbackPart and fallbackPart:IsA("BasePart") then
		return fallbackPart.Position
	end
	return nil
end

function AimAssistance:_findTarget(camera)
	local center = camera.ViewportSize * 0.5
	local localTeam = self.Context.Player:GetAttribute("TeamId")
	local origin = camera.CFrame.Position
	local bestTarget
	local bestScore = math.huge
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = self.Context.Player.Character and { self.Context.Player.Character } or {}

	for _, model in ipairs(CollectionService:GetTagged("EclipseTrainingTarget")) do
		if model:IsA("Model") and not Players:GetPlayerFromCharacter(model) then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local targetPosition = self:_getTargetPosition(model)
			if humanoid and humanoid.Health > 0 and targetPosition then
				local targetTeam = model:GetAttribute("TeamId")
				local sameTeam = self.Settings.TeamCheck and localTeam ~= nil and targetTeam ~= nil and localTeam == targetTeam
				local worldDistance = (targetPosition - origin).Magnitude
				if not sameTeam and worldDistance <= self.Settings.MaxTargetDistance then
					local screenPoint, onScreen = camera:WorldToViewportPoint(targetPosition)
					local screenDistance = (Vector2.new(screenPoint.X, screenPoint.Y) - center).Magnitude
					if onScreen and screenPoint.Z > 0 and screenDistance <= self.Settings.Fov then
						local result = Workspace:Raycast(origin, targetPosition - origin, params)
						local visible = not result or result.Instance:IsDescendantOf(model)
						if visible then
							local score = self.Settings.TargetSelection == "Center"
								and screenDistance
								or worldDistance
							if score < bestScore then
								bestScore = score
								bestTarget = targetPosition
							end
						end
					end
				end
			end
		end
	end
	return bestTarget
end

function AimAssistance:_step(deltaTime)
	if not self.Settings.Enabled then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local targetPosition = self:_findTarget(camera)
	if not targetPosition then
		return
	end
	local desired = CFrame.lookAt(camera.CFrame.Position, targetPosition)
	local alpha = 1 - math.pow(1 - self.Settings.Sensitivity, deltaTime * 60)
	camera.CFrame = camera.CFrame:Lerp(desired, math.clamp(alpha, 0, 1))
end

function AimAssistance:Start()
	if self.Started then
		return
	end
	self.Started = true
	local gui = make("ScreenGui", {
		DisplayOrder = 12,
		IgnoreGuiInset = true,
		Name = "EclipseAimAssistFov",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, self.Context.PlayerGui)
	local circle = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(self.Settings.Fov * 2, self.Settings.Fov * 2),
		Visible = self.Settings.Enabled and self.Settings.ShowFovCircle,
	}, gui)
	make("UICorner", {
		CornerRadius = UDim.new(1, 0),
	}, circle)
	local circleStroke = make("UIStroke", {
		Color = Palette[self.Settings.FovCircleColor],
		Transparency = 0.35,
		Thickness = 1,
	}, circle)
	self.Gui = gui
	self.Circle = circle
	self.CircleStroke = circleStroke
	self.Connection = RunService.RenderStepped:Connect(function(deltaTime)
		self:_step(deltaTime)
	end)
	self:_updateCircle()
end

function AimAssistance:Stop()
	if self.Connection then
		self.Connection:Disconnect()
		self.Connection = nil
	end
	if self.Gui then
		self.Gui:Destroy()
		self.Gui = nil
		self.Circle = nil
	end
	self.CircleStroke = nil
	self.Started = false
end

return AimAssistance
