-- FA-Unchained: a campaign operation played by several players (simInit.lua's hook makes the partners' armies; nothing
-- here does anything in any other game). Joined to the end of /lua/ScenarioFramework.lua when Sim::fixes is on. The
-- units an operation counts in an area for its player are all the players'; a technology it gives or withholds is
-- told to the interface for each of them (the build restriction itself follows in simInit.lua's hook).
do
    local function Partners(army)
        if army == 1 or army == 'Player' then return ScenarioInfo.RemasterCoopArmies or {} end
        return {}
    end
    local AddRestrictionAlone, RemoveRestrictionAlone = AddRestriction, RemoveRestriction
    function AddRestriction(army, categories)
        AddRestrictionAlone(army, categories)
        for _, index in ipairs(Partners(army)) do
            Game.AddRestriction(categories, index)
            Sync.Restrictions = Game.GetRestrictions()
        end
    end
    function RemoveRestriction(army, categories, isSilent)
        RemoveRestrictionAlone(army, categories, isSilent)
        for _, index in ipairs(Partners(army)) do
            Game.RemoveRestriction(categories, index)
            Sync.Restrictions = Game.GetRestrictions()
            ArmyBrains[index]:ReEvaluateHQSupportFactoryRestrictions()
        end
    end
    local GetCatUnitsInAreaAlone, NumCatUnitsInAreaAlone = GetCatUnitsInArea, NumCatUnitsInArea
    function GetCatUnitsInArea(cat, area, brain)
        local units = GetCatUnitsInAreaAlone(cat, area, brain)
        if brain == ArmyBrains[1] then
            for _, index in ipairs(Partners(1)) do
                for _, unit in GetCatUnitsInAreaAlone(cat, area, ArmyBrains[index]) do table.insert(units, unit) end
            end
        end
        return units
    end
    function NumCatUnitsInArea(cat, area, brain)
        local count = NumCatUnitsInAreaAlone(cat, area, brain)
        if brain == ArmyBrains[1] then
            for _, index in ipairs(Partners(1)) do count = count + NumCatUnitsInAreaAlone(cat, area, ArmyBrains[index]) end
        end
        return count
    end

    -- The first operation asks its player for his faction in a dialog; here each has chosen in the lobby already.
    local RequestPlayerFactionAlone = RequestPlayerFaction
    function RequestPlayerFaction(callback)
        if not (ScenarioInfo.Options and ScenarioInfo.Options.RemasterCoop == 'on') then
            return RequestPlayerFactionAlone(callback)
        end
        ForkThread(function()
            WaitTicks(1)
            callback({ Faction = ScenarioInfo.Options.FACampaignFaction })
        end)
    end
end
