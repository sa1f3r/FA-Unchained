-- A campaign operation played by two programs over loopback (UDP): both parts in this file. The runner puts in front
-- of it, for each program: COOP_ROLE = "host" | "join", COOP_OP = 1..6, COOP_PORT, COOP_RUN_TO = <beat>.
-- The host launches the operation through lobbyComm.lua's own BroadcastData and LaunchGame, with the lobby's slots 1
-- (UEF) and 2 (Cybran), so our hook makes the operation's configuration. In the game: two human armies allied, each
-- (COOP_OP = 0: a battle of one against one on Seton's Clutch in place of an operation: enemies; the joiner blows up
-- its commander after the walk, and both programs must show it defeated and the game over.)
-- program's focus on its own, each with a commander of its faction; both walk their commander; no desync.
--   moho64ui --init <init.lua> --prefs <a copy> --stage frontend --no-world --lua <file> --game-lua <file>
--            --frames 2000000000 --log <log>      (MOHO64_FINGERPRINT=<file> for the fingerprints)
local HOST, OP, PORT, RUN_TO = COOP_ROLE == "host", COOP_OP, COOP_PORT, COOP_RUN_TO
local failed = 0
local function check(what, got, want)
    if got == want then
        LOG("TEST ok   " .. what)
    else
        failed = failed + 1
        LOG("TEST FAIL " .. what .. ": got " .. tostring(got) .. ", want " .. tostring(want))
    end
end
local function WaitFor(cond, seconds)
    local deadline = moho64ui_WallSeconds() + seconds
    while not cond() and moho64ui_WallSeconds() < deadline do WaitFrames(1) end
    return cond()
end
local function Done()
    LOG("TEST done: " .. failed .. " failed")
    ForkThread(function()  -- (also called from the lobby's callbacks, which cannot wait)
        WaitFor(function() return false end, 1)
        ExitApplication()
    end)
end
ForkThread(function()
    WaitFor(function() return false end, 85)
    LOG("TEST FAIL the run took too long, at tick " .. tostring(rawget(_G, "GameTick") and GameTick()))
    LOG("TEST done: hung")
    ExitApplication()
end)

if not (GetArmiesTable and GetArmiesTable()) then
    local LobbyComm = import("/lua/ui/lobby/lobbyComm.lua")
    local lobby
    if HOST then
        local file = OP == 0 and "/maps/scmp_009/scmp_009_scenario.lua" or "/maps/X1CA_00" .. OP .. "/X1CA_00" .. OP .. "_scenario.lua"
        local listed = false
        for _, s in import("/lua/ui/maputil.lua").EnumerateSkirmishScenarios() do
            if (string.lower(s.file) == string.lower(file)) then listed = s.name end
        end
        LOG("TEST note: listed as " .. tostring(listed))
        check("the operation is in the lobby's map list", listed ~= false, true)
        local joiner
        lobby = LobbyComm.CreateLobbyComm("UDP", PORT, "Host", nil, nil)
        lobby.DataReceived = function(self, data) if data.Type == 'Hello' then joiner = data.SenderID end end
        lobby.GameLaunched = function(self) self:Destroy() end
        lobby.LaunchFailed = function(self, why) check("the launch", why, nil) Done() end
        lobby:HostGame()
        ForkThread(function()
            check("the joiner says hello", WaitFor(function() return joiner ~= nil end, 40), true)
            local function Player(name, owner, spot, faction)
                return { PlayerName = name, OwnerID = owner, Human = true, Civilian = false, Faction = faction, Team = 1,
                         StartSpot = spot, PlayerColor = spot, ArmyColor = spot, AIPersonality = "", Ready = true }
            end
            local info = {
                GameMods = {}, Observers = {},
                GameOptions = { ScenarioFile = file, Victory = "demoralization", CheatsEnabled = "false", FogOfWar = "explored",
                                GameSpeed = "normal", UnitCap = "1000", Share = "ShareUntilDeath", CivilianAlliance = "enemy",
                                PrebuiltUnits = "Off", NoRushOption = "Off", Timeouts = "3", TeamSpawn = "fixed",
                                TeamLock = "locked", DisconnectionDelay02 = "90", AIReplacement = "Off",
                                RemasterSimOrder = "parallel", RemasterCoopDifficulty = 2 },
                PlayerOptions = { Player("Host", lobby:GetLocalPlayerID(), 1, 1), Player("Joiner", joiner, 2, 3) },
            }
            lobby:BroadcastData({ Type = 'Launch', GameInfo = info })
            check("the lobby's own table is left as it was", info.GameOptions.RemasterCoop, nil)
            lobby:LaunchGame(info)
        end)
    else
        local welcome, why, launched
        ForkThread(function()
            local deadline = moho64ui_WallSeconds() + 40
            repeat
                if lobby then lobby:Destroy() end
                why = nil
                lobby = LobbyComm.CreateLobbyComm("UDP", 0, "Joiner", nil, nil)
                lobby.ConnectionToHostEstablished = function(self, id) welcome = id end
                lobby.ConnectionFailed = function(self, reason) why = reason end
                lobby.DataReceived = function(self, data)
                    if data.Type == 'Launch' then
                        launched = true
                        data.GameInfo.GameMods = import("/lua/mods.lua").GetGameMods(data.GameInfo.GameMods)
                        self:LaunchGame(data.GameInfo)
                    end
                end
                lobby.GameLaunched = function(self) self:Destroy() end
                lobby.LaunchFailed = function(self, reason) check("the launch", reason, nil) Done() end
                lobby:JoinGame("127.0.0.1:" .. PORT, "Host", "0")
                WaitFor(function() return welcome ~= nil or why ~= nil end, 10)
            until welcome or moho64ui_WallSeconds() > deadline
            lobby:SendData("0", { Type = 'Hello' })
            check("the host launches", WaitFor(function() return launched end, 40), true)
        end)
    end
    return
end

-- (an opening's cinematic waits for its camera's moves: a test that moved the camera meanwhile would hold it for ever)
local cinematicOver = false
do
    local gamemain = import("/lua/ui/game/gamemain.lua")
    local NISMode = gamemain.NISMode
    gamemain.NISMode = function(state)
        LOG("TEST note: cinematic " .. tostring(state) .. " at tick " .. GameTick())
        if state == 'off' then cinematicOver = true end
        return NISMode(state)
    end
end
local desyncs = 0
local uimain = import("/lua/ui/uimain.lua")
uimain.ShowDesyncDialog = function(beat) desyncs = desyncs + 1 LOG("TEST FAIL desync at beat " .. tostring(beat)) end
ForkThread(function()
    local armies = GetArmiesTable()
    local humans = 0
    for i, a in armies.armiesTable do
        if a.human then humans = humans + 1 end
        LOG("TEST note: army " .. i .. " " .. tostring(a.name) .. " (" .. tostring(a.nickname) .. ") human " .. tostring(a.human))
    end
    check("two human armies", humans, 2)
    check("the focus is this player's own army", armies.armiesTable[GetFocusArmy()].nickname, HOST and "Host" or "Joiner")
    check("two clients", table.getn(GetSessionClients()), 2)
    local cdr
    check("this player's commander comes", WaitFor(function()
        for _, u in GetArmyAvatars() or {} do
            if u:IsInCategory("COMMAND") then cdr = u end
        end
        return cdr ~= nil or GameTick() >= RUN_TO
    end, 90) and cdr ~= nil, true)
    if cdr then
        LOG("TEST note: the commander is there at tick " .. GameTick())
        check("of the chosen faction", cdr:IsInCategory(HOST and "UEF" or "CYBRAN"), true)
        local from = cdr:GetPosition()
        local x, z = from[1], from[3]
        if OP ~= 0 then
            check("the opening ends", WaitFor(function() return cinematicOver end, 60), true)
        end
        local walked, try = false, 0
        local ways = { { 12, 12 }, { -12, -12 }, { 12, -12 }, { -12, 12 }, { 0, 14 }, { 0, -14 }, { 14, 0 }, { -14, 0 } }
        while not walked and GameTick() < RUN_TO do  -- (the opening's cinematic holds the input: again until it takes)
            local view = import("/lua/ui/game/worldview.lua").viewLeft
            local cam = GetCamera("WorldCamera")
            local s = cam:SaveSettings()
            s.Focus, s.Zoom = cdr:GetPosition(), 100
            cam:RestoreSettings(s)
            WaitFrames(5)
            SelectUnits({ cdr })
            try = try + 1
            local way = ways[math.mod(try + (HOST and 0 or 1), 8) + 1]  -- (another way each time: a cliff may stand in one)
            local p = cdr:GetPosition()
            local at = view:Project({ p[1] + way[1], p[2], p[3] + way[2] })
            LOG(string.format("TEST note: try %d at tick %d: commander %.1f %.1f, %d selected, idle %s, click %.0f %.0f", try,
                GameTick(), p[1], p[3], table.getn(GetSelectedUnits() or {}), tostring(cdr:IsIdle()), at.x, at.y))
            moho64ui_MouseMove(at.x, at.y)
            WaitFrames(2)
            moho64ui_MouseButton("Right", true, at.x, at.y)
            moho64ui_MouseButton("Right", false, at.x, at.y)
            local t = GameTick()
            WaitFor(function() return GameTick() >= t + 60 end, 30)
            p = cdr:GetPosition()
            walked = math.abs(p[1] - x) + math.abs(p[3] - z) > 4
        end
        check("the commander takes this player's order", walked, true)
        LOG("TEST note: walked by tick " .. GameTick())
    end
    -- each player pauses the game once and lets it go on (the host first, by the tick)
    if GameTick() < RUN_TO - 300 then
        local start = OP == 0 and 250 or RUN_TO - 300
        if HOST then
            WaitFor(function() return GameTick() >= start end, 60)
        else
            check("the host's pause comes", WaitFor(function() return SessionIsPaused() end, 60), true)
            check("and ends", WaitFor(function() return not SessionIsPaused() end, 30), true)
            WaitFor(function() return GameTick() >= start + 60 end, 30)
        end
        SessionRequestPause()
        check("our pause comes", WaitFor(function() return SessionIsPaused() end, 20), true)
        local stood = GameTick()
        WaitFor(function() return false end, 0.5)
        SessionResume()
        check("the game goes on after it", WaitFor(function() return GameTick() > stood + 5 end, 30), true)
    end
    if OP == 0 then
        check("the two are enemies", IsEnemy(1, 2), true)
        if not HOST then
            SelectUnits({ cdr })
            SimCallback({ Func = 'ToggleSelfDestruct', Args = { owner = GetFocusArmy(), noDelay = true } }, true)
        end
        check("the joiner is defeated", WaitFor(function() return GetArmiesTable().armiesTable[2].outOfGame end, 60), true)
        check("the host is not", GetArmiesTable().armiesTable[1].outOfGame and true or false, false)
        check("the game is over", WaitFor(function() return SessionIsGameOver() end, 60), true)
        LOG("TEST note: over by tick " .. GameTick())
        check("no desync", desyncs, 0)
        WaitFor(function() return false end, 3)
        Done()
        return
    end
    check("beat " .. RUN_TO .. " comes", WaitFor(function() return GameTick() >= RUN_TO end, 90), true)
    check("both are still there", GetSessionClients()[1].connected and GetSessionClients()[2].connected, true)
    check("no desync", desyncs, 0)
    Done()
end)
