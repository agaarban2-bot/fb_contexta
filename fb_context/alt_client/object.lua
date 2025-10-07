local ECM = exports["fb_context"]
local object = nil
local frozenProps = {}
local lastSearchedTrash = {} 



local ESX = exports["framework"]:getSharedObject()

CreateThread(function()
    while not ESX.IsPlayerLoaded() do Wait(50) end
    ESX.PlayerData = ESX.GetPlayerData()
end)


ECM:Register(function(screenPosition, hitSomething, worldPosition, hitEntity, normalDirection)
    ESX.PlayerData = ESX.GetPlayerData()

    if not hitSomething or not DoesEntityExist(hitEntity) or not IsEntityAnObject(hitEntity) then
        object = nil
        return
    end

    object = hitEntity
    local entityModel = GetEntityModel(object)


    local atmModels = {
        -870868698,     -- prop_atm_01
        -1126237515,    -- prop_atm_02
        -1364697528,    -- prop_atm_03
        506770882,      -- prop_fleeca_atm
    }
    
    for _, atmModel in pairs(atmModels) do
        if entityModel == atmModel then
            local openAtm = ECM:AddItem(atmMenu, "Ouvrir l'ATM")
    
            ECM:OnActivate(openAtm, function()
                local playerCoords = GetEntityCoords(PlayerPedId())
                local atmCoords = GetEntityCoords(object)
                local distance = #(playerCoords - atmCoords)
    
                if distance > 2.0 then
                    Notification(nil, "~r~Trop loin de l'ATM", 3500)
                    return
                end
    
                TriggerEvent("index")
            end)
    
            break
        end
    end
    
    

local trashModels = {
    -206690185,   -- prop_bin_01a
    1511880420,   -- prop_bin_05a
    -1096777189,  -- prop_bin_06a
    666561306,     -- prop_bin_07a
    -58485588,      --  prop_dumpster_02b
    -228596739, -- prop_bin_07a
    -130812911, -- prop_bin_03a
    -1426008804, -- prop_bin_07c
    218085040 -- prop_dumpster_01a
}

for _, model in pairs(trashModels) do
    if entityModel == model then
        local searchTrash = ECM:AddItem(0, "Fouiller la poubelle")

        ECM:OnActivate(searchTrash, function()
            local playerCoords = GetEntityCoords(PlayerPedId())
            local trashCoords = GetEntityCoords(object)
            local distance = #(playerCoords - trashCoords)
        
            if distance > 2.0 then
                Notification(nil, "~r~Trop loin de la poubelle", 3500)
                return
            end
        
            local x, y, z = table.unpack(trashCoords)
            local trashKey = string.format("%.2f_%.2f_%.2f", x, y, z)
            local now = GetGameTimer()
        
            if lastSearchedTrash[trashKey] and now - lastSearchedTrash[trashKey] < 1800000 then
                local minutesLeft = math.ceil((1800000 - (now - lastSearchedTrash[trashKey])) / 60000)
                Notification(nil, "~o~Tu as déjà fouillé cette poubelle\n~s~Reviens dans ~y~" .. minutesLeft .. " min", 5000)
                return
            end
        
            lastSearchedTrash[trashKey] = now
        
            local ped = PlayerPedId()
            RequestAnimDict("mini@repair")
            while not HasAnimDictLoaded("mini@repair") do Wait(10) end
            TaskPlayAnim(ped, "mini@repair", "fixing_a_ped", 8.0, -8.0, -1, 1, 0, false, false, false)
        
            exports['rprogress']:Custom({
                Duration = 3000,
                Label = "Fouille de la poubelle...",
                DisableControls = { Mouse = false, Player = true, Vehicle = true },
                Animation = nil,
            })
        
            Wait(3000)
            ClearPedTasks(ped)
        
            local items = { "bread", "water", "lockpick", "trash_bread", "trash_burgershot" }
            local item = items[math.random(1, #items)]
            ESX.TriggerServerCallback("fb_context:GiveItemTrash", function(label)
                ESX.ShowNotification("~g~Tu as trouvé : ~s~" .. label)
            end, item)
        end)
    end
end        


    local isBalise = false

    if type(activeSpots) == "table" then
        for i, spot in ipairs(activeSpots) do
            if DoesEntityExist(spot.object) and NetworkGetNetworkIdFromEntity(spot.object) == netId then
                if not spot.cooldown and spot.visible then
                    local diveContext = ECM:AddSubmenu(0, "Balise de plongée")
                    local searchItem = ECM:AddItem(diveContext, "Fouiller la balise")
                    ECM:OnActivate(searchItem, function()
                        TriggerServerEvent("gold_dive:tryCollect", i)
                    end)
                    isBalise = true
                    break
                end
            end
        end
    end


    if ESX.PlayerData and ESX.PlayerData.group and (
        ESX.PlayerData.group == 'fondateur' or
        ESX.PlayerData.group == 'admin' or
        ESX.PlayerData.group == 'moderateur'
    ) then
        local adminMenu = ECM:AddSubmenu(0, "~r~(Admin) Props")

        local delProp = ECM:AddItem(adminMenu, "Supprimer le prop")
        local rotateProp = ECM:AddItem(adminMenu, "Tourner le prop")
        local freezeBtn = ECM:AddItem(adminMenu, "Freeze le prop")
        local unfreezeBtn = ECM:AddItem(adminMenu, "Unfreeze le prop")

        ECM:OnActivate(delProp, function()
            NetworkRequestControlOfEntity(object)
            Wait(100)
            SetEntityAsMissionEntity(object, true, true)
            DeleteEntity(object)
            Notification(nil, "✅ Prop supprimé.", 2500)
        end)

        ECM:OnActivate(freezeBtn, function()
            local netId = NetworkGetNetworkIdFromEntity(object)
            NetworkRequestControlOfEntity(object)
            Wait(100)
            FreezeEntityPosition(object, true)
            SetEntityAsMissionEntity(object, true, true)
            SetEntityDynamic(object, false)
            SetEntityCollision(object, true, true)
            frozenProps[netId] = true
            Notification(nil, "✅ Prop figé (immobile).", 2500)
        end)

        ECM:OnActivate(unfreezeBtn, function()
            local netId = NetworkGetNetworkIdFromEntity(object)
            NetworkRequestControlOfEntity(object)
            Wait(100)
            FreezeEntityPosition(object, false)
            SetEntityDynamic(object, true)
            frozenProps[netId] = false
            Notification(nil, "💨 Prop libéré (peut bouger).", 2500)
        end)

        ECM:OnActivate(rotateProp, function()
            local heading = GetEntityHeading(object) + 45.0
            SetEntityHeading(object, heading)
            Notification(nil, "🔁 Prop tourné de 45°", 2500)
        end)
    end

    if not isBalise then
        local debugMenu = ECM:AddSubmenu(0, "Outils de debug")
        local hashItem = ECM:AddItem(debugMenu, GetEntityArchetypeName(object))
        local coordsItem = ECM:AddItem(debugMenu, GetVector3(object))
        local intHashItem = ECM:AddItem(debugMenu, "Hash (Int32) : " .. tostring(entityModel))

        ECM:OnActivate(intHashItem, function()
            lib.setClipboard(tostring(entityModel))
            Notification(nil, "📋 Hash copié : " .. tostring(entityModel), 3500)
        end)
        

        ECM:OnActivate(hashItem, function()
            lib.setClipboard(GetEntityArchetypeName(object))
            Notification(GetEntityArchetypeName(object), "Copié dans le presse-papier", 3500)
        end)

        ECM:OnActivate(coordsItem, function()
            local coords = GetVector3(object)
            lib.setClipboard(coords)
            Notification(coords, "Coordonnées copiées", 3500)
        end)
    end
end)

CreateThread(function()
    while true do
        local now = GetGameTimer()
        for netId, timestamp in pairs(lastSearchedTrash) do
            if now - timestamp >= 1800000 then 
                lastSearchedTrash[netId] = nil
            end
        end
        Wait(60000) 
    end
end)
