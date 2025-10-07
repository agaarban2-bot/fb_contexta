local ECM = exports["fb_context"]
local alreadyRegistered = false

local function getSpots()
    return exports["silver_coin"]:GetActiveSpots()
end

local function getSystem()
    return exports["silver_coin"]:GetInteractionSystem()
end

local function registerContext()
    if alreadyRegistered then return end

    if getSystem() ~= "fb_context" then
        return -- ❌ Ne pas enregistrer si pas le bon mode
    end

    alreadyRegistered = true

    ECM:Register(function(screenPosition, hitSomething, worldPosition, hitEntity, normalDirection)
        if not DoesEntityExist(hitEntity) or not IsEntityAnObject(hitEntity) then return end

        for i, spot in ipairs(getSpots()) do
            if DoesEntityExist(spot.object) and NetworkGetNetworkIdFromEntity(spot.object) == NetworkGetNetworkIdFromEntity(hitEntity) then
                if not spot.cooldown and spot.visible then
                    local item = ECM:AddItem(0, "Fouiller la balise")
                    ECM:OnActivate(item, function()
                        TriggerEvent("silver_coin:tryLocalCollect", i)
                    end)
                    return
                end
            end
        end
    end)
end

CreateThread(function()
    Wait(1000)
    registerContext()
end)

RegisterNetEvent("silver_coin:spotsReady", function()
    Wait(500)
    registerContext()
end)
