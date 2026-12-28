-- FA-Unchained: a campaign operation launched from the lobby, for one to four players. The lobby's slots are the
-- players only; here, as the game starts, the configuration is made the operation's: its own armies in their order
-- (the first the first player's, the others the computer's), then an army for each further player ("Player2" ..,
-- which data/fixes' simInit.lua hook sets up), the options SinglePlayerLaunch.SetupCampaignSession gives an operation,
-- and the campaign's own mod alone, as in the single-player campaign. The host makes it once and sends it, so every
-- player starts the same game. The lobby's own tables stay as they are (its last-game preset is saved after this).
do
    local kCampaignMod = '6AAFE20A-E851-11DB-B8BE-ECC755D89593'
    local kPlayers = 4

    local function CoopGame(info)
        if not info or not info.GameOptions or info.GameOptions.RemasterCoop == 'on' then return info end
        local scenario = import("/lua/ui/maputil.lua").LoadScenario(info.GameOptions.ScenarioFile)
        if not scenario or scenario.type ~= 'campaign' then return info end
        info = table.deepcopy(info)
        local slots = {}
        for slot, player in info.PlayerOptions do
            if player and player.Human then table.insert(slots, slot) end
        end
        table.sort(slots)
        local armies = scenario.Configurations.standard.teams[1].armies
        local players = {}
        for i, name in ipairs(armies) do
            players[i] = { PlayerName = name, ArmyName = name, Human = false, Civilian = false, Faction = 1, Team = 1,
                           AIPersonality = '', PlayerColor = i, ArmyColor = i, StartSpot = i, Ready = true }
        end
        for n, slot in ipairs(slots) do
            local player = info.PlayerOptions[slot]
            if n <= kPlayers then
                local at = n == 1 and 1 or table.getn(armies) + n - 1
                if not player.Faction or player.Faction > 3 or player.Faction < 1 then player.Faction = 1 end
                player.Team, player.StartSpot = 1, at
                player.ArmyName = n == 1 and armies[1] or 'Player' .. n
                players[at] = player
            else
                WARN("FA-Unchained: an operation takes " .. kPlayers .. " players; " .. tostring(player.PlayerName) .. " is left out")
            end
        end
        info.PlayerOptions = players
        local options = info.GameOptions
        local keys = { 'uef', 'aeon', 'cybran' }
        options.RemasterCoop = 'on'
        options.Difficulty = tonumber(options.RemasterCoopDifficulty) or 2
        options.FACampaignFaction = keys[players[1].Faction] or 'uef'
        options.DoNotShareUnitCap = true
        options.Timeouts = '-1'
        options.FogOfWar = 'explored'
        options.Victory = 'sandbox'
        options.CivilianAlliance = 'none'
        options.TeamSpawn = 'fixed'
        options.CommonArmy = 'Off'
        options.PrebuiltUnits = 'Off'
        options.NoRushOption = 'Off'
        options.CheatsEnabled = 'false'
        options.UnitCap = '500'
        options.RestrictedCategories = nil
        info.GameMods = { [kCampaignMod] = true }
        return info
    end

    local LobbyCommAlone = LobbyComm
    LobbyComm = Class(LobbyCommAlone) {
        BroadcastData = function(self, data)
            if data and data.Type == 'Launch' and data.GameInfo then
                local info = CoopGame(data.GameInfo)
                if info ~= data.GameInfo then data = { Type = 'Launch', GameInfo = info } end
            end
            return LobbyCommAlone.BroadcastData(self, data)
        end,
        LaunchGame = function(self, info)
            local made = CoopGame(info)
            if made ~= info then  -- (the host's own: its mods are by now the list the launch takes, not the uids)
                made.GameMods = import("/lua/mods.lua").GetGameMods(made.GameMods)
            end
            return LobbyCommAlone.LaunchGame(self, made)
        end,
    }
end
