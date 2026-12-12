memory = {}

function memory.readbyte(address)
    return emu.read(address, emu.memType.nesDebug or emu.memType.cpuDebug) -- handle constants for both mesen 2 and 1
end

function memory.readbyterange(address, bytes)
    local chars = {}
    for i = 0, bytes - 1 do
        chars[i + 1] = string.char(memory.readbyte(address + i))
    end
    return table.concat(chars)
end

function print(...)
    emu.log(...)
end

function onLoad()
    connect(DEFAULTURL, DEFAULTSECRET)

    emu.addEventCallback(loop, emu.eventType.endFrame) -- main loop
end
