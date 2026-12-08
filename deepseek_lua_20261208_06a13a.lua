-- universal_esp.lua — Drawing API, R6/R15, boxes + skeleton + color picker
-- экзекутор должен поддерживать Drawing.new и getgenv

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local LP = Players.LocalPlayer

local cfg = {
    enabled = true,
    boxes = true,
    skeleton = true,
    color = Color3.fromRGB(0, 255, 0),
    thickness = 2,
}

-- R15 bone pairs
local R15 = {
    {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
    {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
}
-- R6 bone pairs
local R6 = {
    {"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},
    {"Torso","Left Leg"},{"Torso","Right Leg"},
}

local cache = {} -- [player] = {box=Drawing, lines={...}}

local function get_bones(char)
    local list = {}
    local isR15 = char:FindFirstChild("UpperTorso") ~= nil
    local pairs_list = isR15 and R15 or R6
    for _, p in ipairs(pairs_list) do
        local a = char:FindFirstChild(p[1])
        local b = char:FindFirstChild(p[2])
        if a and b then table.insert(list, {a, b}) end
    end
    return list
end

local function make_drawings()
    local d = { lines = {} }
    d.box = Drawing.new("Square")
    d.box.Thickness = cfg.thickness
    d.box.Filled = false
    d.box.Transparency = 1
    d.box.Visible = false
    for i = 1, 16 do
        local l = Drawing.new("Line")
        l.Thickness = cfg.thickness
        l.Transparency = 1
        l.Visible = false
        d.lines[i] = l
    end
    return d
end

local function update(plr)
    local d = cache[plr]
    if not d then
        d = make_drawings()
        cache[plr] = d
    end

    local char = plr.Character
    if not char or not cfg.enabled then
        d.box.Visible = false
        for _, l in ipairs(d.lines) do l.Visible = false end
        return
    end

    local hrp = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head")
    if not hrp or not head then
        d.box.Visible = false
        for _, l in ipairs(d.lines) do l.Visible = false end
        return
    end

    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then
        d.box.Visible = false
        for _, l in ipairs(d.lines) do l.Visible = false end
        return
    end

    -- box: project top (head) and bottom (hrp - offset)
    local top, on1 = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
    local bottom, on2 = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 2.5, 0))
    if on1 and on2 and cfg.boxes then
        local h = math.abs(bottom.Y - top.Y)
        local w = h * 0.6
        d.box.Size = Vector2.new(w, h)
        d.box.Position = Vector2.new(top.X - w/2, top.Y)
        d.box.Color = cfg.color
        d.box.Visible = true
    else
        d.box.Visible = false
    end

    -- skeleton
    local bones = get_bones(char)
    local n = 0
    if cfg.skeleton then
        for _, pair in ipairs(bones) do
            local p1, onA = Camera:WorldToViewportPoint(pair[1].Position)
            local p2, onB = Camera:WorldToViewportPoint(pair[2].Position)
            if onA and onB then
                n = n + 1
                local l = d.lines[n]
                l.From = Vector2.new(p1.X, p1.Y)
                l.To = Vector2.new(p2.X, p2.Y)
                l.Color = cfg.color
                l.Visible = true
            end
        end
    end
    for i = n + 1, #d.lines do d.lines[i].Visible = false end
end

-- loop
RunService.RenderStepped:Connect(function()
    for plr, _ in pairs(cache) do
        if not plr.Parent then
            -- cleanup
            local d = cache[plr]
            d.box:Remove()
            for _, l in ipairs(d.lines) do l:Remove() end
            cache[plr] = nil
        end
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then update(plr) end
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    local d = cache[plr]
    if d then
        d.box:Remove()
        for _, l in ipairs(d.lines) do l:Remove() end
        cache[plr] = nil
    end
end)

-- == МЕНЮ ЦВЕТА ==
-- минимальное меню: ScreenGui + TextBox для RGB
local gui = Instance.new("ScreenGui")
gui.Name = "ESP_Config"
gui.ResetOnSpawn = false
gui.Parent = game.CoreGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 220, 0, 140)
frame.Position = UDim2.new(0, 20, 0, 100)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
frame.BorderSizePixel = 1
frame.BorderColor3 = Color3.fromRGB(80, 80, 80)
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 24)
title.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
title.Text = "ESP"
title.TextColor3 = Color3.fromRGB(0, 255, 0)
title.Font = Enum.Font.Code
title.TextSize = 14
title.Parent = frame

local function mk_label(y, txt)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(0, 70, 0, 22)
    l.Position = UDim2.new(0, 8, 0, y)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.TextColor3 = Color3.fromRGB(200, 200, 200)
    l.Font = Enum.Font.Code
    l.TextSize = 12
    l.Parent = frame
    return l
end

local function mk_box(y, val)
    local b = Instance.new("TextBox")
    b.Size = UDim2.new(0, 60, 0, 22)
    b.Position = UDim2.new(0, 85, 0, y)
    b.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.Code
    b.TextSize = 12
    b.Text = tostring(val)
    b.Parent = frame
    return b
end

local function mk_toggle(y, txt, state)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 120, 0, 22)
    b.Position = UDim2.new(0, 8, 0, y)
    b.BackgroundColor3 = state and Color3.fromRGB(0, 120, 0) or Color3.fromRGB(60, 60, 60)
    b.Text = txt .. ": " .. (state and "ON" or "OFF")
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.Code
    b.TextSize = 12
    b.Parent = frame
    return b
end

mk_label(32, "R"); local rBox = mk_box(32, 0)
mk_label(58, "G"); local gBox = mk_box(58, 255)
mk_label(84, "B"); local bBox = mk_box(84, 0)

local boxToggle = mk_toggle(112, "Boxes", cfg.boxes)
local skelToggle = mk_toggle(138, "Skeleton", cfg.skeleton)

local function apply_color()
    local r = tonumber(rBox.Text) or 0
    local g = tonumber(gBox.Text) or 255
    local b = tonumber(bBox.Text) or 0
    cfg.color = Color3.fromRGB(
        math.clamp(r, 0, 255),
        math.clamp(g, 0, 255),
        math.clamp(b, 0, 255)
    )
end

rBox.FocusLost:Connect(apply_color)
gBox.FocusLost:Connect(apply_color)
bBox.FocusLost:Connect(apply_color)

boxToggle.MouseButton1Click:Connect(function()
    cfg.boxes = not cfg.boxes
    boxToggle.Text = "Boxes: " .. (cfg.boxes and "ON" or "OFF")
    boxToggle.BackgroundColor3 = cfg.boxes and Color3.fromRGB(0, 120, 0) or Color3.fromRGB(60, 60, 60)
end)

skelToggle.MouseButton1Click:Connect(function()
    cfg.skeleton = not cfg.skeleton
    skelToggle.Text = "Skeleton: " .. (cfg.skeleton and "ON" or "OFF")
    skelToggle.BackgroundColor3 = cfg.skeleton and Color3.fromRGB(0, 120, 0) or Color3.fromRGB(60, 60, 60)
end)