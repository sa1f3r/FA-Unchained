
-- FA Remastered, the engine's script fixes (docs/deviations.md, "ScenarioInfo.HumanPlayers"). Joined to the
-- end of /lua/simInit.lua when Sim::fixes is on; never in the playback of the original's replays.
--
-- FAF's cinematics.lua (SetInvincible, lines 49 and 53) goes through ScenarioInfo.HumanPlayers, a list of
-- army indices that only FAF's co-op launch makes. A campaign operation started on its own has none, so the
-- first cinematic that ends stops there with an error (X1CA_001: IntroNISPart2, x1ca_001_script.lua:549,
-- and the operation never starts its first mission). The stock game's cinematics.lua named army 1 there.
-- Made here as the session begins, when nobody made it: the armies whose ArmySetup entry says Human, in army
-- order (the armies SimObjectives.lua picks for 'HumanPlayers').
do
    local BeginSessionUnfixed = BeginSession
    function BeginSession()
        if not ScenarioInfo.HumanPlayers then
            local humans = {}
            for index, name in ipairs(ListArmies()) do
                local setup = ScenarioInfo.ArmySetup[name]
                if setup and setup.Human then
                    table.insert(humans, setup.ArmyIndex or index)
                end
            end
            ScenarioInfo.HumanPlayers = humans
        end
        return BeginSessionUnfixed()
    end
end

-- FA-Unchained: a campaign operation played by several players (Options.RemasterCoop = 'on', made by the lobby's hook,
-- ui/data/hook/lua/ui/lobby/lobbyComm.lua). The operation's own armies keep their numbers; each further player has an
-- army of his own after them ("Player2" ..), which the map's save does not know: it is given the entry of the
-- operation's army 'Player' without its units. What a script says about army 1 (alliances, build restrictions, the
-- unit cap) then holds for the partners too. Nothing here does anything in any other game.
-- (ScenarioInfo.RemasterCoopArmies: the partners' army numbers, in order; RemasterCoopNames: their names.)
do
    local SetupSessionAlone = SetupSession
    function SetupSession()
        SetupSessionAlone()
        if not (ScenarioInfo.Options and ScenarioInfo.Options.RemasterCoop == 'on') then return end
        local names = {}
        for i = 2, 16 do
            local setup = ScenarioInfo.ArmySetup['Player' .. i]
            if setup and setup.Human and not Scenario.Armies['Player' .. i] then
                table.insert(names, 'Player' .. i)
            end
        end
        ScenarioInfo.RemasterCoopNames = names
        ScenarioInfo.RemasterCoopArmies = {}
        local markers = Scenario.MasterChain and Scenario.MasterChain['_MASTERCHAIN_'] and Scenario.MasterChain['_MASTERCHAIN_'].Markers
        for _, name in ipairs(names) do
            local entry = {}
            for k, v in Scenario.Armies['Player'] do entry[k] = v end
            entry.Units = { type = 'GROUP', orders = '', platoon = '', Units = {} }
            entry.PlatoonBuilders = { next_platoon_builder_id = '0', Builders = {} }
            Scenario.Armies[name] = entry
            if markers and markers['Player'] and not markers[name] then
                markers[name] = markers['Player']
            end
        end
        if not names[1] then return end

        local function OfPlayer(army) return army == 1 or army == 'Player' end
        local function Partners() return ScenarioInfo.RemasterCoopArmies end
        local function IsPartner(army)
            for i, index in ipairs(Partners()) do
                if army == index or army == names[i] then return true end
            end
            return false
        end
        local setAlliance, setAllianceOneWay = SetAlliance, SetAllianceOneWay
        SetAlliance = function(a, b, state)
            setAlliance(a, b, state)
            for _, index in ipairs(Partners()) do
                if OfPlayer(a) and not OfPlayer(b) and not IsPartner(b) then setAlliance(index, b, state) end
                if OfPlayer(b) and not OfPlayer(a) and not IsPartner(a) then setAlliance(a, index, state) end
            end
        end
        SetAllianceOneWay = function(a, b, state)
            setAllianceOneWay(a, b, state)
            for _, index in ipairs(Partners()) do
                if OfPlayer(a) and not OfPlayer(b) and not IsPartner(b) then setAllianceOneWay(index, b, state) end
                if OfPlayer(b) and not OfPlayer(a) and not IsPartner(a) then setAllianceOneWay(a, index, state) end
            end
        end
        for _, name in ipairs({ 'AddBuildRestriction', 'RemoveBuildRestriction', 'SetArmyUnitCap' }) do
            local alone = _G[name]
            _G[name] = function(army, value)
                alone(army, value)
                if OfPlayer(army) then
                    for _, index in ipairs(Partners()) do alone(index, value) end
                end
            end
        end
    end

    local OnCreateArmyBrainAlone = OnCreateArmyBrain
    function OnCreateArmyBrain(index, brain, name, nickname)
        for _, partner in ipairs(ScenarioInfo.RemasterCoopNames or {}) do
            if partner == name then table.insert(ScenarioInfo.RemasterCoopArmies, index) end
        end
        return OnCreateArmyBrainAlone(index, brain, name, nickname)
    end
end
