# WoW Looter: app Flutter per un colloquio tecnico

## Contesto
- Progetto da presentare a un colloquio tecnico.
- L'utente conosce React + TypeScript. Di Flutter/Dart ha solo letto le differenze con React/TS e non ha mai scritto Dart.
- Gli obiettivi sono due: (1) un'app funzionante e pulita da mostrare; (2) l'utente deve capire ogni scelta abbastanza da spiegarla e difenderla al colloquio. Il secondo conta quanto il primo.

## Come lavorare
- Rispondi in italiano.
- Procedi a passi piccoli. Prima di scrivere codice, spiega in 2-4 righe cosa stiamo per fare e perché.
- Per ogni concetto Flutter/Dart nuovo, indica l'equivalente in React/TS, oppure di' chiaramente che non ce n'è uno e cosa cambia (la tabella di partenza è in `APPUNTI_COLLOQUIO.md`).
- Dopo ogni passo significativo aggiorna `APPUNTI_COLLOQUIO.md` con cosa abbiamo fatto, perché e 1-2 domande che un intervistatore potrebbe fare, con una risposta breve.
- Scrivi codice Dart idiomatico (Effective Dart, `flutter analyze` senza warning), senza over-engineering: l'utente deve riuscire a spiegare ogni file.
- Fai commit piccoli con messaggi chiari: la cronologia git fa parte della presentazione.

## Stato dell'ambiente (verificato il 2026-12-20)
- Flutter 3.50.3 (stable) / Dart 3.14.3, clonato con git in `C:\Users\Matti\develop\flutter`; `bin` aggiunto al PATH utente.
- Estensioni VS Code: `Dart-Code.dart-code` e `Dart-Code.flutter`.
- `flutter doctor`: Chrome ok, Visual Studio Build Tools 2026 ok (anche Windows desktop funziona). Android assente, non serve.
- Target della demo: web in Chrome. Il login Battle.net torna a un URL `http://localhost:<porta>`, quindi il web è il target naturale.
- **Smart App Control di Windows è attivo** e blocca `flutter_tester.exe` (non firmato), quindi `flutter test` semplice fallisce in locale. I test si lanciano nel browser con `flutter test --platform chrome`.
- **Patch locale all'SDK (fuori dal repo)**: `flutter test --platform chrome` andava in timeout perché `_localCanvasKitHandler` in `C:\Users\Matti\develop\flutter\packages\flutter_tools\lib\src\test\flutter_web_platform.dart` usava `path.fromUri(request.url)`, che su Windows restituisce `canvaskit\...` (backslash): il controllo `startsWith('canvaskit/')` falliva sempre e il server di test rispondeva 404 per CanvasKit. Fix: `final String fullPath = request.url.path;`. La modifica è nel clone git dell'SDK (`git -C C:\Users\Matti\develop\flutter diff`). Un `flutter upgrade` si rifiuta di procedere con file modificati: prima `git stash`, poi `flutter upgrade`, poi ricontrollare se il bug è stato corretto a monte, altrimenti `git stash pop`. Dopo ogni modifica al tool si ricompila cancellando `bin\cache\flutter_tools.stamp`.
- Material si importa da `package:material_ui/material_ui.dart`: `package:flutter/material.dart` è deprecato dalla 3.47.
- **Non modificare file di testo con PowerShell 5.1** (`Get-Content` / `Set-Content`): senza `-Encoding` leggono l'UTF-8 come ANSI e rovinano le lettere accentate (`à` diventa `Ã `). Per i file del progetto usare Edit o uno script Node. Git su Windows converte le fine riga (CRLF nella cartella di lavoro, LF nel repository): negli script che sostituiscono testo multiriga normalizzare prima `\r\n` in `\n`.
- Se `flutter` non è nel PATH della shell di Claude, anteporre `$env:Path = "C:\Users\Matti\develop\flutter\bin;$env:Path"`.

## L'app: WoW Looter (idea confermata il 2026-12-20)
- **Client Flutter del backend esistente** `MattiaCamplese/wow-looter` (copia locale in `C:\Users\Matti\Desktop\Wow Looter\wow-looter`): Hono + Drizzle + Neon (Postgres), deploy su Vercel. Lì ci sono anche un frontend React e un bot Discord. Le API sono documentate in `backend/README.md` di quel repo.
- Versione del gioco: **WoW Classic**, come il backend (raid, oggetti e classi Classic).
- Funzioni, in quest'ordine:
  1. login Battle.net + scelta del personaggio;
  2. lista dei raid + dettaglio con il roster per ruolo;
  3. iscrizione con ruolo/spec e disponibilità;
  4. prenotazione loot (soft reserve; serve l'iscrizione accettata);
  5. staff: creare un raid;
  6. staff: gestire il roster (accetta/rifiuta) e le presenze.
- Backend usato in sviluppo: **produzione**, `https://wow-looter-backend.vercel.app` (scelta dell'utente). Le scritture sono reali e compaiono sulle bacheche Discord della gilda: **chiedere conferma prima di ogni scrittura** fatta da Claude (iscrizioni, raid di prova, presenze).
- Autenticazione: il client non contiene **nessun segreto** Blizzard. Il flusso OAuth avviene sul backend (`GET /api/auth/bnet/login?return=<origine>`), che rimanda a `<origine>/auth/bnet#token=…` (account già collegato) oppure `#ticket=…` (primo accesso: scelta del personaggio). L'API usa un token Bearer.
- CORS: il backend accetta qualsiasi `http://localhost:<porta>`, quindi non serve modificarlo.
- URL del backend passato con `--dart-define=API_URL=...`, non scritto nel codice.
- Cose da mostrare al colloquio: struttura feature-first, gestione dello stato, HTTP + parsing JSON, navigazione, stati di loading/errore, test (unit + widget, con un repository finto), UI responsive.

## Comandi
- `flutter doctor -v`: controlla l'SDK e le toolchain.
- `flutter analyze`: lint + controllo dei tipi (≈ ESLint + `tsc --noEmit`).
- `flutter test --platform chrome`: unit e widget test, eseguiti in Chrome headless (~20 s). Il semplice `flutter test` è bloccato da Smart App Control, vedi sopra.
- `dart run tool/check_loot_data.dart`: controlla `assets/data/loot.json` (conteggi per raid uguali a quelli del backend, ogni oggetto ha i dati). Gira come programma Dart puro perché nel test runner per Chrome gli asset non vengono serviti e un test che li legge si blocca.
- `node tool/generate_loot_data.mjs <frontend raids.json> <backend raid-items.json>`: rigenera `assets/data/loot.json` dai dati del progetto wow-looter e li confronta con quelli accettati dal backend.
- `flutter run -d web-server --web-port 5000`: serve l'app su http://localhost:5000 senza aprire Chrome.
- `flutter run -d chrome --web-port 5000 --dart-define=API_URL=https://wow-looter-backend.vercel.app`: avvia l'app in Chrome (comando previsto, da confermare quando c'è il progetto).
