
-- FA Remastered, the engine's script fixes (docs/deviations.md, "Area triggers"). Joined to the end of
-- /lua/scenariotriggers.lua when Sim::fixes is on; never in the playback of the original's replays.
--
-- An area trigger with a unit count (CreateAreaTrigger / CreateMultipleAreaTrigger with `unitCount`) is to
-- fire when there are at least that many units in the area, or with `lessThan` when there are fewer: so say
-- the notes of CreateAreaTrigger above and of TauntManager's AddAreaTaunt (">= number"), and so did the stock
-- game. FAF's AreaTriggerThread (line 101) compares the other way round (unitCount >= the count), which would
-- fire at once on an empty area; it never showed only because the thread used to stop at line 100 (the
-- helpers ScenarioUtilities.lua's fix now gives). The thread again, with the comparison as the notes say; the
-- rest as it was: the areas, the triggering unit (or the units, with a count) handed to the callback, the
-- TriggerManager and the name first when there is a name, once only or every tick.
function AreaTriggerThread(callback, areas, category, onceOnly, lessThan, aiBrain, unitCount, requireBuilt, name)
    local rects = ScenarioUtils.MultiAreaToMultiRect(areas)
    while true do
        local found, there
        if unitCount then
            local count
            found, count = ScenarioUtils.GetUnitsInArea(rects, category, aiBrain, requireBuilt)
            there = count >= unitCount
        else
            found = ScenarioUtils.FindUnitInArea(rects, category, aiBrain, requireBuilt)
            there = found and true or false
        end
        if there ~= (lessThan and true or false) then
            if name then
                callback(TriggerManager, name, found)
            else
                callback(found)
            end
            if onceOnly then
                return
            end
        end
        WaitTicks(1)
    end
end

-- FA-Unchained: a campaign operation played by several players (simInit.lua's hook makes the partners' armies; nothing
-- here does anything in any other game). What an operation waits for from its player's army, any of the players may
-- do: the trigger looks at each of their armies and fires once for all of them (each time, where it is not once
-- only). An army's counts (units built, enemies killed) are added up over the players, or an operation that waits for
-- the player's kills would wait for ever after a partner's. A partner's commander lost is the player's lost.
do
    local function Players(aiBrain)
        local partners = ScenarioInfo.RemasterCoopArmies
        if not (partners and partners[1] and aiBrain and aiBrain == ArmyBrains[1]) then return nil end
        local brains = { aiBrain }
        for _, index in ipairs(partners) do table.insert(brains, ArmyBrains[index]) end
        return brains
    end
    local function Once(callback)
        local fired = false
        return function(...)
            if fired then return end
            fired = true
            return callback(unpack(arg))
        end
    end

    local AreaTriggerThreadAlone = AreaTriggerThread
    function AreaTriggerThread(callback, areas, category, onceOnly, lessThan, aiBrain, unitCount, requireBuilt, name)
        local brains = Players(aiBrain)
        if not brains then
            return AreaTriggerThreadAlone(callback, areas, category, onceOnly, lessThan, aiBrain, unitCount, requireBuilt, name)
        end
        local rects = ScenarioUtils.MultiAreaToMultiRect(areas)
        while true do
            local units = {}
            for _, brain in ipairs(brains) do
                for _, unit in ScenarioUtils.GetUnitsInArea(rects, category, brain, requireBuilt) or {} do
                    table.insert(units, unit)
                end
            end
            local there = table.getn(units) >= (unitCount or 1)
            if there ~= (lessThan and true or false) then
                local found = units
                if not unitCount then found = units[1] end
                if name then callback(TriggerManager, name, found) else callback(found) end
                if onceOnly then return end
            end
            WaitTicks(1)
        end
    end

    local compare = {
        GreaterThan = function(a, b) return a > b end,
        GreaterThanOrEqual = function(a, b) return a >= b end,
        LessThan = function(a, b) return a < b end,
        LessThanOrEqual = function(a, b) return a <= b end,
    }
    local CreateArmyStatTriggerAlone = CreateArmyStatTrigger
    function CreateArmyStatTrigger(callback, aiBrain, name, triggers)
        local brains = Players(aiBrain)
        if not brains then return CreateArmyStatTriggerAlone(callback, aiBrain, name, triggers) end
        ForkThread(function()
            while true do
                WaitTicks(5)
                local all = true
                for _, trigger in triggers do
                    local sum = 0
                    for _, brain in ipairs(brains) do
                        if trigger.Category then
                            sum = sum + (brain:GetBlueprintStat(trigger.StatType, trigger.Category) or 0)
                        else
                            sum = sum + (brain:GetArmyStat(trigger.StatType, 0).Value or 0)
                        end
                    end
                    if not compare[trigger.CompareType](sum, trigger.Value) then all = false end
                end
                if all then
                    callback(aiBrain)
                    return
                end
            end
        end)
    end

    local CreateArmyIntelTriggerAlone = CreateArmyIntelTrigger
    function CreateArmyIntelTrigger(callback, aiBrain, reconType, blip, value, category, onceOnly, targetAIBrain)
        local brains = Players(aiBrain)
        if brains and onceOnly then callback = Once(callback) end
        for _, brain in ipairs(brains or { aiBrain }) do
            CreateArmyIntelTriggerAlone(callback, brain, reconType, blip, value, category, onceOnly, targetAIBrain)
        end
    end

    local CreateUnitNearTypeTriggerAlone = CreateUnitNearTypeTrigger
    function CreateUnitNearTypeTrigger(callback, unit, brain, category, distance, name)
        local brains = Players(brain)
        if not brains then return CreateUnitNearTypeTriggerAlone(callback, unit, brain, category, distance, name) end
        callback = Once(callback)
        local thread
        for _, b in ipairs(brains) do
            thread = CreateUnitNearTypeTriggerAlone(callback, unit, b, category, distance, name)
        end
        return thread
    end

    local CreateUnitDeathTriggerAlone = CreateUnitDeathTrigger
    function CreateUnitDeathTrigger(callback, unit)
        local cdrs = ScenarioInfo.RemasterCoopCDRs
        if cdrs and unit == ScenarioInfo.PlayerCDR then
            callback = Once(callback)
            for _, cdr in ipairs(cdrs) do CreateUnitDeathTriggerAlone(callback, cdr) end
        end
        return CreateUnitDeathTriggerAlone(callback, unit)
    end
end
