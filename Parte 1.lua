-- Server_Part1
-- Contiene el inicio del archivo original y todas las funciones de creación de frutas.
 
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local MarketplaceService = game:GetService("MarketplaceService")

local SpeedBoostEvent = Instance.new("RemoteEvent", ReplicatedStorage)
SpeedBoostEvent.Name = "SpeedBoostEvent"
local InvisibilityEvent = Instance.new("RemoteEvent", ReplicatedStorage)
InvisibilityEvent.Name = "InvisibilityEvent"

local AdminAbuseEvent = Instance.new("RemoteEvent", ReplicatedStorage)
AdminAbuseEvent.Name = "AdminAbuseEvent"

local BrazilianDiscoEvent = Instance.new("RemoteEvent", ReplicatedStorage)
BrazilianDiscoEvent.Name = "BrazilianDiscoEvent"

local BASE_SIZE = Vector3.new(40, 1, 40)
local FRUIT_SIZE = Vector3.new(4, 4, 4)
local WALK_SPEED = 6
local LOCK_LASER_TIME = 60
local FREE_BOOST_DURATION = 15
local SPEED_BOOST_AMOUNT = 30
local FRUIT_SPAWN_DELAY = 8
local TRANSIT_TIME = 3
local GUIDE_ARROW_DURATION = 10
local LEADERBOARD_UPDATE_INTERVAL = 5

local ADMIN_USERNAMES = {"vegetl_t","shabaz3456","Lalito23727"}

local RARITIES = {
Naranja = {
ID = 1001,
Color = Color3.fromRGB(255, 140, 0),
ValueMultiplier = 1,
RarityText = "Naranja Común 🍊",
MoneyValue = 25,
Description = "Una naranja cuadradita y jugosa",
SpawnChance = 40
},
Manzana = {
ID = 1002,
Color = Color3.fromRGB(255, 0, 0),
ValueMultiplier = 5,
RarityText = "Manzana Rara 🍎",
MoneyValue = 125,
Description = "Una manzana crujiente y valiosa",
SpawnChance = 25
},
Uvas = {
ID = 1003,
Color = Color3.fromRGB(128, 0, 128),
ValueMultiplier = 50,
RarityText = "Uvas Místicas 🍇",
MoneyValue = 500,
Description = "Un racimo de uvas de gran valor",
SpawnChance = 15
},
Pina = {
ID = 1004,
Color = Color3.fromRGB(255, 255, 0),
ValueMultiplier = 200,
RarityText = "Piña Épica 🍍",
MoneyValue = 2000,
Description = "Una piña con un núcleo dorado de inmenso valor",
SpawnChance = 8
},
SandiaDorada = {
ID = 1005,
Color = Color3.fromRGB(255, 215, 0),
ValueMultiplier = 500,
RarityText = "Sandía Dorada Legendaria 🟡",
MoneyValue = 5000,
Description = "Una sandía dorada de valor extraordinario",
SpawnChance = 5
},
FrutaDragon = {
ID = 1006,
Color = Color3.fromRGB(138, 43, 226),
ValueMultiplier = 1000,
RarityText = "Fruta del Dragón Mítica 🐉",
MoneyValue = 10000,
Description = "Una fruta mítica con poder de dragón",
SpawnChance = 3
},
EstrellaCosmica = {
ID = 1007,
Color = Color3.fromRGB(255, 20, 147),
ValueMultiplier = 2000,
RarityText = "Estrella Cósmica Divina ⭐",
MoneyValue = 25000,
Description = "Una estrella cósmica de poder divino",
SpawnChance = 2
},
EsferaTiempo = {
ID = 1008,
Color = Color3.fromRGB(0, 255, 255),
ValueMultiplier = 5000,
RarityText = "Esfera del Tiempo Suprema ⌚",
MoneyValue = 50000,
Description = "Una esfera que controla el tiempo mismo",
SpawnChance = 1
}
}

local nextFruitID = 10000

local basesFolder = Instance.new("Folder", Workspace)
basesFolder.Name = "Bases"
local fruitsFolder = Instance.new("Folder", Workspace)
fruitsFolder.Name = "Fruits"
local mapFolder = Instance.new("Folder", Workspace)
mapFolder.Name = "Map"

local playerData = {}
local baseCount = 0
local fruitsInTransit = {}
local isSpawning = false

local brazilianDiscoActive = false
local discoLights = {}
local originalColors = {}

local BASE_POSITIONS = {
{Position = Vector3.new(-80, 0, 80), Orientation = Vector3.new(0, -90, 0)},
{Position = Vector3.new(-80, 0, 0), Orientation = Vector3.new(0, -90, 0)},
{Position = Vector3.new(80, 0, 80), Orientation = Vector3.new(0, 90, 0)},
{Position = Vector3.new(80, 0, 0), Orientation = Vector3.new(0, 90, 0)},
}

local FRUIT_SPAWN_POINT = Vector3.new(0, 3, 100)
local FRUIT_END_POINT = Vector3.new(0, 3, -100)

local SOUND_IDS = {
BackgroundMusic = "rbxassetid://93866902562483",
Purchase = "rbxassetid://10066947742",
CollectMoney = "rbxassetid://1836684482",
FruitGood = "rbxassetid://1846476088",
BrazilianDisco = "rbxassetid://99161894069716"
}

local function IsAdmin(player)
    for _, username in ipairs(ADMIN_USERNAMES) do
        if username:lower() == player.Name:lower() then
            return true
        end
    end
    return false
end

local function playSound(soundId, volume, parent)
    local sound = Instance.new("Sound", parent or Workspace)
    sound.SoundId = soundId
    sound.Volume = volume or 1
    pcall(function() sound:Play() end)
        Debris:AddItem(sound, sound.TimeLength + 1)
    end
    
    local function updateMoneyLabel(player)
        if not player then return end
        local gui = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("MoneyGui")
        if gui and gui:FindFirstChild("moneyLabel") then
            gui.moneyLabel.Text = "Dinero: $" .. (playerData[player] and playerData[player].Money or 0)
        end
    end
    
    local function buyItem(player, itemTable)
        if not player or not itemTable or not playerData[player] then return end
        local money = playerData[player].Money or 0
        if money >= itemTable.Price then
            playerData[player].Money = money - itemTable.Price
            updateMoneyLabel(player)
            playSound(SOUND_IDS.Purchase, 0.5)
            
            if itemTable.Stat == "WalkSpeed" then
                if player.Character and player.Character:FindFirstChildOfClass("Humanoid") then
                    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                    humanoid.WalkSpeed = (humanoid.WalkSpeed or 16) + itemTable.Value
                end
            end
        else
        end
        end
            
            local function createMapPart(size, position, color, material, parent, name, canCollide)
                local part = Instance.new("Part")
                part.Size = size
                part.Position = position
                part.Anchored = true
                part.Color = color
                part.Material = material or Enum.Material.Plastic
                part.Parent = parent
                part.Name = name or "MapPart"
                part.CanCollide = canCollide or true
                return part
            end
            
            local function createOrange()
                local orange = Instance.new("Model")
                orange.Name = "Naranja"
                
                local body = Instance.new("Part")
                body.Size = Vector3.new(2.5, 2.5, 2.5)
                body.Color = RARITIES.Naranja.Color
                body.Material = Enum.Material.Plastic
                body.Shape = Enum.PartType.Ball
                body.Parent = orange
                body.Name = "Body"
                
                local stem = Instance.new("Part")
                stem.Size = Vector3.new(0.5, 0.8, 0.5)
                stem.Color = Color3.fromRGB(139, 69, 19)
                stem.Shape = Enum.PartType.Block
                stem.Parent = orange
                stem.Name = "Stem"
                
                local leaf = Instance.new("Part")
                leaf.Size = Vector3.new(1.2, 0.1, 0.8)
                leaf.Color = Color3.fromRGB(0, 150, 0)
                leaf.Shape = Enum.PartType.Block
                leaf.Parent = orange
                leaf.Name = "Leaf"
                
                local bodyWeld = Instance.new("WeldConstraint")
                bodyWeld.Part0 = body
                bodyWeld.Part1 = stem
                bodyWeld.Parent = orange
                
                local leafWeld = Instance.new("WeldConstraint")
                leafWeld.Part0 = body
                leafWeld.Part1 = leaf
                leafWeld.Parent = orange
                
                stem.CFrame = body.CFrame * CFrame.new(0, 1.65, 0)
                leaf.CFrame = body.CFrame * CFrame.new(0, 1.65, 0) * CFrame.Angles(0, 0, math.rad(45))
                
                return orange
            end
            
            local function createApple()
                local apple = Instance.new("Model")
                apple.Name = "Manzana"
                
                local body = Instance.new("Part")
                body.Size = Vector3.new(2.5, 2.5, 2.5)
                body.Color = RARITIES.Manzana.Color
                body.Material = Enum.Material.Plastic
                body.Shape = Enum.PartType.Block
                body.Parent = apple
                body.Name = "Body"
                
                local stem = Instance.new("Part")
                stem.Size = Vector3.new(0.5, 1, 0.5)
                stem.Color = Color3.fromRGB(139, 69, 19)
                stem.Shape = Enum.PartType.Block
                stem.Parent = apple
                stem.Name = "Stem"
                
                local bodyWeld = Instance.new("WeldConstraint")
                bodyWeld.Part0 = body
                bodyWeld.Part1 = stem
                bodyWeld.Parent = apple
                
                stem.CFrame = body.CFrame * CFrame.new(0, 1.75, 0)
                
                return apple
            end
            
            local function createGrapes()
                local grapes = Instance.new("Model")
                grapes.Name = "Uvas"
                
                local body = Instance.new("Part")
                body.Size = Vector3.new(0.5, 0.5, 0.5)
                body.Color = RARITIES.Uvas.Color
                body.Material = Enum.Material.Plastic
                body.Shape = Enum.PartType.Ball
                body.Parent = grapes
                body.Name = "Body"
                
                local numGrapes = 12
                local grapeParts = {}
                table.insert(grapeParts, body)
                
                local offsets = {
                Vector3.new(0, -0.6, 0), Vector3.new(0.5, -0.3, 0), Vector3.new(-0.5, -0.3, 0),
                Vector3.new(0.25, -0.9, 0), Vector3.new(-0.25, -0.9, 0), Vector3.new(0.6, -1.2, 0.2),
                Vector3.new(-0.6, -1.2, 0.2), Vector3.new(0, -1.5, 0), Vector3.new(0.4, -1.5, -0.2),
                Vector3.new(-0.4, -1.5, -0.2), Vector3.new(0.2, -1.8, 0.1), Vector3.new(-0.2, -1.8, 0.1)
                }
                
                for i = 1, numGrapes do
                    local grape = Instance.new("Part")
                    grape.Size = Vector3.new(0.4, 0.4, 0.4)
                    grape.Color = RARITIES.Uvas.Color
                    grape.Material = Enum.Material.Plastic
                    grape.Shape = Enum.PartType.Ball
                    grape.Parent = grapes
                    
                    local weld = Instance.new("WeldConstraint")
                    weld.Part0 = body
                    weld.Part1 = grape
                    weld.Parent = grapes
                    
                    grape.CFrame = body.CFrame * CFrame.new(offsets[i])
                    
                    table.insert(grapeParts, grape)
                end
                
                local stem = Instance.new("Part")
                stem.Size = Vector3.new(0.5, 1, 0.5)
                stem.Color = Color3.fromRGB(139, 69, 19)
                stem.Shape = Enum.PartType.Block
                stem.Parent = grapes
                
                local stemWeld = Instance.new("WeldConstraint")
                stemWeld.Part0 = body
                stemWeld.Part1 = stem
                stemWeld.Parent = grapes
                
                stem.CFrame = body.CFrame * CFrame.new(0, 0.75, 0)
                
                return grapes
            end
            
            local function createPineapple()
                local pineapple = Instance.new("Model")
                pineapple.Name = "Pina"
                
                local body = Instance.new("Part")
                body.Size = Vector3.new(2.5, 5, 2.5)
                body.Color = RARITIES.Pina.Color
                body.Material = Enum.Material.Plastic
                body.Shape = Enum.PartType.Block
                body.Parent = pineapple
                body.Name = "Body"
                
                local crown = Instance.new("Part")
                crown.Size = Vector3.new(2, 2.5, 2)
                crown.Color = Color3.fromRGB(0, 150, 0)
                crown.Shape = Enum.PartType.Block
                crown.Parent = pineapple
                
                local bodyWeld = Instance.new("WeldConstraint")
                bodyWeld.Part0 = body
                bodyWeld.Part1 = crown
                bodyWeld.Parent = pineapple
                
                crown.CFrame = body.CFrame * CFrame.new(0, 3.75, 0)
                
                local numLeaves = 4
                for i = 1, numLeaves do
                    local leaf = Instance.new("Part")
                    leaf.Size = Vector3.new(0.5, 2, 0.5)
                    local angle = math.rad((360/numLeaves) * (i-1))
                    leaf.CFrame = body.CFrame * CFrame.new(0, 2.5, 0) * CFrame.new(2 * math.cos(angle), 0, 2 * math.sin(angle)) * CFrame.Angles(0, angle, math.rad(45))
                    leaf.Color = Color3.fromRGB(0, 150, 0)
                    leaf.Shape = Enum.PartType.Block
                    leaf.Parent = pineapple
                    
                    local weld = Instance.new("WeldConstraint")
                    weld.Part0 = body
                    weld.Part1 = leaf
                    weld.Parent = leaf
                end
                
                return pineapple
            end
            
            local function createWatermelon()
                local watermelon = Instance.new("Model")
                watermelon.Name = "SandiaDorada"
                
                local body = Instance.new("Part")
                body.Size = Vector3.new(4, 3, 4)
                body.Color = RARITIES.SandiaDorada.Color
                body.Material = Enum.Material.Neon
                body.Shape = Enum.PartType.Ball
                body.Parent = watermelon
                body.Name = "Body"
                
                local stem = Instance.new("Part")
                stem.Size = Vector3.new(0.8, 1.2, 0.8)
                stem.Color = Color3.fromRGB(139, 69, 19)
                stem.Shape = Enum.PartType.Block
                stem.Parent = watermelon
                stem.Name = "Stem"
                
                local bodyWeld = Instance.new("WeldConstraint")
                bodyWeld.Part0 = body
                bodyWeld.Part1 = stem
                bodyWeld.Parent = watermelon
                
                stem.CFrame = body.CFrame * CFrame.new(0, 2, 0)
                
                return watermelon
            end
            
            local function createDragonFruit()
                local dragonFruit = Instance.new("Model")
                dragonFruit.Name = "FrutaDragon"
                
                local body = Instance.new("Part")
                body.Size = Vector3.new(3.5, 4, 3.5)
                body.Color = RARITIES.FrutaDragon.Color
                body.Material = Enum.Material.ForceField
                body.Shape = Enum.PartType.Block
                body.Parent = dragonFruit
                body.Name = "Body"
                
                local numScales = 6
                for i = 1, numScales do
                    local scale = Instance.new("Part")
                    scale.Size = Vector3.new(1, 0.5, 1)
                    scale.Color = Color3.fromRGB(255, 0, 255)
                    scale.Material = Enum.Material.Neon
                    scale.Shape = Enum.PartType.Block
                    scale.Parent = dragonFruit
                    
                    local angle = math.rad((360/numScales) * (i-1))
                    scale.CFrame = body.CFrame * CFrame.new(2 * math.cos(angle), 0, 2 * math.sin(angle)) * CFrame.Angles(0, angle, 0)
                    
                    local weld = Instance.new("WeldConstraint")
                    weld.Part0 = body
                    weld.Part1 = scale
                    weld.Parent = dragonFruit
                end
                
                return dragonFruit
            end
            
            local function createCosmicStar()
                local cosmicStar = Instance.new("Model")
                cosmicStar.Name = "EstrellaCosmica"
                
                local body = Instance.new("Part")
                body.Size = Vector3.new(3, 3, 3)
                body.Color = RARITIES.EstrellaCosmica.Color
                body.Material = Enum.Material.Neon
                body.Shape = Enum.PartType.Ball
                body.Parent = cosmicStar
                body.Name = "Body"
                
                local numPoints = 5
                for i = 1, numPoints do
                    local point = Instance.new("Part")
                    point.Size = Vector3.new(0.5, 2, 0.5)
                    point.Color = Color3.fromRGB(255, 255, 0)
                    point.Material = Enum.Material.Neon
                    point.Shape = Enum.PartType.Block
                    point.Parent = cosmicStar
                    
                    local angle = math.rad((360/numPoints) * (i-1))
                    point.CFrame = body.CFrame * CFrame.new(2.5 * math.cos(angle), 0, 2.5 * math.sin(angle)) * CFrame.Angles(0, angle, math.rad(45))
                    
                    local weld = Instance.new("WeldConstraint")
                    weld.Part0 = body
                    weld.Part1 = point
                    weld.Parent = cosmicStar
                end
                
                return cosmicStar
            end
            
            local function createTimeSphere()
                local timeSphere = Instance.new("Model")
                timeSphere.Name = "EsferaTiempo"
                
                local body = Instance.new("Part")
                body.Size = Vector3.new(5, 5, 5)
                body.Color = RARITIES.EsferaTiempo.Color
                body.Material = Enum.Material.Glass
                body.Shape = Enum.PartType.Ball
                body.Transparency = 0.3
                body.Parent = timeSphere
                body.Name = "Body"
                
                local numRings = 3
                for i = 1, numRings do
                    local ring = Instance.new("Part")
                    ring.Size = Vector3.new(6 + i, 0.2, 6 + i)
                    ring.Color = Color3.fromRGB(0, 200, 255)
                    ring.Material = Enum.Material.Neon
                    ring.Shape = Enum.PartType.Cylinder
                    ring.Parent = timeSphere
                    
                    local angle = math.rad(60 * i)
                    ring.CFrame = body.CFrame * CFrame.Angles(angle, 0, 0)
                    
                    local weld = Instance.new("WeldConstraint")
                    weld.Part0 = body
                    weld.Part1 = ring
                    weld.Parent = timeSphere
                end
                
                return timeSphere
            end
            
            local function createFruit(pos)
                local rarityNames = {}
                local totalWeight = 0
                
                for name, data in pairs(RARITIES) do
                    table.insert(rarityNames, name)
                    totalWeight = totalWeight + data.SpawnChance
                end
                
                local randomNumber = math.random() * totalWeight
                local selectedRarityName = rarityNames[1]
                local cumulativeWeight = 0
                
                for name, data in pairs(RARITIES) do
                    cumulativeWeight = cumulativeWeight + data.SpawnChance
                    if randomNumber <= cumulativeWeight then
                        selectedRarityName = name
                        break
                    end
                end
                
                local rarityData = RARITIES[selectedRarityName]
                local fruitValue = rarityData.MoneyValue
                
                local fruit
                
                if selectedRarityName == "Naranja" then
                    fruit = createOrange()
                elseif selectedRarityName == "Manzana" then
                    fruit = createApple()
                elseif selectedRarityName == "Uvas" then
                    fruit = createGrapes()
                elseif selectedRarityName == "Pina" then
                    fruit = createPineapple()
                elseif selectedRarityName == "SandiaDorada" then
                    fruit = createWatermelon()
                elseif selectedRarityName == "FrutaDragon" then
                    fruit = createDragonFruit()
                elseif selectedRarityName == "EstrellaCosmica" then
                    fruit = createCosmicStar()
                elseif selectedRarityName == "EsferaTiempo" then
                    fruit = createTimeSphere()
                end
                
                if not fruit then
                    return nil
                end
                
                fruit.Name = selectedRarityName
                local body = fruit:FindFirstChild("Body")
                if not body then 
                    fruit:Destroy()
                    return nil
                end
                
                fruit.PrimaryPart = body
                fruit.Parent = fruitsFolder
                
                if fruit.PrimaryPart then
                    fruit:SetPrimaryPartCFrame(CFrame.new(pos))
                else
                    fruit:Destroy()
                    return nil
                end
                
                local valueGui = Instance.new("BillboardGui")
                valueGui.Size = UDim2.new(0, 120, 0, 60)
                valueGui.StudsOffset = Vector3.new(0, 4, 0)
                valueGui.AlwaysOnTop = true
                valueGui.Adornee = body
                valueGui.Parent = fruit
                
                local rarityLabel = Instance.new("TextLabel")
                rarityLabel.Size = UDim2.new(1, 0, 0.5, 0)
                rarityLabel.Position = UDim2.new(0, 0, 0, 0)
                rarityLabel.Text = rarityData.RarityText
                rarityLabel.TextScaled = true
                rarityLabel.Font = Enum.Font.SourceSansBold
                rarityLabel.BackgroundTransparency = 1
                rarityLabel.TextColor3 = rarityData.Color
                rarityLabel.Parent = valueGui
                
                local valueLabel = Instance.new("TextLabel")
                valueLabel.Size = UDim2.new(1, 0, 0.5, 0)
                valueLabel.Position = UDim2.new(0, 0, 0.5, 0)
                valueLabel.Text = "$" .. fruitValue
                valueLabel.TextScaled = true
                valueLabel.Font = Enum.Font.SourceSansBold
                valueLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
                valueLabel.BackgroundTransparency = 1
                valueLabel.Parent = valueGui
                
                local prompt = Instance.new("ProximityPrompt")
                prompt.ActionText = "Comprar - $" .. fruitValue
                prompt.ObjectText = rarityData.RarityText
                prompt.HoldDuration = 1
                prompt.MaxActivationDistance = 8
                prompt.Parent = body
                
                nextFruitID = nextFruitID + 1
                fruit:SetAttribute("Value", fruitValue)
                fruit:SetAttribute("Rarity", selectedRarityName)
                fruit:SetAttribute("FruitID", nextFruitID)
                fruit:SetAttribute("UniqueID", rarityData.ID)
                
                prompt.Triggered:Connect(function(player)
                    if fruit and fruit.Parent and fruit.Parent == fruitsFolder and not table.find(fruitsInTransit, fruit) then
                        local data = playerData[player]
                        if not data then
                            return
                        end
                        
                        if data.Money < fruitValue then
                            local gui = player.PlayerGui:FindFirstChild("ErrorNotification")
                            if gui then gui:Destroy() end
                            
                            gui = Instance.new("ScreenGui")
                            gui.Name = "ErrorNotification"
                            gui.Parent = player.PlayerGui
                            
                            local notification = Instance.new("TextLabel")
                            notification.Size = UDim2.new(0.4, 0, 0.1, 0)
                            notification.Position = UDim2.new(0.3, 0, 0.45, 0)
                            notification.Text = "❌ Dinero insuficiente! Necesitas $" .. fruitValue
                            notification.TextScaled = true
                            notification.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
                            notification.TextColor3 = Color3.fromRGB(255, 255, 255)
                            notification.Parent = gui
                            
                            task.delay(3, function()
                                if gui then gui:Destroy() end
                            end)
                            return
                        end
                        
                        prompt:Destroy()
                        table.insert(fruitsInTransit, fruit)
                        
                        local targetQuad = nil
                        for i = 1, 6 do
                            local quadName = "FruitQuad" .. i
                            local quad = data.Base:FindFirstChild(quadName)
                            if quad and not quad:FindFirstChild("Fruit") then
                                targetQuad = quad
                                break
                            end
                        end
                        
                        if not targetQuad then
                            local index = table.find(fruitsInTransit, fruit)
                            if index then table.remove(fruitsInTransit, index) end
                            fruit:Destroy()
                            return
                        end
                        
                        local targetPosition = targetQuad.Position + Vector3.new(0, body.Size.Y / 2 + targetQuad.Size.Y / 2, 0)
                        
                        playerData[player].Money = playerData[player].Money - fruitValue
                        updateMoneyLabel(player)
                        playSound(SOUND_IDS.Purchase, 0.5)
                        
                        local tweenInfo = TweenInfo.new(TRANSIT_TIME, Enum.EasingStyle.Linear)
                        local tween = TweenService:Create(fruit.PrimaryPart, tweenInfo, {Position = targetPosition})
                        
                        tween.Completed:Connect(function()
                            local primaryPart = fruit.PrimaryPart
                            primaryPart.CanCollide = true
                            primaryPart.Anchored = true
                            
                            fruit.Parent = targetQuad
                            
                            local incomePerSecond = math.floor(fruitValue * 0.1)
                            fruit:SetAttribute("IncomeRate", incomePerSecond)
                            fruit:SetAttribute("Owner", player.UserId)
                            
                            local index = table.find(fruitsInTransit, fruit)
                            if index then
                                table.remove(fruitsInTransit, index)
                            end
                        end)
                        tween:Play()
                    end
                end)
                
                return fruit
            end
            
            _G.Brainrots_Share = {
            Players = Players,
            Workspace = Workspace,
            TweenService = TweenService,
            RunService = RunService,
            ReplicatedStorage = ReplicatedStorage,
            Debris = game:GetService("Debris"),
            MarketplaceService = MarketplaceService,
            SpeedBoostEvent = SpeedBoostEvent,
            InvisibilityEvent = InvisibilityEvent,
            AdminAbuseEvent = AdminAbuseEvent,
            BrazilianDiscoEvent = BrazilianDiscoEvent,
            BASE_SIZE = BASE_SIZE,
            FRUIT_SIZE = FRUIT_SIZE,
            WALK_SPEED = WALK_SPEED,
            LOCK_LASER_TIME = LOCK_LASER_TIME,
            FREE_BOOST_DURATION = FREE_BOOST_DURATION,
            SPEED_BOOST_AMOUNT = SPEED_BOOST_AMOUNT,
            FRUIT_SPAWN_DELAY = FRUIT_SPAWN_DELAY,
            TRANSIT_TIME = TRANSIT_TIME,
            GUIDE_ARROW_DURATION = GUIDE_ARROW_DURATION,
            LEADERBOARD_UPDATE_INTERVAL = LEADERBOARD_UPDATE_INTERVAL,
            ADMIN_USERNAMES = ADMIN_USERNAMES,
            RARITIES = RARITIES,
            nextFruitID = nextFruitID,
            basesFolder = basesFolder,
            fruitsFolder = fruitsFolder,
            mapFolder = mapFolder,
            playerData = playerData,
            baseCount = baseCount,
            fruitsInTransit = fruitsInTransit,
            isSpawning = isSpawning,
            brazilianDiscoActive = brazilianDiscoActive,
            discoLights = discoLights,
            originalColors = originalColors,
            BASE_POSITIONS = BASE_POSITIONS,
            FRUIT_SPAWN_POINT = FRUIT_SPAWN_POINT,
            FRUIT_END_POINT = FRUIT_END_POINT,
            SOUND_IDS = SOUND_IDS,
            IsAdmin = IsAdmin,
            playSound = playSound,
            updateMoneyLabel = updateMoneyLabel,
            buyItem = buyItem,
            createMapPart = createMapPart,
            createOrange = createOrange,
            createApple = createApple,
            createGrapes = createGrapes,
            createPineapple = createPineapple,
            createWatermelon = createWatermelon,
            createDragonFruit = createDragonFruit,
            createCosmicStar = createCosmicStar,
            createTimeSphere = createTimeSphere,
            createFruit = createFruit
            }
            
            -- Fin de Server_Part1
            
            -- RedOrb_GlobalBlast_Fatal.lua
            -- Pegar en ServerScriptService (reemplaza el script anterior)
            
            local Players = game:GetService("Players")
            local Debris = game:GetService("Debris")
            local RunService = game:GetService("RunService")
            
            -- ====== CONFIGURACIÓN ======
            local ORB_NAME = "RedOrb"
            local ORB_SIZE = 8
            local ORB_SPEED = 280
            local ORB_ROT_SPEED = 25
            local ORB_SPAWN_HEIGHT = 120
            local ORB_PATH_INTERVAL = 0.6
            
            local DURATION = 20               -- segundos hasta la explosión global
            local WARNING_BEFORE = 3
            
            -- EXPLOSIÓN GLOBAL (visual)
            local SKY_EXPLOSION_POSITION = Vector3.new(0, 600, 0) -- posición de la gran explosión en el cielo
            local SKY_EXPLOSION_RADIUS = 300                      -- radio visual (studs)
            local SKY_PARTICLE_LIFETIME = 6
            
            -- DAÑO
            local INSTANT_KILL = true        -- si true: ajusta la salud de todos a 0 (muerte instantánea)
            local EXPLOSION_DAMAGE = 9999    -- daño por si decides no usar INSTANT_KILL
            local EXPLOSION_RADIUS = 40      -- radio nominal de las explosiones cerca de jugadores
            
            -- BLAST (cuidado: puede romper el mundo)
            local SKIP_WORLD_DAMAGE = true   -- true = BlastPressure = 0 (no rompe el mapa); false = aplica presión física
            local BLAST_PRESSURE_IF_ENABLED = 1e6
            
            local ORB_SOUND_ID = "rbxassetid://7260960532"
            local GLOBAL_EXPLOSION_SOUND = "rbxassetid://138186576"
            
            local MAX_ORB_LIFETIME = DURATION + 6
            
            -- ====== FUNCIONES AUXILIARES ======
            local function randomPositionAround(center, radius)
                local theta = math.random() * 2 * math.pi
                local r = math.random() * radius
                return Vector3.new(center.X + math.cos(theta) * r, center.Y + math.random(-6,6), center.Z + math.sin(theta) * r)
            end
            
            local function killAllPlayers()
                for _, pl in pairs(Players:GetPlayers()) do
                    local char = pl.Character
                    if char then
                        local hum = char:FindFirstChildOfClass("Humanoid")
                        if hum then
                            if INSTANT_KILL then
                                -- muerte instantánea
                                hum.Health = 0
                            else
                                hum:TakeDamage(EXPLOSION_DAMAGE)
                            end
                        end
                    end
                end
            end
            
            -- ====== CREAR ORB ======
            local function createOrb(spawnPos)
                local existing = workspace:FindFirstChild(ORB_NAME)
                if existing then existing:Destroy() end
                
                local orb = Instance.new("Part")
                orb.Name = ORB_NAME
                orb.Shape = Enum.PartType.Ball
                orb.Size = Vector3.new(ORB_SIZE, ORB_SIZE, ORB_SIZE)
                orb.Position = spawnPos
                orb.Anchored = false
                orb.CanCollide = false
                orb.Material = Enum.Material.Neon
                orb.BrickColor = BrickColor.new("Really red")
                orb.Parent = workspace
                
                local light = Instance.new("PointLight")
                light.Color = Color3.fromRGB(255, 40, 40)
                light.Range = math.max(ORB_SIZE * 6, 30)
                light.Brightness = 6
                light.Parent = orb
                
                local pe = Instance.new("ParticleEmitter")
                pe.Texture = "rbxassetid://26356446"
                pe.Rate = 250
                pe.Lifetime = NumberRange.new(0.2, 0.7)
                pe.Speed = NumberRange.new(6, 24)
                pe.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
                pe.Parent = orb
                
                local s = Instance.new("Sound")
                s.SoundId = ORB_SOUND_ID
                s.Looped = true
                s.Volume = 0.9
                s.Parent = orb
                s:Play()
                
                local ang = Instance.new("BodyAngularVelocity")
                ang.MaxTorque = Vector3.new(1e6,1e6,1e6)
                ang.AngularVelocity = Vector3.new(math.random(-ORB_ROT_SPEED, ORB_ROT_SPEED), math.random(-ORB_ROT_SPEED, ORB_ROT_SPEED), math.random(-ORB_ROT_SPEED, ORB_ROT_SPEED))
                ang.Parent = orb
                
                local bv = Instance.new("BodyVelocity")
                bv.MaxForce = Vector3.new(1e6,1e6,1e6)
                bv.Velocity = Vector3.new(0,0,0)
                bv.Parent = orb
                
                return orb, bv, ang, s
            end
            
            -- ====== MOVIMIENTO ======
            local function runOrbMovement(orb, bv)
                local startTime = tick()
                while orb and orb.Parent and tick() - startTime < MAX_ORB_LIFETIME do
                    local targetPos = nil
                    local pls = Players:GetPlayers()
                    if #pls > 0 and math.random() < 0.85 then
                        local p = pls[math.random(1,#pls)]
                        if p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                            targetPos = p.Character.HumanoidRootPart.Position + Vector3.new(math.random(-6,6), math.random(8,20), math.random(-6,6))
                        end
                    end
                    if not targetPos then
                        local center = workspace:FindFirstChild("SpawnLocation") and workspace.SpawnLocation.Position or Vector3.new(0,0,0)
                        targetPos = randomPositionAround(center, 300)
                        targetPos = Vector3.new(targetPos.X, math.clamp(targetPos.Y, 30, ORB_SPAWN_HEIGHT + 40), targetPos.Z)
                    end
                    
                    local dir = (targetPos - orb.Position)
                    local distance = dir.Magnitude
                    if distance > 1 then
                        local desiredVel = dir.unit * ORB_SPEED
                        bv.Velocity = desiredVel
                    else
                        bv.Velocity = Vector3.new(0, 0, 0)
                    end
                    
                    task.wait(ORB_PATH_INTERVAL)
                end
            end
            
            -- ====== EXPLOSIÓN EN EL CIELO + MUERTE GLOBAL ======
            local function skyMegaExplosionAndKill(originOrb)
                -- sonido grande
                local gSound = Instance.new("Sound")
                gSound.SoundId = GLOBAL_EXPLOSION_SOUND
                gSound.Volume = 1
                gSound.Parent = workspace
                gSound:Play()
                Debris:AddItem(gSound, 6)
                
                -- GRAN efecto visual en el cielo (part que hará de emisor)
                local skyPart = Instance.new("Part")
                skyPart.Name = "SkyExplosionCore"
                skyPart.Anchored = true
                skyPart.CanCollide = false
                skyPart.Transparency = 1
                skyPart.Size = Vector3.new(6,6,6)
                skyPart.Position = SKY_EXPLOSION_POSITION
                skyPart.Parent = workspace
                Debris:AddItem(skyPart, SKY_PARTICLE_LIFETIME + 1)
                
                -- Partículas masivas para que se vea enorme
                local bigP = Instance.new("ParticleEmitter")
                bigP.Texture = "rbxassetid://243660379" -- efecto de explosión grande
                bigP.Rate = 4000
                bigP.Lifetime = NumberRange.new(0.6, 2)
                bigP.Speed = NumberRange.new(80, 220)
                bigP.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 5), NumberSequenceKeypoint.new(1, 40)})
                bigP.Parent = skyPart
                Debris:AddItem(bigP, SKY_PARTICLE_LIFETIME)
                
                -- luz intensa al explotar
                local flash = Instance.new("PointLight")
                flash.Range = SKY_EXPLOSION_RADIUS * 2
                flash.Brightness = 15
                flash.Color = Color3.fromRGB(255,200,80)
                flash.Parent = skyPart
                Debris:AddItem(flash, 0.8)
                
                -- pequeña onda de sonido/ruido: opción para múltiples sonidos
                -- MÁTALOS A TODOS (salud = 0) para garantizar la muerte
                killAllPlayers()
                
                -- además, para realismo, generamos explosiones cerca de cada jugador (visual)
                for _, pl in pairs(Players:GetPlayers()) do
                    if pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") then
                        local hrp = pl.Character.HumanoidRootPart
                        local explPos = hrp.Position + Vector3.new(0,2,0)
                        
                        local explosion = Instance.new("Explosion")
                        explosion.Position = explPos
                        explosion.BlastRadius = EXPLOSION_RADIUS
                        explosion.BlastPressure = (SKIP_WORLD_DAMAGE and 0 or BLAST_PRESSURE_IF_ENABLED)
                        explosion.Parent = workspace
                        
                        -- puff visual
                        local puff = Instance.new("Part")
                        puff.Anchored = true
                        puff.CanCollide = false
                        puff.Transparency = 1
                        puff.Size = Vector3.new(EXPLOSION_RADIUS*2, 2, EXPLOSION_RADIUS*2)
                        puff.Position = explPos
                        puff.Parent = workspace
                        
                        local p = Instance.new("ParticleEmitter")
                        p.Texture = "rbxassetid://26356446"
                        p.Rate = 1200
                        p.Lifetime = NumberRange.new(0.6, 1.8)
                        p.Speed = NumberRange.new(30, 80)
                        p.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 6)})
                        p.Parent = puff
                        Debris:AddItem(puff, 4)
                    end
                end
                
                -- efecto final en la posición del orb (si todavía existe)
                if originOrb and originOrb.Parent then
                    local finalEx = Instance.new("Explosion")
                    finalEx.Position = originOrb.Position
                    finalEx.BlastRadius = SKY_EXPLOSION_RADIUS * 0.6
                    finalEx.BlastPressure = (SKIP_WORLD_DAMAGE and 0 or BLAST_PRESSURE_IF_ENABLED)
                    finalEx.Parent = workspace
                end
            end
            
            -- ====== EJECUCIÓN PRINCIPAL ======
            spawn(function()
                local center = workspace:FindFirstChild("SpawnLocation") and workspace.SpawnLocation.Position or Vector3.new(0,0,0)
                local spawnPos = Vector3.new(center.X, ORB_SPAWN_HEIGHT, center.Z)
                local orb, bv, ang, s = createOrb(spawnPos)
                
                -- mover orb en background
                task.spawn(function()
                    runOrbMovement(orb, bv)
                end)
                
                -- espera con aviso
                local startTime = tick()
                local endTime = startTime + DURATION
                
                while tick() < endTime - WARNING_BEFORE do
                    task.wait(0.35)
                    if not orb or not orb.Parent then break end
                end
                
                -- aviso final (parpadeo y sonido)
                if orb and orb.Parent then
                    local warnS = Instance.new("Sound")
                    warnS.SoundId = "rbxassetid://18435240"
                    warnS.Volume = 1.2
                    warnS.Parent = orb
                    warnS:Play()
                    Debris:AddItem(warnS, 4)
                    
                    local light = orb:FindFirstChildOfClass("PointLight")
                    if light then
                        local original = light.Brightness
                        for i=1,10 do
                            light.Brightness = original * (i%2==0 and 3 or 0.2)
                            task.wait(0.10)
                        end
                        light.Brightness = original
                    end
                end
                
                -- espera hasta el tiempo exacto
                while tick() < endTime do task.wait(0.06) end
                
                -- parar orb y efectos
                if bv and bv.Parent then bv.Velocity = Vector3.new(0,0,0) end
                if s then s:Stop() end
                if ang and ang.Parent then ang:Destroy() end
                
                -- ejecutar mega-explosión en el cielo y matar a todos
                skyMegaExplosionAndKill(orb)
                
                -- limpieza final
                if orb and orb.Parent then
                    Debris:AddItem(orb, 4)
                end
            end)
            
            -- GlobalCinematicManager.lua (ServerScriptService)
            -- Orquesta las cinemáticas globales: inicial -> luces -> madera -> blackout -> restore
            local ReplicatedStorage = game:GetService("ReplicatedStorage")
            local Players = game:GetService("Players")
            local Debris = game:GetService("Debris")
            local RunService = game:GetService("RunService")
            
            -- RemoteEvent (se crea si no existe)
            local EVT_NAME = "GlobalCinematicEvent"
            local evt = ReplicatedStorage:FindFirstChild(EVT_NAME)
            if not evt then
                evt = Instance.new("RemoteEvent")
                evt.Name = EVT_NAME
                evt.Parent = ReplicatedStorage
            end
            
            -- ================== CONFIGURACIÓN (AJUSTA SI QUIERES) ==================
            local WAIT_FOR_ALL_PLAYERS_OR_TIMEOUT = 8    -- esperar a que TODOS reporten fin de la 1ª cinemática (s), sino timeout
            local WAIT_AFTER_FIRST_FINISH = 10          -- espera después de la 1ª cinemática (s) -> luces
            local LIGHTS_CINEMATIC_DURATION = 12        -- duración cinemática de luces (s)
            local LIGHT_ORBS_COUNT = 36                 -- cuántas luces spawnear (visual)
            local LIGHT_ORBS_RADIUS = 220
            local LIGHT_ORBS_HEIGHT = 60
            
            local WAIT_AFTER_LIGHTS = 6                 -- espera entre luces y maderas (s)
            local WOOD_DURATION = 6                     -- tiempo visual de caída/explosión de maderas (s)
            local WOOD_PIECES_PER_PLAYER = 28           -- tablas por jugador (multiplica por jugadores)
            local WOOD_SPAWN_RADIUS = 250
            local WOOD_SPAWN_HEIGHT = 160
            
            local FINAL_BLACK_DURATION = 2.4            -- fade final (s)
            
            -- Sonido que pediste para cada madera al impactar (ID proporcionado)
            local WOOD_SOUND_ID = "rbxassetid://99345026012988"
            
            -- LIMITES para evitar lag
            local MAX_LIGHT_ORBS = 80
            local MAX_WOOD_PIECES = 700
            
            -- ================== ESTADO ==================
            local finishedPlayers = {} -- players que completaron la primera cinemática
            
            -- ================== FUNCIONES AUXILIARES ==================
            local function getMapCenter()
                local spawn = workspace:FindFirstChild("SpawnLocation")
                if spawn and spawn:IsA("BasePart") then
                    return spawn.Position
                else
                    return Vector3.new(0, 0, 0)
                end
            end
            
            -- Spawnea orbes luminosos (solo visual)
            local function spawnLightOrbs(count, center, radius, height, lifetime)
                count = math.clamp(count, 1, MAX_LIGHT_ORBS)
                local parts = {}
                for i = 1, count do
                    local angle = (i / count) * math.pi * 2
                    local r = radius * (0.6 + 0.4 * math.random())
                    local pos = center + Vector3.new(math.cos(angle) * r, height + math.random(-8,8), math.sin(angle) * r)
                    
                    local orb = Instance.new("Part")
                    orb.Name = "LightOrb_Cinematic"
                    orb.Size = Vector3.new(6,6,6)
                    orb.Shape = Enum.PartType.Ball
                    orb.Anchored = true
                    orb.CanCollide = false
                    orb.Position = pos
                    orb.Material = Enum.Material.Neon
                    orb.BrickColor = BrickColor.new("Institutional white")
                    orb.Parent = workspace
                    
                    local light = Instance.new("PointLight", orb)
                    light.Range = 60 + math.random(0,50)
                    light.Brightness = 6 + math.random() * 6
                    -- color aleatorio útil para efecto Kimetsu-like (usa HSV para variedad)
                    local h = math.random()
                    local s = 0.8
                    local v = 1
                    light.Color = Color3.fromHSV(h, s, v)
                    
                    local pe = Instance.new("ParticleEmitter", orb)
                    pe.Texture = "rbxassetid://243660379"
                    pe.Rate = 300
                    pe.Lifetime = NumberRange.new(0.6, 1.6)
                    pe.Speed = NumberRange.new(10, 40)
                    pe.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(1, 6)})
                    
                    Debris:AddItem(orb, lifetime + 1)
                    table.insert(parts, orb)
                end
                return parts
            end
            
            -- Crear piezas de madera y hacer que caigan / inunden el mapa (visual).
            local function spawnWoodPieces(totalPieces, center, radius, height)
                totalPieces = math.clamp(totalPieces, 1, MAX_WOOD_PIECES)
                local spawned = {}
                
                for i = 1, totalPieces do
                    local theta = math.random() * 2 * math.pi
                    local r = math.random() * radius
                    local x = center.X + math.cos(theta) * r
                    local z = center.Z + math.sin(theta) * r
                    local spawnPos = Vector3.new(x, height + math.random(0,30), z)
                    
                    local plank = Instance.new("Part")
                    plank.Size = Vector3.new(6 + math.random()*6, 1.2 + math.random()*2, 2 + math.random()*4)
                    plank.Position = spawnPos
                    plank.Anchored = false
                    plank.CanCollide = true
                    plank.Material = Enum.Material.WoodPlanks
                    plank.BrickColor = BrickColor.new("Reddish brown")
                    plank.Name = "WoodPlank_Cinematic"
                    plank.Parent = workspace
                    
                    -- rotación y velocidad inicial
                    plank.RotVelocity = Vector3.new(math.random(-6,6), math.random(-6,6), math.random(-6,6))
                    plank.Velocity = Vector3.new(math.random(-12,12), -40 - math.random()*80, math.random(-12,12))
                    
                    -- SONIDO que se reproducirá al tocar el suelo (solo 1 vez por tabla)
                    local snd = Instance.new("Sound")
                    snd.Name = "WoodImpactSound"
                    snd.SoundId = WOOD_SOUND_ID
                    snd.Volume = 1
                    snd.Looped = false
                    snd.Parent = plank
                    
                    local played = false
                    local conn
                    conn = plank.Touched:Connect(function(hit)
                        if played then return end
                        if not hit or not hit.Parent then return end
                        -- evitar disparar por colisión entre tablas cinemáticas
                        if hit.Name == "WoodPlank_Cinematic" and hit:IsDescendantOf(workspace) then
                            return
                        end
                        -- Preferimos reproducir solo al tocar partes ancladas (terreno/estructura) para sonar como "impacto"
                        if hit:IsA("BasePart") and hit.Anchored == true then
                            played = true
                            pcall(function() snd:Play() end)
                                Debris:AddItem(snd, 6)
                                if conn then conn:Disconnect() end
                            end
                        end)
                        
                        table.insert(spawned, plank)
                    end
                    
                    -- limpieza automática
                    for _, p in pairs(spawned) do
                        Debris:AddItem(p, 40 + math.random()*20)
                    end
                    return spawned
                end
                
                -- Orquestador principal que se ejecuta después de que terminen la 1ª cinemática
                local function orchestrateAfterFirstFinish()
                    wait(WAIT_AFTER_FIRST_FINISH)
                    local center = getMapCenter()
                    
                    -- 1) Orden a clientes: iniciar cinemática de luces (cámara sincronizada en cada cliente)
                    evt:FireAllClients("StartLightsCinematic", {
                    duration = LIGHTS_CINEMATIC_DURATION,
                    center = center
                    })
                    
                    -- 2) Spawnear orbes luminosos visibles en el mundo
                    spawnLightOrbs(LIGHT_ORBS_COUNT, center, LIGHT_ORBS_RADIUS, LIGHT_ORBS_HEIGHT, LIGHTS_CINEMATIC_DURATION + 2)
                    
                    wait(LIGHTS_CINEMATIC_DURATION + 0.5)
                    wait(WAIT_AFTER_LIGHTS)
                    
                    -- 3) Secuencia madera: calcular cuántas tablas spawnear
                    local playersCount = math.max(1, #Players:GetPlayers())
                    local totalWood = math.clamp(playersCount * WOOD_PIECES_PER_PLAYER, 40, MAX_WOOD_PIECES)
                    
                    -- avisar clientes para reproducir UI/sonidos locales
                    evt:FireAllClients("StartWoodCinematic", {
                    duration = WOOD_DURATION,
                    totalWood = totalWood
                    })
                    
                    -- spawnear tablas desde el servidor (visual)
                    spawnWoodPieces(totalWood, center, WOOD_SPAWN_RADIUS, WOOD_SPAWN_HEIGHT)
                    
                    wait(WOOD_DURATION + 0.8)
                    
                    -- 4) Fade final en todos los clientes
                    evt:FireAllClients("FinalBlackout", { duration = FINAL_BLACK_DURATION })
                    
                    wait(FINAL_BLACK_DURATION + 0.5)
                    
                    -- reset state
                    finishedPlayers = {}
                end
                
                -- Evento que recibe cuando el cliente termina la primera cinemática
                evt.OnServerEvent:Connect(function(player, cmd, data)
                    if cmd == "FirstCinematicDone" then
                        finishedPlayers[player] = true
                        
                        -- comprobar si todos listos
                        local allReady = true
                        local currentPlayers = Players:GetPlayers()
                        for _, pl in ipairs(currentPlayers) do
                            if not finishedPlayers[pl] then allReady = false break end
                        end
                        
                        if allReady then
                            spawn(function() orchestrateAfterFirstFinish() end)
                                return
                            end
                            
                            -- si no todos, iniciamos un timeout para que no espere indefinidamente
                            spawn(function()
                                wait(WAIT_FOR_ALL_PLAYERS_OR_TIMEOUT)
                                -- si hay al menos uno que terminó, ejecutamos la secuencia para los que sí
                                local anyFinished = false
                                for _ in pairs(finishedPlayers) do anyFinished = true break end
                                if anyFinished then
                                    orchestrateAfterFirstFinish()
                                end
                            end)
                        end
                    end)
                    
                    -- Limpieza si jugador sale
                    Players.PlayerRemoving:Connect(function(pl)
                        finishedPlayers[pl] = nil
                    end)
                    
                    print("[GlobalCinematicManager] Listo. Esperando señales de clientes (FirstCinematicDone).")
                    
                    -- Script: BlueFantasyAtmosphere.lua
                    -- Colocar en ServerScriptService
                    
                    local Lighting = game:GetService("Lighting")
                    
                    -- Limpieza de Lighting
                    for _, obj in pairs(Lighting:GetChildren()) do
                        if obj:IsA("Atmosphere") or obj:IsA("BloomEffect") or obj:IsA("ColorCorrectionEffect")
                            or obj:IsA("SunRaysEffect") or obj:IsA("BlurEffect") or obj:IsA("DepthOfFieldEffect") then
                            obj:Destroy()
                        end
                    end
                    
                    -- Ajustes generales
                    Lighting.ClockTime = 14
                    Lighting.Brightness = 2
                    Lighting.GlobalShadows = true
                    Lighting.OutdoorAmbient = Color3.fromRGB(100, 120, 140)
                    Lighting.FogStart = 30
                    Lighting.FogEnd = 200
                    Lighting.FogColor = Color3.fromRGB(90, 120, 160)
                    
                    -- Atmosphere
                    local atmosphere = Instance.new("Atmosphere")
                    atmosphere.Name = "BlueFantasyAtmosphere"
                    atmosphere.Density = 0.55
                    atmosphere.Offset = 0.1
                    atmosphere.Color = Color3.fromRGB(120, 150, 200) -- azul suave
                    atmosphere.Glare = 0.25
                    atmosphere.Haze = 2
                    atmosphere.Parent = Lighting
                    
                    -- ColorCorrection (toque azulado místico)
                    local cc = Instance.new("ColorCorrectionEffect")
                    cc.Name = "BlueFantasyCC"
                    cc.Brightness = 0.05
                    cc.Contrast = 0.1
                    cc.Saturation = -0.05
                    cc.TintColor = Color3.fromRGB(180, 200, 255) -- azul clarito
                    cc.Parent = Lighting
                    
                    -- Bloom (resplandor suave)
                    local bloom = Instance.new("BloomEffect")
                    bloom.Name = "BlueFantasyBloom"
                    bloom.Intensity = 1.2
                    bloom.Size = 25
                    bloom.Threshold = 0.8
                    bloom.Parent = Lighting
                    
                    -- SunRays (rayos de luz azulados)
                    local sunrays = Instance.new("SunRaysEffect")
                    sunrays.Name = "BlueFantasySunRays"
                    sunrays.Intensity = 0.6
                    sunrays.Spread = 0.4
                    sunrays.Parent = Lighting
                    
                    -- Blur (ligero desenfoque para fantasía)
                    local blur = Instance.new("BlurEffect")
                    blur.Name = "BlueFantasyBlur"
                    blur.Size = 3
                    blur.Parent = Lighting
                    
                    -- DepthOfField (profundidad mística)
                    local dof = Instance.new("DepthOfFieldEffect")
                    dof.Name = "BlueFantasyDOF"
                    dof.FocusDistance = 50
                    dof.InFocusRadius = 10
                    dof.FarIntensity = 0.7
                    dof.NearIntensity = 0.15
                    dof.Parent = Lighting
                    
                    print("[BlueFantasyAtmosphere] Ambiente azuloso con neblina aplicado.")
