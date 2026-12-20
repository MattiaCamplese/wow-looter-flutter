// Genera assets/data/loot.json: raid -> boss -> oggetti, con nome, slot,
// qualità, classi, icona, item level, probabilità di drop e tooltip di ogni
// oggetto.
//
// Uso (dalla cartella del progetto):
//   node tool/generate_loot_data.mjs <frontend raids.json> <backend raid-items.json>
//
// Parte da `frontend/src/data/raids.json` del progetto wow-looter (490 KB,
// con i tooltip completi) e tiene solo ciò che serve all'app. Poi confronta il
// risultato con `backend/src/data/raid-items.json`, cioè gli oggetti che il
// backend accetta per ogni raid: se non coincidono, una prenotazione verrebbe
// rifiutata ("Uno o più oggetti non appartengono a questo raid").
import fs from 'node:fs';

const [source, backendItems] = process.argv.slice(2);
if (!source || !backendItems) {
  console.error('Uso: node tool/generate_loot_data.mjs <raids.json> <raid-items.json>');
  process.exit(1);
}

const data = JSON.parse(fs.readFileSync(source, 'utf8'));
const allowed = JSON.parse(fs.readFileSync(backendItems, 'utf8'));

const raids = data.raids.map((raid) => ({
  id: raid.id,
  name: raid.name,
  bosses: raid.bosses.map((boss) => ({
    id: boss.id,
    name: boss.name,
    itemIds: boss.itemIds,
  })),
}));

// Solo gli oggetti che compaiono in un boss, con i campi che l'app usa.
const items = {};
for (const raid of raids) {
  for (const boss of raid.bosses) {
    for (const id of boss.itemIds) {
      const item = data.items[id];
      if (!item) throw new Error(`Oggetto ${id} (${boss.name}) senza dati`);
      // Il tooltip è un elenco di righe `[testo, stile?]`. La prima è il nome,
      // che l'app ha già (`n`): si scarta per non salvarlo due volte.
      const [, ...tooltip] = item.tooltip ?? [];
      items[id] = {
        n: item.name,
        q: item.quality,
        s: item.slot,
        i: item.icon,
        l: item.itemLevel,
        ...(item.classes?.length ? { c: item.classes } : {}),
        ...(item.dropChance != null ? { d: item.dropChance } : {}),
        t: tooltip,
      };
    }
  }
}

// Confronto con ciò che il backend accetta.
let problems = 0;
for (const [raidId, ids] of Object.entries(allowed)) {
  const mine = new Set(
    (raids.find((r) => r.id === raidId)?.bosses ?? []).flatMap((b) => b.itemIds),
  );
  const missing = ids.filter((id) => !mine.has(id));
  const extra = [...mine].filter((id) => !ids.includes(id));
  console.log(
    `${raidId.padEnd(5)} backend ${String(ids.length).padStart(3)} oggetti, app ${String(mine.size).padStart(3)}` +
      (missing.length ? `  MANCANO: ${missing.join(',')}` : '') +
      (extra.length ? `  IN PIÙ: ${extra.join(',')}` : ''),
  );
  problems += missing.length + extra.length;
}

fs.mkdirSync('assets/data', { recursive: true });
fs.writeFileSync('assets/data/loot.json', JSON.stringify({ raids, items }));
const size = fs.statSync('assets/data/loot.json').size;
console.log(`\nScritto assets/data/loot.json: ${raids.length} raid, ${Object.keys(items).length} oggetti, ${size} byte`);
if (problems) {
  console.error(`\n${problems} differenze con il backend: controllare prima di usare il file.`);
  process.exit(2);
}
