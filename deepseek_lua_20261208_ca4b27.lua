-- universal_esp_v2.lua — Drawing API + колесо цвета + ники
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LP = Players.LocalPlayer

local cfg = {
    enabled = true,
    boxes = true,
    skeleton = true,
    names = true,
    color = Color3.fromRGB(0, 255, 0),
    thickness = 2,
}

local R15 = {
    {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
    {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
}
local R6 = {
    {"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},
    {"Torso","Left Leg"},{"Torso","Right Leg"},
}

local cache = {}

local function get_bones(char)
    local list = {}
    local pairs_list = char:FindFirstChild("UpperTorso") and R15 or R6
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
    d.box.Visible = false
    d.name = Drawing.new("Text")
    d.name.Size = 14
    d.name.Center = true
    d.name.Outline = true
    d.name.OutlineColor = Color3.new(0, 0, 0)
    d.name.Visible = false
    for i = 1, 16 do
        local l = Drawing.new("Line")
        l.Thickness = cfg.thickness
        l.Visible = false
        d.lines[i] = l
    end
    return d
end

local function hide(d)
    d.box.Visible = false
    d.name.Visible = false
    for _, l in ipairs(d.lines) do l.Visible = false end
end

local function update(plr)
    local d = cache[plr]
    if not d then d = make_drawings(); cache[plr] = d end
    local char = plr.Character
    if not char or not cfg.enabled then return hide(d) end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not head or not hum or hum.Health <= 0 then return hide(d) end

    local top, on1 = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.6, 0))
    local bottom, on2 = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 2.5, 0))

    if cfg.boxes and on1 and on2 then
        local h = math.abs(bottom.Y - top.Y)
        local w = h * 0.6
        d.box.Size = Vector2.new(w, h)
        d.box.Position = Vector2.new(top.X - w/2, top.Y)
        d.box.Color = cfg.color
        d.box.Visible = true
    else
        d.box.Visible = false
    end

    if cfg.names and on1 then
        local pos, on = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 1.2, 0))
        if on then
            d.name.Text = plr.Name
            d.name.Position = Vector2.new(pos.X, pos.Y)
            d.name.Color = cfg.color
            d.name.Visible = true
        else
            d.name.Visible = false
        end
    else
        d.name.Visible = false
    end

    local n = 0
    if cfg.skeleton then
        for _, pair in ipairs(get_bones(char)) do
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

RunService.RenderStepped:Connect(function()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then update(plr) end
    end
end)

local function cleanup(plr)
    local d = cache[plr]
    if d then
        d.box:Remove()
        d.name:Remove()
        for _, l in ipairs(d.lines) do l:Remove() end
        cache[plr] = nil
    end
end
Players.PlayerRemoving:Connect(cleanup)

-- ===== HSV helpers =====
local function hsv_to_rgb(h, s, v)
    local c = v * s
    local x = c * (1 - math.abs((h / 60) % 2 - 1))
    local m = v - c
    local r, g, b
    if h < 60 then r, g, b = c, x, 0
    elseif h < 120 then r, g, b = x, c, 0
    elseif h < 180 then r, g, b = 0, c, x
    elseif h < 240 then r, g, b = 0, x, c
    elseif h < 300 then r, g, b = x, 0, c
    else r, g, b = c, 0, x end
    return Color3.new(r + m, g + m, b + m)
end

local function rgb_to_hsv(c)
    local r, g, b = c.R, c.G, c.B
    local max_ = math.max(r, g, b)
    local min_ = math.min(r, g, b)
    local d = max_ - min_
    local h = 0
    if d ~= 0 then
        if max_ == r then h = ((g - b) / d) % 6
        elseif max_ == g then h = (b - r) / d + 2
        else h = (r - g) / d + 4 end
        h = h * 60
    end
    return h, (max_ == 0 and 0 or d / max_), max_
end

-- ===== GUI =====
local gui = Instance.new("ScreenGui")
gui.Name = "ESP_UI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = game.CoreGui

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(260, 360)
panel.Position = UDim2.fromOffset(20, 100)
panel.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
panel.BorderSizePixel = 0
panel.Active = true
panel.Draggable = true
panel.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = panel

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(60, 60, 70)
stroke.Thickness = 1
stroke.Parent = panel

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 32)
titleBar.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
titleBar.BorderSizePixel = 0
titleBar.Parent = panel
local c2 = Instance.new("UICorner")
c2.CornerRadius = UDim.new(0, 8)
c2.Parent = titleBar

local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.new(1, -40, 1, 0)
titleText.Position = UDim2.fromOffset(12, 0)
titleText.BackgroundTransparency = 1
titleText.Text = "spectral esp"
titleText.Font = Enum.Font.GothamBold
titleText.TextSize = 14
titleText.TextColor3 = Color3.fromRGB(0, 255, 130)
titleText.TextXAlignment = Enum.TextXAlignment.Left
titleText.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(24, 24)
closeBtn.Position = UDim2.new(1, -30, 0, 4)
closeBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
closeBtn.Text = "x"
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.BorderSizePixel = 0
closeBtn.Parent = titleBar
local c3 = Instance.new("UICorner")
c3.CornerRadius = UDim.new(0, 6)
c3.Parent = closeBtn
closeBtn.MouseButton1Click:Connect(function() gui:Destroy() end)

-- ===== КОЛЕСО ЦВЕТА =====
local wheelFrame = Instance.new("Frame")
wheelFrame.Size = UDim2.fromOffset(220, 220)
wheelFrame.Position = UDim2.fromOffset(20, 44)
wheelFrame.BackgroundTransparency = 1
wheelFrame.Parent = panel

local WHEEL_R = 110
local WHEEL_C = Vector2.new(110, 110)

-- hue-ринг: 72 сектора
local sectors = {}
for i = 0, 71 do
    local angle = i * 5
    local sec = Instance.new("Frame")
    sec.Size = UDim2.fromOffset(8, WHEEL_R)
    sec.AnchorPoint = Vector2.new(0.5, 0)
    sec.Position = UDim2.fromOffset(WHEEL_C.X, WHEEL_C.Y)
    sec.BackgroundColor3 = hsv_to_rgb(angle, 1, 1)
    sec.BorderSizePixel = 0
    sec.Rotation = angle
    sec.Parent = wheelFrame
    sectors[i] = sec
end

-- внутренний круг, чтоб сделать ринг
local innerMask = Instance.new("Frame")
innerMask.Size = UDim2.fromOffset(WHEEL_R * 1.45, WHEEL_R * 1.45)
innerMask.AnchorPoint = Vector2.new(0.5, 0.5)
innerMask.Position = UDim2.fromOffset(WHEEL_C.X, WHEEL_C.Y)
innerMask.BackgroundColor3 = panel.BackgroundColor3
innerMask.BorderSizePixel = 0
innerMask.ZIndex = 2
innerMask.Parent = wheelFrame
local maskCorner = Instance.new("UICorner")
maskCorner.CornerRadius = UDim.new(1, 0)
maskCorner.Parent = innerMask

-- SV квадрат
local svSize = 140
local svFrame = Instance.new("Frame")
svFrame.Size = UDim2.fromOffset(svSize, svSize)
svFrame.AnchorPoint = Vector2.new(0.5, 0.5)
svFrame.Position = UDim2.fromOffset(WHEEL_C.X, WHEEL_C.Y)
svFrame.BackgroundColor3 = hsv_to_rgb(0, 1, 1)
svFrame.BorderSizePixel = 0
svFrame.ZIndex = 3
svFrame.Parent = wheelFrame
local svCorner = Instance.new("UICorner")
svCorner.CornerRadius = UDim.new(0, 6)
svCorner.Parent = svFrame

-- белый горизонтальный градиент
local gradWhite = Instance.new("Frame")
gradWhite.Size = UDim2.fromScale(1, 1)
gradWhite.BackgroundTransparency = 1
gradWhite.ZIndex = 3
gradWhite.Parent = svFrame
local g1 = Instance.new("UIGradient")
g1.Color = ColorSequence.new(Color3.new(1,1,1), Color3.new(1,1,1,0))
g1.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0),
    NumberSequenceKeypoint.new(1, 1),
})
g1.Parent = gradWhite
local gc1 = Instance.new("UICorner")
gc1.CornerRadius = UDim.new(0, 6)
gc1.Parent = gradWhite

-- чёрный вертикальный градиент
local gradBlack = Instance.new("Frame")
gradBlack.Size = UDim2.fromScale(1, 1)
gradBlack.BackgroundTransparency = 1
gradBlack.ZIndex = 4
gradBlack.Parent = svFrame
local g2 = Instance.new("UIGradient")
g2.Rotation = 90
g2.Color = ColorSequence.new(Color3.new(0,0,0,0), Color3.new(0,0,0,1))
g2.Parent = gradBlack
local gc2 = Instance.new("UICorner")
gc2.CornerRadius = UDim.new(0, 6)
gc2.Parent = gradBlack

-- превью
local preview = Instance.new("Frame")
preview.Size = UDim2.fromOffset(40, 40)
preview.Position = UDim2.fromOffset(210, 296)
preview.BackgroundColor3 = cfg.color
preview.BorderSizePixel = 0
preview.Parent = panel
local pc = Instance.new("UICorner")
pc.CornerRadius = UDim.new(1, 0)
pc.Parent = preview

-- ===== состояние цвета =====
local H, S, V = 120, 1, 1

local function refresh()
    cfg.color = hsv_to_rgb(H, S, V)
    preview.BackgroundColor3 = cfg.color
    svFrame.BackgroundColor3 = hsv_to_rgb(H, 1, 1)
end
refresh()

-- drag по колесу
local draggingHue = false
local draggingSV = false

local function point_in_sv(x, y)
    local sx = svFrame.AbsolutePosition.X
    local sy = svFrame.AbsolutePosition.Y
    return x >= sx and x <= sx + svFrame.AbsoluteSize.X
       and y >= sy and y <= sy + svFrame.AbsoluteSize.Y
end

local function update_hue_from(x, y)
    local cx = wheelFrame.AbsolutePosition.X + WHEEL_C.X
    local cy = wheelFrame.AbsolutePosition.Y + WHEEL_C.Y
    local dx, dy = x - cx, y - cy
    local ang = math.deg(math.atan2(dy, dx))
    if ang < 0 then ang = ang + 360 end
    H = ang
    refresh()
end

local function update_sv_from(x, y)
    local sx = svFrame.AbsolutePosition.X
    local sy = svFrame.AbsolutePosition.Y
    local sxS = svFrame.AbsoluteSize.X
    local syS = svFrame.AbsoluteSize.Y
    S = math.clamp((x - sx) / sxS, 0, 1)
    V = math.clamp(1 - (y - sy) / syS, 0, 1)
    refresh()
end

UIS.InputBegan:Connect(function(input, proc)
    if proc then return end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    local x, y = input.Position.X, input.Position.Y
    if point_in_sv(x, y) then
        draggingSV = true
        update_sv_from(x, y)
    else
        -- проверка радиуса колеса
        local cx = wheelFrame.AbsolutePosition.X + WHEEL_C.X
        local cy = wheelFrame.AbsolutePosition.Y + WHEEL_C.Y
        local dx, dy = x - cx, y - cy
        local dist = math.sqrt(dx*dx + dy*dy)
        local rOuter = WHEEL_R
        local rInner = svSize * 0.72
        if dist >= rInner and dist <= rOuter then
            draggingHue = true
            update_hue_from(x, y)
        end
    end
end)

UIS.InputChanged:Connect(function(input, proc)
    if proc then return end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
    local x, y = input.Position.X, input.Position.Y
    if draggingHue then update_hue_from(x, y)
    elseif draggingSV then update_sv_from(x, y) end
end)

UIS.InputEnded:Connect(function(input, proc)
    if proc then return end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    draggingHue = false
    draggingSV = false
end)

-- ===== тоглы =====
local function mk_toggle(y, txt, key)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -40, 0, 26)
    btn.Position = UDim2.fromOffset(20, y)
    btn.BackgroundColor3 = cfg[key] and Color3.fromRGB(0, 140, 80) or Color3.fromRGB(35, 35, 42)
    btn.Text = txt .. (cfg[key] and "  ON" or "  OFF")
    btn.TextColor3 = Color3.fromRGB(230, 230, 230)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 13
    btn.BorderSizePixel = 0
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Parent = panel
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = btn
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 10)
    pad.Parent = btn
    btn.MouseButton1Click:Connect(function()
        cfg[key] = not cfg[key]
        btn.Text = txt .. (cfg[key] and "  ON" or "  OFF")
        btn.BackgroundColor3 = cfg[key] and Color3.fromRGB(0, 140, 80) or Color3.fromRGB(35, 35, 42)
    end)
end

mk_toggle(276, "Boxes", "boxes")
mk_toggle(308, "Skeleton", "skeleton")
mk_toggle(340, "Names", "names")