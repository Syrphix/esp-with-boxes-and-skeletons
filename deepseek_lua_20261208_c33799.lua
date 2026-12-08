-- spectral_esp_v4.lua — рабочее колесо, сворачивание, аккуратный UI
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Camera = workspace.CurrentCamera
local LP = Players.LocalPlayer

local cfg = {
    enabled = true, boxes = true, skeleton = true, names = true,
    color = Color3.fromRGB(0, 255, 130), thickness = 2,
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
        else d.name.Visible = false end
    else d.name.Visible = false end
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

Players.PlayerRemoving:Connect(function(plr)
    local d = cache[plr]
    if d then
        d.box:Remove(); d.name:Remove()
        for _, l in ipairs(d.lines) do l:Remove() end
        cache[plr] = nil
    end
end)

-- ===== HSV =====
local function hsv_to_rgb(h, s, v)
    h = h % 360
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

-- ===== UI =====
local gui = Instance.new("ScreenGui")
gui.Name = "spectral_ui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = game.CoreGui

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(300, 420)
panel.Position = UDim2.fromOffset(40, 120)
panel.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
panel.BorderSizePixel = 0
panel.Active = true
panel.Parent = gui

local pCorner = Instance.new("UICorner")
pCorner.CornerRadius = UDim.new(0, 10)
pCorner.Parent = panel

local pStroke = Instance.new("UIStroke")
pStroke.Color = Color3.fromRGB(45, 45, 55)
pStroke.Thickness = 1
pStroke.Parent = panel

-- ===== заголовок с кнопкой сворачивания =====
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 40)
header.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
header.BorderSizePixel = 0
header.Parent = panel
local hCorner = Instance.new("UICorner")
hCorner.CornerRadius = UDim.new(0, 10)
hCorner.Parent = header

local hFix = Instance.new("Frame")
hFix.Size = UDim2.new(1, 0, 0, 12)
hFix.Position = UDim2.new(0, 0, 1, -12)
hFix.BackgroundColor3 = header.BackgroundColor3
hFix.BorderSizePixel = 0
hFix.Parent = header

local dot = Instance.new("Frame")
dot.Size = UDim2.fromOffset(8, 8)
dot.Position = UDim2.fromOffset(16, 16)
dot.BackgroundColor3 = Color3.fromRGB(0, 255, 130)
dot.BorderSizePixel = 0
dot.Parent = header
local dotC = Instance.new("UICorner")
dotC.CornerRadius = UDim.new(1, 0)
dotC.Parent = dot

local hTitle = Instance.new("TextLabel")
hTitle.Size = UDim2.new(1, -90, 1, 0)
hTitle.Position = UDim2.fromOffset(32, 0)
hTitle.BackgroundTransparency = 1
hTitle.Text = "spectral"
hTitle.Font = Enum.Font.GothamBold
hTitle.TextSize = 15
hTitle.TextColor3 = Color3.fromRGB(235, 235, 245)
hTitle.TextXAlignment = Enum.TextXAlignment.Left
hTitle.Parent = header

-- кнопка сворачивания
local collapseBtn = Instance.new("TextButton")
collapseBtn.Size = UDim2.fromOffset(24, 24)
collapseBtn.Position = UDim2.new(1, -34, 0, 8)
collapseBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
collapseBtn.Text = "–"
collapseBtn.TextColor3 = Color3.fromRGB(200, 200, 210)
collapseBtn.Font = Enum.Font.GothamBold
collapseBtn.TextSize = 16
collapseBtn.BorderSizePixel = 0
collapseBtn.Parent = header
local cbC = Instance.new("UICorner")
cbC.CornerRadius = UDim.new(0, 6)
cbC.Parent = collapseBtn

-- свёрнутый вид — чёрный скруглённый квадрат
local miniBtn = Instance.new("TextButton")
miniBtn.Size = UDim2.fromOffset(50, 50)
miniBtn.Position = panel.Position
miniBtn.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
miniBtn.Text = "●"
miniBtn.TextColor3 = Color3.fromRGB(0, 255, 130)
miniBtn.Font = Enum.Font.GothamBold
miniBtn.TextSize = 22
miniBtn.BorderSizePixel = 0
miniBtn.Visible = false
miniBtn.Parent = gui
local miniC = Instance.new("UICorner")
miniC.CornerRadius = UDim.new(0, 12)
miniC.Parent = miniBtn
local miniStroke = Instance.new("UIStroke")
miniStroke.Color = Color3.fromRGB(45, 45, 55)
miniStroke.Thickness = 1
miniStroke.Parent = miniBtn

local collapsed = false
local function set_collapsed(state)
    collapsed = state
    if state then
        miniBtn.Position = panel.Position
        panel.Visible = false
        miniBtn.Visible = true
    else
        panel.Position = miniBtn.Position
        miniBtn.Visible = false
        panel.Visible = true
    end
end

collapseBtn.MouseButton1Click:Connect(function() set_collapsed(true) end)
miniBtn.MouseButton1Click:Connect(function() set_collapsed(false) end)

-- drag для свёрнутого квадрата
local miniDrag, miniStart
miniBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        miniDrag = true
        miniStart = input.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then miniDrag = false end
        end)
    end
end)
UIS.InputChanged:Connect(function(input)
    if miniDrag and input.UserInputType == Enum.UserInputType.MouseMovement then
        local d = input.Position - miniStart
        miniBtn.Position = UDim2.new(0, miniBtn.Position.X.Offset + d.X,
                                     0, miniBtn.Position.Y.Offset + d.Y)
        miniStart = input.Position
    end
end)

-- drag панели за header
local dragging = false
local dragStart, startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = panel.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
UIS.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
                                   startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- ===== КОЛЕСО =====
local wheelWrap = Instance.new("Frame")
wheelWrap.Size = UDim2.fromOffset(240, 240)
wheelWrap.Position = UDim2.fromOffset(30, 52)
wheelWrap.BackgroundTransparency = 1
wheelWrap.Parent = panel

local CX, CY = 120, 120
local R_OUT = 118
local R_IN = 82

for i = 0, 59 do
    local ang = i * 6
    local seg = Instance.new("Frame")
    seg.Size = UDim2.fromOffset(14, R_OUT - R_IN + 2)
    seg.AnchorPoint = Vector2.new(0.5, 1)
    seg.Position = UDim2.fromOffset(CX, CY + (R_OUT - R_IN + 2) / 2)
    seg.Rotation = ang
    seg.BackgroundColor3 = hsv_to_rgb(ang + 3, 1, 1)
    seg.BorderSizePixel = 0
    seg.ZIndex = 1
    seg.Parent = wheelWrap
end

local SV_S = 120
local svBase = Instance.new("Frame")
svBase.Size = UDim2.fromOffset(SV_S, SV_S)
svBase.AnchorPoint = Vector2.new(0.5, 0.5)
svBase.Position = UDim2.fromOffset(CX, CY)
svBase.BackgroundColor3 = hsv_to_rgb(0, 1, 1)
svBase.BorderSizePixel = 0
svBase.ZIndex = 3
svBase.Parent = wheelWrap
local svBaseC = Instance.new("UICorner")
svBaseC.CornerRadius = UDim.new(0, 8)
svBaseC.Parent = svBase

local whiteLayer = Instance.new("Frame")
whiteLayer.Size = UDim2.fromScale(1, 1)
whiteLayer.BackgroundColor3 = Color3.new(1, 1, 1)
whiteLayer.BorderSizePixel = 0
whiteLayer.ZIndex = 3
whiteLayer.Parent = svBase
local whiteC = Instance.new("UICorner")
whiteC.CornerRadius = UDim.new(0, 8)
whiteC.Parent = whiteLayer
local whiteG = Instance.new("UIGradient")
whiteG.Color = ColorSequence.new({
    NumberSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
    NumberSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
})
whiteG.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0),
    NumberSequenceKeypoint.new(1, 1),
})
whiteG.Parent = whiteLayer

local blackLayer = Instance.new("Frame")
blackLayer.Size = UDim2.fromScale(1, 1)
blackLayer.BackgroundColor3 = Color3.new(0, 0, 0)
blackLayer.BorderSizePixel = 0
blackLayer.ZIndex = 4
blackLayer.Parent = svBase
local blackC = Instance.new("UICorner")
blackC.CornerRadius = UDim.new(0, 8)
blackC.Parent = blackLayer
local blackG = Instance.new("UIGradient")
blackG.Rotation = 90
blackG.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0),
    NumberSequenceKeypoint.new(1, 1),
})
blackG.Parent = blackLayer

-- курсоры (превью-круг убран — он и был тем «квадратом посередине»)
local hueCursor = Instance.new("Frame")
hueCursor.Size = UDim2.fromOffset(12, 12)
hueCursor.AnchorPoint = Vector2.new(0.5, 0.5)
hueCursor.BackgroundColor3 = Color3.new(1, 1, 1)
hueCursor.BorderSizePixel = 0
hueCursor.ZIndex = 10
hueCursor.Parent = wheelWrap
local hcC = Instance.new("UICorner")
hcC.CornerRadius = UDim.new(1, 0)
hcC.Parent = hueCursor
local hcS = Instance.new("UIStroke")
hcS.Color = Color3.new(0, 0, 0)
hcS.Thickness = 2
hcS.Parent = hueCursor

local svCursor = Instance.new("Frame")
svCursor.Size = UDim2.fromOffset(10, 10)
svCursor.AnchorPoint = Vector2.new(0.5, 0.5)
svCursor.BackgroundColor3 = Color3.new(1, 1, 1)
svCursor.BorderSizePixel = 0
svCursor.ZIndex = 10
svCursor.Parent = svBase
local scC = Instance.new("UICorner")
scC.CornerRadius = UDim.new(1, 0)
scC.Parent = svCursor
local scS = Instance.new("UIStroke")
scS.Color = Color3.new(0, 0, 0)
scS.Thickness = 2
scS.Parent = svCursor

-- ===== состояние =====
local H, S, V = 130, 1, 1

local function refresh_wheel()
    cfg.color = hsv_to_rgb(H, S, V)
    svBase.BackgroundColor3 = hsv_to_rgb(H, 1, 1)
    local rad = math.rad(H)
    local rMid = (R_OUT + R_IN) / 2
    hueCursor.Position = UDim2.fromOffset(
        CX + math.sin(rad) * rMid,
        CY - math.cos(rad) * rMid
    )
    svCursor.Position = UDim2.new(S, 0, 1 - V, 0)
end

local function point_to_sv(x, y)
    local ap = svBase.AbsolutePosition
    local as = svBase.AbsoluteSize
    S = math.clamp((x - ap.X) / as.X, 0, 1)
    V = math.clamp(1 - (y - ap.Y) / as.Y, 0, 1)
    refresh_wheel()
end

local function point_to_hue(x, y)
    local ap = wheelWrap.AbsolutePosition
    local dx = x - (ap.X + CX)
    local dy = y - (ap.Y + CY)
    local deg = math.deg(math.atan2(dx, -dy))
    if deg < 0 then deg = deg + 360 end
    H = deg
    refresh_wheel()
end

local function in_sv(x, y)
    local ap = svBase.AbsolutePosition
    local as = svBase.AbsoluteSize
    return x >= ap.X and x <= ap.X + as.X and y >= ap.Y and y <= ap.Y + as.Y
end

local function in_ring(x, y)
    local ap = wheelWrap.AbsolutePosition
    local dx = x - (ap.X + CX)
    local dy = y - (ap.Y + CY)
    local dist = math.sqrt(dx*dx + dy*dy)
    return dist >= R_IN and dist <= R_OUT
end

local dragMode = nil

wheelWrap.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    local x, y = input.Position.X, input.Position.Y
    if in_sv(x, y) then
        dragMode = "sv"; point_to_sv(x, y)
    elseif in_ring(x, y) then
        dragMode = "hue"; point_to_hue(x, y)
    end
end)

wheelWrap.InputChanged:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
    if dragMode == "sv" then point_to_sv(input.Position.X, input.Position.Y)
    elseif dragMode == "hue" then point_to_hue(input.Position.X, input.Position.Y) end
end)

wheelWrap.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then dragMode = nil end
end)

refresh_wheel()

-- ===== тоглы =====
local toggleHolder = Instance.new("Frame")
toggleHolder.Size = UDim2.new(1, -40, 0, 130)
toggleHolder.Position = UDim2.fromOffset(20, 300)
toggleHolder.BackgroundTransparency = 1
toggleHolder.Parent = panel

local function mk_toggle(y, txt, key)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 30)
    btn.Position = UDim2.fromOffset(0, y)
    btn.BackgroundColor3 = cfg[key] and Color3.fromRGB(0, 130, 75) or Color3.fromRGB(30, 30, 38)
    btn.Text = ""
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Parent = toggleHolder
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = btn

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -60, 1, 0)
    lbl.Position = UDim2.fromOffset(12, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = txt
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 13
    lbl.TextColor3 = Color3.fromRGB(230, 230, 240)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = btn

    local track = Instance.new("Frame")
    track.Size = UDim2.fromOffset(34, 18)
    track.Position = UDim2.new(1, -46, 0.5, -9)
    track.BackgroundColor3 = cfg[key] and Color3.fromRGB(0, 255, 130) or Color3.fromRGB(60, 60, 70)
    track.BorderSizePixel = 0
    track.Parent = btn
    local trackC = Instance.new("UICorner")
    trackC.CornerRadius = UDim.new(1, 0)
    trackC.Parent = track

    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(14, 14)
    knob.Position = cfg[key] and UDim2.new(1, -16, 0.5, -7) or UDim2.fromOffset(2, 2)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.BorderSizePixel = 0
    knob.Parent = track
    local knobC = Instance.new("UICorner")
    knobC.CornerRadius = UDim.new(1, 0)
    knobC.Parent = knob

    btn.MouseButton1Click:Connect(function()
        cfg[key] = not cfg[key]
        TweenService:Create(track, TweenInfo.new(0.15), {
            BackgroundColor3 = cfg[key] and Color3.fromRGB(0, 255, 130) or Color3.fromRGB(60, 60, 70)
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.15), {
            Position = cfg[key] and UDim2.new(1, -16, 0.5, -7) or UDim2.fromOffset(2, 2)
        }):Play()
    end)
end

mk_toggle(0, "Boxes", "boxes")
mk_toggle(40, "Skeleton", "skeleton")
mk_toggle(80, "Names", "names")