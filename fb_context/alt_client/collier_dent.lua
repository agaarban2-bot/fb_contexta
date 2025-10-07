local ECM = exports["fb_context"]
local alreadyRegistered = false

local function getSpots()
    return exports["collier_dent"]:GetActiveSpots()
end

local function getSystem()
    return exports["collier_dent"]:GetInteractionSystem()
end

local function registerContext()
    if alreadyRegistered then return end

    if getSystem() ~= "fb_context" then
        return 
    end

    alreadyRegistered = true

    ECM:Register(function(screenPosition, hitSomething, worldPosition, hitEntity, normalDirection)
        if not DoesEntityExist(hitEntity) or not IsEntityAnObject(hitEntity) then return end

        for i, spot in ipairs(getSpots()) do
            if DoesEntityExist(spot.object) and NetworkGetNetworkIdFromEntity(spot.object) == NetworkGetNetworkIdFromEntity(hitEntity) then
                if not spot.cooldown and spot.visible then
                    local item = ECM:AddItem(0, "Fouiller la balise")
                    ECM:OnActivate(item, function()
                        TriggerEvent("collier_dent:tryLocalCollect", i)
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

RegisterNetEvent("collier_dent:spotsReady", function()
    Wait(500)
    registerContext()
end)