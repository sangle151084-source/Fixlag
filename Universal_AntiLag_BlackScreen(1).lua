--[[
    UNIVERSAL ANTI-LAG + BLACK SCREEN (CLIENT-SIDE)
    For Roblox Lua environments that permit LocalScript-style UI access.

    Notes:
    - Black Screen is a visual overlay. It does NOT stop Roblox's 3D renderer.
    - This script does not delete map objects, teleport, automate gameplay, or bypass AFK checks.
    - Graphics changes are recorded and restored to their original values where possible.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    warn("[AntiLag] LocalPlayer unavailable.")
    return
end

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local oldGui = PlayerGui:FindFirstChild("Universal_AntiLag_AFk_GUI")
if oldGui then
    oldGui:Destroy()
end

local state = {
    graphics = false,
    black = false,
    originals = {},
    lightingOriginals = {},
    connections = {},
}

local function remember(instance, property)
    if not instance or not instance.Parent then return end
    state.originals[instance] = state.originals[instance] or {}
    if state.originals[instance][property] == nil then
        local ok, value = pcall(function()
            return instance[property]
        end)
        if ok then
            state.originals[instance][property] = value
        end
    end
end

local function setProperty(instance, property, value)
    remember(instance, property)
    pcall(function()
        instance[property] = value
    end)
end

local function reduceEffect(instance)
    if not state.graphics or not instance then return end

    if instance:IsA("ParticleEmitter")
        or instance:IsA("Trail")
        or instance:IsA("Beam")
        or instance:IsA("Fire")
        or instance:IsA("Smoke")
        or instance:IsA("Sparkles") then
        setProperty(instance, "Enabled", false)

    elseif instance:IsA("PostEffect") then
        setProperty(instance, "Enabled", false)

    elseif instance:IsA("Atmosphere") then
        setProperty(instance, "Density", 0)
        setProperty(instance, "Haze", 0)
        setProperty(instance, "Glare", 0)

    elseif instance:IsA("BasePart") then
        -- Keep transparency and collision unchanged so gameplay/map visibility
        -- is not unintentionally broken.
        setProperty(instance, "CastShadow", false)
        setProperty(instance, "Material", Enum.Material.SmoothPlastic)

    elseif instance:IsA("Decal") or instance:IsA("Texture") then
        -- Do not hide decals/textures: some games use them for important UI-like
        -- world indicators.
    end
end

local function enableGraphics()
    if state.graphics then return end
    state.graphics = true

    state.lightingOriginals.GlobalShadows = Lighting.GlobalShadows
    Lighting.GlobalShadows = false

    for _, object in ipairs(Workspace:GetDescendants()) do
        reduceEffect(object)
    end

    for _, object in ipairs(Lighting:GetDescendants()) do
        reduceEffect(object)
    end

    if not state.connections.descendant then
        state.connections.descendant = Workspace.DescendantAdded:Connect(function(object)
            if state.graphics then
                task.defer(reduceEffect, object)
            end
        end)
    end
end

local function restoreGraphics()
    state.graphics = false

    if state.connections.descendant then
        state.connections.descendant:Disconnect()
        state.connections.descendant = nil
    end

    if state.lightingOriginals.GlobalShadows ~= nil then
        pcall(function()
            Lighting.GlobalShadows = state.lightingOriginals.GlobalShadows
        end)
        state.lightingOriginals.GlobalShadows = nil
    end

    for instance, properties in pairs(state.originals) do
        if instance and instance.Parent then
            for property, value in pairs(properties) do
                pcall(function()
                    instance[property] = value
                end)
            end
        end
    end

    table.clear(state.originals)
end

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "Universal_AntiLag_AFk_GUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.Parent = PlayerGui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromOffset(205, 206)
panel.Position = UDim2.new(0, 18, 0.38, 0)
panel.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
panel.BorderSizePixel = 0
panel.Parent = gui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(65, 72, 88)
stroke.Thickness = 1
stroke.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 32)
title.Position = UDim2.fromOffset(8, 4)
title.BackgroundTransparency = 1
title.Text = "ULTRA ANTI-LAG"
title.TextColor3 = Color3.fromRGB(240, 242, 248)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = panel

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, -16, 0, 18)
subtitle.Position = UDim2.fromOffset(8, 31)
subtitle.BackgroundTransparency = 1
subtitle.Text = "AFK / LOW GRAPHICS"
subtitle.TextColor3 = Color3.fromRGB(145, 153, 170)
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 10
subtitle.Parent = panel

local function makeButton(name, y, label)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.new(1, -20, 0, 31)
    button.Position = UDim2.fromOffset(10, y)
    button.BackgroundColor3 = Color3.fromRGB(48, 53, 65)
    button.BorderSizePixel = 0
    button.Text = label
    button.TextColor3 = Color3.fromRGB(245, 246, 250)
    button.Font = Enum.Font.GothamSemibold
    button.TextSize = 11
    button.AutoButtonColor = true
    button.Parent = panel

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = button
    return button
end

local graphicsButton = makeButton("GraphicsButton", 58, "ULTRA FIX: OFF")
local blackButton = makeButton("BlackButton", 96, "BLACK SCREEN: OFF")
local restoreButton = makeButton("RestoreButton", 134, "RESTORE GRAPHICS")
local closeButton = makeButton("CloseButton", 172, "CLOSE GUI")

local blackOverlay = Instance.new("Frame")
blackOverlay.Name = "BlackOverlay"
blackOverlay.Size = UDim2.fromScale(1, 1)
blackOverlay.Position = UDim2.fromScale(0, 0)
blackOverlay.BackgroundColor3 = Color3.new(0, 0, 0)
blackOverlay.BorderSizePixel = 0
blackOverlay.Visible = false
blackOverlay.ZIndex = 50
blackOverlay.Parent = gui

-- Small floating control remains visible above the black overlay.
local showButton = Instance.new("TextButton")
showButton.Name = "ShowControls"
showButton.Size = UDim2.fromOffset(94, 30)
showButton.Position = UDim2.new(0, 10, 0, 10)
showButton.BackgroundColor3 = Color3.fromRGB(28, 30, 36)
showButton.Text = "SHOW MENU"
showButton.TextColor3 = Color3.fromRGB(255, 255, 255)
showButton.Font = Enum.Font.GothamBold
showButton.TextSize = 10
showButton.Visible = false
showButton.ZIndex = 100
showButton.Parent = blackOverlay

local showCorner = Instance.new("UICorner")
showCorner.CornerRadius = UDim.new(0, 7)
showCorner.Parent = showButton

local function setBlack(enabled)
    state.black = enabled
    blackOverlay.Visible = enabled
    showButton.Visible = enabled
    panel.Visible = not enabled
    blackButton.Text = enabled and "BLACK SCREEN: ON" or "BLACK SCREEN: OFF"
end

graphicsButton.MouseButton1Click:Connect(function()
    if state.graphics then
        restoreGraphics()
        graphicsButton.Text = "ULTRA FIX: OFF"
        graphicsButton.BackgroundColor3 = Color3.fromRGB(48, 53, 65)
    else
        enableGraphics()
        graphicsButton.Text = "ULTRA FIX: ON"
        graphicsButton.BackgroundColor3 = Color3.fromRGB(35, 115, 75)
    end
end)

blackButton.MouseButton1Click:Connect(function()
    setBlack(not state.black)
end)

restoreButton.MouseButton1Click:Connect(function()
    restoreGraphics()
    graphicsButton.Text = "ULTRA FIX: OFF"
    graphicsButton.BackgroundColor3 = Color3.fromRGB(48, 53, 65)
    setBlack(false)
end)

showButton.MouseButton1Click:Connect(function()
    setBlack(false)
end)

closeButton.MouseButton1Click:Connect(function()
    restoreGraphics()
    gui:Destroy()
end)

-- Drag panel on both touch and mouse.
local dragging = false
local dragInput
local dragStart
local startPosition

panel.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = panel.Position

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

panel.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

-- Restore graphics if this GUI is removed unexpectedly.
gui.Destroying:Connect(function()
    restoreGraphics()
    for _, connection in pairs(state.connections) do
        pcall(function() connection:Disconnect() end)
    end
end)

print("[AntiLag] Loaded. Black Screen is an overlay; 3D rendering may continue.")
