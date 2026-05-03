--[[
    ARM RIPPER – Отрывает руку, она валяется
--]]

local Players = game:GetService("Players")
local Player = Players.LocalPlayer
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local enabled = true
local lastRip = 0
local ripCooldown = 0.5

local setOwner = ReplicatedStorage:FindFirstChild("GrabEvents") and ReplicatedStorage.GrabEvents:FindFirstChild("SetNetworkOwner")

-- GUI
local gui = Instance.new("ScreenGui", CoreGui)
local f = Instance.new("Frame", gui)
f.Size = UDim2.new(0, 200, 0, 70)
f.Position = UDim2.new(0.5, -100, 0.3, 0)
f.BackgroundColor3 = Color3.fromRGB(20,20,20)
f.BorderColor3 = Color3.fromRGB(255,0,0)
f.BorderSizePixel = 2
f.Active = true
f.Draggable = true
local t = Instance.new("TextLabel", f)
t.Text = "🦴 ARM RIPPER"
t.Size = UDim2.new(1,0,0,25)
t.BackgroundColor3 = Color3.fromRGB(255,0,0)
t.TextColor3 = Color3.fromRGB(0,0,0)
t.Font = Enum.Font.SourceSansBold
t.TextSize = 12
local btn = Instance.new("TextButton", f)
btn.Size = UDim2.new(0.6,0,0,28)
btn.Position = UDim2.new(0.2,0,0,33)
btn.BackgroundColor3 = Color3.fromRGB(0,200,0)
btn.Text = "ON [F]"
btn.TextColor3 = Color3.fromRGB(255,255,255)
btn.Font = Enum.Font.SourceSansBold
btn.TextSize = 14
local close = Instance.new("TextButton", f)
close.Size = UDim2.new(0,18,0,18)
close.Position = UDim2.new(1,-20,0,3)
close.BackgroundColor3 = Color3.fromRGB(200,50,50)
close.Text = "✕"
close.TextColor3 = Color3.fromRGB(255,255,255)
close.Font = Enum.Font.SourceSansBold
close.TextSize = 10
close.MouseButton1Click:Connect(function() gui:Destroy() end)

local function GetTarget()
    local cam = Workspace.CurrentCamera
    local mp = UserInputService:GetMouseLocation()
    local ray = cam:ViewportPointToRay(mp.X, mp.Y, 0)
    local res = Workspace:Raycast(ray.Origin, ray.Direction * 500)
    if res then
        local m = res.Instance
        while m and not m:IsA("Model") do m = m.Parent end
        if m then
            local hum = m:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local p = Players:GetPlayerFromCharacter(m)
                if p and p ~= Player then return p, m, hum end
            end
        end
    end
    return nil
end

local function RipArm(targetPlayer, char, hum)
    -- Выбираем левую или правую руку (ту что ближе)
    local leftArm = char:FindFirstChild("Left Arm") or char:FindFirstChild("LeftArm")
    local rightArm = char:FindFirstChild("Right Arm") or char:FindFirstChild("RightArm")
    local myHRP = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
    
    local arm = nil
    if leftArm and rightArm and myHRP then
        local lDist = (leftArm.Position - myHRP.Position).Magnitude
        local rDist = (rightArm.Position - myHRP.Position).Magnitude
        arm = lDist < rDist and leftArm or rightArm
    else
        arm = leftArm or rightArm
    end
    
    if not arm or not arm:IsA("BasePart") then return end

    -- Захватываем власть над целью
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            pcall(function() setOwner:FireServer(part, part.CFrame) end)
        end
    end

    -- Удаляем ВСЕ Motor6D/Weld из руки (отсоединяем от тела)
    for _, child in ipairs(arm:GetChildren()) do
        if child:IsA("Motor6D") or child:IsA("Weld") or child:IsA("WeldConstraint") then
            pcall(function() child:Destroy() end)
        end
    end

    -- Клонируем руку и оставляем на земле
    local armClone = arm:Clone()
    armClone.Parent = Workspace
    armClone.Anchored = false
    armClone.CanCollide = true
    armClone.CFrame = arm.CFrame + Vector3.new(0, -2, 0)
    armClone.AssemblyLinearVelocity = Vector3.new(math.random(-10,10), 5, math.random(-10,10))
    armClone.Color = Color3.new(1, 0.2, 0.2) -- красноватый оттенок

    -- Оригинальную руку делаем невидимой (она отсоединена)
    arm.Transparency = 1
    arm.CanCollide = false

    -- Отбрасываем цель
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp then
        pcall(function()
            hrp.AssemblyLinearVelocity = Vector3.new(math.random(-30,30), 20, math.random(-30,30))
            hum.Sit = true
        end)
    end

    -- Удаляем клон через 10 секунд
    task.delay(10, function()
        if armClone and armClone.Parent then
            armClone:Destroy()
        end
    end)
end

UserInputService.InputBegan:Connect(function(input, gpe)
    if not enabled then return end
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.F then
        if tick() - lastRip < ripCooldown then return end
        lastRip = tick()
        
        local target, char, hum = GetTarget()
        if target and char and hum then
            RipArm(target, char, hum)
        end
    end
end)

btn.MouseButton1Click:Connect(function()
    enabled = not enabled
    btn.Text = enabled and "ON [F]" or "OFF"
    btn.BackgroundColor3 = enabled and Color3.fromRGB(0,200,0) or Color3.fromRGB(200,0,0)
end)
