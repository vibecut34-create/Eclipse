local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ConfigSchema = require(ReplicatedStorage
	:WaitForChild("EclipseStudioShared")
	:WaitForChild("ConfigSchema"))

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

local sharedRemotes = ensureChild(ReplicatedStorage, "Folder", "EclipseStudioRemotes")
local sprintRemote = ensureChild(sharedRemotes, "RemoteEvent", "RequestSprint")
local configurationRemote = ensureChild(sharedRemotes, "RemoteFunction", "Configuration")
local profileStore = DataStoreService:GetDataStore("EclipseStudioProfiles_v1")

local sprintPresets = {
	Balanced = 1.35,
	Agile = 1.5,
	Heavy = 1.2,
}
local sprintStates = {}
local lastConfigurationRequest = {}

local function getSprintState(player)
	local state = sprintStates[player]
	if not state then
		state = {
			Sprinting = false,
			LastStart = 0,
			BaseSpeed = nil,
			SprintSpeed = nil,
			Humanoid = nil,
			DiedConnection = nil,
		}
		sprintStates[player] = state
	end
	return state
end

local function stopSprint(player)
	local state = sprintStates[player]
	if not state then
		return
	end
	if state.Sprinting and state.Humanoid and state.Humanoid.Parent and state.BaseSpeed and state.SprintSpeed then
		if math.abs(state.Humanoid.WalkSpeed - state.SprintSpeed) < 0.001 then
			state.Humanoid.WalkSpeed = state.BaseSpeed
		end
	end
	state.Sprinting = false
	state.BaseSpeed = nil
	state.SprintSpeed = nil
	state.Humanoid = nil
	player:SetAttribute("EclipseSprinting", false)
end

local function bindCharacter(player, character)
	stopSprint(player)
	local state = getSprintState(player)
	if state.DiedConnection then
		state.DiedConnection:Disconnect()
		state.DiedConnection = nil
	end
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		state.DiedConnection = humanoid.Died:Connect(function()
			stopSprint(player)
		end)
	end
end

local function bindPlayer(player)
	player:SetAttribute("EclipseSprinting", false)
	getSprintState(player)
	player.CharacterAdded:Connect(function(character)
		bindCharacter(player, character)
	end)
	player:GetAttributeChangedSignal("CanSprint"):Connect(function()
		if player:GetAttribute("CanSprint") ~= true then
			stopSprint(player)
		end
	end)
	if player.Character then
		task.spawn(bindCharacter, player, player.Character)
	end
end

for _, player in ipairs(Players:GetPlayers()) do
	bindPlayer(player)
end
Players.PlayerAdded:Connect(bindPlayer)
Players.PlayerRemoving:Connect(function(player)
	stopSprint(player)
	local state = sprintStates[player]
	if state and state.DiedConnection then
		state.DiedConnection:Disconnect()
	end
	sprintStates[player] = nil
	lastConfigurationRequest[player] = nil
end)

sprintRemote.OnServerEvent:Connect(function(player, requested, preset)
	if type(requested) ~= "boolean" then
		return
	end
	if not requested then
		stopSprint(player)
		return
	end
	if player:GetAttribute("CanSprint") ~= true then
		return
	end
	local multiplier = sprintPresets[preset]
	if not multiplier then
		return
	end
	local state = getSprintState(player)
	local now = os.clock()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	if state.Sprinting then
		if state.Humanoid ~= humanoid or not state.BaseSpeed or not state.SprintSpeed
			or math.abs(humanoid.WalkSpeed - state.SprintSpeed) >= 0.001
		then
			stopSprint(player)
			return
		end
		state.SprintSpeed = math.min(math.min(state.BaseSpeed, 22) * multiplier, 28)
		humanoid.WalkSpeed = state.SprintSpeed
		return
	end
	if now - state.LastStart < 0.2 then
		return
	end

	local baseSpeed = humanoid.WalkSpeed
	if baseSpeed ~= baseSpeed or baseSpeed <= 0 or baseSpeed == math.huge then
		return
	end
	state.LastStart = now
	state.Sprinting = true
	state.Humanoid = humanoid
	state.BaseSpeed = baseSpeed
	local allowedBaseSpeed = math.min(baseSpeed, 22)
	state.SprintSpeed = math.min(allowedBaseSpeed * multiplier, 28)
	humanoid.WalkSpeed = state.SprintSpeed
	player:SetAttribute("EclipseSprinting", true)
end)

configurationRemote.OnServerInvoke = function(player, action, payload)
	local now = os.clock()
	local lastRequest = lastConfigurationRequest[player] or 0
	if now - lastRequest < 0.75 then
		return false, "Please wait before saving or loading again."
	end
	lastConfigurationRequest[player] = now

	local key = "Player_" .. tostring(player.UserId)
	if action == "Save" then
		local sanitized, reason = ConfigSchema.Validate(payload)
		if not sanitized then
			return false, reason
		end
		local saved, saveError = pcall(function()
			profileStore:SetAsync(key, sanitized)
		end)
		if not saved then
			warn("Eclipse profile save failed for user " .. tostring(player.UserId) .. ": " .. tostring(saveError))
			return false, "Save failed. Check DataStore access and try again."
		end
		return true, "Configuration saved."
	elseif action == "Load" then
		local loaded, profile = pcall(function()
			return profileStore:GetAsync(key)
		end)
		if not loaded then
			warn("Eclipse profile load failed for user " .. tostring(player.UserId) .. ": " .. tostring(profile))
			return false, "Load failed. Check DataStore access and try again."
		end
		if type(profile) ~= "table" then
			return false, "No saved configuration was found."
		end
		local sanitized, reason = ConfigSchema.Validate(profile)
		if not sanitized then
			warn("Eclipse stored profile rejected for user " .. tostring(player.UserId) .. ": " .. tostring(reason))
			return false, "The saved configuration is invalid and was not loaded."
		end
		return true, sanitized
	end
	return false, "Unsupported configuration action."
end
