-- FA-Unchained: the campaign's operations in the lobby's map list, to be played by several players (the launch:
-- lobby/lobbyComm.lua's hook; the armies: data/fixes, simInit.lua's hook). An operation has the difficulty as its
-- option there.
do
    local LoadScenarioAlone = LoadScenario
    function LoadScenario(file)
        local scenario = LoadScenarioAlone(file)
        if scenario and scenario.type == 'campaign' and not scenario.options then
            scenario.options = {
                {
                    default = 2,
                    label = "Campaign Difficulty",
                    help = "How hard the operation is",
                    key = 'RemasterCoopDifficulty',
                    values = {
                        { text = "Easy", help = "The operation's easy level", key = 1 },
                        { text = "Normal", help = "The operation's normal level", key = 2 },
                        { text = "Hard", help = "The operation's hard level", key = 3 },
                    },
                },
            }
        end
        return scenario
    end

    local EnumerateSkirmishScenariosAlone = EnumerateSkirmishScenarios
    function EnumerateSkirmishScenarios(nameFilter, sortFunc)
        local scenarios = EnumerateSkirmishScenariosAlone(nameFilter, sortFunc)
        for i = 6, 1, -1 do
            local files = DiskFindFiles('/maps', 'X1CA_00' .. i .. '_scenario.lua')
            local scenario = files[1] and LoadScenario(files[1])
            if scenario and scenario.type == 'campaign' and IsScenarioPlayable(scenario) then
                -- (the operation's title, as the campaign's own screens show it; the map's name is its file's)
                local ok, operation = pcall(import, string.gsub(files[1], '_scenario', '_operation'))
                local title = ok and operation.operationData and operation.operationData.long_name
                scenario.name = "Campaign " .. i .. ": " .. LOC(title or scenario.name)
                table.insert(scenarios, 1, scenario)
            end
        end
        return scenarios
    end
end
