--// Load Fluent and Addons
local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/InterfaceManager.lua"))()

--// Services
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local enemiesFolder = workspace:WaitForChild("Enemies")
local requestSwing = ReplicatedStorage.Remotes:WaitForChild("RequestSwing")
local requestSkill = ReplicatedStorage.Remotes:WaitForChild("RequestSkillEvent")
local requestUltimate = ReplicatedStorage.Remotes:WaitForChild("RequestUltimateEvent")

--// Window Setup
local Window = Fluent:CreateWindow({
    Title = "KVS Hub " .. Fluent.Version,
    SubTitle = "by Gadro",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460),
    Acrylic = true,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl
})

--// Tabs
local Tabs = {
    Main = Window:AddTab({ Title = "Main", Icon = "home" }),
    Misc = Window:AddTab({ Title = "Misc", Icon = "settings-2" }),
    Settings = Window:AddTab({ Title = "Settings", Icon = "settings" })
}

--// Welcome Notification
task.wait(1)
local greetings = {
    "Welcome back!",
    "Glad to see you!",
    "The script is ready to go!",
    "Loaded successfully 🚀",
    "Enjoy using the script!"
}
Fluent:Notify({
    Title = "KVS Hub",
    Content = greetings[math.random(1, #greetings)],
    Duration = 8
})

--// MAIN TAB -------------------------------------------------------------

-- Toggles
local AutoAttackToggle = Tabs.Main:AddToggle("AutoAttackToggle", { Title = "Auto Farm", Default = false })
local AutoSkillToggle = Tabs.Main:AddToggle("AutoSkillToggle", { Title = "Auto Skill", Default = false })
local AutoUltimateToggle = Tabs.Main:AddToggle("AutoUltimateToggle", { Title = "Auto Ultimate", Default = false })
local AutoCaseToggle = Tabs.Main:AddToggle("AutoCaseToggle", { Title = "Auto Case", Default = false })

_G.auto_farm = false
_G.auto_skill = false
_G.auto_ultimate = false
_G.auto_case = false

-- Multi-select dropdown for Auto Skills
local skillDropdown = Tabs.Main:AddDropdown("SkillDropdown", {
    Title = "Auto Skill Selector",
    Description = "Select which skills to auto-cast.",
    Values = {"Skill_1","Skill_2","Skill_3","Skill_4"},
    Multi = true,
    Default = {"Skill_1","Skill_2"}
})

local selectedSkills = {"Skill_1","Skill_2"}
skillDropdown:OnChanged(function(Value)
    selectedSkills = {}
    for skillName, state in pairs(Value) do
        if state then
            table.insert(selectedSkills, skillName)
        end
    end
    print("Auto Skills selected:", table.concat(selectedSkills, ", "))
end)

--// Functions -------------------------------------------------------------

-- Check if any enemies are alive
local function hasAliveEnemies()
    for _, enemy in ipairs(enemiesFolder:GetChildren()) do
        local humanoid = enemy:FindFirstChild("Humanoid")
        if humanoid and humanoid.Health > 0 then
            return true
        end
    end
    return false
end

-- Get a random alive enemy
local function getRandomEnemy()
    local validEnemies = {}
    for _, enemy in ipairs(enemiesFolder:GetChildren()) do
        local humanoid = enemy:FindFirstChild("Humanoid")
        if humanoid and humanoid.Health > 0 then
            table.insert(validEnemies, enemy)
        end
    end
    if #validEnemies == 0 then return nil end
    return validEnemies[math.random(1, #validEnemies)]
end

-- Teleport above enemy safely
local function teleportAboveEnemy(enemy)
    local character = player.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    local enemyHRP = enemy:FindFirstChild("HumanoidRootPart")
    if hrp and enemyHRP then
        hrp.CFrame = enemyHRP.CFrame + Vector3.new(0, 5, 0)
    end
end

-- Fire selected skills
local function useSelectedSkills()
    if not player.Character or #selectedSkills == 0 then return end
    for _, skillName in ipairs(selectedSkills) do
        requestSkill:FireServer(skillName)
    end
end

-- Swing at enemy
local function swingAtEnemy()
    local character = player.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if hrp then
        requestSwing:FireServer({
            clientTime = os.clock(),
            originCFrame = hrp.CFrame
        })
    end
end

--// Loops ------------------------------------------------------

-- Auto Farm
AutoAttackToggle:OnChanged(function(state)
    _G.auto_farm = state
    if state then
        spawn(function()
            while _G.auto_farm do
                if player.Character and player.Character:FindFirstChild("HumanoidRootPart") and hasAliveEnemies() then
                    local enemy = getRandomEnemy()
                    if enemy then
                        local hrp = player.Character.HumanoidRootPart
                        local enemyHRP = enemy:FindFirstChild("HumanoidRootPart")
                        if enemyHRP then
                            if (hrp.Position - enemyHRP.Position).Magnitude > 6 then
                                hrp.CFrame = enemyHRP.CFrame + Vector3.new(0, 5, 0)
                            end
                            swingAtEnemy()
                        end
                    end
                end
                task.wait(0.15)
            end
        end)
    end
end)

-- Auto Skill
AutoSkillToggle:OnChanged(function(state)
    _G.auto_skill = state
    if state then
        spawn(function()
            while _G.auto_skill do
                if player.Character and player.Character:FindFirstChild("Humanoid") and hasAliveEnemies() then
                    useSelectedSkills()
                end
                task.wait(1)
            end
        end)
    end
end)

-- Auto Ultimate
AutoUltimateToggle:OnChanged(function(state)
    _G.auto_ultimate = state
    if state then
        spawn(function()
            while _G.auto_ultimate do
                if player.Character and player.Character:FindFirstChild("Humanoid") and hasAliveEnemies() then
                    requestUltimate:FireServer("Ultimate")
                end
                task.wait(3)
            end
        end)
    end
end)

-- Auto Case (Teleport -> Open instantly -> Wait 4s -> Skip once)
AutoCaseToggle:OnChanged(function(state)
    _G.auto_case = state
    if state then
        spawn(function()
            while _G.auto_case do
                local casePart = workspace:FindFirstChild("Case")
                local USkip = ReplicatedStorage:FindFirstChild("RemoteGUI") and ReplicatedStorage.RemoteGUI:FindFirstChild("USkipActiveEvent")
                
                if casePart and player.Character and player.Character:FindFirstChild("HumanoidRootPart") and USkip then
                    local prompt = casePart:FindFirstChildWhichIsA("ProximityPrompt")
                    if prompt then
                        -- Teleport above the case
                        local hrp = player.Character.HumanoidRootPart
                        if casePart.PrimaryPart then
                            hrp.CFrame = casePart.PrimaryPart.CFrame + Vector3.new(0, 3, 0)
                        else
                            hrp.CFrame = casePart.CFrame + Vector3.new(0, 3, 0)
                        end

                        -- Open case instantly
                        prompt.RequiresLineOfSight = false
                        prompt.HoldDuration = 0
                        prompt.MaxActivationDistance = 50
                        prompt:InputHoldBegin()
                        prompt:InputHoldEnd()

                        -- Wait 4 seconds
                        task.wait(4)

                        -- Fire skip event once
                        USkip:FireServer(true)
                    end
                end

                task.wait(1) -- Wait for new case
            end
        end)
    end
end)

--// MISC TAB -------------------------------------------------------------

-- Auto Join Button
Tabs.Misc:AddButton({
    Title = "Auto Join",
    Description = "Teleport to the server instantly.",
    Callback = function()
        -- Wait until the teleport part exists
        local teleportPart = workspace:WaitForChild("Teleports"):WaitForChild("Teleport", 5)
        local remoteGUI = ReplicatedStorage:WaitForChild("RemoteGUI", 5)
        local UTeleportEvent = remoteGUI and remoteGUI:FindFirstChild("UTeleportConfirmEvent")

        if teleportPart and UTeleportEvent then
            -- Optional: wait for character to load
            if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
                player.CharacterAdded:Wait()
            end
            task.wait(0.5) -- small delay

            -- Fire the remote
            UTeleportEvent:FireServer(teleportPart, 1, "Normal")
            print("[AUTO JOIN] Teleport Confirmed")
        else
            Window:Dialog({
                Title = "Auto Join",
                Content = "Teleport part or Remote Event not found!",
                Buttons = {{ Title = "OK" }}
            })
        end
    end
})

Tabs.Misc:AddButton({
    Title = "⚡ FPS Boost",
    Description = "Activate balanced FPS boost.",
    Callback = function()
        if _G.FPSBoostActive then
            Window:Dialog({Title = "FPS Boost", Content = "FPS Boost is already active!", Buttons = {{Title = "OK"}}})
            return
        end

        _G.FPSOriginal = {
            GlobalShadows = Lighting.GlobalShadows,
            FogEnd = Lighting.FogEnd,
            Brightness = Lighting.Brightness,
            OutdoorAmbient = Lighting.OutdoorAmbient,
            EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
            EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
            QualityLevel = settings().Rendering.QualityLevel
        }

        Lighting.GlobalShadows = false
        Lighting.FogEnd = 100000
        Lighting.Brightness = 2
        Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
        Lighting.EnvironmentDiffuseScale = 0.2
        Lighting.EnvironmentSpecularScale = 0

        local effectsToDisable = {"BloomEffect","SunRaysEffect","ColorCorrectionEffect","DepthOfFieldEffect","BlurEffect"}
        for _, effect in ipairs(Lighting:GetChildren()) do
            if table.find(effectsToDisable, effect.ClassName) then
                effect.Enabled = false
            end
        end

        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                obj.CastShadow = false
                obj.Reflectance = 0
            elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") then
                obj.Enabled = false
            end
        end

        settings().Rendering.QualityLevel = Enum.QualityLevel.Level02
        _G.FPSBoostActive = true

        Window:Dialog({Title = "FPS Boost Enabled", Content = "Balanced performance mode is now active!", Buttons = {{Title = "OK"}}})
        print("[FPS BOOST] Activated ⚡")
    end
})

--// SETTINGS TAB ---------------------------------------------------------

SaveManager:SetLibrary(Fluent)
InterfaceManager:SetLibrary(Fluent)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({})
InterfaceManager:SetFolder("KVS_Hub")
SaveManager:SetFolder("KVS_Hub/Game")
InterfaceManager:BuildInterfaceSection(Tabs.Settings)
SaveManager:BuildConfigSection(Tabs.Settings)
SaveManager:LoadAutoloadConfig()

--// UI Finalization
Window:SelectTab(1)
Fluent:Notify({Title = "Fluent", Content = "Configuration system ready ✅", Duration = 6})
