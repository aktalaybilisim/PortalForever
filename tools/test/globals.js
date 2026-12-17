const fs=require("fs"),path=require("path"),luaparse=require("luaparse");
const dir=process.argv[2];
function walk(n,g){ if(!n||typeof n!=="object")return; if(Array.isArray(n)){n.forEach(x=>walk(x,g));return;}
  if(n.type==="Identifier"&&n.isLocal===false) g.add(n.name);
  for(const k in n){ if(k!=="loc"&&k!=="range") walk(n[k],g);} }
for (const f of ["Data.lua","Parser.lua","Core.lua","Who.lua","Ask.lua","Words.lua","Travel.lua","UI.lua","WordsUI.lua","TravelUI.lua"]) {
  const g=new Set();
  const ast=luaparse.parse(fs.readFileSync(path.join(dir,f),"latin1"),{luaVersion:"5.1",encodingMode:"pseudo-latin1",scope:true});
  walk(ast,g);
  console.log(f+": "+[...g].sort().join(" ")+"\n");
}
