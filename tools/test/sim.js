const fs = require("fs"), path = require("path");
const { lua, lauxlib, lualib, to_luastring } = require("fengari");
const L = lauxlib.luaL_newstate(); lualib.luaL_openlibs(L);
const src = fs.readFileSync(path.join(__dirname, "sim.lua"), "utf8").replace("%DIR%", process.argv[2].replace(/\\/g, "/"));
if (lauxlib.luaL_dostring(L, to_luastring(src)) !== 0) { console.log("LUA ERROR: " + lua.lua_tojsstring(L, -1)); process.exit(1); }
