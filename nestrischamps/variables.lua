-- try to load environment.lua
pcall(function()
    require "nestrischamps.environment"
    log("environment.lua loaded")
end)

-- maps NES piece orientation (0..18) to NTC preview piece ID (0..6 = T,J,Z,O,S,L,I)
PIECETABLE = {0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 3, 4, 4, 5, 5, 5, 5, 6, 6}
