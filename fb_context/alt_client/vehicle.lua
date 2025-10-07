XVehicleLockStatus = {
    None = 0,
    Unlocked = 1,
    Locked = 2,
    LockedForPlayer = 3,
    StickPlayerInside = 4,
    CanBeBrokenInto = 7,
    CanBeBrokenIntoPersist = 8,
    CannotBeTriedToEnter = 10,
}


local ESX = nil

CreateThread(function()
    while ESX == nil do
        TriggerEvent('esx:getSharedObject', function(obj) ESX = obj end)
        Wait(50)
    end

    while not ESX.IsPlayerLoaded() do
        Wait(50)
    end

    ESX.PlayerData = ESX.GetPlayerData()
end)


local ECM = exports["fb_context"]

ECM:Register(function(screenPosition, hitSomething, worldPosition, hitEntity, normalDirection)
    if (not DoesEntityExist(hitEntity) or not IsEntityAVehicle(hitEntity)) then return end

	object = hitEntity
	local entityModel = GetEntityModel(object)


    local vehicle = hitEntity
    local coords = GetEntityCoords

	local locked = GetVehicleDoorLockStatus(vehicle)
local label = (locked == 2) and "~g~Ouvrir le véhicule" or "~r~Fermer le véhicule"
local openOrLock = ECM:AddItem(0, label)

ECM:OnActivate(openOrLock, function()
    local plate = GetVehicleNumberPlateText(vehicle):gsub("%s+", "")
    local hasKey = false

    local success, keys = pcall(function()
        return exports.ox_inventory:Search('slots', 'carkeys')
    end)

    if not success or type(keys) ~= "table" then
        Notification("Erreur", "Impossible de vérifier les clés.", 3500)
        return
    end

    for _, item in pairs(keys) do
        if item.metadata and item.metadata.plate and item.metadata.plate == plate then
            hasKey = true
            break
        end
    end

    if not hasKey then
        Notification("Erreur", "🔑 Vous n'avez pas les clés de ce véhicule", 3500)
        return
    end

    local ped = PlayerPedId()
    local dict = "anim@mp_player_intmenu@key_fob@"
    local anim = "fob_click"
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do Wait(0) end

    local prop = GetHashKey("p_car_keys_01")
    RequestModel(prop)
    while not HasModelLoaded(prop) do Wait(0) end

    local bone = GetPedBoneIndex(ped, 57005)
    local keyProp = CreateObject(prop, 1.0, 1.0, 1.0, true, true, false)
    AttachEntityToEntity(keyProp, ped, bone, 0.13, 0.0, 0.0, 90.0, 180.0, 180.0, true, true, false, true, 1, true)
    TaskPlayAnim(ped, dict, anim, 8.0, -8.0, 1000, 49, 0, false, false, false)

    local locked = GetVehicleDoorLockStatus(vehicle)
    if locked == 2 then
        SetVehicleDoorsLocked(vehicle, 1)
        SetVehicleDoorsLockedForAllPlayers(vehicle, false)
        PlaySoundFromEntity(-1, "Remote_Control_Fob", vehicle, "PI_Menu_Sounds", false, 0)
        Notification(nil, "🚗 Véhicule déverrouillé", 3500)
    else
        SetVehicleDoorsLocked(vehicle, 2)
        SetVehicleDoorsLockedForAllPlayers(vehicle, true)
        PlaySoundFromEntity(-1, "Remote_Control_Fob", vehicle, "PI_Menu_Sounds", false, 0)
        Notification(nil, "🔒 Véhicule verrouillé", 3500)
    end

    Wait(800)
    DeleteObject(keyProp)
end)


	local storeVeh = ECM:AddItem(0, "Bâcher le véhicule")
	ECM:OnActivate(storeVeh, function()
		local ped = PlayerPedId()
		local veh = GetVehiclePedIsIn(ped, false)

		if veh == 0 then
			Notification(nil, "Tu dois être dans un véhicule", 3500)
			return
		end

		local plate = GetVehicleNumberPlateText(veh):gsub("%s+", ""):upper()

		ESX.TriggerServerCallback("persist:verifyOwnership", function(owned)
			if not owned then
				Notification(nil, "Ce véhicule ne t'appartient pas", 3500)
				return
			end

			local props = ESX.Game.GetVehicleProperties(veh)
			local pos = GetEntityCoords(veh)
			local heading = GetEntityHeading(veh)
			local classId = GetVehicleClass(veh)
			local prop = "imp_prop_covered_vehicle_01a"

			local covers = {
				[0] = "imp_prop_covered_vehicle_02a",
				[1] = "imp_prop_covered_vehicle_03a",
				[2] = "imp_prop_covered_vehicle_07a",
				[3] = "imp_prop_covered_vehicle_01a",
				[4] = "imp_prop_covered_vehicle_04a",
				[5] = "imp_prop_covered_vehicle_06a",
				[6] = "imp_prop_covered_vehicle_03a",
				[7] = "imp_prop_covered_vehicle_01a",
				[8] = "prop_ztype_covered",
				[11] = "imp_prop_covered_vehicle_07a",
				[12] = "imp_prop_covered_vehicle_07a",
				[13] = "prop_ztype_covered",
				[18] = "imp_prop_covered_vehicle_03a"
			}

			if covers[classId] then
				prop = covers[classId]
			end

			TriggerServerEvent("esx_hidecar:storeHiddenVehicle", plate, props, pos, prop, heading)

			TaskLeaveVehicle(ped, veh, 0)
			Wait(1000)

			TriggerServerEvent("esx_hidecar:storeHiddenVehicle", plate, props, pos, classId, heading)

			Wait(1500)
			if DoesEntityExist(veh) then
				DeleteEntity(veh)
			end
		end, plate)
	end)



    if not IsPedInAnyVehicle(PlayerPedId(), false) then
        local vehicleCoords = GetEntityCoords(vehicle)
        local playerCoords = GetEntityCoords(PlayerPedId())
        local distance = #(vehicleCoords - playerCoords)

        if distance <= 4.0 and GetNumberOfVehicleDoors(vehicle) > 2 then
            local plate = GetVehicleNumberPlateText(vehicle)
            local netid = NetworkGetNetworkIdFromEntity(vehicle)

            if GetVehicleDoorLockStatus(vehicle) ~= 2 then
                local vehicleTrunk = ECM:AddItem(0, "Ouvrir le coffre")
                ECM:OnActivate(vehicleTrunk, function()
                    if not NetworkGetEntityIsNetworked(vehicle) then
                        Notification("Erreur", "🔒 Véhicule non synchronisé", 3500)
                        return
                    end

                    exports.ox_inventory:openInventory('trunk', {
                        id = 'trunk' .. plate,
                        netid = netid
                    })
                    Notification(nil, "🚘 Coffre ouvert", 3500)
                end)
            else
                local vehicleTrunkLocked = ECM:AddItem(0, "Coffre verrouillé")
                ECM:OnActivate(vehicleTrunkLocked, function()
                    Notification("Erreur", "🔒 Véhicule fermé", 3500)
                end)
            end
        elseif GetNumberOfVehicleDoors(vehicle) > 2 then
            local vehicleTrunkTooFar = ECM:AddItem(0, "Trop loin du coffre")
            ECM:OnActivate(vehicleTrunkTooFar, function()
                Notification("Erreur", "📏 Trop loin du véhicule", 3500)
            end)
        end
    else
        if GetVehicleDoorLockStatus(vehicle) ~= 2 then
            local vehicleGlovebox = ECM:AddItem(0, "Ouvrir la boîte à gants")
            ECM:OnActivate(vehicleGlovebox, function()
                local ped = PlayerPedId()
                local veh = GetVehiclePedIsIn(ped, false)

                if veh ~= 0 and (GetPedInVehicleSeat(veh, -1) == ped or GetPedInVehicleSeat(veh, 0) == ped) then
                    if NetworkGetEntityIsNetworked(veh) then
                        exports.ox_inventory:openInventory('glovebox', {
                            id = 'glove' .. GetVehicleNumberPlateText(veh),
                            netid = NetworkGetNetworkIdFromEntity(veh)
                        })
                        Notification(nil, "📦 Boîte à gants ouverte", 3500)
                    else
                        Notification("Erreur", "🔒 Véhicule non synchronisé", 3500)
                    end
                else
                    Notification("Erreur", "🚗 Tu dois être à l'avant du véhicule", 3500)
                end
            end)
        else
            local gloveboxLocked = ECM:AddItem(0, "Boîte à gants fermée")
            ECM:OnActivate(gloveboxLocked, function()
                Notification("Erreur", "🔒 Véhicule fermé", 3500)
            end)
        end
    end
	
	if GetNumberOfVehicleDoors(vehicle) > 2 then
		local submenuDoor, _ = ECM:AddSubmenu(0, "Gestion des portières")
		local doorNames = {
			"Porte 1",
			"Porte 2",
			"Porte 3",
			"Porte 4",
			"Capot",
			"Coffre"
		}
	
		for i = 1, GetNumberOfVehicleDoors(vehicle) do
			local label = doorNames[i] or ("Porte " .. i)
			local itemDoor = ECM:AddItem(submenuDoor, label)
			ECM:OnActivate(itemDoor, function()
				local door = i - 1
				if GetVehicleDoorLockStatus(vehicle) ~= 2 then
					if GetVehicleDoorAngleRatio(vehicle, door) < 0.1 then
						SetVehicleDoorOpen(vehicle, door, false, false)
					else
						SetVehicleDoorShut(vehicle, door, false)
					end
				else
					Notification("Erreur", "🚗 Véhicule fermé", 3500)
				end
			end)
		end
	end
	
	
		
	local musicItem = ECM:AddItem(0, "Mettre de la musique")
	ECM:OnActivate(musicItem, function()
		if GetVehicleDoorLockStatus(vehicle) ~= 2 then
			ExecuteCommand("pmms")
		else
			Notification("Erreur", "🚗 Véhicule fermé", 3500)
		end
	end)
	

	local vehID = ECM:AddItem(0, "Vehicle ID : " .. NetworkGetNetworkIdFromEntity(vehicle))
	ECM:OnActivate(vehID, function()
		lib.setClipboard(NetworkGetNetworkIdFromEntity(vehicle))
		Notification(nil, "📝 Copié dans le presse-papier", 3500)
	end)
	
		local debugSub = ECM:AddSubmenu(0, "Outils de debug")
		local debugName = ECM:AddItem(debugSub, GetEntityArchetypeName(vehicle))
		local debugCoords = ECM:AddItem(debugSub, tostring(GetEntityCoords(vehicle)))
		local debugModel = ECM:AddItem(debugSub, tostring(GetEntityModel(vehicle)))

		ECM:OnActivate(debugName, function()
			lib.setClipboard(GetEntityArchetypeName(vehicle))
			Notification(nil, "Nom archétype copié", 3500)
		end)

		ECM:OnActivate(debugCoords, function()
			lib.setClipboard(tostring(GetEntityCoords(vehicle)))
			Notification(nil, "Coordonnées copiées", 3500)
		end)

		ECM:OnActivate(debugModel, function()
			lib.setClipboard(tostring(GetEntityModel(vehicle)))
			Notification(nil, "Model copié", 3500)
		end)


		if ESX.PlayerData and ESX.PlayerData.job.name == 'police' then
			ECM:AddSeparator(0)
	
			ESX.TriggerServerCallback('ContextMenu:Vehicle:GetInfosFromPlate', function(data)
				vehicleInfos = data
			end, GetVehicleNumberPlateText(vehicle))
	
			repeat Wait(0) until vehicleInfos ~= nil
	
			if (#(coords(hitEntity) - coords(cache.ped)) <= 5.0) then
				local SASPvehicleinfo = ECM:AddSubmenu(0, "(SASP) Information")
				local SASPvehicleinfoPlate = ECM:AddItem(SASPvehicleinfo, "Plaque : "..GetVehicleNumberPlateText(vehicle))
				ECM:OnActivate(SASPvehicleinfoPlate, function()
					lib.setClipboard(GetVehicleNumberPlateText(vehicle))
					Notification(GetVehicleNumberPlateText(vehicle), "Copié dans le presse papier", 3500)
				end)
				local SASPvehicleinfoProprio = ECM:AddItem(SASPvehicleinfo, "Propriétaire : "..vehicleInfos.owner_name)
				ECM:OnActivate(SASPvehicleinfoProprio, function()
					lib.setClipboard(vehicleInfos.owner_name)
					Notification(vehicleInfos.owner_name, "Copié dans le presse papier", 3500)
				end)
			end
			
		local SASPvehicleOption = ECM:AddSubmenu(0, "(SASP) Options")
		local SASPvehicleOptionBackup1 = ECM:AddItem(SASPvehicleOption, "Demande de renfort (niveau 1)")
		local SASPvehicleOptionBackup2 = ECM:AddItem(SASPvehicleOption, "Demande de renfort (niveau 2)")
		local SASPvehicleOptionBackup3 = ECM:AddItem(SASPvehicleOption, "Demande de renfort (niveau 3)")
		ECM:OnActivate(SASPvehicleOptionBackup1, function()
			local coords = GetEntityCoords
			if (#(coords(hitEntity) - coords(cache.ped)) <= 5.0) then
				local playerPos = GetEntityCoords(hitEntity)
				local x,y,z = table.unpack(GetEntityCoords(hitEntity, false))
				local streetName = GetStreetNameAtCoord(x, y, z)
				TriggerServerEvent(
				  "core_dispatch:addCall",
				  "10-24",
				  "Demande de renfort (niveau 1)",
				  {{info = "Rue " .. streetName}},
				  {playerPos[1], playerPos[2], playerPos[3]},
				  "police",
				  7000,
				  502,
				  0
			  )
			else
				Notification("Erreur", "Trop loin...", 3500)
			end
		end)
		ECM:OnActivate(SASPvehicleOptionBackup2, function()
			local coords = GetEntityCoords
			if (#(coords(hitEntity) - coords(cache.ped)) <= 5.0) then
				local playerPos = GetEntityCoords(hitEntity)
				local x,y,z = table.unpack(GetEntityCoords(hitEntity, false))
				local streetName = GetStreetNameAtCoord(x, y, z)
				TriggerServerEvent(
				  "core_dispatch:addCall",
				  "10-24",
				  "Demande de renfort (niveau 2)",
				  {{info = "Rue " .. streetName}},
				  {playerPos[1], playerPos[2], playerPos[3]},
				  "police",
				  10000,
				  503,
				  0
			  )
			else
				Notification("Erreur", "Trop loin...", 3500)
			end
		end)
		ECM:OnActivate(SASPvehicleOptionBackup3, function()
			local coords = GetEntityCoords
			if (#(coords(hitEntity) - coords(cache.ped)) <= 5.0) then
				if Config.useFBUI then
                    exports['fb_ui']:displayRequest('Confirmation de la demande de renfort', 'Êtes-vous sûr de vouloir faire une demande de renfort de niveau 3 ?',
                    function()
                        local playerPos = GetEntityCoords(hitEntity)
                        local x,y,z = table.unpack(GetEntityCoords(hitEntity, false))
                        local streetName = GetStreetNameAtCoord(x, y, z)
                        TriggerServerEvent(
                          "core_dispatch:addCall",
                          "10-24",
                          "Demande de renfort (niveau 3)",
                          {{info = "Rue " .. streetName}},
                          {playerPos[1], playerPos[2], playerPos[3]},
                          "police",
                          15000,
                          504,
                          0
                      )
                    end,
                    function()
                        Notification(nil, "Demande de renfort (niveau 3) annulé.", 3500)
                    end)
            else
                local playerPos = GetEntityCoords(hitEntity)
                local x,y,z = table.unpack(GetEntityCoords(hitEntity, false))
                local streetName = GetStreetNameAtCoord(x, y, z)
                TriggerServerEvent(
                  "core_dispatch:addCall",
                  "10-24",
                  "Demande de renfort (niveau 3)",
                  {{info = "Rue " .. streetName}},
                  {playerPos[1], playerPos[2], playerPos[3]},
                  "police",
                  15000,
                  504,
                  0
              )
            end
			else
				Notification("Erreur", "Trop loin...", 3500)
			end
		end)
	end

	if ESX.PlayerData and ESX.PlayerData.group and (
        ESX.PlayerData.group == 'fondateur' or
        ESX.PlayerData.group == 'admin' or
        ESX.PlayerData.group == 'moderateur'
    ) then

		ECM:AddSeparator(0)

		local vehicle = hitEntity
		local vehicleAdmin = ECM:AddSubmenu(0, "~p~(Admin)~w~ Options")
		
		local vehicleAdminSuppr = ECM:AddItem(vehicleAdmin, "Supprimé")
		ECM:OnActivate(vehicleAdminSuppr, function()
			Notification(nil, "Véhicule supprimé avec succès.", 3500)
			local netId = NetworkGetNetworkIdFromEntity(vehicle)
			if not netId then
				DeleteEntity(vehicle)
			else
				TriggerServerEvent('ContextMenu:Vehicle:Delete', netId)
			end
		end)
	

		local vehicleAdminRepair = ECM:AddItem(vehicleAdmin, "Réparé")
		ECM:OnActivate(vehicleAdminRepair, function()
			Notification(nil, "Véhicule réparé avec succès.", 3500)
			local netId = NetworkGetNetworkIdFromEntity(vehicle)
			if not netId then
				SetVehicleFixed(vehicle)
				SetEntityHeading(vehicle, GetEntityHeading(vehicle))
			else
				TriggerServerEvent('ContextMenu:Vehicle:Repair', netId)
			end
		end)
		
		local vehicleAdminClear = ECM:AddItem(vehicleAdmin, "Nettoyer")
		ECM:OnActivate(vehicleAdminClear, function()
			Notification(nil, "Véhicule nettoyé avec succès.", 3500)
			local netId = NetworkGetNetworkIdFromEntity(vehicle)
			if not netId then
				SetVehicleDirtLevel(vehicle, 0.0)
			else
				TriggerServerEvent('ContextMenu:Vehicle:Wash', netId)
			end
		end)


		local vehicleAdminClear = ECM:AddItem(vehicleAdmin, "Salir")
		ECM:OnActivate(vehicleAdminClear, function()
			local netId = NetworkGetNetworkIdFromEntity(vehicle)
			if not netId then
				SetVehicleDirtLevel(vehicle, 15.0)
			else
				TriggerServerEvent('ContextMenu:Vehicle:Salir', netId)
			end
			Notification(nil, "Véhicule salie avec succès.", 3500)
		end)
		
		local vehicleAdminFreeze = ECM:AddItem(vehicleAdmin, "Freeze véhicule")
		ECM:OnActivate(vehicleAdminFreeze, function()
			Notification(nil, "Véhicule freeze avec succès.", 3500)
			local netId = NetworkGetNetworkIdFromEntity(vehicle)
			if not netId then
				FreezeEntityPosition(vehicle, true)
			else
				TriggerServerEvent('ContextMenu:Vehicle:Freeze', netId, true)
			end
		end)
		
		local vehicleAdminUnfreeze = ECM:AddItem(vehicleAdmin, "Unfreeze véhicule")
		ECM:OnActivate(vehicleAdminUnfreeze, function()
			Notification(nil, "Véhicule unfreeze avec succès.", 3500)
			local netId = NetworkGetNetworkIdFromEntity(vehicle)
			if not netId then
				FreezeEntityPosition(vehicle, false)
			else
				TriggerServerEvent('ContextMenu:Vehicle:Freeze', netId, false)
			end
		end)
		
		local vehicleAdminTp = ECM:AddItem(vehicleAdmin, "TP le véhicule sur sois")
		ECM:OnActivate(vehicleAdminTp, function()
			local netId = NetworkGetNetworkIdFromEntity(vehicle)
			ExecuteCommand("tpveh "..netId)
		end)

	
		local giveKeyItem = ECM:AddItem(vehicleAdmin, "Give les clés")
		ECM:OnActivate(giveKeyItem, function()
			local plate = GetVehicleNumberPlateText(vehicle)
			local model = GetDisplayNameFromVehicleModel(GetEntityModel(vehicle))

			TriggerServerEvent("zeno_admin:giveCarkey", plate, model)
			Notification(nil, "Clés du véhicule données avec succès", 3500)
		end)


		local vehicleAdminGizmo = ECM:AddItem(vehicleAdmin, "Gizmo")
		ECM:OnActivate(vehicleAdminGizmo, function()
			local gizmo = exports.object_gizmo:useGizmo(hitEntity)
			local netId = NetworkGetNetworkIdFromEntity(hitEntity)
			if not netId then
				local entityCoords = vector3(gizmo.position.x, gizmo.position.y, gizmo.position.z)
				local entityRotation = vector3(gizmo.rotation.x, gizmo.rotation.y, gizmo.rotation.z)
				SetEntityCoords(hitEntity, entityCoords)
				SetEntityRotation(hitEntity, entityRotation)
			else
				TriggerServerEvent('ContextMenu:Vehicle:Gizmo', netId, gizmo)
			end
		end)

        local vehicleAdminBoost = ECM:AddItem(vehicleAdmin, "Booster le véhicule")
        ECM:OnActivate(vehicleAdminBoost, function()
            if not DoesEntityExist(vehicle) then return end

            local input = exports["kernel"]:ShowInput("Multiplicateur de boost (ex: 1.5, 2.0...) attention c'est très rapide", false, 100, "small_text")
            local boost = tonumber(input)

            if boost == nil or boost <= 0 then
                Notification("Erreur", "Valeur invalide pour le boost.", 3500)
                return
            end

            ModifyVehicleTopSpeed(vehicle, boost)
            SetVehicleEnginePowerMultiplier(vehicle, boost * 50.0)
            SetVehicleEngineTorqueMultiplier(vehicle, boost)

            ToggleVehicleMod(vehicle, 18, true) -- turbo
            SetReduceDriftVehicleSuspension(vehicle, true)

            Notification(nil, ("Boost appliqué : x%.1f 🚀"):format(boost), 3500)
        end)

		local vehicleAdminSuppr = ECM:AddItem(vehicleAdmin, "Remplacer")
		ECM:OnActivate(vehicleAdminSuppr, function()
			Citizen.Wait(500)
			local netId = NetworkGetNetworkIdFromEntity(vehicle)
			local carHash = exports["kernel"]:ShowInput('Nom de la voiture que tu veut mettre a la place', false, 100, "small_text")
			local headingVeh = GetEntityHeading(vehicle)
			local coordsVeh = GetEntityCoords(vehicle)
			if not netId then
				Notification(nil, "Véhicule supprimé avec succès.", 3500)
				DeleteEntity(vehicle)
			else
				Notification(nil, "Véhicule supprimé avec succès.", 3500)
				TriggerServerEvent('ContextMenu:Vehicle:Delete', netId)
			end
			Citizen.Wait(500)
			if not IsModelInCdimage(carHash) then return end
			RequestModel(carHash)
			while not HasModelLoaded(carHash) do
			  Wait(0)
			end
			local MyPed = PlayerPedId()
			local Vehicle = CreateVehicle(carHash, coordsVeh, headingVeh, true, false)
			SetModelAsNoLongerNeeded(carHash)
			Notification(nil, "Véhicule spawn avec succès.", 3500)
		end)

		local vehicleAdminReturn = ECM:AddItem(vehicleAdmin, "Retourné")
		ECM:OnActivate(vehicleAdminReturn, function()
			Notification(nil, "Véhicule retourné avec succès.", 3500)
			local netId = NetworkGetNetworkIdFromEntity(vehicle)
			if not netId then
				SetEntityHeading(vehicle, GetEntityHeading(vehicle))
			else
				TriggerServerEvent('ContextMenu:Vehicle:Return', netId)
			end
		end)

		if not IsPedInAnyVehicle(GetPlayerPed(-1)) then
			local vehicleAdminEnterForce = ECM:AddSubmenu(vehicleAdmin, "Rentrer de force")
			local vehicleAdminEnterForce1 = ECM:AddItem(vehicleAdminEnterForce, "Place 1")
			local vehicleAdminEnterForce2 = ECM:AddItem(vehicleAdminEnterForce, "Place 2")
			local vehicleAdminEnterForce3 = ECM:AddItem(vehicleAdminEnterForce, "Place 3")
			local vehicleAdminEnterForce4 = ECM:AddItem(vehicleAdminEnterForce, "Place 4")
			ECM:OnActivate(vehicleAdminEnterForce1, function()
				if not IsPedInAnyVehicle(GetPlayerPed(-1)) then
					SetPedIntoVehicle(GetPlayerPed(-1), vehicle, -1)
					Notification(nil, "Vous êtes entrer de force dans le véhicule.", 3500)
				else
					Notification("Erreur", "Action impossible...", 3500)
				end
			end)
			ECM:OnActivate(vehicleAdminEnterForce2, function()
				if not IsPedInAnyVehicle(GetPlayerPed(-1)) then
					SetPedIntoVehicle(GetPlayerPed(-1), vehicle, 0)
					Notification(nil, "Vous êtes entrer de force dans le véhicule.", 3500)
				else
					Notification("Erreur", "Action impossible...", 3500)
				end
			end)
			ECM:OnActivate(vehicleAdminEnterForce3, function()
				if not IsPedInAnyVehicle(GetPlayerPed(-1)) then
					SetPedIntoVehicle(GetPlayerPed(-1), vehicle, 1)
					Notification("Erreur", "Action impossible...", 3500)
					Notification(nil, "Vous êtes entrer de force dans le véhicule.", 3500)
				else
					Notification("Erreur", "Action impossible...", 3500)
				end
			end)
			ECM:OnActivate(vehicleAdminEnterForce4, function()
				if not IsPedInAnyVehicle(GetPlayerPed(-1)) then
					SetPedIntoVehicle(GetPlayerPed(-1), vehicle, 2)
					Notification(nil, "Vous êtes entrer de force dans le véhicule.", 3500)
				else
					Notification("Erreur", "Action impossible...", 3500)
				end
			end)
	    end

		if IsPedInAnyVehicle(GetPlayerPed(-1)) then
			local vehicleAdminCustom = ECM:AddSubmenu(vehicleAdmin, "~p~(Admin)~w~ Custom")

			local btnFullCustom = ECM:AddItem(vehicleAdminCustom, "Full Custom")
		ECM:OnActivate(btnFullCustom, function()
    	if IsPedInAnyVehicle(PlayerPedId(), false) then
        local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
        SetVehicleModKit(vehicle, 0)

        SetVehicleMod(vehicle, 11, GetNumVehicleMods(vehicle, 11) - 1, false) -- Moteur
        SetVehicleMod(vehicle, 12, GetNumVehicleMods(vehicle, 12) - 1, false) -- Freins
        SetVehicleMod(vehicle, 13, GetNumVehicleMods(vehicle, 13) - 1, false) -- Transmission
        SetVehicleMod(vehicle, 15, GetNumVehicleMods(vehicle, 15) - 1, false) -- Suspension

        ToggleVehicleMod(vehicle, 18, true) -- Turbo

        SetVehicleMod(vehicle, 23, 0, true)
        SetVehicleMod(vehicle, 24, 0, true)

        SetVehicleCustomPrimaryColour(vehicle, 0, 0, 0)
        SetVehicleCustomSecondaryColour(vehicle, 0, 0, 0)

        SetVehicleNumberPlateText(vehicle, "CUSTOM")

        ToggleVehicleMod(vehicle, 22, true)
        SetVehicleXenonLightsColor(vehicle, 0)

        for i = 0, 3 do
            SetVehicleNeonLightEnabled(vehicle, i, true)
        end
        SetVehicleNeonLightsColour(vehicle, 255, 255, 255)

        SetVehicleWindowTint(vehicle, 1)

        Notification(nil, "Full custom noir appliqué avec succès", 3500)
    else
        Notification("Erreur", "Vous n'êtes pas dans un véhicule.", 3500)
    end
end)


	local btnPrimary = ECM:AddItem(vehicleAdminCustom, "Couleur principale")
			ECM:OnActivate(btnPrimary, function()
				if IsPedInAnyVehicle(PlayerPedId()) then
					local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
					local inputColor = exports["kernel"]:ShowInput('Par exemple : rouge, bleu, vert, noir, blanc, jaune, rose', false, 320., "small_text")
		
					local colorMap = {
						["rouge"] = {r = 255, g = 0, b = 0},
						["bleu"]  = {r = 0, g = 0, b = 255},
						["vert"]  = {r = 0, g = 255, b = 0},
						["noir"]  = {r = 0, g = 0, b = 0},
						["blanc"] = {r = 255, g = 255, b = 255},
						["jaune"] = {r = 255, g = 255, b = 0},
						["rose"]  = {r = 255, g = 105, b = 180},
					}
		
					if inputColor and colorMap[string.lower(inputColor)] then
						local rgb = colorMap[string.lower(inputColor)]
						SetVehicleCustomPrimaryColour(vehicle, rgb.r, rgb.g, rgb.b)
						Notification("Véhicule", "Couleur principale : " .. inputColor, 3500)
					else
						Notification("Erreur", "Couleur non reconnue", 3500)
					end
				else
					Notification("Erreur", "Vous n'êtes pas dans un véhicule.", 3500)
				end
			end)
		
	local btnSecondary = ECM:AddItem(vehicleAdminCustom, "Couleur secondaire")
			ECM:OnActivate(btnSecondary, function()
				if IsPedInAnyVehicle(PlayerPedId()) then
					local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
					local inputColor = exports["kernel"]:ShowInput('Par exemple : rouge, bleu, vert, noir, blanc, jaune, rose', false, 320., "small_text")
		
					local colorMap = {
						["rouge"] = {r = 255, g = 0, b = 0},
						["bleu"]  = {r = 0, g = 0, b = 255},
						["vert"]  = {r = 0, g = 255, b = 0},
						["noir"]  = {r = 0, g = 0, b = 0},
						["blanc"] = {r = 255, g = 255, b = 255},
						["jaune"] = {r = 255, g = 255, b = 0},
						["rose"]  = {r = 255, g = 105, b = 180},
					}
		
					if inputColor and colorMap[string.lower(inputColor)] then
						local rgb = colorMap[string.lower(inputColor)]
						SetVehicleCustomSecondaryColour(vehicle, rgb.r, rgb.g, rgb.b)
						Notification("Véhicule", "Couleur secondaire : " .. inputColor, 3500)
					else
						Notification("Erreur", "Couleur non reconnue", 3500)
					end
				else
					Notification("Erreur", "Vous n'êtes pas dans un véhicule.", 3500)
				end
			end)
		end

		local vehicleInfos = nil

		ESX.TriggerServerCallback('ContextMenu:Vehicle:GetInfosFromPlate', function(data)
			vehicleInfos = data
		end, GetVehicleNumberPlateText(vehicle))	

		repeat Wait(0) until vehicleInfos ~= nil

		local vehicleAdminInfo = ECM:AddSubmenu(0, "~p~(Admin)~w~ Information")
		local vehicleAdminInfoPlate = ECM:AddItem(vehicleAdminInfo, "Plaque : "..GetVehicleNumberPlateText(vehicle))
		ECM:OnActivate(vehicleAdminInfoPlate, function()
			lib.setClipboard(GetVehicleNumberPlateText(vehicle))
			Notification(GetVehicleNumberPlateText(vehicle), "Copié dans le presse papier", 3500)
		end)

		local vehicleAdminInfoProprio = ECM:AddItem(vehicleAdminInfo, "Propriétaire : "..vehicleInfos.owner_name)
		ECM:OnActivate(vehicleAdminInfoProprio, function()
			lib.setClipboard(vehicleInfos.owner_name)
			Notification(vehicleInfos.owner_name, "Copié dans le presse papier", 3500)
		end)

		local vehicleAdminInfoProprioIdentifier = ECM:AddItem(vehicleAdminInfo, "Identifiant du propriétaire (cliquer)")
		ECM:OnActivate(vehicleAdminInfoProprioIdentifier, function()
			lib.setClipboard(vehicleInfos.owner_identifier)
			Notification(vehicleInfos.owner_identifier, "Copié dans le presse papier", 3500)
		end)

		local vehicleAdminInfoLockStatus = ECM:AddItem(vehicleAdminInfo, "Véhicule "..GetVehicleLockStatus(vehicle))
		ECM:OnActivate(vehicleAdminInfoLockStatus, function()
			exports["gflp10-carkeys"]:ToggleVehicleLock(vehicle)
			Notification(nil, "Vous avez "..GetVehicleLockStatus(vehicle).." le véhicule de force", 3500)
		end)

		local vehicleAdminInfoEngineStatus = ECM:AddItem(vehicleAdminInfo, "Moteur "..GetVehicleMotorStatus(vehicle))
		ECM:OnActivate(vehicleAdminInfoEngineStatus, function()
			exports["gflp10-carkeys"]:ToggleVehicleEngine(vehicle)
			Notification(nil, "Vous avez "..GetVehicleMotorStatus(vehicle).." le véhicule de force", 3500)
            end)
        end
    end)

    RegisterNetEvent('ContextMenu:Vehicle:Repair', function(netId)
        local vehicle = NetworkGetEntityFromNetworkId(netId)
        if DoesEntityExist(vehicle) then
            SetVehicleFixed(vehicle)
            SetEntityHeading(vehicle, GetEntityHeading(vehicle))
        end
    end)

    RegisterNetEvent('ContextMenu:Vehicle:Return', function(netId)
        local vehicle = NetworkGetEntityFromNetworkId(netId)
        if DoesEntityExist(vehicle) then
            SetEntityHeading(vehicle, GetEntityHeading(vehicle))
        end
    end)


    RegisterNetEvent("ConntextMenu:Vehicle:gotoveh", function(ped, veh)
        if not IsPedInAnyVehicle(ped) then
            SetPedIntoVehicle(ped, veh, -1)
            Notification(nil, "Vous êtes entrer de force dans le véhicule.", 3500)
        else
            Notification("Erreur", "Action impossible...", 3500)
        end
    end)