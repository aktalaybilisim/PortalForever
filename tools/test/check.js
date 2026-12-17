// Syntax check of every addon Lua file (Lua 5.1 grammar) and a run of the chat parser against sample lines.
const fs = require("fs");
const path = require("path");
const luaparse = require("luaparse");
const fengari = require("fengari");
const { lua, lauxlib, lualib, to_luastring } = fengari;

const dir = process.argv[2];
let failed = false;
for (const f of ["Data.lua", "Parser.lua", "Core.lua", "Who.lua", "Ask.lua", "Words.lua", "Travel.lua", "UI.lua", "WordsUI.lua", "TravelUI.lua"]) {
	const src = fs.readFileSync(path.join(dir, f), "latin1"); // raw bytes, as the game's Lua 5.1 reads them
	try {
		luaparse.parse(src, { luaVersion: "5.1", encodingMode: "pseudo-latin1" });
		console.log("OK   " + f);
	} catch (e) {
		failed = true;
		console.log("FAIL " + f + ": " + e.message);
	}
}

const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);
const test = fs.readFileSync(path.join(__dirname, "parser_test.lua"), "utf8")
	.replace("%DIR%", dir.replace(/\\/g, "/"));
if (lauxlib.luaL_dostring(L, to_luastring(test)) !== 0) {
	failed = true;
	console.log("LUA ERROR: " + lua.lua_tojsstring(L, -1));
}
process.exit(failed ? 1 : 0);

