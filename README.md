# Eclipse Studio Menu

A modular Lua interface for a Roblox experience you own. It uses native
Roblox GUI objects and supported Studio client/server APIs. It does not use
executor APIs, automate firing, or target players as aim-assist targets.

## Single-source edition

For the combined version, use only [`src/EclipseStudioMenu.lua`](src/EclipseStudioMenu.lua).
It contains the UI, client features, server authorization, and configuration
validation in one source file. Roblox still requires two running contexts, so
paste the **same file** into two ordinary `Script` objects (not LocalScripts):

```text
ServerScriptService
└─ EclipseStudioMenuServer (Script; RunContext = Server)

StarterPlayer
└─ StarterPlayerScripts
   └─ EclipseStudioMenuClient (Script; RunContext = Client)
```

Set each `RunContext` in Studio's Properties panel before Play. The server
copy creates the remotes and handles sprint/DataStore requests; the client
copy builds the menu and handles input/camera UI. A single executing Script
cannot do both jobs because Roblox separates client input/camera from
server-authoritative gameplay and DataStores. This edition needs no other
ModuleScripts and no `LocalScript` class. Do not run this edition together
with the modular scripts below, or the UI/remotes will be duplicated.

## Project layout

```text
src/
  EclipseStudioMenu.lua             One-source edition (install twice with RunContext)
  MenuController.client.lua       LocalScript: tabs, menu controls, module wiring
  MenuComponents.lua               ModuleScript: reusable controls and value sync
  ModuleManager.lua                ModuleScript: lifecycle and config coordination
  Palette.lua                      ModuleScript: shared feature colors
  ConfigSchema.lua                 ModuleScript: allowlisted config validation
  Modules/
    AimAssistance.lua              NPC-only training camera assist
    PlayerInfo.lua                 Visible same-team roster panel
    Movement.lua                   Client sprint input and camera feedback
    Visuals.lua                    Local crosshair, color effect, and UI scale
    Miscellaneous.lua              Validated configuration save/load
  server/
    EclipseAuthority.server.lua    Server-owned sprint and DataStore endpoints
```

## Install in Roblox Studio

Copy the source contents into this exact Explorer hierarchy. Each source file
becomes one Roblox script object with the matching name:

```text
StarterPlayer
└─ StarterPlayerScripts
   └─ EclipseMenu (Folder)
      ├─ MenuController (LocalScript)       <- MenuController.client.lua
      ├─ MenuComponents (ModuleScript)      <- MenuComponents.lua
      ├─ ModuleManager (ModuleScript)       <- ModuleManager.lua
      ├─ Palette (ModuleScript)              <- Palette.lua
      └─ Modules (Folder)
         ├─ AimAssistance (ModuleScript)
         ├─ PlayerInfo (ModuleScript)
         ├─ Movement (ModuleScript)
         ├─ Visuals (ModuleScript)
         └─ Miscellaneous (ModuleScript)

ReplicatedStorage
└─ EclipseStudioShared (Folder)
   └─ ConfigSchema (ModuleScript)            <- ConfigSchema.lua

ServerScriptService
└─ EclipseAuthority (Script)                 <- server/EclipseAuthority.server.lua
```

The server script creates the `EclipseStudioRemotes` folder and its sprint
and configuration remotes. Do not create client-owned remotes or move the
authority script into a LocalScript. The menu opens/closes with **F4**; on
touch devices use the horizontal, scrollable tabs and on-screen reopen button.
Aim, teammate information, movement, and visuals are presented together on
the single scrollable **Features** tab.

## Module behavior and setup

- **Aim Assist:** Enable only for your own NPC training targets. Tag each NPC
  `Model` with `EclipseTrainingTarget` using Studio's Tag Editor; targets need
  a `Humanoid` and a `Head` or `HumanoidRootPart`. Player character models are
  excluded. Sensitivity, pixel FOV, target priority, target body part,
  maximum target distance, `TeamId` checking, and FOV guide visibility/color
  are configurable. This only adjusts the local camera; it does not fire or
  send input.
- **Team Info:** The panel lists living players who share the local player's
  Roblox `Team`, are within the configured distance, and are not occluded.
  It can show display name, distance, team name, and health. It is not an
  enemy overlay or through-wall ESP.
- **Movement:** Sprint starts disabled. Enable it in the menu and grant
  permission only from your own server code by setting the player's
  `CanSprint` attribute to `true`. The server validates the preset, captures
  the server's base `WalkSpeed`, restores it when no other server system has
  changed it, and caps the sprint speed. It preserves any external server
  speed change made during sprint. The client cannot grant itself permission
  or submit an arbitrary speed. Camera FOV is a local visual response to the
  server's `EclipseSprinting` attribute.
- **Visuals:** Crosshair size, color, gap, thickness, and center dot are
  configurable. The local `ColorCorrectionEffect` has adjustable strength and
  tint. UI scale also resizes the main menu for the current viewport.
- **Miscellaneous:** The master switch enables/disables the four feature
  modules. Configuration save/load uses a server-validated allowlist and
  Roblox DataStore, keyed to the current player's user ID. Only feature-module
  settings are persisted; the menu key and appearance preferences are session
  local. Older saved profiles receive defaults for the newly added aim and
  visual settings when loaded.

For a Studio-only sprint test, a temporary Script in `ServerScriptService`
can grant permission to test clients:

```lua
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local function allowStudioSprint(player)
	if RunService:IsStudio() then
		player:SetAttribute("CanSprint", true)
	end
end

Players.PlayerAdded:Connect(allowStudioSprint)
for _, player in ipairs(Players:GetPlayers()) do
	allowStudioSprint(player)
end
```

Remove this helper after testing. In a published experience, set `CanSprint`
only from your own server-side permission or gameplay rules.

To use DataStore in a published experience, enable Studio API access under
**Game Settings > Security** when testing in Studio. DataStore calls can fail
when API access is disabled or the place is not configured for access; errors
are returned to the menu and logged by the server rather than silently ignored.

The teammate roster uses Roblox `Team` membership. The optional target-team
check uses a `TeamId` attribute on both the local `Player` and tagged NPC
models. Set those attributes from your own trusted server/game setup if you
want that check to distinguish teams.

## Test checklist

1. In Studio, run **Play** and verify F4, the close/reopen buttons, dragging,
   and all five tabs.
2. Use **Device Emulator** with desktop, tablet, and phone viewports. Check the
   horizontally scrollable tab strip, vertical page scrolling, teammate panel
   placement, and UI-scale limits.
3. On the **Features** tab, add a tagged training NPC. Try Aim Assist with
   each selection, body part, FOV guide, range, sensitivity, and team-check
   setting. Confirm player characters are never selected.
4. Configure two test players on the same Roblox `Team` and verify the roster
   only shows unobstructed teammates; exercise its display toggles, distance,
   health, and colors.
5. Grant `CanSprint` from server-owned code in a test place. Verify each
   preset, key, enable/disable, server speed restoration, and camera FOV.
   Without permission, sprint must not start.
6. On the same **Features** tab, check crosshair size/color/gap/thickness/dot,
   camera effect strength/tint, and UI scale. Save and load a configuration
   with DataStore access enabled; then test the visible error path with access
   disabled.

**Verification status:** the source tree, module paths, config allowlist,
remote ownership, and archive integrity are checked statically in this
environment. Roblox Studio is not available here, so no in-Studio runtime or
Device Emulator test is claimed. Run the checklist above in your own place.

## Original source review

The original `hacks.lua` text files were reviewed and removed as requested:

- `dwadaw.txt` automated mouse clicks when the cursor was over an opposing
  player and explicitly referenced Entrenched.
- `dwhaudaw.txt` was an executor-dependent aimbot/triggerbot using
  executor APIs and camera/input manipulation.
- `dwadwada.txt` implemented player/item ESP, radar, skeletons, highlights,
  and related tracking.

Those features are not appropriate for reuse in a live third-party Roblox
experience. No exploit functionality or unauthorized multiplayer
modifications are included in this project.
