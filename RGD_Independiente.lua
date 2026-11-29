-- RGD Sprint v1.1: interfaz y funciones independientes para Randomly Generated Droids.
-- Ejecutar de nuevo para cerrar. Las acciones locales dependen de la validacion del servidor.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

if env.RGDSprintClose then
    env.RGDSprintClose()
    env.RGDSprintClose = nil
    return
end

local state = {
    auto = false, circuits = false, buttons = false, loot = false,
    anchor = false, immune = false, speed = 32, jump = 70,
    running = true, connections = {}, hitbox = 5, buttonTimes = {},
}

local function notify(message)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "RGD Sprint", Text = message, Duration = 4,
        })
    end)
end

local function characterParts()
    local character = player.Character
    if not character then return end
    return character, character:FindFirstChild("HumanoidRootPart"),
        character:FindFirstChildOfClass("Humanoid")
end

local function roomParts()
    local room = workspace:FindFirstChild("Room")
    return room, room and room:FindFirstChild("Enemies")
end

local function eachCircuit(callback)
    local room = workspace:FindFirstChild("Room")
    for _, parent in ipairs({workspace, room}) do
        if parent then
            local items = parent == workspace and parent:GetChildren() or parent:GetDescendants()
            for _, item in ipairs(items) do
                if item:IsA("BasePart")
                    and (item.Name == "Circuit" or item.Name == "BigCircuit") then
                    callback(item)
                end
            end
        end
    end
end

local function bringCircuits()
    local _, root = characterParts()
    if not root then return end
    eachCircuit(function(item)
        pcall(function()
            item.CanCollide = false
            item.CFrame = root.CFrame
            if type(firetouchinterest) == "function" then
                firetouchinterest(root, item, 0)
                firetouchinterest(root, item, 1)
            end
        end)
    end)
end

local function killDroids()
    local _, enemies = roomParts()
    if not enemies then return end
    local count = 0
    for _, model in ipairs(enemies:GetChildren()) do
        local humanoid = model:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health > 0 then
            pcall(function() humanoid.Health = 0 end)
            count = count + 1
            if count >= 20 then break end
        end
    end
end

local function setAnchored(enabled)
    local _, enemies = roomParts()
    if not enemies then return end
    for _, item in ipairs(enemies:GetDescendants()) do
        if item:IsA("BasePart") and item.Name == "Head" then
            pcall(function() item.Anchored = enabled end)
        end
    end
end

local function solvePuzzle(number)
    local _, enemies = roomParts()
    if not enemies then return end
    local box = enemies:FindFirstChild("PuzzleBox " .. number)
    local plate = enemies:FindFirstChild("PressurePlate " .. number)
    local moving = box and box:FindFirstChild("Box")
    local target = plate and plate:FindFirstChild("Activator")
    if moving and target and moving:IsA("BasePart") and target:IsA("BasePart") then
        pcall(function() moving.CFrame = target.CFrame end)
    end
end

local function pressButtons()
    local room = workspace:FindFirstChild("Room")
    if not room then return end
    if state.currentRoom ~= room then
        state.currentRoom = room
        state.buttonTimes = {}
    end
    if type(fireclickdetector) ~= "function" then
        if not state.clickWarning then
            state.clickWarning = true
            notify("Xeno no ofrece fireclickdetector.")
        end
        state.buttons = false
        return
    end
    for _, item in ipairs(room:GetDescendants()) do
        if item:IsA("ClickDetector") and item.Parent.Name == "Button" then
            local now = os.clock()
            if now - (state.buttonTimes[item] or -math.huge) > 8 then
                state.buttonTimes[item] = now
                pcall(fireclickdetector, item)
            end
        end
    end
end

local function bringTools()
    local character, root = characterParts()
    if not root then return end
    local room = workspace:FindFirstChild("Room")
    for _, parent in ipairs({workspace, room}) do
        if parent then
            local items = parent == workspace and parent:GetChildren() or parent:GetDescendants()
            for _, item in ipairs(items) do
                if item:IsA("Tool") and not item:IsDescendantOf(character) then
                    local handle = item:FindFirstChild("Handle")
                    if handle and handle:IsA("BasePart") then
                        pcall(function()
                            handle.CanCollide = false
                            handle.CFrame = root.CFrame
                        end)
                    end
                end
            end
        end
    end
end

local function changeTerrain(name, mode)
    local room = workspace:FindFirstChild("Room")
    if not room then return end
    for _, item in ipairs(room:GetDescendants()) do
        if item:IsA("BasePart") and item.Name == name then
            pcall(function()
                if mode == "solid" then
                    item.CanCollide = true
                    item.Transparency = 0
                else
                    item.CanTouch = false
                end
            end)
        end
    end
end

local function setHitboxes()
    local _, enemies = roomParts()
    if not enemies then return end
    for _, item in ipairs(enemies:GetDescendants()) do
        if item:IsA("BasePart") and item.Name == "Head" then
            pcall(function()
                item.Size = Vector3.new(state.hitbox, state.hitbox, state.hitbox)
                item.Transparency = 0.55
                item.CanCollide = false
            end)
        end
    end
end

local function applyMovement()
    local _, _, humanoid = characterParts()
    if humanoid then
        humanoid.WalkSpeed = state.speed
        humanoid.UseJumpPower = true
        humanoid.JumpPower = state.jump
    end
end

local old = player:WaitForChild("PlayerGui"):FindFirstChild("RGDSprint")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "RGDSprint"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player.PlayerGui

local function decorate(instance, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 8)
    corner.Parent = instance
end

local function text(parent, size, label, bold)
    local item = Instance.new("TextLabel")
    item.Size = UDim2.new(1, 0, 0, size)
    item.BackgroundTransparency = 1
    item.Text = label
    item.TextColor3 = Color3.fromRGB(230, 238, 245)
    item.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    item.TextSize = bold and 15 or 13
    item.TextXAlignment = Enum.TextXAlignment.Left
    item.Parent = parent
    return item
end

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromOffset(310, 420)
panel.Position = UDim2.new(0, 22, 0.5, -210)
panel.BackgroundColor3 = Color3.fromRGB(22, 28, 37)
panel.BorderSizePixel = 0
panel.Parent = gui
decorate(panel, 12)

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 48)
top.BackgroundColor3 = Color3.fromRGB(31, 42, 56)
top.BorderSizePixel = 0
top.Parent = panel
decorate(top, 12)

local title = text(top, 48, "   RGD SPRINT   |   F6", true)
title.TextColor3 = Color3.fromRGB(115, 232, 190)

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(40, 40)
close.Position = UDim2.new(1, -44, 0, 4)
close.BackgroundTransparency = 1
close.Text = "×"
close.TextSize = 25
close.Font = Enum.Font.GothamBold
close.TextColor3 = Color3.fromRGB(241, 122, 122)
close.Parent = top

local scroll = Instance.new("ScrollingFrame")
scroll.Position = UDim2.fromOffset(10, 55)
scroll.Size = UDim2.new(1, -20, 1, -65)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.ScrollBarImageColor3 = Color3.fromRGB(115, 232, 190)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.Parent = panel

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local function section(label)
    local heading = text(scroll, 29, "  " .. label, true)
    heading.TextColor3 = Color3.fromRGB(115, 232, 190)
end

local function button(label, callback, toggle)
    local item = Instance.new("TextButton")
    item.Size = UDim2.new(1, -6, 0, 32)
    item.BackgroundColor3 = Color3.fromRGB(42, 55, 68)
    item.BorderSizePixel = 0
    item.TextColor3 = Color3.fromRGB(240, 243, 247)
    item.Font = Enum.Font.GothamMedium
    item.TextSize = 12
    item.Parent = scroll
    decorate(item, 6)
    local function refresh()
        item.BackgroundColor3 = toggle and toggle()
            and Color3.fromRGB(28, 109, 88) or Color3.fromRGB(42, 55, 68)
        item.Text = label .. (toggle and (toggle() and "  [ON]" or "  [OFF]") or "")
    end
    item.MouseButton1Click:Connect(function()
        local ok, err = pcall(callback)
        if not ok then warn("RGD Sprint: " .. tostring(err)) end
        refresh()
    end)
    refresh()
    return refresh
end

local function toggle(label, key)
    return button(label, function() state[key] = not state[key] end,
        function() return state[key] end)
end

section("AUTOMATICO")
local refreshAuto = toggle("Auto sala: droides + botines + botones", "auto")
toggle("Recoger circuitos", "circuits")
toggle("Pulsar botones", "buttons")
toggle("Traer objetos", "loot")
toggle("Anclar cabezas de droides", "anchor")
toggle("Inmunidad local a peligros", "immune")

section("DROIDES Y PUZLES")
button("Eliminar droides (local)", killDroids)
button("Desanclar droides", function() setAnchored(false) end)
button("Agrandar cabezas", setHitboxes)
button("Cambiar tamaño de hitbox: 5 / 8", function()
    state.hitbox = state.hitbox == 5 and 8 or 5
    setHitboxes()
end)
for number, color in ipairs({"rojo", "azul", "verde"}) do
    button("Resolver caja " .. color, function() solvePuzzle(number) end)
end

section("MAPA")
button("Desactivar toque de lava", function() changeTerrain("Lava", "safe") end)
button("Desactivar toque de acido", function() changeTerrain("Acid", "safe") end)
button("Desactivar toque de agua/arena", function() changeTerrain("Killer", "safe") end)
button("Solidificar agua", function() changeTerrain("Water", "solid") end)
button("Solidificar lava", function() changeTerrain("Lava", "solid") end)
button("Pulsar todos los botones ahora", pressButtons)
button("Traer circuitos ahora", bringCircuits)
button("Traer objetos ahora", bringTools)

section("JUGADOR")
button("Velocidad: 32 / 50 / 75", function()
    state.speed = state.speed == 32 and 50 or state.speed == 50 and 75 or 32
    applyMovement()
end)
button("Salto: 70 / 110 / 150", function()
    state.jump = state.jump == 70 and 110 or state.jump == 110 and 150 or 70
    applyMovement()
end)
text(scroll, 42, "F6: mostrar/ocultar. Reejecutar: cerrar. Efectos\nlocales pueden no replicarse al servidor.")

local dragging, mouseStart, panelStart
table.insert(state.connections, top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        mouseStart = input.Position
        panelStart = panel.Position
    end
end))
table.insert(state.connections, UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end))
table.insert(state.connections, UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - mouseStart
        panel.Position = UDim2.new(panelStart.X.Scale, panelStart.X.Offset + delta.X,
            panelStart.Y.Scale, panelStart.Y.Offset + delta.Y)
    end
end))
table.insert(state.connections, UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.F6 then
        panel.Visible = not panel.Visible
    end
end))

env.RGDSprintClose = function()
    state.running = false
    for _, connection in ipairs(state.connections) do connection:Disconnect() end
    if gui then gui:Destroy() end
    env.RGDSprintClose = nil
end
close.MouseButton1Click:Connect(env.RGDSprintClose)

task.spawn(function()
    while state.running do
        if state.auto then
            pcall(killDroids)
            pcall(bringCircuits)
            pcall(bringTools)
            pcall(pressButtons)
            for number = 1, 3 do pcall(solvePuzzle, number) end
        else
            if state.circuits then pcall(bringCircuits) end
            if state.buttons then pcall(pressButtons) end
            if state.loot then pcall(bringTools) end
        end
        if state.anchor then pcall(setAnchored, true) end
        if state.immune then
            for _, name in ipairs({"Lava", "Acid", "Killer"}) do
                pcall(changeTerrain, name, "safe")
            end
        end
        task.wait(2)
    end
end)

notify("Interfaz cargada. Usa F6 para ocultarla.")
