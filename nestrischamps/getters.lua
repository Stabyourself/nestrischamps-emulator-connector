local function readByteRangeString(address, length)
    if memory.readbyterange then
        local raw = memory.readbyterange(address, length)
        if type(raw) == "string" then
            return raw
        elseif type(raw) == "table" then
            local chars = {}
            local offset = (raw[0] ~= nil) and 0 or 1
            for i = 0, length - 1 do
                chars[i + 1] = string.char((raw[i + offset] or 0) % 256)
            end
            return table.concat(chars)
        end
    end
    local chars = {}
    for i = 0, length - 1 do
        chars[i + 1] = string.char((memory.readbyte(address + i) or 0) % 256)
    end
    return table.concat(chars)
end

local function bcdByte(b)
    return math.floor(b / 16) * 10 + (b % 16)
end

function isTetrisGym()
    return readByteRangeString(0x075B, 5) == "T-GYM"
end

function getPieceState() -- playState: current piece state (active, lock, clear animation, spawn, curtain, etc.)
    return memory.readbyte(0x0048)
end

function getGameMode() -- gameMode: menu/demo/gameplay/etc. (4 = gameplay)
    return memory.readbyte(0x00C0)
end

function getGameModeState() -- gameModeState: 0=init_bg, 1=init_state, 2=playing, 3=gameover, 7=pause
    return memory.readbyte(0x00A7)
end

function getFrameCounter() -- 16-bit NES frame counter ($00B1..$00B2 LE)
    return memory.readbyte(0x00B1) + memory.readbyte(0x00B2) * 256
end

function getScore(gym)
    if gym == nil then
        gym = isTetrisGym()
    end
    if gym then
        -- 4-byte BCD score ($000C..$000F), shared by TetrisGYM v5 and v6
        local b1 = bcdByte(memory.readbyte(0x000C))
        local b2 = bcdByte(memory.readbyte(0x000D))
        local b3 = bcdByte(memory.readbyte(0x000E))
        local b4 = bcdByte(memory.readbyte(0x000F))
        return math.floor(b4 * 1000000 + b3 * 10000 + b2 * 100 + b1)
    end

    -- Vanilla NES Tetris 3-byte score ($0053..$0055); nibble math also supports hex scores A0..F9 (1.0M..1.59M)
    local left = bcdByte(memory.readbyte(0x0055))
    local middle = bcdByte(memory.readbyte(0x0054))
    local right = bcdByte(memory.readbyte(0x0053))
    return left * 10000 + middle * 100 + right
end

function getLines()
    local linesLeft = bcdByte(memory.readbyte(0x0051))
    local linesRight = bcdByte(memory.readbyte(0x0050))
    return linesLeft * 100 + linesRight
end

function getLevel()
    return memory.readbyte(0x0044)
end

function getNextPiece()
    return PIECETABLE[memory.readbyte(0x00BF) + 1] or 7
end

function getRawPlayfield()
    return readByteRangeString(0x0400, 200)
end

function getCurrentPosition()
    local x = memory.readbyte(0x0040)
    local y = memory.readbyte(0x0041)
    return x, y
end

function getCurrentPiece()
    return memory.readbyte(0x0042)
end

function getInstantDas()
    return memory.readbyte(0x0046) -- autoRepeatX
end

function getHeldButtons()
    return memory.readbyte(0x00F7) -- heldButtons_player1
end

function getNoNextPiece()
    return memory.readbyte(0x00DF) ~= 0 -- hideNextPiece
end

function getIsInvisible(gym)
    if gym == nil then
        gym = isTetrisGym()
    end
    if gym then
        return memory.readbyte(0x063B) ~= 0 -- invisibleFlag
    end
    return false
end

function getIsPal(gym)
    if gym == nil then
        gym = isTetrisGym()
    end
    if gym then
        return memory.readbyte(0x0789) ~= 0 -- palFlag
    end
    return false
end

function getIsReady(gym, gameMode)
    if gym == nil then
        gym = isTetrisGym()
    end
    if not gym then
        return false
    end
    if gameMode == nil then
        gameMode = getGameMode()
    end
    if gameMode ~= 3 then
        return false
    end
    -- heartsAndReady ($0767): high nybble ($F0) = ready flag (toggled with Select on level menu)
    return math.floor(memory.readbyte(0x0767) / 16) ~= 0
end

function getRawCompletedRows()
    return {
        memory.readbyte(0x004A),
        memory.readbyte(0x004B),
        memory.readbyte(0x004C),
        memory.readbyte(0x004D),
    }
end

function getLineClearAnimation()
    return memory.readbyte(0x0052) -- rowY / completedRowXClear
end
