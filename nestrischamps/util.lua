local TILE_TO_CODE = {}
for i = 0, 255 do
    TILE_TO_CODE[i] = 0
end
TILE_TO_CODE[0x4F] = 1 -- curtain
TILE_TO_CODE[0x7B] = 1
TILE_TO_CODE[0x7D] = 2
TILE_TO_CODE[0x7C] = 3

function encodeCompletedRows(completedRows)
    if not completedRows then
        return 31, 0
    end

    local baseRow = 31
    for i = 1, 4 do
        local row = completedRows[i] or 0
        if row > 0 and row < 20 and row < baseRow then
            baseRow = row
        end
    end

    if baseRow == 31 then
        return 31, 0
    end

    local extraMask = 0
    local bitPowers = { 1, 2, 4 }
    for i = 1, 4 do
        local row = completedRows[i] or 0
        local diff = row - baseRow
        if diff >= 1 and diff <= 3 then
            local p = bitPowers[diff]
            -- pure Lua 5.1 idempotent bit-set (no bitwise OR operator)
            if math.floor(extraMask / p) % 2 == 0 then
                extraMask = extraMask + p
            end
        end
    end

    return baseRow, extraMask
end

function encodePlayfield2Bit(rawTiles)
    local out = {}
    local outIdx = 1
    for i = 1, 200, 4 do
        local b0 = TILE_TO_CODE[string.byte(rawTiles, i) or 0]
        local b1 = TILE_TO_CODE[string.byte(rawTiles, i + 1) or 0]
        local b2 = TILE_TO_CODE[string.byte(rawTiles, i + 2) or 0]
        local b3 = TILE_TO_CODE[string.byte(rawTiles, i + 3) or 0]
        out[outIdx] = string.char(b0 * 64 + b1 * 16 + b2 * 4 + b3)
        outIdx = outIdx + 1
    end
    return table.concat(out)
end

-- Encode a 73-byte BinaryFrame V5 packet using pure Lua 5.1 arithmetic (FCEUX compatible)
function makeV5Frame(f)
    local subtype = (f.subtype or 0) % 4
    local b0 = 128 + 5 * 4 + subtype -- 0x94 for version=5, subtype=0

    local playerNum = (f.playerNum or 0) % 32
    local isPal = f.isPal and 1 or 0
    local isInvisible = f.isInvisible and 1 or 0
    local noNextPiece = f.noNextPiece and 1 or 0
    local b1 = playerNum * 8 + isPal * 4 + isInvisible * 2 + noNextPiece

    local gameid = math.floor(f.gameid or 0) % 65536
    local b2 = math.floor(gameid / 256) % 256
    local b3 = gameid % 256

    local ctime = math.floor(f.ctime or 0) % 268435456 -- 28 bits
    local reservedFlag = f.reservedFlag and 1 or 0
    local gameMode = (f.gameMode or 0) % 8
    local b4 = math.floor(ctime / 1048576) % 256
    local b5 = math.floor(ctime / 4096) % 256
    local b6 = math.floor(ctime / 16) % 256
    local b7 = (ctime % 16) * 16 + reservedFlag * 8 + gameMode

    local gms = (f.gameModeState or 0) % 16
    local ps = (f.playState or 0) % 16
    local b8 = gms * 16 + ps

    local fc = math.floor(f.frameCounter or 0) % 65536
    local b9 = math.floor(fc / 256) % 256
    local b10 = fc % 256

    local score = math.floor(f.score or 0) % 4294967296
    local b11 = math.floor(score / 16777216) % 256
    local b12 = math.floor(score / 65536) % 256
    local b13 = math.floor(score / 256) % 256
    local b14 = score % 256

    local lines = math.floor(f.lines or 0) % 65536
    local b15 = math.floor(lines / 256) % 256
    local b16 = lines % 256

    local b17 = (f.level or 0) % 256

    local autoRepeatX = f.autoRepeatX
    if autoRepeatX == nil or autoRepeatX < 0 or autoRepeatX > 30 then
        autoRepeatX = 31
    end
    local preview = (f.preview or 7) % 8
    local b18 = autoRepeatX * 8 + preview

    local orientation = f.tetriminoOrientation
    if orientation == nil or orientation < 0 or orientation > 19 then
        orientation = 19
    end
    local clearX = (f.completedRowXClear or 0) % 8
    local b19 = orientation * 8 + clearX

    local tx = f.tetriminoX
    local ty = f.tetriminoY
    local b20 = 255
    if tx ~= nil and ty ~= nil and tx >= 0 and tx < 10 and ty >= 0 and ty < 20 then
        b20 = ty * 10 + tx
    end

    local clearBaseRow, clearExtraMask = encodeCompletedRows(f.completedRows)
    local b21 = (clearBaseRow % 32) * 8 + (clearExtraMask % 8)

    local b22 = (f.heldButtons or 0) % 256

    local header = string.char(
        b0, b1, b2, b3, b4, b5, b6, b7,
        b8, b9, b10, b11, b12, b13, b14, b15,
        b16, b17, b18, b19, b20, b21, b22
    )

    return header .. encodePlayfield2Bit(f.rawPlayfield or "")
end

-- Build a deduplication key that ignores `ctime` and `frameCounter` (keeps reserved_flag | gameMode in byte 8)
function v5DedupKey(frameStr)
    local b8Low = string.char(string.byte(frameStr, 8) % 16)
    return string.sub(frameStr, 1, 4)
        .. b8Low
        .. string.sub(frameStr, 9, 9)
        .. string.sub(frameStr, 12, 73)
end

function log(...)
    if LOGGING then
        print(...)
    end
end
