-- main.lua — DEKU HUB (HỢP PHÁP DÙNG TRONG GAME CỦA BẠN)
-- Đặt file này làm LocalScript trong StarterPlayerScripts hoặc dán vào ScreenGui trong StarterGui.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

-- === CẤU HÌNH ===
local CONFIG = {
    uiTitle = "DEKU HUB",
    devName = "NNH GAMINH",
    speedValue = 40,      -- speed khi bật
    jumpValue = 100,      -- jump khi bật
    defaultSpeed = 16,    -- speed mặc định (Roblox default ~16)
    defaultJump = 50,     -- jump mặc định
    teleportNames = {     -- tên Parts/Models trong Workspace (máy sửa chữa)
        "Generator1",
        "Generator2",
        "Generator3",
        "Generator4"
    },
    espObjectPrefix = "Generator" -- tiền tố tên để áp ESP cho object
}

-- STATE
local speedOn = false
local jumpOn = false
local espObjects = {}      -- map object -> {billboard, label}
local playerHighlights = {} -- map player -> highlight

-- helper: get local humanoid (may change on respawn)
local function getLocalHumanoid()
    local char = LocalPlayer.Character
    if not char then return nil end
    return char:FindFirstChildOfClass("Humanoid")
end

local function getLocalHRP()
    local char = LocalPlayer.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
end

-- ======================
-- UI TẠO
-- ======================
local playerGui = LocalPlayer:WaitForChild("PlayerGui")

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "DekuHubUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = playerGui

-- Toggle button (mobile + PC)
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name = "DekuToggle"
ToggleBtn.Size = UDim2.new(0,56,0,56)
ToggleBtn.Position = UDim2.new(0,20,0.78,0)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(0,200,140)
ToggleBtn.Text = "≡"
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextScaled = true
ToggleBtn.Parent = ScreenGui
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0,12)

-- Main frame
local Frame = Instance.new("Frame")
Frame.Name = "DekuFrame"
Frame.Size = UDim2.new(0,420,0,480)
Frame.Position = UDim2.new(0.5,-210,0.4,-240)
Frame.BackgroundColor3 = Color3.fromRGB(24,24,34)
Frame.BorderSizePixel = 0
Frame.Active = true
Frame.Draggable = true
Frame.Parent = ScreenGui
Instance.new("UICorner", Frame).CornerRadius = UDim.new(0,14)

-- Title
local Title = Instance.new("TextLabel", Frame)
Title.Size = UDim2.new(1,0,0,48)
Title.Position = UDim2.new(0,0,0,0)
Title.BackgroundTransparency = 1
Title.Font = Enum.Font.GothamBold
Title.TextSize = 20
Title.TextColor3 = Color3.fromRGB(0,255,180)
Title.Text = CONFIG.uiTitle .. "  |  Dev: " .. CONFIG.devName

-- layout start offset
local startY = 56
local spacing = 50

local function makeButton(text, idx)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0,380,0,40)
    btn.Position = UDim2.new(0,20,0,startY + (idx-1)*spacing)
    btn.BackgroundColor3 = Color3.fromRGB(38,38,50)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 18
    btn.TextColor3 = Color3.fromRGB(255,255,255)
    btn.Text = text
    btn.Parent = Frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0,8)
    return btn
end

local btnSpeed = makeButton("Toggle Speed", 1)
local btnJump  = makeButton("Toggle Jump", 2)
local btnTP1   = makeButton("Teleport: "..(CONFIG.teleportNames[1] or "A"), 3)
local btnTP2   = makeButton("Teleport: "..(CONFIG.teleportNames[2] or "B"), 4)
local btnTP3   = makeButton("Teleport: "..(CONFIG.teleportNames[3] or "C"), 5)
local btnTP4   = makeButton("Teleport: "..(CONFIG.teleportNames[4] or "D"), 6)
local btnESPObj = makeButton("Toggle Object ESP", 7)
local btnHighlightPlayers = makeButton("Toggle Player Highlight", 8)

-- show frame initially
Frame.Visible = true

-- toggle button behavior
ToggleBtn.MouseButton1Click:Connect(function()
    Frame.Visible = not Frame.Visible
    ToggleBtn.Text = Frame.Visible and "×" or "≡"
end)

-- keyboard 'm' toggle (PC convenience)
local mouse = LocalPlayer:GetMouse()
mouse.KeyDown:Connect(function(key)
    if key == "m" then
        Frame.Visible = not Frame.Visible
        ToggleBtn.Text = Frame.Visible and "×" or "≡"
    end
end)

-- ======================
-- SPEED / JUMP (áp dụng CHỈ cho local player)
-- ======================
local function applyLocalMovement()
    local hum = getLocalHumanoid()
    if not hum then return end
    hum.WalkSpeed = speedOn and CONFIG.speedValue or CONFIG.defaultSpeed
    hum.JumpPower = jumpOn and CONFIG.jumpValue or CONFIG.defaultJump
end

-- keep on respawn
LocalPlayer.CharacterAdded:Connect(function(char)
    -- small delay until Humanoid exists
    char:WaitForChild("Humanoid", 5)
    applyLocalMovement()
end)

btnSpeed.MouseButton1Click:Connect(function()
    speedOn = not speedOn
    btnSpeed.Text = speedOn and ("Speed ON ("..tostring(CONFIG.speedValue)..")") or "Toggle Speed"
    applyLocalMovement()
end)

btnJump.MouseButton1Click:Connect(function()
    jumpOn = not jumpOn
    btnJump.Text = jumpOn and ("Jump ON ("..tostring(CONFIG.jumpValue)..")") or "Toggle Jump"
    applyLocalMovement()
end)

-- enforce every frame
RunService.RenderStepped:Connect(function()
    applyLocalMovement()
end)

-- ======================
-- TELEPORT HELPERS
-- ======================
local function resolveInstanceByName(name)
    if not name then return nil end
    local inst = workspace:FindFirstChild(name, true) -- search descendants
    return inst
end

local function getPositionFromInstance(inst)
    if not inst then return nil end
    if inst:IsA("Model") then
        if inst.PrimaryPart then return inst.PrimaryPart.Position end
        for _,v in ipairs(inst:GetDescendants()) do
            if v:IsA("BasePart") then return v.Position end
        end
        return nil
    elseif inst:IsA("BasePart") then
        return inst.Position
    end
    return nil
end

local function teleportLocalToPosition(pos)
    if not pos then return end
    local hrp = getLocalHRP()
    if not hrp then return end
    hrp.CFrame = CFrame.new(pos + Vector3.new(0,3,0))
end

btnTP1.MouseButton1Click:Connect(function()
    local name = CONFIG.teleportNames[1]
    local inst = resolveInstanceByName(name)
    local p = getPositionFromInstance(inst)
    teleportLocalToPosition(p)
end)
btnTP2.MouseButton1Click:Connect(function()
    local name = CONFIG.teleportNames[2]
    local inst = resolveInstanceByName(name)
    local p = getPositionFromInstance(inst)
    teleportLocalToPosition(p)
end)
btnTP3.MouseButton1Click:Connect(function()
    local name = CONFIG.teleportNames[3]
    local inst = resolveInstanceByName(name)
    local p = getPositionFromInstance(inst)
    teleportLocalToPosition(p)
end)
btnTP4.MouseButton1Click:Connect(function()
    local name = CONFIG.teleportNames[4]
    local inst = resolveInstanceByName(name)
    local p = getPositionFromInstance(inst)
    teleportLocalToPosition(p)
end)

-- ======================
-- OBJECT ESP (Billboard trên objects có prefix)
-- ======================
local espActive = false

local function makeObjectESP(obj)
    if not obj or espObjects[obj] then return end
    local part = nil
    if obj:IsA("Model") then
        part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
    elseif obj:IsA("BasePart") then
        part = obj
    end
    if not part then return end

    local bill = Instance.new("BillboardGui")
    bill.Name = "DekuObjectESP"
    bill.Size = UDim2.new(0,160,0,36)
    bill.StudsOffset = Vector3.new(0,2.5,0)
    bill.AlwaysOnTop = true
    bill.Parent = part

    local label = Instance.new("TextLabel", bill)
    label.Size = UDim2.new(1,0,1,0)
    label.BackgroundTransparency = 1
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.TextColor3 = Color3.fromRGB(0,255,140)
    label.Text = obj.Name

    espObjects[obj] = {bill = bill, label = label, part = part}
end

local function clearAllObjectESP()
    for obj, data in pairs(espObjects) do
        if data.bill and data.bill.Parent then data.bill:Destroy() end
    end
    espObjects = {}
end

local function scanAndCreateObjectESP()
    for _,v in ipairs(workspace:GetDescendants()) do
        if v:IsA("Model") or v:IsA("BasePart") then
            if string.sub(v.Name,1,#CONFIG.espObjectPrefix) == CONFIG.espObjectPrefix then
                makeObjectESP(v)
            end
        end
    end
end

local function updateObjectESPLabels()
    local hrp = getLocalHRP()
    if not hrp then return end
    local myPos = hrp.Position
    for obj, data in pairs(espObjects) do
        if obj and data.part then
            local dist = math.floor((myPos - data.part.Position).Magnitude)
            data.label.Text = obj.Name .. " ["..tostring(dist).."m]"
        end
    end
end

btnESPObj.MouseButton1Click:Connect(function()
    espActive = not espActive
    btnESPObj.Text = espActive and "Object ESP ON" or "Toggle Object ESP"
    if espActive then
        scanAndCreateObjectESP()
    else
        clearAllObjectESP()
    end
end)

-- ======================
-- PLAYER HIGHLIGHT (sử dụng Instance Highlight — official API)
-- ======================
local highlightActive = false

local function enableHighlightForPlayer(plr)
    if not plr or not plr.Character or playerHighlights[plr] then return end
    local hl = Instance.new("Highlight")
    hl.Name = "DekuHighlight"
    hl.Adornee = plr.Character
    hl.FillTransparency = 1
    hl.OutlineColor = Color3.fromRGB(0,255,140)
    hl.Parent = plr.Character
    playerHighlights[plr] = hl
end

local function disableHighlightForPlayer(plr)
    local h = playerHighlights[plr]
    if h and h.Parent then
        h:Destroy()
    end
    playerHighlights[plr] = nil
end

local function toggleHighlightAll(on)
    if on then
        for _,plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                enableHighlightForPlayer(plr)
            end
        end
    else
        for plr,_ in pairs(playerHighlights) do
            disableHighlightForPlayer(plr)
        end
    end
end

btnHighlightPlayers.MouseButton1Click:Connect(function()
    highlightActive = not highlightActive
    btnHighlightPlayers.Text = highlightActive and "Players Highlight ON" or "Toggle Player Highlight"
    toggleHighlightAll(highlightActive)
end)

-- ensure new players get highlight when joining (if active)
Players.PlayerAdded:Connect(function(plr)
    plr.CharacterAdded:Connect(function()
        if highlightActive and plr ~= LocalPlayer then
            enableHighlightForPlayer(plr)
        end
    end)
end)

-- cleanup on player removing
Players.PlayerRemoving:Connect(function(plr)
    if playerHighlights[plr] then
        playerHighlights[plr]:Destroy()
        playerHighlights[plr] = nil
    end
end)

-- ======================
-- MAIN UPDATE LOOP
-- ======================
RunService.RenderStepped:Connect(function()
    if espActive then
        updateObjectESPLabels()
    end
end)

-- End of script
