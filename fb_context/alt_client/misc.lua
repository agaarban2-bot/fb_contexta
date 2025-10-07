local ECM = exports["fb_context"]
local ESX = exports["framework"]:getSharedObject()

local drugSellingActive = false
local spawnedDrugPeds = {}
local spawnThreadActive = false
drugToggle = nil



local itemPrices = {
    weed = {label = "Pochon de Cannabis", min = 40, max = 95, qtyMin = 1, qtyMax = 5},
    coke_pooch = {label = "Pochon de Coke", min = 45, max = 155, qtyMin = 1, qtyMax = 5},
    meth = {label = "Méthamphétamine", min = 85, max = 200, qtyMin = 1, qtyMax = 5}
}



local weathers = {
    "Clear", "Extrasunny", "Clouds", "Overcast", "Rain", "Clearing", "Thunder",
    "Smog", "Foggy", "Xmas", "Halloween", "Snowlight", "Blizzard"
}

local times = {
    { "Matin", 8 }, { "Midi", 12 }, { "Milieu d'après midi", 15 },
    { "Début de soirée", 18 }, { "Nuit", 22 }
}

RegisterNetEvent('esx:playerLoaded', function(xPlayer)
    ESX.PlayerData = xPlayer
end)

RegisterNetEvent('esx:setGroup', function(group)
    if ESX.PlayerData then
        ESX.PlayerData.group = group
    end
end)

CreateThread(function()
    while not ESX.PlayerData or not ESX.PlayerData.group do
        Wait(100)
    end

    print("✔️ Groupe chargé :", ESX.PlayerData.group)

    ECM:Register(function(screenPosition, hitSomething, worldPosition, hitEntity, normalDirection)
        if hitEntity and (IsEntityAPed(hitEntity) or IsEntityAVehicle(hitEntity)) then return end

        drugToggle = ECM:AddCheckboxItem(0, "Mode vente de drogue", drugSellingActive)

        ECM:OnActivate(drugToggle, function()
            local hasDrugs = false
            for itemName in pairs(itemPrices) do
                local count = exports.ox_inventory:Search("count", itemName) or 0
                if count > 0 then
                    hasDrugs = true
                    break
                end
            end
        
            if not hasDrugs then
                ESX.ShowNotification("~w~Tu n'as aucun produit à vendre.")
                drugSellingActive = false 
                return false
            end

            drugSellingActive = not drugSellingActive
        
            if drugSellingActive then
                Notification(nil, "Vente de drogue ~g~activée", 3500)
                StartSpawningCivils()
            else
                Notification(nil, "Vente de drogue ~r~désactivée", 3500)
                StopSpawningCivils()
            end
        end)
        
        if ESX.PlayerData.group == 'fondateur' or ESX.PlayerData.group == 'admin' or ESX.PlayerData.group == 'moderateur' then
            local admin1 = ECM:AddSubmenu(0, "~p~(Admin)~w~ Action")

            local itemTeleport = ECM:AddItem(admin1, "Se TP")
            local itemVehicle = ECM:AddItem(admin1, "Créer un véhicule")
            local itemPed     = ECM:AddItem(admin1, "Créer un PNJ")
            local itemtxAdmin = ECM:AddItem(admin1, "txAdmin")
            local itemCreateExplosion = ECM:AddItem(admin1, "Créer une explosion")
    
            ECM:OnActivate(itemTeleport, function()
                SetEntityCoords(PlayerPedId(), worldPosition)
            end)
    
            ECM:OnActivate(itemCreateExplosion, function()
                AddExplosion(worldPosition, 0, 10.0, true, false, 2.0)
            end)
    
            ECM:OnActivate(itemtxAdmin, function()
                ExecuteCommand("tx")
            end)
    
            local itemTPVeh = ECM:AddItem(admin1, "TP sur un véhicule")
    
            ECM:OnActivate(itemTPVeh, function()
                local vehIdInput = exports["kernel"]:ShowInput('ID du véhicule (Net ID)', false, 320., "small_text")
                local netId = tonumber(vehIdInput)
    
                if netId and NetworkDoesNetworkIdExist(netId) then
                    local veh = NetworkGetEntityFromNetworkId(netId)
                    if DoesEntityExist(veh) and IsEntityAVehicle(veh) then
                        local coords = GetEntityCoords(veh)
                        SetEntityCoords(PlayerPedId(), coords.x, coords.y, coords.z + 1.0) -- +1 pour éviter de clip
                    else
                        Notification(nil, "❌ Ce n'est pas un véhicule valide.", 4000)
                    end
                else
                    Notification(nil, "❌ ID invalide ou inconnu.", 4000)
                end
            end)
    
            local itemTPVehToMe = ECM:AddItem(admin1, "TP un véhicule ici")
    
            ECM:OnActivate(itemTPVehToMe, function()
                local vehIdInput = exports["kernel"]:ShowInput("ID du véhicule (Net ID)", false, 320., "small_text")
                local netId = tonumber(vehIdInput)
    
                if netId and NetworkDoesNetworkIdExist(netId) then
                    ExecuteCommand("tpveh " .. netId)
                else
                    Notification(nil, "❌ ID invalide ou inconnu.", 4000)
                end
            end)
    
            local itemBringPlayer = ECM:AddItem(admin1, "TP un joueur ici")

            ECM:OnActivate(itemBringPlayer, function()
                local playerIdInput = exports["kernel"]:ShowInput("ID du joueur à bring", false, 3, "number")
                local targetId = tonumber(playerIdInput)

                if targetId then
                    ExecuteCommand("bring " .. targetId)
                else
                    Notification(nil, "❌ ID invalide.", 4000)
                end
            end)

    
            local itemSpawnProp = ECM:AddItem(admin1, "Poser un prop")
    
            ECM:OnActivate(itemSpawnProp, function()
                local propName = exports["kernel"]:ShowInput("Nom du prop à poser (ex: prop_barrier_work05)", false, 320., "small_text")
                if not propName or propName == "" then
                    Notification(nil, "❌ Aucun nom de prop entré.", 4000)
                    return
                end
            
                local model = GetHashKey(propName)
            
                if not IsModelInCdimage(model) then
                    Notification(nil, "❌ Modèle invalide ou non existant.", 4000)
                    return
                end
            
                RequestModel(model)
                while not HasModelLoaded(model) do Wait(0) end
            
                local prop = CreateObject(model, worldPosition, true, true, false)
                PlaceObjectOnGroundProperly(prop)
                SetEntityAsMissionEntity(prop, true, true)
                SetModelAsNoLongerNeeded(model)
            
                local coords = GetEntityCoords(prop)
                local heading = GetEntityHeading(prop)
                local frozen = IsEntityPositionFrozen(prop)
                TriggerServerEvent("admin:savePlacedProp", model, coords.x, coords.y, coords.z, heading, frozen)
            
                Notification(nil, "✅ Prop posé : " .. propName, 3500)
            end)
            
            
    
            ECM:OnActivate(itemVehicle, function()
                local VehHash = exports["kernel"]:ShowInput('Par exemple : sultan, primo2, sanchez, buffalo', false, 320., "small_text")
                if not IsModelInCdimage(VehHash) then return end
                RequestModel(VehHash)
                while not HasModelLoaded(VehHash) do Wait(0) end
                local MyPed = PlayerPedId()
                CreateVehicle(VehHash, worldPosition, GetEntityHeading(MyPed), true, false)
                SetModelAsNoLongerNeeded(VehHash)
            end)
    
            ECM:OnActivate(itemPed, function()
                local modelHash = exports["kernel"]:ShowInput('https://docs.fivem.net/docs/game-references/ped-models/', false, 320., "small_text")
                local heading = exports["kernel"]:ShowInput('Votre heading : '..GetEntityHeading(PlayerPedId()), false, 320., "small_text")
                TriggerServerEvent("ContextMenu:Misc:CreatePed", modelHash, worldPosition, heading)
            end)
        end
    
        if ESX.PlayerData and ESX.PlayerData.group and (
        ESX.PlayerData.group == 'admin' or
        ESX.PlayerData.group == 'fondateur' or
        ESX.PlayerData.group == 'moderateur'
        ) then

        if not hitSomething then
            local submenuWeather = ECM:AddSubmenu(0, "Changer la météo")
            for i = 1, #weathers do
                local itemWeather = ECM:AddItem(submenuWeather, weathers[i])
                ECM:OnActivate(itemWeather, function()
                    TriggerServerEvent("fb_context:setWeatherGlobally", weathers[i])
                end)
            end
    
            local submenuTime = ECM:AddSubmenu(0, "Changer l'heure")
            for i = 1, #times do
                local itemTime = ECM:AddItem(submenuTime, times[i][1])
                ECM:OnActivate(itemTime, function()
                TriggerServerEvent("fb_context:setTimeGlobally", times[i][2])
                    end)
                end
            end
        end
    end)
end)


function StartSpawningCivils()
    if spawnThreadActive then return end
    spawnThreadActive = true

    CreateThread(function()
        local modelList = {
            `a_m_m_bevhills_01`, `a_m_y_hipster_01`, `a_f_y_tourist_01`,
            `a_m_m_business_01`, `a_f_y_hipster_01`
        }

        while drugSellingActive do
            for i = #spawnedDrugPeds, 1, -1 do
                local ped = spawnedDrugPeds[i]
                if not DoesEntityExist(ped) or IsPedDeadOrDying(ped) or #(GetEntityCoords(ped) - GetEntityCoords(PlayerPedId())) > 80.0 then
                    DeleteEntity(ped)
                    table.remove(spawnedDrugPeds, i)
                end
            end
            if #spawnedDrugPeds < 10 then
                local model = modelList[math.random(#modelList)]
                RequestModel(model)
                while not HasModelLoaded(model) do Wait(0) end

                local offsetX = math.random(-25, 25)
                local offsetY = math.random(-25, 25)
                local playerCoords = GetEntityCoords(PlayerPedId())
                local spawnPos = vector3(playerCoords.x + offsetX, playerCoords.y + offsetY, playerCoords.z)

                local found, safeZ = GetSafeCoordForPed(spawnPos.x, spawnPos.y, spawnPos.z, false, 16)
                if found then
                    local ped = CreatePed(4, model, spawnPos.x, spawnPos.y, safeZ, math.random(0, 360), false, true)
                    SetEntityAsMissionEntity(ped, true, true)
                    SetBlockingOfNonTemporaryEvents(ped, true)
                    TaskWanderStandard(ped, 1.0, 10) 
                    table.insert(spawnedDrugPeds, ped)
                end
            end

            Wait(1500)
        end

        spawnThreadActive = false
    end)
end



function StopSpawningCivils()
    drugSellingActive = false

    for _, ped in ipairs(spawnedDrugPeds) do
        if DoesEntityExist(ped) and not IsPedDeadOrDying(ped) then
            ClearPedTasks(ped)
            TaskWanderStandard(ped, 1.0, 10) 
            SetPedKeepTask(ped, true)
        end
    end

    spawnedDrugPeds = {} 
end


RegisterNetEvent("fb_context:checkStopDrugSelling")
AddEventHandler("fb_context:checkStopDrugSelling", function()
    local hasDrugs = false
    for itemName in pairs(itemPrices) do
        local count = exports.ox_inventory:Search("count", itemName) or 0
        if count > 0 then
            hasDrugs = true
            break
        end
    end

    if not hasDrugs and drugSellingActive then
        StopDrugSelling()
    end
end)

function StopDrugSelling()
    drugSellingActive = false

    if type(drugToggle) == "table" and drugToggle.SetChecked then
        drugToggle:SetChecked(false)
    end

    Notification(nil, "Plus aucune drogue vente de drogue ~r~désactivée", 4000)
    StopSpawningCivils()
end

RegisterNetEvent("fb_context:applyTime")
AddEventHandler("fb_context:applyTime", function(hour)
    ClearOverrideWeather()
    ClearWeatherTypePersist()
    NetworkClearClockTimeOverride()

    NetworkOverrideClockTime(hour, 0, 0)
end)

RegisterNetEvent("fb_context:applyWeather")
AddEventHandler("fb_context:applyWeather", function(weatherType)
    ClearOverrideWeather()
    ClearWeatherTypePersist()
    SetWeatherTypeOvertimePersist(weatherType, 5.0)
    SetWeatherTypeNowPersist(weatherType)
    SetWeatherTypeNow(weatherType)
end)
