local ECM = exports["fb_context"]
local alreadyRegistered = false

local function getSpots()
    return exports["micro_process"]:GetActiveSpots()
end

local function getSystem()
    return exports["micro_process"]:GetInteractionSystem()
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
                        TriggerEvent("micro_process:tryLocalCollect", i)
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

RegisterNetEvent("micro_process:spotsReady", function()
    Wait(500)
    registerContext()
end)