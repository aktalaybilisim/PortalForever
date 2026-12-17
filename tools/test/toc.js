// One zip serves all three games: PortalForever.toc (WoW Forever, Classic Era) and PortalForever_Standard.toc (retail,
// which the game picks over the plain one). Checks that each lists its own build and the two carry the same version.
const fs = require("fs"), path = require("path");
const dir = process.argv[2];
// files without a folder of their own are one copy for both builds
const SHARED = ["Who.lua", "Ask.lua", "Words.lua"];
const RETAIL = ["Retail\\Data.lua", "Retail\\Parser.lua", "Retail\\Core.lua", ...SHARED, "Retail\\UI.lua", "WordsUI.lua"];
// travel with Scroll of Liminal Passage: WoW Forever only, so not in the retail build
const FOREVER = ["Data.lua", "Parser.lua", "Core.lua", ...SHARED, "Travel.lua", "UI.lua", "WordsUI.lua", "TravelUI.lua"];
const TOCS = {
	"PortalForever.toc": { interface: "16001, 11509", files: FOREVER, bindings: "Bindings.xml" },
	"PortalForever_Standard.toc": { interface: "120107", files: RETAIL, bindings: "Bindings_Standard.xml" },
};
let failed = false;
const check = (ok, what) => { console.log((ok ? "OK   " : "FAIL ") + what); if (!ok) failed = true; };
const versions = new Set();
for (const [toc, want] of Object.entries(TOCS)) {
	const lines = fs.readFileSync(path.join(dir, toc), "utf8").split(/\r?\n/);
	const field = (k) => (lines.find((l) => l.startsWith("## " + k + ":")) || "").split(":").slice(1).join(":").trim();
	const files = lines.filter((l) => l.trim() && !l.startsWith("#"));
	check(field("Interface") === want.interface, toc + " interface " + field("Interface"));
	check(files.join() === want.files.join(), toc + " loads " + files.join(", "));
	const data = fs.readFileSync(path.join(dir, want.files[0].replace("\\", "/")), "utf8");
	const version = field("Version");
	versions.add(version);
	check(data.includes('"' + version + '"'), toc + " version " + version + " is ns.VERSION too");
	// every portal key binding belongs to a city this build sells, so no raw name shows in the Key Bindings list
	const codes = [...fs.readFileSync(path.join(dir, want.bindings), "utf8").matchAll(/PortalForeverPortal_(\w+):/g)].map((m) => m[1]);
	const missing = codes.filter((c) => !new RegExp("\\b" + c + "\\b").test(data));
	check(codes.length > 0 && missing.length === 0, want.bindings + " has " + codes.length + " portal keys" + (missing.length ? ", unknown: " + missing : ""));
}
check(versions.size === 1, "both builds have the same version");
process.exit(failed ? 1 : 0);
