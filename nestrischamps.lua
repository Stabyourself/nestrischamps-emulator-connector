-- find out which emu we're doing
-- this isn't optimal but I couldn't find a way to properly figure out the emu
local currentEmulator
if client then
    currentEmulator = "bizhawk"
elseif memory then
    currentEmulator = "fceux"
else
    currentEmulator = "mesen"
end

-- emulator specific GUI and tunnel stuff, all of them provide onLoad()
require("nestrischamps.emus." .. currentEmulator)
print("Detected " .. currentEmulator .. " emulator.")


require "nestrischamps.util"
require "nestrischamps.variables"
require "nestrischamps.lib.websocket"
require "nestrischamps.getters"
local frameManager = require "nestrischamps.frameManager"
local socket = require "socket.core"


local conn
function connect(url, secret) -- called by the emu plugin file
    if not url or not secret then
        print("Settings not found. You need to set up an environment.lua for Mesen and Bizhawk, see environment.lua.example")
        error()
    end

    local okGym, gymDetected = pcall(isTetrisGym)
    if okGym and gymDetected then
        print("Detected TetrisGYM ROM (BinaryFrame V5).")
    else
        print("Detected Vanilla NES Tetris ROM (BinaryFrame V5; scores > 1,599,999 require TetrisGYM).")
    end

    url = url .. "/" .. secret

    local err
    conn, err = wsopen(url)
    if not conn then
        print("Connection failed: " .. err)
        error()
    else
        print("Connected successfully!")
        conn.msghandler = function(wsconn, opcode, data)
            if opcode == false then
                log("WebSocket closed/error: " .. tostring(data))
            elseif opcode == 1 then
                log("Received message: " .. tostring(data))
            end
        end

        if emu.registerexit then
            emu.registerexit(function()
                -- try our best to disconnect the socket on exit
                wsclose(conn)
            end)
        end
    end
end

local HEARTBEAT_INTERVAL_MS = 1000
local RECEIVE_INTERVAL_MS = 1000
local MAX_RECEIVE_CHUNKS_PER_TICK = 8
local startTime = socket.gettime() * 1000
local lastSentTime = -HEARTBEAT_INTERVAL_MS
local lastReceiveTime = -RECEIVE_INTERVAL_MS
local lastDedupKey = nil
local gameNo = 0
local waitingForNewGameReset = false
local previousGameMode = -1

local function flushIncoming()
    if not conn then
        return
    end
    for _ = 1, MAX_RECEIVE_CHUNKS_PER_TICK do
        local more, err = wsreceive(conn)
        if more == nil or conn.closing then
            local reason = (more == nil and err) or "closed"
            print("Disconnected from server: " .. tostring(reason))
            wsclose(conn)
            conn = nil
            return
        end
        if not more then
            return
        end
    end
end

function loop()
    local gameMode = getGameMode()
    local gameModeState = getGameModeState()
    local now = socket.gettime() * 1000
    local ms = math.max(0, math.floor(now - startTime))

    if conn and (now - lastReceiveTime) >= RECEIVE_INTERVAL_MS then
        flushIncoming()
        lastReceiveTime = now
    end

    if gameMode == 4 then
        if gameModeState <= 1 then
            waitingForNewGameReset = true
            previousGameMode = gameMode
            return
        end

        if gameModeState ~= 7 then
            if waitingForNewGameReset then
                -- Wait for gameplay to start and score reset to complete before assigning new gameid
                if gameModeState ~= 2 or getScore() ~= 0 then
                    previousGameMode = gameMode
                    return
                end
                gameNo = gameNo + 1
                waitingForNewGameReset = false
                print("Started game #" .. gameNo)
            elseif (gameNo == 0 or previousGameMode ~= 4) and gameModeState == 2 then
                gameNo = gameNo + 1
                print("Started game #" .. gameNo)
            end
        end
    else
        waitingForNewGameReset = false
    end

    previousGameMode = gameMode

    if not conn then
        return
    end

    frameManager.update(ms, gameNo)

    local dedupChanged = frameManager.dedupKey ~= lastDedupKey
    local heartbeatDue = (now - lastSentTime) >= HEARTBEAT_INTERVAL_MS

    if dedupChanged or heartbeatDue then
        local ok, sendErr = wssend(conn, 2, frameManager.frame)
        if not ok then
            print("Disconnected from server: " .. tostring(sendErr or "send failed"))
            wsclose(conn)
            conn = nil
            return
        end
        lastDedupKey = frameManager.dedupKey
        lastSentTime = now
        if dedupChanged then
            log("Sending V5 frame (" .. ms .. ")")
        else
            log("Sending V5 heartbeat (" .. ms .. ")")
        end
    end
end

onLoad()
