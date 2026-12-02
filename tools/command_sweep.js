// web/tools/command_sweep.js - where does each chat-pointer command land on the hub? (hub row, 29 Nov 2026)
// Usage (from web/): node tools/command_sweep.js [path/to/hub_actions.gd]     exit 0 = all land, 1 = one lands NOWHERE
// Reads web/app.js ACTIONS + COUNTERS (the hub side) and, if present, scripts/hub_actions.gd KINDS + COUNTERS (the engine side,
// read-only). A command "lands" when the hub offers a control for it AND the engine accepts that kind/counter.
const fs = require('fs'), path = require('path');
const app = fs.readFileSync(path.join(__dirname, '..', 'app.js'), 'utf8');
const gdPath = process.argv[2] || path.join(__dirname, '..', '..', 'scripts', 'hub_actions.gd');
const gd = fs.existsSync(gdPath) ? fs.readFileSync(gdPath, 'utf8') : '';
const actBlock = (app.match(/const ACTIONS = \[([\s\S]*?)\n  \];/) || [, ''])[1];
const hubKinds = [...actBlock.matchAll(/^\s*\{\s*kind:\s*"([a-z_]+)"/gm)].map((m) => m[1]);
const hubCounters = ((app.match(/const COUNTERS = \[([^\]]*)\]/) || [, ''])[1].match(/"([a-z]+)"/g) || []).map((s) => s.replace(/"/g, ''));
const engKinds = gd ? ((gd.match(/const KINDS := \[([\s\S]*?)\]/) || [, ''])[1].match(/"([a-z_]+)"/g) || []).map((s) => s.replace(/"/g, '')) : null;
const engCounters = gd ? [...((gd.match(/const COUNTERS := \{([\s\S]*?)\}/) || [, ''])[1]).matchAll(/"([a-z]+)":\s*\[/g)].map((m) => m[1]) : null;
const WHERE = 'My Room tab > "What do you want done" menu > ';
const sweep = [
  ['!forge', 'buy', 'forge'], ['!armoury', 'buy', 'armoury'], ['!brew', 'buy', 'brew'], ['!repair', 'buy', 'repair'], ['!oil', 'buy', 'oil'],
  ['!wear', 'wear'], ['!dye', 'dye'], ['!respec', 'respec'], ['!reroll', 'reroll'], ['!specialize', 'specialize'],
];
const menuName = { buy: 'Shops > "Buy at a counter"', wear: 'Gear > "Wear / swap an item"', dye: 'Gear > "Dye an item"', respec: 'Hero > "Respec (change calling)"', reroll: 'Hero > "Reroll"', specialize: 'Hero > "Specialize (once, for good)"' };
let nowhere = 0;
for (const [cmd, kind, counter] of sweep) {
  const hub = hubKinds.includes(kind) && (!counter || hubCounters.includes(counter));
  const eng = engKinds === null ? null : engKinds.includes(kind) && (!counter || engCounters.includes(counter));
  const lands = hub && eng !== false;
  if (!lands) nowhere++;
  console.log((lands ? 'LANDS   ' : 'NOWHERE ') + cmd.padEnd(12) + (lands ? WHERE + menuName[kind] + (counter ? ' > counter "' + counter + '"' : '') : 'hub=' + hub + ' engine=' + eng) + (eng === null ? '  (engine file not read)' : ''));
}
console.log('hub ACTIONS kinds: ' + hubKinds.join(',')); console.log('hub COUNTERS: ' + hubCounters.join(','));
if (engKinds) { console.log('engine KINDS: ' + engKinds.join(',')); console.log('engine COUNTERS: ' + engCounters.join(',')); }
console.log(nowhere + ' of ' + sweep.length + ' land NOWHERE');
process.exit(nowhere ? 1 : 0);
