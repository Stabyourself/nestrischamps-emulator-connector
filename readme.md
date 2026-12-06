## What
A lua script for FCEUX, Mesen, and Bizhawk that grabs frame data directly from the emulator using memory readouts and sends **BinaryFrame V5** packets to https://github.com/timotheeg/nestrischamps for rendering.

Works out of the box with both **Vanilla NES Tetris** and **TetrisGYM** (auto-detected via `$075B == "T-GYM"`):
- **Vanilla NES Tetris:** Full V5 support (locked stack, piece coordinates, line-clear animation, held controller inputs). Scores follow vanilla RAM limits (`999,999` / hex `1,599,999`).
- **TetrisGYM (v5 / v6):** Adds 32-bit scores beyond `1.6M`, Invisible Tetris flag (`$063B`), and PAL region flag (`$0789`).

Can easily be ported to other emulators that support Lua scripting.

## Why
Because OCR is slow and unnecessary for emulators.

## How
### FCEUX
- Extract to FCEUX/luaScripts
- Run FCEUX, run Tetris
- Go to File -> Lua -> New Lua Script Window
- Browse to nestrischamps.lua
- Hit run
- Enter the websocket URL and your secret

### Mesen
- **On Windows:** Extract to Mesen/lua, creating the folder if it doesn't exist
- **On Linux:** Extract to Mesen
- Copy nestrischamps/environment.lua.example to Mesen/lua/nestrischamps/environment.lua
- Edit the file you just copied, putting your secret into the DEFAULTSECRET string
- Run Mesen, run Tetris
- Go to Debug -> Script Window
- Go to File -> Open and browse to nestrischamps.lua

### Bizhawk
- Extract to Bizhawk/Lua
- Copy nestrischamps/environment.lua.example to nestrischamps/environment.lua
- Edit the file you just copied, putting your secret into the DEFAULTSECRET string
- Run Bizhawk, run Tetris
- Go to Tools -> Lua Console
- Go to Script -> Open Script and browse to nestrischamps.lua

If it worked, it should say "Connected successfully!". You can then go to your renderer (go to https://nestrischamps.io/renderers and select Simple 1p) and it should display any game you start.

You can find your secret on the NestrisChamps settings page, https://nestrischamps.io/settings
