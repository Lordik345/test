-- [[ Steal an Egg — Custom Modern Hub ]] --

local OrionLib = loadstring(game:HttpGet(('https://raw.githubusercontent.com/shlexware/Orion/main/source')))()
local Window = OrionLib:MakeWindow({
    Name = "⚡ STEAL AN EGG | Premium Hub", 
    HidePremium = false, 
    SaveConfig = true, 
    ConfigFolder = "StealAnEggConfig",
    IntroEnabled = true,
    IntroText = "Скрипт Загружен!",
    IntroIcon = "rbxassetid://4483345998"
})

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

-- Функция поиска игрока по части имени
local function GetPlayerByName(name)
    if name == "" then return nil end
    name = string.lower(name)
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            if string.find(string.lower(player.Name), name) or string.find(string.lower(player.DisplayName), name) then
                return player
            end
        end
    end
    return nil
end

-- ================= ЛОГИКА ПОЛЕТА (FLY) =================
local flying = false
local flySpeed = 50
local bodyVel, bodyGyro
local renderConnection

local function setFly(state)
    flying = state
    local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local root = char:FindFirstChild("HumanoidRootPart")
    local humanoid = char:FindFirstChildOfClass("Humanoid")

    if not root or not humanoid then return end

    if flying then
        humanoid.PlatformStand = true

        bodyVel = Instance.new("BodyVelocity")
        bodyVel.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        bodyVel.Velocity = Vector3.zero
        bodyVel.Parent = root

        bodyGyro = Instance.new("BodyGyro")
        bodyGyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
        bodyGyro.P = 9e4
        bodyGyro.CFrame = root.CFrame
        bodyGyro.Parent = root

        renderConnection = RunService.RenderStepped:Connect(function()
            if not flying or not root or not humanoid then return end
            local camera = workspace.CurrentCamera
            local moveDir = humanoid.MoveDirection
            bodyGyro.CFrame = camera.CFrame

            if moveDir.Magnitude > 0 then
                local flyDir = (camera.CFrame.LookVector * -moveDir.Z + camera.CFrame.RightVector * moveDir.X).Unit
                bodyVel.Velocity = flyDir * flySpeed
            else
                bodyVel.Velocity = Vector3.zero
            end
        end)
    else
        if renderConnection then renderConnection:Disconnect() end
        if bodyVel then bodyVel:Destroy() end
        if bodyGyro then bodyGyro:Destroy() end
        humanoid.PlatformStand = false
    end
end

LocalPlayer.CharacterAdded:Connect(function()
    if flying then setFly(false) end
end)

-- ================= ВКЛАДКА 1: ПОЛЕТ (FLY) =================
local FlyTab = Window:MakeTab({
    Name = "🚀 Полет (Fly)",
    Icon = "rbxassetid://4483345998",
    PremiumOnly = false
})

FlyTab:AddSection({ Name = "Управление полетом" })

FlyTab:AddToggle({
    Name = "Включить Fly (Без лагов)",
    Default = false,
    Callback = function(Value)
        setFly(Value)
    end    
})

FlyTab:AddSlider({
    Name = "Скорость полета",
    Min = 20,
    Max = 300,
    Default = 50,
    Color = Color3.fromRGB(255, 170, 0),
    Increment = 5,
    ValueName = "Скорость",
    Callback = function(Value)
        flySpeed = Value
    end    
})

-- ================= ВКЛАДКА 2: ИГРОКИ (PLAYER TP) =================
local PlayerTab = Window:MakeTab({
    Name = "👤 Игроки",
    Icon = "rbxassetid://4483345998",
    PremiumOnly = false
})

PlayerTab:AddSection({ Name = "Управление и Телепорты к Игрокам" })

local targetPlayerName = ""

PlayerTab:AddTextbox({
    Name = "Никнейм игрока (или часть ника)",
    Default = "",
    TextDisappear = false,
    Callback = function(Value)
        targetPlayerName = Value
    end
})

PlayerTab:AddButton({
    Name = "Телепортироваться К игроку",
    Callback = function()
        local target = GetPlayerByName(targetPlayerName)
        if target and target.Character and target.Character:FindFirstChild("HumanoidRootPart") then
            local myChar = LocalPlayer.Character
            if myChar and myChar:FindFirstChild("HumanoidRootPart") then
                myChar.HumanoidRootPart.CFrame = target.Character.HumanoidRootPart.CFrame * CFrame.new(0, 3, 0)
                OrionLib:MakeNotification({
                    Name = "Успешно!",
                    Content = "Вы телепортированы к " .. target.Name,
                    Image = "rbxassetid://4483345998",
                    Time = 3
                })
            end
        else
            OrionLib:MakeNotification({
                Name = "Ошибка",
                Content = "Игрок не найден!",
                Image = "rbxassetid://4483345998",
                Time = 3
            })
        end
    end
})

PlayerTab:AddButton({
    Name = "Притянуть игрока К СЕБЕ",
    Callback = function()
        local target = GetPlayerByName(targetPlayerName)
        if target and target.Character and target.Character:FindFirstChild("HumanoidRootPart") then
            local myChar = LocalPlayer.Character
            if myChar and myChar:FindFirstChild("HumanoidRootPart") then
                task.spawn(function()
                    for i = 1, 15 do
                        if target.Character and target.Character:FindFirstChild("HumanoidRootPart") then
                            target.Character.HumanoidRootPart.CFrame = myChar.HumanoidRootPart.CFrame * CFrame.new(0, 0, -3)
                        end
                        task.wait(0.05)
                    end
                end)
            end
        end
    end
})

_G.BringLoop = false
PlayerTab:AddToggle({
    Name = "Постоянно держать игрока у себя",
    Default = false,
    Callback = function(Value)
        _G.BringLoop = Value
        while _G.BringLoop do
            task.wait(0.1)
            if targetPlayerName ~= "" then
                local target = GetPlayerByName(targetPlayerName)
                local myChar = LocalPlayer.Character
                if target and target.Character and target.Character:FindFirstChild("HumanoidRootPart") and myChar and myChar:FindFirstChild("HumanoidRootPart") then
                    target.Character.HumanoidRootPart.CFrame = myChar.HumanoidRootPart.CFrame * CFrame.new(0, 0, -3)
                end
            end
        end
    end
})

-- ================= ВКЛАДКА 3: РЕДКИЕ ЯЙЦА =================
local EggTab = Window:MakeTab({
    Name = "🥚 Крутые яйца",
    Icon = "rbxassetid://4483345998",
    PremiumOnly = false
})

EggTab:AddSection({ Name = "Поиск и ТП к Ценным Яйцам" })

local rareKeywords = {"gold", "diamond", "void", "mythic", "secret", "legendary", "huge", "rare", "dragon", "dark"}

local function isRareEgg(objName)
    local nameLower = string.lower(objName)
    if not string.find(nameLower, "egg") then return false end
    for _, kw in pairs(rareKeywords) do
        if string.find(nameLower, kw) then return true end
    end
    return false
end

local function tpToBestEgg()
    local char = LocalPlayer.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end

    local targetEgg = nil
    for _, v in pairs(workspace:GetDescendants()) do
        if (v:IsA("Model") or v:IsA("BasePart")) and isRareEgg(v.Name) then
            targetEgg = v
            break
        end
    end

    if not targetEgg then
        for _, v in pairs(workspace:GetDescendants()) do
            if (v:IsA("Model") or v:IsA("BasePart")) and string.find(string.lower(v.Name), "egg") then
                targetEgg = v
                break
            end
        end
    end

    if targetEgg then
        local eggPos = targetEgg:IsA("Model") and targetEgg:GetPivot() or targetEgg.CFrame
        char.HumanoidRootPart.CFrame = eggPos * CFrame.new(0, 3, 0)
        OrionLib:MakeNotification({
            Name = "Яйцо найдено!",
            Content = "Телепорт к: " .. targetEgg.Name,
            Image = "rbxassetid://4483345998",
            Time = 3
        })
    else
        OrionLib:MakeNotification({
            Name = "Ошибка",
            Content = "Редких яиц на карте не найдено",
            Image = "rbxassetid://4483345998",
            Time = 3
        })
    end
end

EggTab:AddButton({
    Name = "ТП к самому крутому яйцу",
    Callback = function()
        pcall(tpToBestEgg)
    end
})

_G.AutoTpRare = false
EggTab:AddToggle({
    Name = "Авто-ТП к редким яйцам",
    Default = false,
    Callback = function(Value)
        _G.AutoTpRare = Value
        while _G.AutoTpRare do
            task.wait(1.5)
            pcall(tpToBestEgg)
        end
    end
})

-- ================= ВКЛАДКА 4: НАСТРОЙКИ ИГРОКА =================
local CharTab = Window:MakeTab({
    Name = "⚙️ Персонаж & База",
    Icon = "rbxassetid://4483345998",
    PremiumOnly = false
})

CharTab:AddSection({ Name = "Параметры игрока" })

CharTab:AddSlider({
    Name = "Скорость бега (WalkSpeed)",
    Min = 16,
    Max = 250,
    Default = 16,
    Color = Color3.fromRGB(0, 255, 127),
    Increment = 2,
    ValueName = "Скорость",
    Callback = function(Value)
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
            LocalPlayer.Character.Humanoid.WalkSpeed = Value
        end
    end    
})

CharTab:AddSlider({
    Name = "Высота прыжка (JumpPower)",
    Min = 50,
    Max = 200,
    Default = 50,
    Color = Color3.fromRGB(0, 191, 255),
    Increment = 5,
    ValueName = "Сила",
    Callback = function(Value)
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
            LocalPlayer.Character.Humanoid.JumpPower = Value
        end
    end    
})

CharTab:AddSection({ Name = "Телепорты базы" })

CharTab:AddButton({
    Name = "Сохранить точку базы",
    Callback = function()
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            _G.BaseCFrame = LocalPlayer.Character.HumanoidRootPart.CFrame
            OrionLib:MakeNotification({
                Name = "База сохранена",
                Content = "Точка успешно установлена!",
                Image = "rbxassetid://4483345998",
                Time = 3
            })
        end
    end
})

CharTab:AddButton({
    Name = "Телепортироваться на базу",
    Callback = function()
        if _G.BaseCFrame and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            LocalPlayer.Character.HumanoidRootPart.CFrame = _G.BaseCFrame
        end
    end
})

-- Инициализация меню
OrionLib:Init()
