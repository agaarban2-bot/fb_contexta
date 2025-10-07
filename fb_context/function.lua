Config = {}
Config.useFBUI = true
Config.UseRpProgress = true -- https://github.com/Mobius1/rprogress

function Notification(title, message, duration) -- Add your notify exports
	exports['kernel']:addNotification(nil, nil, nil, title, message, duration, nil)
	--lib.notify({
	--	title = title,
	--	description = message,
	--	duration = duration
	--})
end
function HelpNotification(message, beep, duration) -- Add your help notify exports
	ESX.ShowHelpNotification(message, nil, beep, duration)
end


function GetVehicleLockStatus(vehicle) -- Get doorlock status
	if GetVehicleDoorLockStatus(vehicle) ~= 2 then
		return "ouvert" -- open
	else
		return "fermer" -- close
	end
end
function GetVehicleMotorStatus(vehicle) -- Get engine status
	if GetIsVehicleEngineRunning(vehicle) ~= 1 then
		return "éteint"
	else
		return "allumé"
	end
end
function GetVector4(entity) -- Get vector4 position
    local c, h = GetEntityCoords(entity), GetEntityHeading(entity)
    return vec4(c.x, c.y, c.z, h)
end
function GetVector3(entity) -- Get vector3 position
    local c = GetEntityCoords(entity)
    return vec3(c.x, c.y, c.z)
end
function GetVector2(entity) -- Get vector2 position
    local c = GetEntityCoords(entity)
    return vec2(c.x, c.y)
end
function GetHeanding(entity) -- Get heading position
    local h = GetEntityHeading(entity)
    return vec3(h)
end

-- PORTER SUR LE DOS
local carry = {
    InProgress = false,
    targetSrc = -1,
    type = "",
    personCarrying = {
        animDict = "missfinale_c2mcs_1",
        anim = "fin_c2_mcs_1_camman",
        flag = 49,
    },
    personCarried = {
        animDict = "nm",
        anim = "firemans_carry",
        attachX = 0.27,
        attachY = 0.15,
        attachZ = 0.63,
        flag = 33,
    }
}
-- PORTER SUR LE VENTRE
local carry2 = {
    InProgress = false,
    targetSrc = -1,
    type = "",
    personCarrying = {
        animDict = "mxclip_a",
        anim = "mx@piggypack_a",
        flag = 49,
    },
    personCarried = {
        animDict = "mxanim_b",
        anim = "mx@piggypack_b",
        attachX = 0.27,
        attachY = 0.15,
        attachZ = 0.63,
        flag = 33,
    }
}

local function ensureAnimDict(animDict)
	if not HasAnimDictLoaded(animDict) then
		RequestAnimDict(animDict)
		while not HasAnimDictLoaded(animDict) do
			Wait(100)
		end
	end
	return animDict
end

function CarryPlayer(entity)

    if not carry.InProgress then
        if entity then
            local targetSrc = GetPlayerServerId(NetworkGetEntityOwner(entity))
            if targetSrc ~= -1 then
                carry.InProgress = true
                carry.targetSrc = targetSrc
                TriggerServerEvent("carryPeople:sync",targetSrc)

                ensureAnimDict(carry.personCarrying.animDict)
                TaskPlayAnim(PlayerPedId(), carry.personCarrying.animDict, carry.personCarrying.anim, 8.0, -8.0, -1, carry.personCarrying.flag, 0, false, false, false)

                ensureAnimDict(carry.personCarried.animDict)
                TaskPlayAnim(entity, carry.personCarried.animDict, carry.personCarried.anim, 8.0, -8.0, -1, carry.personCarried.flag, 0, false, false, false)
				HelpNotification("Appuyer sur ~INPUT_CONTEXT~ pour lâcher le joueur.", true, nil)

                AttachEntityToEntity(entity, PlayerPedId(), 0, carry.personCarried.attachX, carry.personCarried.attachY, carry.personCarried.attachZ, 0.0, 0.0, 180.0, false, false, false, false, 2, true)
                print("Attachement réussi : " .. tostring(entity))

                carry.type = "carrying"
            else
                Notification("Erreur", "Trop loins...", 3500)
            end
        else
            Notification("Erreur", "Trop loins...", 3500)
        end
    else
        carry.InProgress = false
        ClearPedSecondaryTask(PlayerPedId())
        DetachEntity(PlayerPedId(), true, false)
        TriggerServerEvent("carryPeople:stop", carry.targetSrc)
        HelpNotification(" ", false, 1)
        carry.targetSrc = 0
        ExecuteCommand("e c")
    end
end

function CarryPlayer2(entity)

    if not carry2.InProgress then
        if entity then
            local targetSrc = GetPlayerServerId(NetworkGetEntityOwner(entity))
            if targetSrc ~= -1 then
                carry2.InProgress = true
                carry2.targetSrc = targetSrc
                TriggerServerEvent("carryPeople:sync",targetSrc)

                ensureAnimDict(carry2.personCarrying.animDict)
                TaskPlayAnim(PlayerPedId(), carry2.personCarrying.animDict, carry2.personCarrying.anim, 8.0, -8.0, -1, carry2.personCarrying.flag, 0, false, false, false)

                ensureAnimDict(carry2.personCarried.animDict)
                TaskPlayAnim(entity, carry2.personCarried.animDict, carry2.personCarried.anim, 8.0, -8.0, -1, carry2.personCarried.flag, 0, false, false, false)
				HelpNotification("Appuyer sur ~INPUT_CONTEXT~ pour lâcher le joueur.", true, nil)

                AttachEntityToEntity(entity, PlayerPedId(), 0, carry2.personCarried.attachX, carry2.personCarried.attachY, carry2.personCarried.attachZ, 0.0, 0.0, 180.0, false, false, false, false, 2, true)
                print("Attachement réussi : " .. tostring(entity))

                carry2.type = "carrying"
            else
                Notification("Erreur", "Trop loins...", 3500)
            end
        else
            Notification("Erreur", "Trop loins...", 3500)
        end
    else
        carry2.InProgress = false
        ClearPedSecondaryTask(PlayerPedId())
        DetachEntity(PlayerPedId(), true, false)
        TriggerServerEvent("carryPeople:stop", carry2.targetSrc)
        HelpNotification(" ", false, 1)
        carry2.targetSrc = 0
        ExecuteCommand("e c")
    end
end

RegisterNetEvent("carryPeople:syncTarget")
AddEventHandler("carryPeople:syncTarget", function(targetSrc)
	local targetPed = GetPlayerPed(GetPlayerFromServerId(targetSrc))
	carry.InProgress = true
	ensureAnimDict(carry.personCarried.animDict)
	AttachEntityToEntity(PlayerPedId(), targetPed, 0, carry.personCarried.attachX, carry.personCarried.attachY, carry.personCarried.attachZ, 0.5, 0.5, 180, false, false, false, false, 2, false)
	carry.type = "beingcarried"

    local targetPed = GetPlayerPed(GetPlayerFromServerId(targetSrc))
	carry2.InProgress = true
	ensureAnimDict(carry2.personCarried.animDict)
	AttachEntityToEntity(PlayerPedId(), targetPed, 0, carry2.personCarried.attachX, carry2.personCarried.attachY, carry2.personCarried.attachZ, 0.5, 0.5, 180, false, false, false, false, 2, false)
	carry2.type = "beingcarried"
end)

RegisterNetEvent("carryPeople:cl_stop")
AddEventHandler("carryPeople:cl_stop", function()
	carry.InProgress = false
	ClearPedSecondaryTask(PlayerPedId())
	DetachEntity(PlayerPedId(), true, false)

    carry2.InProgress = false
	ClearPedSecondaryTask(PlayerPedId())
	DetachEntity(PlayerPedId(), true, false)
end)

---

Citizen.CreateThread(function()
	while true do
		if carry.InProgress then
			if carry.type == "beingcarried" then
				if not IsEntityPlayingAnim(PlayerPedId(), carry.personCarried.animDict, carry.personCarried.anim, 3) then
					TaskPlayAnim(PlayerPedId(), carry.personCarried.animDict, carry.personCarried.anim, 8.0, -8.0, 100000, carry.personCarried.flag, 0, false, false, false)
				end
			elseif carry.type == "carrying" then
				if not IsEntityPlayingAnim(PlayerPedId(), carry.personCarrying.animDict, carry.personCarrying.anim, 3) then
					TaskPlayAnim(PlayerPedId(), carry.personCarrying.animDict, carry.personCarrying.anim, 8.0, -8.0, 100000, carry.personCarrying.flag, 0, false, false, false)
				end
			end
		end
		Wait(0)
        if carry2.InProgress then
			if carry2.type == "beingcarried" then
				if not IsEntityPlayingAnim(PlayerPedId(), carry2.personCarried.animDict, carry2.personCarried.anim, 3) then
					TaskPlayAnim(PlayerPedId(), carry2.personCarried.animDict, carry2.personCarried.anim, 8.0, -8.0, 100000, carry2.personCarried.flag, 0, false, false, false)
				end
			elseif carry2.type == "carrying" then
				if not IsEntityPlayingAnim(PlayerPedId(), carry2.personCarrying.animDict, carry2.personCarrying.anim, 3) then
					TaskPlayAnim(PlayerPedId(), carry2.personCarrying.animDict, carry2.personCarrying.anim, 8.0, -8.0, 100000, carry2.personCarrying.flag, 0, false, false, false)
				end
			end
		end
		Wait(0)
	end
end)

RegisterCommand("stopCarry", function()
    if carry.InProgress == true then
        carry.InProgress = false
        ClearPedSecondaryTask(PlayerPedId())
        DetachEntity(PlayerPedId(), true, false)
        TriggerServerEvent("carryPeople:stop", carry.targetSrc)
        HelpNotification(" ", false, 1)
        carry.targetSrc = 0
        ExecuteCommand("e c")
    end
    if carry2.InProgress == true then
        carry2.InProgress = false
        ClearPedSecondaryTask(PlayerPedId())
        DetachEntity(PlayerPedId(), true, false)
        TriggerServerEvent("carryPeople:stop", carry2.targetSrc)
        HelpNotification(" ", false, 1)
        carry2.targetSrc = 0
        ExecuteCommand("e c")
    end
end)


RegisterKeyMapping("stopCarry", "Lacher l'individu porté", "keyboard", "E")