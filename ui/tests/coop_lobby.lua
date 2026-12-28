-- A campaign operation for two players through the game's own lobby window (FAF's lobby.lua), two programs over
-- loopback: the host opens a LAN game, the joiner comes in, the host takes operation 2 on hard as the map dialog's OK
-- does, the joiner ticks Ready, the host clicks Launch. In the game the joiner's commander is blown up: the operation
-- must end as lost on both. The runner puts COOP_ROLE = "host" | "join" and COOP_PORT in front of this file.
--   moho64ui --init <init.lua> --prefs <a copy> --stage frontend --no-world --size 1920x1080 --lua <file>
--            --game-lua <file> --frames 2000000000 --log <log>
local HOST = COOP_ROLE == "host"
local failed = 0
local function check(what, got, want)
    if got == want then LOG("TEST ok   " .. what) else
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
    ForkThread(function() WaitFor(function() return false end, 1) ExitApplication() end)
end
ForkThread(function() WaitFor(function() return false end, 60) LOG("TEST FAIL too long") LOG("TEST done: hung") ExitApplication() end)

if not (GetArmiesTable and GetArmiesTable()) then
    ForkThread(function()
        WaitFrames(5)
        local lobby = import('/lua/ui/lobby/lobby.lua')
        local function Local(name)
            for _, fn in { lobby.RefreshOptionDisplayData, lobby.SetGameOptions, lobby.UpdateAvailableSlots, lobby.HostGame } do
                for i = 1, 200 do
                    local n, v = debug.getupvalue(fn, i)
                    if not n then break end
                    if n == name and v then return v end
                end
            end
        end
        local function Click(c)
            local x, y = math.floor((c.Left() + c.Right()) / 2), math.floor((c.Top() + c.Bottom()) / 2)
            moho64ui_MouseMove(x, y) WaitFrames(3)
            moho64ui_MouseButton("Left", true, x, y) WaitFrames(2)
            moho64ui_MouseButton("Left", false, x, y) WaitFrames(3)
        end
        local function CloseNews()
            local changelog = import('/lua/ui/lobby/changelog/changelogdialog.lua')
            if changelog.IsOpen() then changelog.CloseChangelogDialog() WaitFrames(3) end
        end
        local function Players()
            local info, n = Local('gameInfo'), 0
            for i = 1, 16 do if info and info.PlayerOptions[i] and info.PlayerOptions[i].Human then n = n + 1 end end
            return n
        end
        -- (over the main menu, which the menu's own Multiplayer LAN button hides first)
        local over = import('/lua/maui/group.lua').Group(GetFrame(0))
        import('/lua/maui/layouthelpers.lua').FillParent(over, GetFrame(0))
        over.Depth:Set(GetFrame(0):GetTopmostDepth() + 10)
        if not HOST then WaitFor(function() return false end, 3) end  -- (the host's window first)
        lobby.CreateLobby('UDP', HOST and COOP_PORT or 0, HOST and 'Host' or 'Joiner', nil, nil, over, function() end)
        if HOST then
            lobby.HostGame("Coop", '/maps/SCMP_009/SCMP_009_scenario.lua', false)
        else
            lobby.JoinGame('127.0.0.1:' .. COOP_PORT, false, 'Host', '0')
        end
        check("the lobby is up", WaitFor(function() local g = Local('GUI') return g and g.slots ~= nil end, 20), true)
        check("both are in it", WaitFor(function() return Players() == 2 end, 30), true)
        CloseNews()
        local GUI = Local('GUI')
        local file = '/maps/X1CA_002/X1CA_002_scenario.lua'
        local function MapIs() return string.lower(Local('gameInfo').GameOptions.ScenarioFile or '') == string.lower(file) end
        if HOST then
            lobby.SetGameOptions({ ScenarioFile = file, RemasterCoopDifficulty = 3 })
            check("the operation is the lobby's map", MapIs(), true)
            WaitFor(function() return false end, 1)
            check("both still have their slots", Players(), 2)
            check("the joiner is ready", WaitFor(function()
                for i = 1, 16 do
                    local p = Local('gameInfo').PlayerOptions[i]
                    if p and p.PlayerName == 'Joiner' then return p.Ready end
                end
            end, 30), true)
            WaitFrames(10)
            Click(GUI.slots[1].ready)  -- (the host's own too, or the lobby says "Host isn't ready.")
            WaitFrames(10)
            Click(GUI.launchGameButton)
        else
            check("the operation reaches the joiner", WaitFor(MapIs, 20), true)
            WaitFor(function() return false end, 1.5)
            local slot
            for i = 1, 16 do local p = Local('gameInfo').PlayerOptions[i] if p and p.PlayerName == 'Joiner' then slot = i end end
            LOG("TEST note: the joiner has slot " .. tostring(slot))
            Click(GUI.slots[slot].ready)
        end
    end)
    return
end

local over
local gamemain = import("/lua/ui/game/gamemain.lua")
local NISMode, open = gamemain.NISMode, false
gamemain.NISMode = function(state) if state == 'off' then open = true end return NISMode(state) end
local manager = import("/lua/ui/campaign/campaignmanager.lua")
local OperationVictory = manager.OperationVictory
manager.OperationVictory = function(t, skip) over = t return OperationVictory(t, skip) end
ForkThread(function()
    local options = SessionGetScenarioInfo().Options
    check("a co-op operation", options.RemasterCoop, 'on')
    check("on the difficulty chosen", options.Difficulty, 3)
    check("this player's own army", GetArmiesTable().armiesTable[GetFocusArmy()].nickname, HOST and "Host" or "Joiner")
    check("allied to the partner", IsAlly(1, table.getn(GetArmiesTable().armiesTable)), true)
    check("the opening ends", WaitFor(function() return open end, 40), true)
    WaitFor(function() return GameTick() >= 250 end, 40)
    if not HOST then
        SelectUnits({ GetArmyAvatars()[1] })
        SimCallback({ Func = 'ToggleSelfDestruct', Args = { owner = GetFocusArmy(), noDelay = true } }, true)
    end
    check("the operation ends", WaitFor(function() return over ~= nil end, 40), true)
    check("as lost", over and over.success and true or false, false)
    LOG("TEST note: over at tick " .. GameTick())
    WaitFor(function() return false end, 2)
    Done()
end)
