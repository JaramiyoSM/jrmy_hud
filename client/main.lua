local playerId = PlayerId()
local editorOpen = false
local seatbelt = false
local last = {}
local lastVeh = { active = nil }

local function send(action, data)
    SendNUIMessage({ action = action, data = data })
end

local function round(n)
    return math.floor(n + 0.5)
end

local function clamp(n, lo, hi)
    if n < lo then return lo elseif n > hi then return hi end
    return n
end

local function pushInit()
    send('init', {
        colors = Config.Colors,
        modules = Config.Modules,
        status = Config.Status,
        unit = Config.SpeedUnit,
        design = Config.Design,
        minimap = Config.Minimap,
        locale = {
            cash = Bridge.T('cash'),
            bank = Bridge.T('bank'),
            editorTitle = Bridge.T('editor_title'),
            editorHint = Bridge.T('editor_hint'),
            save = Bridge.T('save'),
            reset = Bridge.T('reset'),
            close = Bridge.T('close'),
        },
    })
end

local hudReady = false

local function setReady(v)
    if hudReady == v then return end
    hudReady = v
    send('visible', { show = v })
end

CreateThread(function()
    Wait(500)
    pushInit()
end)

local function spawnedInWorld()
    local ped = PlayerPedId()
    return NetworkIsSessionStarted()
        and NetworkIsPlayerActive(playerId)
        and IsScreenFadedIn()
        and DoesEntityExist(ped)
        and not IsPlayerSwitchInProgress()
        and not IsEntityDead(ped)
        and GetEntityHealth(ped) > 0
end

local function onFrameworkLoaded()
    pushInit()
    setReady(true)
end

RegisterNetEvent('esx:playerLoaded', onFrameworkLoaded)
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', onFrameworkLoaded)
RegisterNetEvent('qbx_core:client:playerLoaded', onFrameworkLoaded)
RegisterNetEvent('esx:onPlayerLogout', function() setReady(false) end)
RegisterNetEvent('QBCore:Client:OnPlayerUnload', function() setReady(false) end)
RegisterNetEvent('qbx_core:client:playerLoggedOut', function() setReady(false) end)

CreateThread(function()
    while not hudReady do
        Wait(500)
        if spawnedInWorld() then
            if Bridge.name == 'standalone' then
                setReady(true)
            elseif Bridge.core then
                local pd = Bridge.PD()
                if pd and (pd.job or pd.PlayerData) then setReady(true) end
            end
        end
    end
end)

if Config.HideNativeCash then
    CreateThread(function()
        while true do
            if hudReady then
                HideHudComponentThisFrame(3)
                HideHudComponentThisFrame(4)
                HideHudComponentThisFrame(13)
                Wait(0)
            else
                Wait(500)
            end
        end
    end)
end

local voiceRange = 2
CreateThread(function()
    if GetResourceState('pma-voice') ~= 'started' then return end
    Wait(1000)
    local prox = LocalPlayer.state and LocalPlayer.state['proximity']
    if type(prox) == 'table' and prox.index then voiceRange = prox.index end
    AddStateBagChangeHandler('proximity', nil, function(bagName, _, value)
        if bagName == ('player:%s'):format(GetPlayerServerId(playerId)) and type(value) == 'table' and value.index then
            voiceRange = value.index
        end
    end)
end)

local function voiceState()
    return NetworkIsPlayerTalking(playerId), voiceRange
end

CreateThread(function()
    while true do
        if not hudReady then
            Wait(500)
        else
            local ped = PlayerPedId()
            local pd = Bridge.PD()
            local cur = {}

            local hp = GetEntityHealth(ped)
            cur.health = hp <= 100 and 0 or clamp(round(hp - 100), 0, 100)
            cur.armor = clamp(round(GetPedArmour(ped)), 0, 100)
            cur.stamina = clamp(round(100 - GetPlayerSprintStaminaRemaining(playerId)), 0, 100)

            local hunger, thirst = Bridge.GetNeeds(pd)
            cur.hunger = hunger and clamp(round(hunger), 0, 100) or nil
            cur.thirst = thirst and clamp(round(thirst), 0, 100) or nil

            if IsPedSwimmingUnderWater(ped) then
                cur.oxygen = clamp(round(GetPlayerUnderwaterTimeRemaining(playerId) * 10), 0, 100)
            else
                cur.oxygen = nil
            end

            cur.talking, cur.range = voiceState()

            local cash, bank = Bridge.GetMoney(pd)
            cur.cash = cash
            cur.bank = bank

            local job, grade = Bridge.GetJob(pd)
            cur.job = job
            cur.grade = grade

            cur.id = GetPlayerServerId(playerId)
            cur.time = string.format('%02d:%02d', GetClockHours(), GetClockMinutes())
            cur.hide = IsPauseMenuActive()

            local changed = false
            for k, v in pairs(cur) do
                if last[k] ~= v then changed = true break end
            end
            if not changed then
                for k, v in pairs(last) do
                    if cur[k] ~= v then changed = true break end
                end
            end

            if changed then
                last = cur
                send('status', cur)
            end

            Wait(Config.Refresh)
        end
    end
end)

local function fuelOf(veh)
    local sb = Entity(veh).state and Entity(veh).state.fuel
    if sb ~= nil then return clamp(round(sb + 0.0), 0, 100) end
    return clamp(round(GetVehicleFuelLevel(veh)), 0, 100)
end

CreateThread(function()
    while true do
        if not hudReady then
            Wait(500)
        else
            local wait = 250
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)

            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
                wait = 60
                local speedMs = GetEntitySpeed(veh)
                local speed = Config.SpeedUnit == 'mph' and round(speedMs * 2.236936) or round(speedMs * 3.6)
                local _, lightsOn, highBeams = GetVehicleLightsState(veh)
                local indic = GetVehicleIndicatorLights(veh)

                local v = {
                    active = true,
                    speed = speed,
                    gear = GetVehicleCurrentGear(veh),
                    fuel = fuelOf(veh),
                    seatbelt = seatbelt,
                    lights = (lightsOn == 1 or highBeams == 1),
                    signalL = (indic == 2 or indic == 3),
                    signalR = (indic == 1 or indic == 3),
                    engine = clamp(round(GetVehicleEngineHealth(veh) / 10), 0, 100),
                }

                local changed = false
                for k, val in pairs(v) do
                    if lastVeh[k] ~= val then changed = true break end
                end
                if changed then
                    lastVeh = v
                    send('vehicle', v)
                end
            elseif lastVeh.active ~= false then
                lastVeh = { active = false }
                seatbelt = false
                send('vehicle', { active = false })
            end

            Wait(wait)
        end
    end
end)

if Config.Seatbelt.enabled then
    RegisterCommand('+jrmyseatbelt', function()
        local ped = PlayerPedId()
        if GetVehiclePedIsIn(ped, false) == 0 then return end
        seatbelt = not seatbelt
        if Config.Seatbelt.ejection then
            SetPedConfigFlag(ped, 32, not seatbelt)
        end
        PlaySoundFrontend(-1, seatbelt and 'SELECT' or 'BACK', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
    end, false)
    RegisterCommand('-jrmyseatbelt', function() end, false)
    RegisterKeyMapping('+jrmyseatbelt', 'Toggle seatbelt (jrmy_hud)', 'keyboard', Config.Seatbelt.key)
end

local function setupMinimap()
    if Config.Minimap.hideBars then
        CreateThread(function()
            local mm = RequestScaleformMovie('minimap')
            while not HasScaleformMovieLoaded(mm) do Wait(0) end
            SetRadarBigmapEnabled(false, false)
            while true do
                if hudReady then
                    BeginScaleformMovieMethod(mm, 'SETUP_HEALTH_ARMOUR')
                    ScaleformMovieMethodAddParamInt(3)
                    EndScaleformMovieMethod()
                    Wait(0)
                else
                    Wait(500)
                end
            end
        end)
    end

    if Config.Minimap.showOnFoot then
        CreateThread(function()
            while true do
                if hudReady and GetVehiclePedIsIn(PlayerPedId(), false) == 0 then
                    DisplayRadar(true)
                end
                Wait(1000)
            end
        end)
    end

    if Config.Minimap.reshape then
        CreateThread(function()
            local dict = Config.Minimap.shape == 'circle' and 'circlemap' or 'squaremap'
            RequestStreamedTextureDict(dict, false)
            local tries = 0
            while not HasStreamedTextureDictLoaded(dict) and tries < 40 do
                Wait(50)
                tries = tries + 1
            end
            if not HasStreamedTextureDictLoaded(dict) then
                print(('^3[jrmy_hud]^7 minimap reshape on but texture "%s" not found. Add the mask to stream/ (see README).'):format(dict))
                return
            end
            pcall(function()
                AddReplaceTexture('platform:/textures/graphics', 'radarmasksm', dict, 'radarmasksm')
                AddReplaceTexture('platform:/textures/graphics', 'radarmask1g', dict, 'radarmasksm')
            end)
        end)
    end
end

CreateThread(function()
    Wait(1000)
    setupMinimap()
end)

local lastFitRect

local function applyMinimapFit(r)
    local off = Config.Minimap.fitOffset or {}
    local x = clamp((r.x or 0.0) + (off.x or 0.0), -0.5, 1.0)
    local y = clamp((r.y or 0.0) + (off.y or 0.0), -0.5, 1.0)
    local w = clamp(r.w or 0.15, 0.02, 1.0)
    local h = clamp(r.h or 0.20, 0.02, 1.0)
    local scale = Config.Minimap.fitScale or 1.16
    local by = 1.0 - (y + h)
    SetMinimapClipType(0)
    SetMinimapComponentPosition('minimap_mask', 'L', 'B', x, by, w, h)
    local mw, mh = w * scale, h * scale
    SetMinimapComponentPosition('minimap', 'L', 'B', x - (mw - w) * 0.5, by - (mh - h) * 0.5, mw, mh)
    local sw, sh = w * (scale + 0.4), h * (scale + 0.4)
    SetMinimapComponentPosition('minimap_blur', 'L', 'B', x - (sw - w) * 0.5, by - (sh - h) * 0.5, sw, sh)
    lastFitRect = r
end

RegisterNUICallback('minimap', function(d, cb)
    if Config.Minimap.fit and d and d.w then applyMinimapFit(d) end
    cb('ok')
end)

CreateThread(function()
    while true do
        Wait(2000)
        if Config.Minimap.fit and lastFitRect and hudReady then
            applyMinimapFit(lastFitRect)
        end
    end
end)

local function closeEditor()
    editorOpen = false
    SetNuiFocus(false, false)
    send('editor', { open = false })
end

local function openEditor()
    if not hudReady then return end
    editorOpen = true
    SetNuiFocus(true, true)
    send('editor', { open = true })
end

RegisterCommand(Config.Command, function()
    if editorOpen then closeEditor() else openEditor() end
end, false)
if Config.OpenKey ~= '' then
    RegisterKeyMapping(Config.Command, 'Open jrmy_hud editor', 'keyboard', Config.OpenKey)
end

RegisterNUICallback('closeEditor', function(_, cb)
    closeEditor()
    cb(1)
end)
