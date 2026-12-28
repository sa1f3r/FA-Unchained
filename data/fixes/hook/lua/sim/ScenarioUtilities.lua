
-- FA Remastered, the engine's script fixes (docs/deviations.md, "Area triggers"). Joined to the end of
-- /lua/sim/ScenarioUtilities.lua when Sim::fixes is on; never in the playback of the original's replays.
--
-- FAF's scenariotriggers.lua (AreaTriggerThread, lines 100 and 105: every area trigger) asks this file for
-- GetUnitsInArea(rects, category, aiBrain, requireBuilt) and FindUnitInArea(rects, category, aiBrain,
-- requireBuilt), which this FAF build does not have: the thread stops with an error at its first look, and no
-- area trigger ever fires. The file has the same two helpers under other names (above):
-- GetUnitsInMultiRect(category, rects, aiBrain, requireBuilt) -> the units and their count, and
-- FindUnitInMultiRect(rects, category, aiBrain, requireBuilt) -> the first unit or nil. The names the caller
-- uses are given to them here, with the arguments in the caller's order. A build that has its own keeps it.
if not rawget(getfenv(1), 'GetUnitsInArea') then
    function GetUnitsInArea(rects, category, aiBrain, requireBuilt)
        return GetUnitsInMultiRect(category, rects, aiBrain, requireBuilt)
    end
end
if not rawget(getfenv(1), 'FindUnitInArea') then
    function FindUnitInArea(rects, category, aiBrain, requireBuilt)
        return FindUnitInMultiRect(rects, category, aiBrain, requireBuilt)
    end
end

-- FA-Unchained: a campaign operation played by several players (simInit.lua's hook makes the partners' armies; nothing
-- here does anything in any other game). The partners are the allies of army 1 with a colour of their own, and when
-- the operation brings its player's commander, each partner's comes beside it, of the faction he chose.
do
    local colours = { { 255, 191, 0 }, { 0, 200, 160 }, { 200, 80, 220 } }
    local InitializeScenarioArmiesAlone = InitializeScenarioArmies
    function InitializeScenarioArmies()
        local groups = InitializeScenarioArmiesAlone()
        local partners = ScenarioInfo.RemasterCoopArmies
        if partners and partners[1] then
            for i, index in ipairs(partners) do
                for other = 1, table.getn(ListArmies()) do
                    if other ~= index then
                        local state = 'Neutral'
                        if other == 1 or table.find(partners, other) or IsAlly(1, other) then
                            state = 'Ally'
                        elseif IsEnemy(1, other) then
                            state = 'Enemy'
                        end
                        SetAlliance(index, other, state)
                    end
                end
                SetArmyColor(index, unpack(colours[math.mod(i - 1, 3) + 1]))
            end
        end
        return groups
    end

    local commanders = { 'uel0001', 'ual0001', 'url0001' }  -- (UEF, Aeon, Cybran: the factions of the operations)
    local places = { { 8, 0 }, { -8, 0 }, { 0, 8 }, { 0, -8 }, { 8, 8 }, { -8, 8 }, { 8, -8 }, { -8, -8 },
                     { 14, 0 }, { -14, 0 }, { 0, 14 }, { 0, -14 } }
    -- the first places round the commander that lie on dry land of about its height
    local function PlaceBeside(position, taken)
        local x, z = position[1], position[3]
        local height = GetTerrainHeight(x, z)
        for i, offset in ipairs(places) do
            local px, pz = x + offset[1], z + offset[2]
            local ground = GetTerrainHeight(px, pz)
            if not taken[i] and math.abs(ground - height) < 2 and GetSurfaceHeight(px, pz) <= ground + 0.1 then
                taken[i] = true
                return px, ground, pz
            end
        end
        return x + 4, height, z + 4
    end

    local CreateArmyUnitAlone = CreateArmyUnit
    function CreateArmyUnit(strArmy, strUnit)
        local unit, platoon, platoonName = CreateArmyUnitAlone(strArmy, strUnit)
        local partners = ScenarioInfo.RemasterCoopArmies
        if partners and partners[1] and strArmy == 'Player' and not ScenarioInfo.RemasterCoopCDRs
            and EntityCategoryContains(categories.COMMAND, unit)
        then
            ScenarioInfo.RemasterCoopCDRs = {}
            local taken = {}
            for i, index in ipairs(partners) do
                local name = ScenarioInfo.RemasterCoopNames[i]
                local faction = ScenarioInfo.ArmySetup[name].Faction
                local x, y, z = PlaceBeside(unit:GetPosition(), taken)
                local cdr = CreateUnitHPR(commanders[faction] or commanders[1], name, x, y, z, 0, 0, 0)
                cdr:SetCustomName(ArmyBrains[index].Nickname)
                cdr:PlayCommanderWarpInEffect()
                ArmyBrains[index].CDR = cdr
                table.insert(ScenarioInfo.RemasterCoopCDRs, cdr)
            end
        end
        return unit, platoon, platoonName
    end
end
