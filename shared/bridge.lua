Bridge = {
    name = nil,
    core = nil,
}

local needs = { hunger = 100, thirst = 100, has = false }

local function started(res)
    return GetResourceState(res) == 'started'
end

local function resolve()
    local forced = Config.Framework

    if forced == 'standalone' then
        Bridge.name = 'standalone'
        return
    end

    if (forced == 'auto' or forced == 'esx') and started('es_extended') then
        local ok, core = pcall(function() return exports['es_extended']:getSharedObject() end)
        if ok and core then
            Bridge.name = 'esx'
            Bridge.core = core
        end
    elseif (forced == 'auto' or forced == 'qbox') and started('qbx_core') then
        local ok, core = pcall(function() return exports.qbx_core:GetCoreObject() end)
        if not (ok and core) and started('qb-core') then
            ok, core = pcall(function() return exports['qb-core']:GetCoreObject() end)
        end
        Bridge.name = 'qbox'
        Bridge.core = (ok and core) or nil
    elseif (forced == 'auto' or forced == 'qb') and started('qb-core') then
        local ok, core = pcall(function() return exports['qb-core']:GetCoreObject() end)
        if ok and core then
            Bridge.name = 'qb'
            Bridge.core = core
        end
    end
end

local function bindEsxStatus()
    if GetResourceState('esx_status') ~= 'started' then return end
    needs.has = true
    AddEventHandler('esx_status:onTick', function(data)
        for i = 1, #data do
            local st = data[i]
            local pct = st.percent or (st.max and st.max > 0 and st.val and st.val / st.max * 100) or (st.val and st.val / 10000) or nil
            if pct then
                if st.name == 'hunger' then needs.hunger = pct
                elseif st.name == 'thirst' then needs.thirst = pct end
            end
        end
    end)
end

resolve()

if Bridge.name == 'esx' then
    bindEsxStatus()
elseif Bridge.name == 'qb' or Bridge.name == 'qbox' then
    needs.has = true
end

if not Bridge.name then
    CreateThread(function()
        local tries = 0
        while not Bridge.name and tries < 50 do
            Wait(200)
            resolve()
            tries = tries + 1
        end
        if Bridge.name == 'esx' then
            bindEsxStatus()
        elseif Bridge.name == 'qb' or Bridge.name == 'qbox' then
            needs.has = true
        elseif not Bridge.name then
            Bridge.name = 'standalone'
            print('^3[jrmy_hud]^7 no supported framework found, running standalone (no money / job / needs).')
        end
    end)
end

local function playerData()
    if Bridge.name == 'esx' and Bridge.core then
        local ok, pd = pcall(function() return Bridge.core.GetPlayerData() end)
        return ok and pd or nil
    elseif Bridge.name == 'qbox' then
        local ok, pd = pcall(function() return exports.qbx_core:GetPlayerData() end)
        if ok and pd then return pd end
        if Bridge.core then
            local ok2, pd2 = pcall(function() return Bridge.core.Functions.GetPlayerData() end)
            return ok2 and pd2 or nil
        end
    elseif Bridge.name == 'qb' and Bridge.core then
        local ok, pd = pcall(function() return Bridge.core.Functions.GetPlayerData() end)
        return ok and pd or nil
    end
    return nil
end

function Bridge.PD()
    return playerData()
end

function Bridge.GetMoney(pd)
    local cash, bank = 0, 0
    pd = pd or playerData()
    if not pd then return cash, bank end

    if Bridge.name == 'esx' then
        cash = pd.money or 0
        for _, acc in ipairs(pd.accounts or {}) do
            if acc.name == 'money' then cash = acc.money or cash
            elseif acc.name == 'bank' then bank = acc.money or bank end
        end
    elseif Bridge.name == 'qb' or Bridge.name == 'qbox' then
        if pd.money then
            cash = pd.money.cash or 0
            bank = pd.money.bank or 0
        end
    end
    return cash, bank
end

function Bridge.GetJob(pd)
    pd = pd or playerData()
    if not pd or not pd.job then return '', '' end
    local j = pd.job

    if Bridge.name == 'esx' then
        return j.label or j.name or '', j.grade_label or ''
    end
    local grade = j.grade
    local gradeLabel = ''
    if type(grade) == 'table' then gradeLabel = grade.name or grade.label or '' end
    return j.label or j.name or '', gradeLabel
end

function Bridge.GetNeeds(pd)
    if not needs.has then return nil, nil end
    if Bridge.name == 'esx' then
        return needs.hunger, needs.thirst
    elseif Bridge.name == 'qb' or Bridge.name == 'qbox' then
        pd = pd or playerData()
        local m = pd and pd.metadata or {}
        return m.hunger or 100, m.thirst or 100
    end
    return nil, nil
end

function Bridge.T(key, ...)
    local dict = Locales[Config.Locale] or Locales['en'] or {}
    local str = dict[key] or (Locales['en'] and Locales['en'][key]) or key
    if select('#', ...) > 0 then
        return string.format(str, ...)
    end
    return str
end
