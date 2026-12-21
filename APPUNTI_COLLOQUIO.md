# Appunti per il colloquio: WoW Looter (Flutter)

## Da React/TS a Flutter: tabella di partenza

| React / TypeScript | Flutter / Dart | Nota |
|---|---|---|
| Componente | Widget | In Flutter tutto è un widget, anche padding, allineamento e layout. |
| Function component senza stato | `StatelessWidget` | |
| `useState` + re-render | `StatefulWidget` + `setState()` | Lo stato vive in una classe `State` separata. |
| `return <JSX/>` | metodo `build()` | Restituisce un albero di widget, non HTML. |
| `key` prop | `Key` | Stesso scopo: identificare un elemento nelle liste. |
| `useContext` | `Theme.of(context)`, `InheritedWidget` | `BuildContext` = la posizione del widget nell'albero. |
| Context / Zustand / Redux | Provider, Riverpod, Bloc | Da scegliere e saper motivare. |
| `React.memo` | costruttore `const` | Un widget `const` non viene ricostruito. |
| Flexbox (`flex-direction`) | `Row` / `Column` / `Expanded` | |
| react-router | `Navigator` / `go_router` | |
| `fetch` / axios | pacchetto `http` / `dio` | |
| `Promise`, `async/await` | `Future`, `async/await` | Sintassi quasi identica. |
| Observable / event emitter | `Stream` | |
| loading state con `useEffect` / React Query | `FutureBuilder` / `StreamBuilder` | |
| `package.json` | `pubspec.yaml` | |
| `npm install` | `flutter pub get` | |
| Fast Refresh | Hot reload | |
| ESLint + `tsc --noEmit` | `flutter analyze` | |
| Jest + React Testing Library | `flutter test` (unit + widget test) | |
| `const` (binding) | `final` | In Dart `const` vuol dire costante a compile-time. |
| `strictNullChecks` | null safety (`String?`) | |

## Differenze da saper spiegare
- **Rendering**: React web disegna nel DOM e React Native usa i componenti nativi. Flutter disegna ogni pixel da sé con il suo motore grafico (Impeller), per questo l'aspetto è identico su tutte le piattaforme.
- **Tipi**: in TypeScript i tipi spariscono a runtime. In Dart il sistema di tipi è *sound*: i tipi esistono anche a runtime e il compilatore ci si appoggia.
- **Compilazione**: Dart viene compilato in codice nativo (AOT) per mobile e desktop e in JS/WebAssembly per il web. In sviluppo usa la compilazione JIT, che rende possibile l'hot reload.

## Diario dei passi
(Claude lo aggiorna dopo ogni passo: cosa, perché, possibili domande dell'intervistatore)

### Passo 1: installazione dell'SDK e scelta dell'architettura (2026-12-20)

**Cosa abbiamo fatto**
- Installato le estensioni VS Code *Dart* (analisi e completamento del codice) e *Flutter* (run/debug, hot reload).
- Clonato l'SDK di Flutter, canale `stable` (3.50.3, con Dart 3.14.3), in `C:\Users\Matti\develop\flutter` e aggiunto `bin` al PATH. È esattamente ciò che fa il pulsante "Download SDK" dell'estensione.
- Lanciato `flutter doctor`: Chrome e Visual Studio ok, Android assente (non ci serve).
- Deciso cosa costruire: un **client Flutter** del backend wow-looter già in produzione (Hono + Neon su Vercel), per WoW Classic.

**Perché**
- *SDK con git invece dello zip*: si aggiorna con `flutter upgrade` e si cambia canale con `flutter channel`. In React l'equivalente è installare Node: l'SDK contiene il linguaggio (Dart), il framework, il compilatore e la CLI `flutter`, che fa insieme da `npm` e da `vite`.
- *Client di un backend esistente*: è uno scenario reale (stessa API, secondo client). Il login Battle.net passa dal backend, quindi l'app non contiene segreti.
- *Web come target*: Blizzard rimanda il login a un URL HTTP, e l'app web in Chrome lo riceve direttamente. Su mobile servirebbero i deep link.

**Domande possibili**
- *"Perché l'app non chiama direttamente la Blizzard API?"* → Per ottenere il token serve il client secret, e in un'app web (o mobile) tutto ciò che è nel bundle si può leggere. Lo scambio OAuth lo fa il backend, che all'app restituisce solo un suo token Bearer. È il pattern "backend for frontend".
- *"Cosa controlla `flutter doctor`?"* → Che l'SDK sia integro e quali toolchain di piattaforma ci sono (Chrome per il web, Visual Studio per Windows, Android SDK, Xcode su Mac). Non c'è un equivalente in npm, perché lì la piattaforma di destinazione è sempre il browser o Node.

### Passo 2: `flutter create` e i file generati (2026-12-20)

**Cosa abbiamo fatto**
- `flutter create --project-name wow_looter --platforms web .`: lo scheletro del progetto, solo per il web. Windows si aggiunge in seguito con `flutter create --platforms windows .`.
- `flutter analyze`: nessun problema.
- `flutter test`: **bloccato da Windows**. Con `flutter test --platform chrome` passa, dopo una correzione all'SDK (vedi "Problema dei test" più sotto).

**I file, con l'equivalente React/TS**

| File | Equivalente | A cosa serve |
|---|---|---|
| `pubspec.yaml` | `package.json` | nome, versione, dipendenze (`dependencies` / `dev_dependencies`), asset |
| `pubspec.lock` | `package-lock.json` | versioni esatte risolte. Per un'app va committato |
| `analysis_options.yaml` | `.eslintrc` | attiva le regole di `flutter_lints` usate da `flutter analyze` |
| `lib/main.dart` | `main.tsx` | `main()` chiama `runApp(const MyApp())` ≈ `createRoot(el).render(<App />)` |
| `web/index.html` | `index.html` di Vite | la pagina che carica `flutter_bootstrap.js`, il quale avvia l'app |
| `test/widget_test.dart` | test con React Testing Library | `pumpWidget` ≈ `render`, `find.text` ≈ `screen.getByText`, `tester.tap` ≈ `userEvent.click` |
| `.metadata` | nessuno | dati interni di Flutter per le migrazioni del progetto. Non si tocca |

**Concetti di Dart visti nell'app contatore**
- `StatefulWidget` + `State` + `setState(() => _counter++)` ≈ `const [counter, setCounter] = useState(0)`. Differenza: lo stato è un campo di una classe e `setState` dice a Flutter di rieseguire `build()`.
- `_counter`: il trattino basso rende il membro **privato alla libreria (al file)**, non alla classe. In TS non c'è un equivalente esatto (`private` vale per la classe, e solo a compile-time).
- `const MyApp({super.key, required this.title})`: parametri **nominati** tra graffe, `required` li rende obbligatori ≈ props con destrutturazione. Con `const` Flutter può riusare l'istanza senza ricostruirla.
- `mainAxisAlignment: .center`: è una **dot shorthand** (Dart 3.10+): il tipo `MainAxisAlignment` si ricava dal parametro, quindi basta scrivere `.center`. In TS il caso più vicino è un union di stringhe (`'center'`), ma qui resta un valore tipizzato.
- `import 'package:material_ui/material_ui.dart'`: dalla 3.47 Material è un **pacchetto separato** da pub.dev, e `package:flutter/material.dart` è deprecato. Quasi tutti i tutorial usano ancora il vecchio import.

**Problema dei test, risolto**
- Smart App Control (Windows 11) è attivo e blocca `flutter_tester.exe`, che non è firmato. È il motore che esegue i test fuori dal browser. Smart App Control non permette eccezioni per singoli file, e noi non l'abbiamo disattivato.
- Alternativa: `flutter test --platform chrome` esegue gli stessi test dentro Chrome. Andava in timeout dopo 3 minuti.
- **Causa**: il browser chiedeva `/canvaskit/chromium/canvaskit.js` (il motore grafico di Flutter per il web) e il server dei test rispondeva 404. Nel codice dello strumento `flutter` il controllo sul percorso era `path.fromUri(url).startsWith('canvaskit/')`. Su Windows `fromUri` usa i backslash (`canvaskit\chromium\...`), quindi il controllo falliva sempre. Su Linux e Mac funziona, per questo non lo si vede in CI.
- **Come l'ho trovata**: ho agganciato Chrome con il suo protocollo di debug (CDP) e ho letto gli errori. Il messaggio era `Failed to fetch dynamically imported module .../canvaskit.js`, con due 404. Con una prova in Dart ho poi confermato il comportamento di `fromUri` sul percorso.
- **Correzione**: una riga nel clone git dell'SDK, `request.url.path` al posto di `path.fromUri(request.url)`. Si trova fuori dal repo del progetto e un `flutter upgrade` la rifiuterebbe: la procedura è in `CLAUDE.md`.
- **Attenzione**: è una modifica locale a uno strumento di terzi. Sulla macchina di un altro, o su GitHub Actions (Linux), non serve.

**Domande possibili**
- *"Perché nel widget test c'è `await tester.pump()` dopo il tap?"* → Nei test Flutter non disegna da solo i frame: `pump()` ne esegue uno, e così `build()` riflette il nuovo stato. Rispetto a React Testing Library il controllo sul tempo è più esplicito.
- *"Che differenza c'è fra `final` e `const`?"* → `final` = assegnato una volta sola, anche a runtime (≈ `const` di JS). `const` = valore noto già a compile-time, e le istanze uguali vengono condivise.
- *"Dove eseguono i widget test?"* → Di solito su una VM Dart senza finestra (`flutter_tester`), veloce e senza browser. Con `--platform chrome` girano invece nel browser, con il motore grafico vero del web: è più lento, e per i test di logica e di widget il risultato è lo stesso. Per i test che confrontano immagini (golden) la differenza conta.
- *"Hai mai trovato un bug in uno strumento che usavi?"* → Sì, questo: il test runner in Chrome su Windows. Ho letto la console del browser tramite CDP, ho individuato il 404 e ho ricondotto la causa a un controllo del percorso fatto con `path.fromUri`, che su Windows usa i backslash. Ho verificato la causa con una prova isolata prima di correggere una riga.

### Passo 3: ossatura dell'app, tema e navigazione (2026-12-20)

**Cosa abbiamo fatto**
- Aggiunto `go_router` (`flutter pub add go_router`, ≈ `npm install react-router`).
- Struttura **feature-first**: `lib/app/` (radice, tema, router) e `lib/features/<funzione>/presentation/` (schermate). Le altre cartelle (`data/`, `domain/`) si aggiungono alla feature quando servono, non prima.
- Tema scuro con colore oro; schermata di login (finta) e segnaposto dei raid; test di navigazione.
- Tolto il contatore di esempio e il suo test.

**I file, con l'equivalente React/TS**

| File | Equivalente | Note |
|---|---|---|
| `lib/main.dart` | `main.tsx` | solo `runApp(const WowLooterApp())` |
| `lib/app/app.dart` | `App.tsx` con router e tema | `MaterialApp.router` ≈ `<RouterProvider>` + `ThemeProvider` |
| `lib/app/router.dart` | definizione delle route di react-router | `GoRoute(path, builder)` ≈ `{ path, element }` |
| `lib/app/theme.dart` | tema MUI / design tokens | `ColorScheme.fromSeed` genera la palette da un colore |
| `login_screen.dart`, `raids_screen.dart` | componenti di pagina | `StatelessWidget`: niente stato, solo `build()` |

**Concetti nuovi**
- `StatelessWidget` ≈ function component senza `useState`. `build(BuildContext context)` ≈ il `return` del componente. `BuildContext` è la posizione del widget nell'albero e serve a trovare cose sopra di sé (`Theme.of(context)`, `context.go(...)`).
- `late final GoRouter _router = buildRouter();` in `State`: creato una sola volta, alla prima lettura. ≈ `useRef`/`useMemo` con dipendenze vuote. Dentro `build()` verrebbe ricreato a ogni rebuild e la navigazione ripartirebbe da zero.
- `abstract final class AppRoutes` con costanti statiche: contenitore di costanti che non si può istanziare né estendere. In TS sarebbe un oggetto `as const`.
- `Column` ≈ `div` con `display:flex; flex-direction:column`. `ConstrainedBox(maxWidth: 420)` ≈ `max-width: 420px`: su schermi larghi il login non si allarga. `SizedBox(height: 8)` ≈ uno spazio (`margin`/`gap`) fisso.
- Callback: `onPressed: () => context.go(...)` ≈ `onClick={() => navigate(...)}`.
- Import relativi (`'../../../app/router.dart'`) dentro `lib/`, `package:wow_looter/...` nei test.

**Domande possibili**
- *"Perché feature-first e non cartelle per tipo?"* → Le modifiche toccano quasi sempre una funzione intera (schermata, dati, stato): se sta tutta in una cartella, si trova e si cancella insieme. Con `screens/`, `models/`, `services/` ogni modifica salta tra tre cartelle e le dipendenze tra funzioni diventano invisibili.
- *"Perché `go_router` e non `Navigator`?"* → Il web ha URL: l'utente può ricaricare o incollare un link, e il ritorno da Battle.net arriva a un URL. `go_router` lega schermate e URL in modo dichiarativo. Con `Navigator` si gestisce una pila di pagine a mano.
- *"Perché il router è creato da una funzione?"* → Una variabile globale conserverebbe la posizione tra un test e l'altro. Con la funzione ogni test parte da `/login`.

### Passo 4a: Riverpod, sessione e guardia di navigazione (2026-12-20)

**Cosa abbiamo fatto**
- Aggiunto `flutter_riverpod`. Nuova cartella `features/auth/` con tre strati: `domain/` (il modello `Session`), `application/` (il `SessionController`), `presentation/` (le schermate).
- La sessione (`Session?`, `null` = non loggato) vive in un `Notifier` con `signIn` e `signOut`. Per ora il token è finto e resta in memoria.
- Il router è un provider e ha un `redirect`: senza sessione `/raids` rimanda a `/login`, con la sessione `/login` rimanda a `/raids`. Le schermate non navigano più: cambiano la sessione e il router decide.
- Test: un unit test del controller e un widget test della guardia (`/raids` senza login).

**Equivalenti React/TS**

| Riverpod / Flutter | React / TS |
|---|---|
| `ProviderScope` in `main()` | `<Provider>` (Redux/context) in cima all'albero |
| `Notifier<Session?>` + `NotifierProvider` | store zustand, o `createContext` + `useReducer` |
| `ref.watch(provider)` in `build()` | `useStore(selector)` / `useContext`: ricostruisce al cambio |
| `ref.read(provider.notifier).signIn(...)` | `store.getState().signIn(...)` in un handler: azione senza ascolto |
| `ConsumerWidget` | componente che usa hook di stato |
| `redirect` di go_router | route protetta (`<Navigate to="/login" />`) |
| `ProviderContainer` nei test | creare lo store a mano in un test, senza React |

**Concetti nuovi**
- **`watch` o `read`?** `watch` dentro `build()`, perché il widget deve ridisegnarsi quando il valore cambia. `read` dentro un callback (un click), perché è un'azione una tantum. Usare `read` in `build()` è l'errore tipico: l'interfaccia non si aggiorna.
- **Stato immutabile**: `state = Session(...)` assegna un valore nuovo. Il `Notifier` confronta il vecchio con il nuovo e avvisa gli ascoltatori. Non si modifica un oggetto sul posto, come con lo stato di React.
- `(_, _) => ...`: due parametri ignorati (wildcard, Dart 3.7+). In TS sarebbe `(_a, _b) =>`.
- `ValueNotifier` + `refreshListenable`: ponte tra due librerie. go_router non conosce Riverpod, ma sa ascoltare un `Listenable`.

**Domande possibili**
- *"Perché Riverpod e non `setState` o Provider?"* → `setState` è locale a un widget: per condividere la sessione tra più schermate servirebbe passarla di mano in mano. Riverpod la rende accessibile ovunque, si può testare senza widget (`ProviderContainer`) e, rispetto al vecchio Provider, non dipende dall'albero dei widget e segnala gli errori a compile-time.
- *"Dove vive la logica di redirect e perché lì?"* → Nel router, in un solo posto. Se ogni schermata controllasse "sono loggato?", il controllo si dimenticherebbe prima o poi. Con la guardia centralizzata una schermata protetta non può essere aperta per errore, nemmeno da un link diretto.
- *"Come testi uno stato senza interfaccia?"* → Con un `ProviderContainer`: leggo il provider, chiamo i metodi del `Notifier` e controllo i valori. È un unit test puro, veloce.

**Limite noto**: la sessione è solo in memoria, quindi ricaricare la pagina riporta al login. Il salvataggio del token nel browser arriva con il flusso Battle.net.

### Passo 4b-1: client HTTP, repository e stati di caricamento/errore (2026-12-20)

**Cosa abbiamo fatto**
- Aggiunto il pacchetto `http`. Nuova cartella `lib/core/` per ciò che è condiviso: `config.dart` (URL del backend), `api_client.dart` (client + `ApiException`), `providers.dart` (provider di `http.Client` e `ApiClient`).
- `features/auth/data/auth_repository.dart`: unico punto che conosce gli URL. Per ora una sola chiamata, `GET /api/auth/bnet/status`, in sola lettura.
- `bnetStatusProvider` (un `FutureProvider`) e la schermata di login con i tre stati: caricamento, errore con "Riprova", pronto (oppure "login non attivo").
- `.vscode/launch.json`: F5 avvia in Chrome sulla porta 5000 con `--dart-define=API_URL=...`.
- Test: 6 unit test del repository con un server finto (`MockClient`) e 3 nuovi widget test degli stati. In tutto 12 test. In più ho verificato a mano la chiamata vera contro la produzione.

**Equivalenti React/TS**

| Dart / Flutter | React / TS |
|---|---|
| `String.fromEnvironment('API_URL')` + `--dart-define` | `import.meta.env.VITE_API_URL` |
| `http.Client().get(Uri.parse(url))` | `fetch(url)` |
| `ApiException` | una classe `ApiError extends Error` |
| `jsonDecode(body)` → `dynamic`, poi `is! Map<String, dynamic>` | `res.json()` → `any`, poi un type guard o Zod |
| `FutureProvider` → `AsyncValue` | `useQuery` di TanStack Query (`isLoading`/`error`/`data`) |
| `asyncValue.when(loading:, error:, data:)` | `if (isLoading) … if (error) … return data` |
| `ref.invalidate(provider)` | `queryClient.invalidateQueries(...)` / `refetch()` |
| `MockClient` | MSW o `jest.fn()` su `fetch` |
| `overrideWith` su un provider nei test | `jest.mock` di un hook o di una query |

**Concetti nuovi**
- **`dynamic` e i controlli a runtime**: `jsonDecode` non conosce la forma del JSON. Controllo io il tipo prima di usarlo (`is!` restringe il tipo, come un type guard). Non c'è un equivalente di Zod in questa fase: si scrive il parser a mano, e per i modelli arriveranno `fromJson`.
- **`when` è esaustivo**: il compilatore obbliga a gestire loading, errore e dato. In React è facile dimenticare uno stato.
- **Retry automatico di Riverpod 3**: i provider che falliscono si ripetono da soli. Per il login l'ho spento (`retry: … => null`): vogliamo mostrare subito l'errore.
- **`required this._baseUrl`**: parametro con nome pubblico che inizializza un campo privato (Dart 3.12+).
- **Dipendenze invertite**: `ApiClient` riceve `http.Client` dal costruttore e non lo crea lui. Per questo nei test basta passare un `MockClient`.

**Domande possibili**
- *"Perché un repository e non chiamare `http` dalla schermata?"* → La schermata non deve sapere URL, JSON e codici di errore. Separando i livelli si cambia il backend senza toccare l'interfaccia e si testa la logica senza interfaccia e senza rete.
- *"Come gestisci gli errori di rete?"* → Il client li traduce tutti in una sola `ApiException` (rete assente, status non 2xx, JSON non valido). La schermata mostra il messaggio e offre "Riprova"; non c'è un `try/catch` sparso nell'interfaccia.
- *"Come passi la configurazione senza committarla?"* → Con `--dart-define` a compile-time. Un URL non è un segreto, ma il meccanismo è lo stesso che servirebbe per una chiave. Per questo l'app non contiene nessun segreto Blizzard: lo scambio OAuth lo fa il backend.
- *"Come hai verificato che funziona davvero?"* → Con test sul client finto, che coprono successo, 500, JSON rotto, rete assente e URL mancante, e con una chiamata reale in sola lettura alla produzione, per controllare il formato vero della risposta.

### Passo 4b-2: login Battle.net, caso del token (2026-12-20)

**Cosa abbiamo fatto**
- Il pulsante ora manda il browser a `GET <backend>/api/auth/bnet/login?return=<origine dell'app>`. Il backend porta l'utente su Blizzard e poi lo riporta a `<origine>/auth/bnet#token=<jwt>`.
- `main()` legge l'indirizzo di avvio (`Uri.base`), estrae il token con `bnetTokenFrom` e apre la sessione. Poi il router, sulla rotta `/auth/bnet`, rimanda a `/raids`: l'indirizzo cambia e il token sparisce dalla barra.
- Il token è salvato nel browser (`shared_preferences`), quindi un ricaricamento non riporta al login.
- Indirizzi puliti con `usePathUrlStrategy()`: `/raids` invece di `/#/raids`.
- Fuori da questo passo: `#ticket=…` (primo accesso, scelta del personaggio) e `#error=…`. Oggi finiscono sul login senza messaggio.
- Test: 24 in tutto (nuovi: lettura del token, salvataggio e ripristino, indirizzo di login, rotta di ritorno). In più la compilazione per il web e la risposta del server su `/auth/bnet`.

**Equivalenti React/TS**

| Dart / Flutter | React / TS |
|---|---|
| `usePathUrlStrategy()` | `BrowserRouter` invece di `HashRouter` |
| `Uri.base` | `window.location` / `new URL(location.href)` |
| `uri.fragment` + `Uri.splitQueryString` | `new URLSearchParams(location.hash.slice(1))` |
| `SharedPreferences` | `localStorage` (async in Flutter) |
| `launchUrl(uri, webOnlyWindowName: '_self')` | `window.location.assign(url)` |
| `ProviderContainer` creato in `main()` + `UncontrolledProviderScope` | creare lo store prima di `createRoot().render()` |
| `overrideWithValue` per l'archivio | passare lo storage come dipendenza, finto nei test |
| rotta con `redirect:` e senza `builder` | `<Route element={<Navigate to="/raids" replace />} />` |

**Concetti nuovi**
- **Il token sta nel frammento (`#`)**, non nella query (`?`). Il browser non invia il frammento al server, quindi non finisce nei log. È il motivo per cui il backend lo mette lì, e per cui un token in `?token=` per me non vale (c'è un test).
- **Perché gli URL puliti**: con il cancelletto di default, Flutter interpreterebbe `#token=…` come una rotta. Con `usePathUrlStrategy` il `#` resta libero.
- **Inizializzazione asincrona**: aprire `SharedPreferences` è asincrono, ma i provider sono sincroni. `main()` lo apre prima di `runApp` e lo passa con un `override`: il resto del codice lo legge senza `await`.
- **`unawaited(...)`**: scrittura su disco lanciata senza aspettarla. Lo stato in memoria è già aggiornato, l'interfaccia non deve attendere.
- **Un'azione che esce dall'app**: il login non è una chiamata `fetch` ma una navigazione completa fuori e dentro l'app. Per questo la sessione si apre in `main()` al riavvio e non in un `onPressed`.
- **Provider come punto di sostituzione**: `urlOpenerProvider` nasconde `launchUrl`, così i test registrano l'indirizzo invece di aprirlo.

**Domande possibili**
- *"Dove tieni il token e quali sono i rischi?"* → In `localStorage` (via `shared_preferences`). Il rischio è lo XSS: uno script iniettato nella pagina può leggerlo. Un cookie `httpOnly` lo eviterebbe, ma richiederebbe che sia il backend a impostarlo, e oggi il backend usa token Bearer. Il token scade e non contiene segreti Blizzard. Come miglioramento: logout automatico su una risposta 401.
- *"Perché non usi il pacchetto Blizzard o OAuth nel client?"* → Lo scambio del codice richiede il client secret, che in un'app web finirebbe nel bundle. Lo fa il backend (pattern *backend for frontend*) e all'app torna solo il suo token.
- *"Come hai testato un flusso che passa da un sito esterno?"* → Ho diviso il problema: test unitari per la lettura del token (con indirizzi di esempio), test del widget che controllano quale indirizzo si apre, e un test della sessione che riparte da un token salvato. La parte su Blizzard non si automatizza: la provo a mano.
- *"Cosa succede se qualcuno apre `/auth/bnet#token=falso`?"* → La sessione si apre con quel token, ma il backend rifiuta le chiamate con una 401. Nessun dato esce perché il controllo è sul server: la guardia del router serve all'esperienza d'uso, non alla sicurezza.

**Verifica manuale (da fare con l'utente)**: F5 → "Accedi con Battle.net" → login su Blizzard → si torna sull'app e si arriva ai raid; ricaricando la pagina si resta dentro.

### Passo 4b-3: primo accesso con il ticket (2026-12-20)

**Cosa abbiamo fatto**
- Il ritorno da Battle.net ora ha tre esiti, modellati con una `sealed class`: `BnetToken` (account già collegato: si entra), `BnetTicket` (primo accesso) e `BnetFailure` (errore o accesso annullato).
- Per il ticket: `POST /api/auth/bnet/characters` elenca i personaggi dell'account. Se Blizzard non ne dà (`available: false`), si inserisce nome, classe e spec a mano. `POST /api/auth/bnet/complete` **crea il personaggio sul sito** e restituisce il token.
- Nuova schermata `/auth/bnet`: lista dei personaggi (con un solo personaggio è già scelto), menu della spec, errori del backend mostrati così come sono ("il nome è già in uso"), "Annulla" e "Torna al login".
- `ApiClient` ora fa anche `POST` e mostra il `message` che il backend manda negli errori.
- `wow_classes.dart`: le 9 classi di Classic con nomi italiani e ruoli (tank/healer/dps). Un test le confronta con quelle del backend.
- 46 test, tutti con un backend finto: nessuna scrittura sulla produzione.

**Equivalenti React/TS**

| Dart / Flutter | React / TS |
|---|---|
| `sealed class BnetCallback` + `switch` esaustivo | unione discriminata `{kind: 'token'} \| {kind: 'ticket'} \| …` con `switch` e `never` |
| `ConsumerStatefulWidget` + `setState` | componente con `useState` (stato locale) |
| `TextEditingController` + `dispose()` | input controllato, con il cleanup in `useEffect` |
| `FutureProvider.family<T, String>` | `useQuery({ queryKey: ['characters', ticket] })` |
| `onPressed: null` | `disabled` |
| `DropdownMenu` con `key: ValueKey(...)` | `<select>` con `key={classId}` per azzerarlo |
| `fromJson(Map<String, dynamic>)` | parser a mano o schema Zod |
| `unicode: true` e `\p{L}` in `RegExp` | flag `u` e `\p{L}` in JS |

**Concetti nuovi**
- **`sealed class` + `switch` esaustivo**: il compilatore sa quali sono tutti i casi. Se aggiungo un caso a `BnetCallback` e non lo gestisco, non compila. In TS serve un trucco (`const _: never = x`).
- **Stato locale e stato condiviso**: cosa ho selezionato nella lista serve solo a questa schermata (`setState`); la sessione serve a tutta l'app (Riverpod).
- **`dispose()`**: i controller si chiudono a mano. Dimenticarlo causa perdite di memoria; è il motivo per cui in Flutter i widget con stato locale hanno un ciclo di vita esplicito.
- **Pattern in `if` e `switch`**: `if (wowClassById(c.classId) case final WowClass wowClass)` assegna e controlla in un colpo. In TS sarebbe un `const x = f(); if (x) …`.
- **Record**: `({BnetCharacter character, WowClass wowClass})` è una tupla con nomi, senza dover scrivere una classe. ≈ un oggetto letterale tipizzato.
- **`family`**: un provider per ogni valore del parametro, ognuno con la sua cache.

**Domande possibili**
- *"Perché il ticket e non il token?"* → Se l'account Battle.net non è ancora legato a un personaggio, il backend non sa chi sei: dà un ticket firmato (15 minuti) che dice "questo è l'account Battle.net 123, con questi personaggi". Solo dopo la scelta crea il personaggio e dà il token. Il ticket non permette di fare altro.
- *"Come ti difendi se Blizzard non restituisce personaggi?"* → Ho gestito entrambi i casi dichiarati dal backend (`available`). Senza lista, nome e classe si inseriscono a mano e il backend valida lunghezza, lettere, classe e spec. Il client valida solo per la comodità dell'utente: la regola vera sta sul server.
- *"Come eviti che le classi del client e del backend non coincidano?"* → Un test confronta gli id con una copia di `CLASS_SPECS` del backend. Se uno cambia, il test segnala la differenza prima che un utente veda "Classe o spec non valida". In un progetto più grande si genererebbe il client da una specifica OpenAPI.
- *"Come hai testato una scrittura sulla produzione?"* → Non l'ho fatto: i test usano un backend finto che registra il corpo inviato a `complete`, e controllano che sia esattamente ciò che l'utente ha scelto. L'unica chiamata reale è stata una POST con un ticket inventato, che il backend rifiuta con 401 senza scrivere.

**Limiti noti**: il ticket resta nell'indirizzo finché non si completa o si annulla. Per questo ha una scadenza di 15 minuti e non dà altri permessi. Un token scaduto non fa uscire in automatico (serve gestire il 401).

### Passo 5: elenco dei raid e dettaglio (2026-12-20)

**Cosa abbiamo fatto**
- `ApiClient` ora manda da solo `Authorization: Bearer <token>` e, se il backend risponde **401** a una richiesta che aveva il token, chiude la sessione: il router riporta al login. Chiude il limite "token scaduto" rimasto aperto.
- Nuova feature `lib/features/raids/` con gli stessi strati di `auth`: `domain/` (modelli), `data/` (repository), `application/` (provider), `presentation/` (schermate).
- `GET /api/events?from&to` → elenco dei prossimi 90 giorni (schede con data, posti per ruolo `1/2`, "Chiuso", il tuo stato). `GET /api/events/:id` → dettaglio con il roster per ruolo e "Altre iscrizioni".
- Rotta figlia `/raids/:id`: la pagina di dettaglio sta sopra l'elenco (tasto "indietro") ed è un indirizzo vero, quindi si può ricaricare.
- Classi e ruoli di WoW spostati in `lib/core/` (li usano sia auth sia raid). `AppRoutes` in un file suo, per evitare un giro di import tra router e schermate.
- Solo lettura: nessuna scrittura sul backend. 73 test.

**Equivalenti React/TS**

| Dart / Flutter | React / TS |
|---|---|
| `tokenProvider: () => ref.read(sessionProvider)?.accessToken` | un interceptor axios che legge il token a ogni richiesta |
| `onUnauthorized` su 401 → `signOut()` | un interceptor di risposta: su 401 `logout()` e redirect |
| `FutureProvider.autoDispose.family<RaidDetail, String>` | `useQuery({ queryKey: ['raid', id], gcTime: 0 })` |
| `ref.invalidate(provider)` | `queryClient.invalidateQueries` |
| `ListView.builder` | lista virtualizzata (react-window) |
| `InkWell` | un `<div onClick>` con effetto ripple |
| `Wrap` | `display: flex; flex-wrap: wrap; gap` |
| `GoRoute(path: ':id')` figlia di `/raids` | route annidata `/raids/:id` con `useParams()` |
| `enum` con un caso `unknown` | un `switch` con `default` su una stringa non prevista |
| `switch` esaustivo su un enum (`Role`) | `Record<Role, number>` o un `never` check |

**Concetti nuovi**
- **Il token si legge a ogni richiesta**, non alla creazione del client: il client resta lo stesso quando si entra o si esce. Se lo leggessi una volta sola, userebbe un token vecchio.
- **Difendersi da un JSON inatteso**: il repository esegue il parsing dentro `_parse`, che trasforma un campo mancante (`TypeError`) in un `ApiException`. L'utente vede "Risposta del server non valida" con "Riprova" invece di una schermata rossa.
- **Un enum con `unknown`**: se il backend aggiunge uno stato nuovo, il client non crasha. Si mostra "Sconosciuto" e basta.
- **`RefreshIndicator` vs pulsante**: il "tira per aggiornare" è un gesto da touch; sul web con il mouse non funziona bene. Per questo c'è un'icona "Aggiorna".
- **`autoDispose`**: la cache del dettaglio si butta quando si esce dalla pagina. Riaprendo un raid si rilegge il roster. L'elenco invece resta in cache.
- **Test della catena vera**: nei test delle schermate sostituisco solo la rete (`MockClient`) e l'URL. Token salvato, `apiClientProvider`, repository, parsing e interfaccia sono quelli veri.

**Domande possibili**
- *"Come gestisci un token scaduto?"* → Il client intercetta il 401 *solo se aveva mandato un token*: in quel caso la sessione è finita, la cancella (anche dal browser) e il router riporta al login. Un 401 senza token (per esempio un ticket Battle.net scaduto) non tocca la sessione. Ci sono test per entrambi i casi.
- *"Perché il repository e non il provider chiama l'API?"* → Il provider orchestra lo stato (caricamento, errore), il repository sa *come* si parla con il backend e come si legge la risposta. Nei test sostituisco il livello che mi serve: la rete per il repository, o il provider per le schermate.
- *"Cosa succede se il backend cambia la risposta?"* → Il parsing è difensivo: i campi opzionali hanno un valore di ripiego, gli stati sconosciuti diventano `unknown`, un campo obbligatorio mancante diventa un errore leggibile. Non copre ogni caso: in un progetto più grande si genererebbe il client da una specifica OpenAPI o si userebbe `json_serializable`.
- *"Perché non usi `intl` per le date?"* → Servono solo nomi di giorni e mesi in italiano: due elenchi in una funzione da dieci righe, con un test. `intl` aggiunge una dipendenza e i dati di lingua da inizializzare. Se servissero più lingue o formati, lo userei.

**Limiti noti**: l'elenco è fisso sui prossimi 90 giorni (niente filtro per gilda né calendario). Il roster non mostra ancora le prenotazioni di loot né il loot assegnato. Le schermate le ho viste solo nei test.

### Passo 6: iscriversi a un raid (2026-12-20)

**Cosa abbiamo fatto**
- Nel dettaglio di un raid c'è il pannello **"La tua iscrizione"**: sei scelte (Tank, Healer, DPS, Forse, Panchina, Assente) e "Ritirati dal raid". Quella attuale è evidenziata.
- `PUT /api/events/:id/signup` con `{choice}` per iscriversi o cambiare scelta, `DELETE` per ritirarsi. Dopo ogni scrittura il dettaglio si rilegge e l'elenco si aggiorna al ritorno.
- `ApiClient` ora fa anche `PUT` e `DELETE` e accetta risposte senza corpo (`204`).
- `GET /api/auth/me` dice chi sono: serve a trovare la mia riga nel roster. Un account **staff** non vede i pulsanti (il backend risponde 403: non si iscrive).
- Con il raid chiuso (bloccato o passato) i pulsanti spariscono e resta solo lo stato.
- 91 test, tutti con un backend finto *con stato*: la scrittura cambia ciò che il dettaglio restituisce dopo.

**Regola del backend da saper spiegare**: scegliere un ruolo mette **sempre "in attesa"**, anche se i posti sono liberi: entra solo se lo staff accetta. Forse, Panchina e Assente valgono subito. Per questo il messaggio dopo un ruolo è "Richiesta inviata: aspetta che lo staff accetti".

**Equivalenti React/TS**

| Dart / Flutter | React / TS |
|---|---|
| `ChoiceChip(selected:, onSelected:)` | un gruppo di radio button a forma di pillola |
| `onSelected: null` | `disabled` |
| `ref.refresh(provider.future)` | `await queryClient.refetchQueries(...)` (tiene i dati vecchi mentre ricarica) |
| `ref.invalidate(provider)` | `queryClient.invalidateQueries(...)` |
| `ScaffoldMessenger...showSnackBar` | un toast (sonner, react-hot-toast) |
| `if (!mounted) return;` dopo un `await` | controllare che il componente sia ancora montato prima di aggiornare lo stato |
| `http.Request(method, uri)` + `client.send` | `fetch(url, { method: 'PUT', ... })` |
| un `Notifier` che dipende da `ref.watch(sessionProvider)` | una `queryKey` che include il token |

**Concetti nuovi**
- **`mounted`**: dopo un `await` il widget potrebbe non esistere più (l'utente ha cambiato pagina). Aggiornare lo stato di un widget smontato è un errore: si controlla `mounted`. In React è il classico avviso "state update on an unmounted component".
- **`refresh` o `invalidate`**: `invalidate` butta la cache e mostra lo spinner; `refresh` ricarica tenendo a schermo i dati vecchi. Per una scelta in un pannello non voglio che l'intera pagina lampeggi: uso `refresh`.
- **Provider in pausa**: Riverpod sospende i provider dei widget non visibili (coperti da un'altra pagina). L'elenco sotto il dettaglio non si rilegge subito: lo fa quando torni indietro. È voluto e c'è un test.
- **Backend finto con stato**: una classe che ricorda l'iscrizione e la restituisce al GET successivo. Verifica l'intero giro (scrivo, rileggo, mostro) senza rete.
- **`ignore: unused_result`**: un'eccezione al lint, con il perché scritto accanto. Aspetto solo la fine del caricamento: il dato lo tiene il provider.
- **`switch` esaustivo su enum e `sealed`**: `choice` di una riga del roster mappa ogni stato a una scelta senza `default`: aggiungendo uno stato il compilatore segnala dove manca.

**Domande possibili**
- *"Cosa succede se premi due volte il pulsante?"* → Durante la richiesta i pulsanti sono disabilitati (`_busy`), e la scelta già attiva non si può ripremere. In più il backend è idempotente: la stessa scelta ripetuta non cambia nulla. Due difese, una nell'interfaccia e una sul server.
- *"Perché non aggiorni lo stato in locale senza rileggere?"* → Il server decide lo stato (un ruolo diventa "in attesa", la scelta può essere ignorata se lo staff ti ha rifiutato). Rileggere mostra la verità invece di indovinarla. Un aggiornamento ottimistico sarebbe un'ottimizzazione da fare dopo, con il rollback in caso di errore.
- *"Come gestisci uno staff che apre il raid?"* → `/auth/me` dice `kind: staff`; il pannello mostra un messaggio invece dei pulsanti. Il controllo vero resta sul backend (403), l'interfaccia evita solo un errore inutile.
- *"Come testi una scrittura senza toccare la produzione?"* → Sostituisco solo la rete con un `MockClient` che ricorda lo stato. I test controllano il corpo esatto inviato (`{"choice":"healer"}`), la rilettura, gli errori (409) e i casi limite (raid chiuso, staff, profilo non leggibile). La prova vera la faccio a mano, su un raid di prova.

**Limiti noti**: "Assente" e "rifiutato dallo staff" hanno lo stesso stato (`declined`) nei dati del backend, quindi il pannello non li distingue e lo dice ("Risulti assente o rifiutato dallo staff"). Le prenotazioni di loot non ci sono ancora.

### Passo 7: prenotare il loot (soft reserve) (2026-12-20)

**Cosa abbiamo fatto**
- Nel dettaglio di un raid, il pannello **"Il tuo loot"** mostra gli oggetti prenotati e, se si può, il pulsante per sceglierli o modificarli. Una nuova sezione **"Prenotazioni loot"** mostra chi ha prenotato cosa (visibile a tutti: serve a vedere gli oggetti contesi).
- Schermata `/raids/:id/loot`: gli oggetti raggruppati per boss (si aprono al tocco), ricerca per nome, casella per ogni oggetto, contatore `1/2`, "Salva" e "Rimuovi la prenotazione". Con il limite raggiunto le altre caselle si bloccano.
- `PUT /api/events/:id/reservations/me` con `{itemIds}` salva (sostituisce la precedente), `DELETE` la toglie.
- Il backend dà solo gli **id** numerici degli oggetti, non i nomi. Per mostrarli l'app include un file con i dati: `assets/data/loot.json` (55 KB, 7 raid, 697 oggetti), generato da uno script a partire dal frontend React e confrontato con gli oggetti che il backend accetta.
- 113 test, più uno script di controllo del file vero.

**Regole del backend da saper spiegare**: si prenota **solo con l'iscrizione accettata**; da 1 a `maxReservations` oggetti; solo oggetti di quel raid; non con il raid chiuso; non nei raid a DKP. L'interfaccia mostra la ragione giusta in ogni caso (il backend le controlla comunque tutte).

**Equivalenti React/TS**

| Dart / Flutter | React / TS |
|---|---|
| `assets:` nel `pubspec.yaml` + `rootBundle.loadString` | `import data from './loot.json'` (o un `fetch` di un file statico) |
| `ExpansionTile` | un accordion / `<details>` |
| `CheckboxListTile(onChanged: null)` | `<input type="checkbox" disabled>` |
| `Set<int>` (con ordine di inserimento) | `Set<number>` di JS |
| `LootCatalog.fromJson` (parsing a mano) | un parser o uno schema Zod |
| `?boss` dentro un elenco: `[a, ?b, c]` | `[a, b, c].filter(x => x != null)` |
| `late final` inizializzato in `initState` | `useState(() => init())` |

**Concetti nuovi**
- **Asset**: file inclusi nell'app e dichiarati in `pubspec.yaml`. Si leggono con `rootBundle`, in modo asincrono. Nel browser sono richieste HTTP a `assets/assets/...`.
- **Un `Set` per la selezione**: niente doppioni, controllo di appartenenza veloce, e conserva l'ordine in cui scegli. `Set.containsAll` serve a capire se ho cambiato qualcosa rispetto a prima.
- **Elemento nullable in una lista** (`?boss`, Dart 3.8+): l'elemento si aggiunge solo se non è `null`.
- **Un record come tupla con nomi**: `({LootItem item, String boss})` per i risultati della ricerca, senza scrivere una classe.
- **`Navigator`/router e `pop`**: dopo aver salvato, `router.pop()` torna al dettaglio. Il router e il messaggio (`SnackBar`) si prendono *prima* dell'`await`, perché dopo il widget potrebbe non esserci più.
- **Dati derivati da un altro progetto**: lo script `tool/generate_loot_data.mjs` produce il file e lo confronta con la lista del backend. Se non coincidono esce con errore: una prenotazione verrebbe rifiutata.
- **Un controllo che trova un caso vero**: lo script `dart run tool/check_loot_data.dart` ha mostrato che "The Four Horsemen" (Naxxramas) non ha oggetti nei dati. L'app ora nasconde i boss senza oggetti, invece di aprire una lista vuota. C'è un test.

**Domande possibili**
- *"Perché includi i dati degli oggetti nell'app invece di chiederli al backend?"* → Il backend ha solo gli id: aggiungere un endpoint significava toccare un servizio in produzione. I dati di Classic cambiano di rado e pesano 55 KB. Il prezzo è che vanno rigenerati se il backend aggiunge oggetti; per questo c'è lo script con il confronto, e l'app mostra `#id` per un oggetto che non conosce invece di rompersi.
- *"Come eviti che l'utente scelga troppi oggetti?"* → L'interfaccia blocca le caselle al limite (`maxReservations` letto dal raid), ma il controllo vero resta sul backend, che risponde 400 con un messaggio. Quel messaggio compare nella schermata: sono due difese, una per l'utente e una per la sicurezza.
- *"Cosa fai con un `await` e la navigazione?"* → Dopo un `await` il widget può essere stato smontato. Prendo prima `ScaffoldMessenger` e il router, poi chiamo il backend, poi uso quei riferimenti; per aggiornare lo stato controllo `mounted`.
- *"Perché uno script e non un test per il file dei dati?"* → Nel test runner per Chrome gli asset non vengono serviti e il test si bloccava. Un programma Dart legge il file dal disco senza quel limite. Ho preferito uno strumento che esegue davvero a un test che non posso eseguire.

**Limiti noti**: si può scegliere ogni oggetto una sola volta (anche quando il raid ammette i doppioni). I boss senza oggetti nei dati sono nascosti. Non si vede ancora il loot assegnato (`awards`).

### Passo 8: funzioni staff (2026-12-20)

**Cosa abbiamo fatto**
- **Login staff** (`/staff/login`, dal link "Accesso staff" nella schermata di accesso): nome utente e password, `POST /api/auth/staff/login`, poi la stessa sessione e lo stesso token Bearer dei giocatori. La password è nascosta, non si salva, e dopo un errore il campo si svuota.
- **Crea raid** (`/raids/new`, pulsante "Nuovo raid" visibile solo allo staff): scelta del raid, data e ora con i selettori di sistema, titolo, note, posti per ruolo, oggetti prenotabili. Il pulsante si abilita solo con valori che il backend accetterebbe. `POST /api/events`.
- **Gestione del roster**: su ogni riga un menu "⋮" con Accetta, Rifiuta, Panchina, Rimetti in attesa (`PATCH /api/events/:id/signups/:characterId`). Se i posti sono finiti, il messaggio del backend ("Posti TANK esauriti (2)") compare in un avviso.
- **Elimina raid**, con conferma. Rimuove anche iscrizioni, prenotazioni e bacheca Discord.
- Chi può fare cosa (`canManageRaid`): un admin gestisce solo i raid community, il superadmin anche quelli di gilda, un giocatore nulla. Il backend le controlla comunque.
- 147 test. Le presenze non ci sono: nel backend esistono solo nella console DKP dei raid di gilda.

**Equivalenti React/TS**

| Dart / Flutter | React / TS |
|---|---|
| `TextField(obscureText: true)` | `<input type="password">` |
| `AutofillGroup` + `autofillHints` | `autoComplete="username"` / `"current-password"` |
| `showDatePicker` / `showTimePicker` | `<input type="date">` / `<input type="time">` |
| `FilteringTextInputFormatter.digitsOnly` | `onChange` che toglie i non numerici (o `inputMode="numeric"`) |
| `PopupMenuButton<T>` | un menu a tendina / dropdown menu |
| `showDialog<bool>` + `Navigator.pop(true)` | `window.confirm` o un `<AlertDialog>` che restituisce una promessa |
| `FloatingActionButton.extended` | un pulsante fisso in basso a destra |
| `ref.watch(currentUserProvider).value?.isStaff ?? false` | `const { data: me } = useQuery(...)`, poi `me?.isStaff` |

**Concetti nuovi**
- **Un valore calcolato in `build` può essere vecchio.** Il test ha trovato un bug mio: il pulsante "Crea" riceveva il raid calcolato all'ultimo ridisegno, ma scrivere nel titolo non ridisegnava. Il titolo non partiva. Ora il raid si legge dai campi **al momento del clic**. In React è lo stesso problema di una *stale closure*.
- **Date: `add(Duration(days: 7))` contro `DateTime(y, m, d + 7)`.** Il primo somma 168 ore: con il cambio dell'ora legale la mezzanotte diventa le 23 del giorno prima. Il secondo ragiona in giorni di calendario.
- **Permessi come funzione pura** (`canManageRaid`): una regola in un posto solo, testata a parte, usata da più schermate. L'interfaccia nasconde ciò che darebbe 403; la sicurezza vera resta sul backend.
- **Percorsi e ordine**: `/raids/new` va dichiarato **prima** di `/raids/:id`, altrimenti "new" verrebbe letto come un id. go_router prova i percorsi nell'ordine scritto.
- **`context` dopo un `await`**: si prendono `ScaffoldMessenger` e router prima, perché dopo la riga (o la pagina) può non esistere più. Succede qui davvero: accettando un iscritto, la riga cambia sezione.
- **Un tipo che si "restringe" con una variabile locale** (`managed`): invece di `raid!`, calcolo un valore che è il raid o `null`, così il compilatore sa quando non è nullo.

**Domande possibili**
- *"Come gestisci i permessi?"* → Due livelli. Il backend è l'autorità: ogni scrittura verifica ruolo e tipo di raid e risponde 403. L'app li replica in `canManageRaid` solo per l'esperienza d'uso: non mostra pulsanti che darebbero un errore. Se i due divergono, vince il backend e l'utente vede il suo messaggio.
- *"Dove finisce la password dello staff?"* → Nel campo, poi nella richiesta HTTPS al backend, che risponde con un token. Non la salvo, non la scrivo nei log, e dopo un errore svuoto il campo. Il browser può offrire all'utente di salvarla (`autofillHints`): lo decide lui.
- *"Cosa hai imparato da un test che falliva?"* → Che il pulsante "Crea" usava un valore calcolato prima che l'utente scrivesse il titolo. È un bug che a occhio non vedi (con i numeri funzionava) e che un test su un caso reale ha trovato subito.
- *"Perché non hai fatto le presenze?"* → Nel backend esistono solo nella console DKP dei raid di gilda (`/events/:id/attendance`, per GM e ufficiali, con le regole dei punti). Sui raid community non c'è una presenza da registrare. Piuttosto che inventare un'interfaccia senza un'API che la sostenga, l'ho lasciata fuori e l'ho detto.

**Limiti noti**: niente "blocca/sblocca" il raid, niente modifica di un raid esistente, niente cambio di ruolo di un iscritto, niente gestione per GM e ufficiali di gilda (solo staff del sito).

### Passo 9: grafica ispirata al frontend React (2026-12-20)

**Cosa abbiamo fatto**
- Preso il design system del sito (`frontend/src/index.css`) e portato in Flutter con i valori veri: due temi, **Lich King** (di giorno, slate e blu) e **Deathwing** (di notte, nero bruciato e arancio), raggi 10/14/20, ombre, font **Nunito Sans**.
- **Sfondo** a tutto schermo con un velo scuro sopra, e **card di vetro** (translucide e sfocate) al posto delle card piatte.
- **Pulsante del tema** sistema → giorno → notte, salvato nel browser (come sul sito).
- Schermate: accesso con pannello di vetro e marchio; scheda del raid con **banner**, badge di ambito ("Community" o gilda) e il tuo stato; nel dettaglio i nomi nel **colore della classe** e gli stati come badge colorati.
- 161 test (14 nuovi sul tema).

**Come è fatto (e perché)**
- `AppColors` è una `ThemeExtension`: tutti i colori in un punto solo, in due istanze. Le schermate leggono `context.colors`, mai un colore scritto a mano. È l'equivalente delle variabili CSS (`--color-primary`) che il sito ridefinisce sotto `.dark`.
- `buildTheme(AppColors)` traduce quei colori nello stile di ogni componente (`FilledButtonTheme`, `InputDecorationTheme`, `ChipTheme`, `DialogTheme`…). Per questo le schermate che non ho toccato (modulo del raid, scelta del loot) hanno cambiato aspetto da sole.
- `MaterialApp.router` riceve `theme` (giorno), `darkTheme` (notte) e `themeMode` (la scelta dell'utente). Lo sfondo si mette nel `builder` di `MaterialApp`, quindi sta dietro tutte le schermate, che sono trasparenti.
- `AppCard` costruisce il "vetro" a strati: ombra → ritaglio ad angoli tondi → `BackdropFilter` (sfoca ciò che sta dietro) → fondo e bordo → contenuto.

**Equivalenti React/TS**

| Flutter | React / Tailwind |
|---|---|
| `AppColors` (`ThemeExtension`) in due istanze | variabili CSS `--color-*`, ridefinite sotto `.dark` |
| `context.colors.primary` | `bg-primary`, `text-primary` |
| `buildTheme(...)`: un `*Theme` per componente | configurazione di Tailwind / tema di una libreria di componenti |
| `ThemeMode.system / light / dark` | `prefers-color-scheme` + la classe `.dark` su `<html>` |
| `BackdropFilter(ImageFilter.blur)` | `backdrop-filter: blur(16px)` |
| `Stack` con immagine + `DecoratedBox(gradient)` | `body::before` con `background: veil, image` |
| `google_fonts` | `@fontsource/nunito-sans` |
| `assets:` nel `pubspec.yaml` + `Image.asset` | file in `public/` + `<img src>` |
| `Image.asset(errorBuilder:)` | `onError` di `<img>` |
| `classColor('mage', fallback: …)` | una mappa `classId → colore` |

**Concetti nuovi**
- **`ThemeExtension`**: il modo di Flutter per aggiungere dati propri al tema, oltre al `ColorScheme` (che ha un numero fisso di ruoli: `primary`, `surface`…). I "ruoli" del sito (`success`, `warning`, `tentative`, `bench`, `gold`) non ci stanno, quindi vivono nell'estensione.
- **Un tema per componente, non per schermata**: la grafica si decide in un posto solo. Cambiare il raggio dei campi è una riga in `buildTheme`, non venti modifiche.
- **Font da Internet** (`google_fonts`): scarica i file TTF a runtime. Il sito usa invece file locali in formato woff2, che Flutter con CanvasKit non legge in modo affidabile. Costo: il browser contatta Google. Alternativa: includere i TTF nell'app. Nei test si spegne (`useWebFontsProvider`), perché lì non c'è rete.
- **`BackdropFilter` costa**: sfocare ciò che sta dietro è una passata in più per ogni card. Qui le card sono poche; con centinaia di righe andrebbe sostituito da una semplice superficie translucida.
- **Il test che guarda l'aspetto**: i test normali controllano i testi, non l'aspetto. Per guardare le schermate ho usato un test temporaneo che salva un'immagine (golden): ha mostrato la fascetta **DEBUG** che copriva il pulsante "Esci" (ora tolta). Nei test il testo è a blocchi e le foto non si caricano, quindi non sostituisce un'occhiata nel browser.

**Domande possibili**
- *"Come gestisci i temi chiaro e scuro?"* → Due `ThemeData` costruiti dalla stessa funzione con due palette, e `themeMode` che decide quale usare: sistema, giorno o notte, salvato nel browser. Le schermate non conoscono il tema: leggono `context.colors`. Aggiungere un terzo tema significa aggiungere una palette.
- *"Perché non hai messo i colori direttamente nei widget?"* → Perché cambiare un colore o aggiungere un tema richiederebbe di toccare ogni file. Così il colore è un *ruolo* ("primario", "successo") e il valore vive in un punto solo, come i token di un design system.
- *"Come hai portato un design da React a Flutter?"* → Ho letto i token del sito (colori, raggi, ombre, scala tipografica) e li ho tradotti uno a uno in `AppColors` e `buildTheme`; le parti che in CSS sono utilità (`glass`, `card-hover`) sono diventate widget (`AppCard`). Il pacchetto di icone è diverso (Lucide contro Material): dove un'icona non c'è, come le spade incrociate, ne ho scelta una vicina.
- *"Come controlli che l'interfaccia sia giusta?"* → Test di widget per il comportamento (il pulsante del tema cambia il tema e lo salva, i colori degli stati sono quelli attesi) e un controllo visivo con immagini delle schermate; per l'ultima parola serve comunque il browser.

**Limiti noti**: le spade incrociate del marchio sono uno scudo (Material non ha l'icona). I font si scaricano da Google a runtime. Non ho replicato l'animazione di sollevamento della card al passaggio del mouse *(fatta nel passo 12)*. L'aspetto reale (foto di sfondo, font, sfocatura) l'ho verificato solo in parte: il giudizio finale è il tuo, nel browser.

### Passo 10: schermi stretti (2026-12-20)

**Cosa abbiamo fatto**
- Un test (`narrow_screen_test.dart`) apre 7 schermate (accessi, scelta del personaggio, elenco, dettaglio, scelta del loot, menu staff, modulo) a **320, 360 e 412 px** e verifica che nessuna vada in overflow.
- Ha trovato un difetto reale solo a 320 px: nell'intestazione dell'elenco il marchio con la scritta sforava di 2 pixel (con tre pulsanti a destra). Ora il testo si accorcia se manca spazio (`Flexible` + `ellipsis`) e sotto i 340 px resta solo il sigillo.
- 182 test.

**Come funziona la UI "responsive" in questa app** (da saper spiegare)
- **Colonna centrata con larghezza massima**: elenco e dettaglio stanno in un `ConstrainedBox(maxWidth: 720)`, il login in 448. Su uno schermo largo non si allungano; su uno stretto occupano tutto. ≈ `max-w-3xl mx-auto`.
- **Soglie con `MediaQuery.sizeOf(context).width`**: il banner delle schede sparisce sotto i 460 px, lo sfondo passa all'immagine piccola sotto i 768 px (le stesse soglie del sito), il marchio perde la scritta sotto i 340 px. ≈ media query CSS (`min-[460px]:block`).
- **`Wrap`** per chip e pulsanti: vanno a capo da soli quando non c'è spazio. ≈ `flex-wrap`.
- **`Expanded` / `Flexible`**: dicono a un figlio di una `Row` di prendere lo spazio che resta, o di restringersi. Senza, un testo lungo esce dallo schermo.
- **`IntrinsicHeight` + `stretch`**: il banner della scheda prende l'altezza del testo accanto.
- **Scorrimento**: ogni schermata con molto contenuto sta in un `ListView` o `SingleChildScrollView`.

**Equivalenti React/TS**

| Flutter | CSS / React |
|---|---|
| `MediaQuery.sizeOf(context).width` | `window.innerWidth` / `useMediaQuery` / `@media` |
| `ConstrainedBox(maxWidth)` + `Align` | `max-width` + `margin: 0 auto` |
| `Wrap` | `display: flex; flex-wrap: wrap` |
| `Flexible(child: Text(overflow: ellipsis))` | `min-width: 0; overflow: hidden; text-overflow: ellipsis` |
| overflow: striscia gialla e nera, errore in debug | il contenuto esce dal contenitore (nessun errore) |

**Concetti nuovi**
- **L'overflow è un errore, non uno stile rotto.** In Flutter un widget che non ci sta solleva un'eccezione (in debug disegna la striscia gialla e nera). Questo lo rende **testabile**: un test che si limita ad aprire la schermata a una certa larghezza fallisce se c'è overflow. In CSS lo stesso problema passa inosservato.
- **Il font dei test è più largo del vero**: ogni lettera è un quadrato. Per non avere falsi allarmi riduco la scala del testo (`textScaleFactorTestValue = 0.6`) per avvicinarmi a Nunito Sans. Quindi il test è un controllo, non una misura: l'ultima parola resta al browser.
- **Test che riusano i finti degli altri test** (`import 'loot_test.dart' show LootBackend`): si importano solo le classi, i test di quel file non si rieseguono.

**Domande possibili**
- *"Come hai reso l'app responsive?"* → Con tre strumenti: una colonna centrata con larghezza massima, qualche soglia su `MediaQuery` per ciò che cambia davvero (banner, sfondo, marchio), e widget che si adattano da soli (`Wrap`, `Flexible`). Non ci sono layout separati per telefono e desktop: è la stessa schermata che si restringe.
- *"Come testi il responsive?"* → Un test che apre le schermate a 320, 360 e 412 px. In Flutter l'overflow è un'eccezione, quindi basta che la schermata si disegni. Ha trovato davvero un caso (a 320 px).
- *"Cosa non copre?"* → Il test non dice se è *bello* a 360 px, solo che non sfora. E non copre il landscape né i tablet.

**Limiti noti**: non ho provato lo schermo stretto in un vero browser (lo fai tu con gli strumenti per sviluppatori: F12 → icona del telefono). Nessun layout a due colonne per schermi larghi: l'app resta una colonna da 720 px. *(Superato nel passo 12.)*

### Passo 11: repository pubblico e CI (2026-12-20)

**Cosa abbiamo fatto**
- **Email dei commit.** Un commit contiene nome ed email dell'autore, e in un repository pubblico li legge chiunque. Ho riscritto i 15 commit sostituendo l'email personale con quella anonima di GitHub (`<id>+<utente>@users.noreply.github.com`) con `git filter-branch --env-filter`, e ho impostato la stessa email per i commit futuri. Verificato: l'albero dei file è identico (stesso hash), cambiano solo gli hash dei commit.
- **Repository pubblico** `wow-looter-flutter`, creato dal browser (sul PC non c'è la GitHub CLI) e poi `git push`.
- **CI** (`.github/workflows/ci.yml`): a ogni push su `main` e a ogni pull request, su Ubuntu, con Flutter 3.50.3 (la stessa versione dello sviluppo): dipendenze → formattazione → analisi statica → controllo dei dati degli oggetti → test in Chrome → `flutter build web`. Primo giro verde.
- **README** con badge della CI, funzioni, stack, struttura, comandi e scelte di progetto.

**Equivalenti React/TS**

| Passo della CI | Equivalente in un progetto React |
|---|---|
| `flutter pub get` | `npm ci` |
| `dart format --set-exit-if-changed` | `prettier --check` |
| `flutter analyze` | `eslint` + `tsc --noEmit` |
| `flutter test --platform chrome` | `vitest` / `jest` |
| `flutter build web` | `vite build` |
| `subosito/flutter-action` | `actions/setup-node` |

**Concetti nuovi**
- **Riscrivere la storia è lecito solo prima di condividerla.** Cambiare un commit ne cambia l'hash e quindi quello di tutti i successivi: chi aveva già clonato si troverebbe una storia diversa. Qui nessuno aveva il repository, quindi era sicuro; su un ramo condiviso non si fa.
- **Versione di Flutter fissata nella CI.** Senza, la CI userebbe l'ultima stabile e potrebbe rompersi da sola per un aggiornamento che non c'entra con il codice. Fissarla rende la CI riproducibile (≈ `.nvmrc`).
- **Permessi minimi** (`permissions: contents: read`): il job può solo leggere il repository, non scriverci. Se un'azione di terzi venisse compromessa, il danno è limitato.
- **`concurrency` con `cancel-in-progress`**: un push nuovo annulla la corsa ancora in esecuzione sullo stesso ramo, invece di sprecare minuti.
- **Perché la build web in CI**: i test non compilano per il web con le dipendenze reali; la build verifica che l'app si produca davvero.

**Domande possibili**
- *"Cosa controlla la tua CI?"* → Formattazione, analisi statica, un controllo sui dati inclusi nell'app, i test in Chrome e che la build web riesca. Tutto quello che faccio in locale, ripetuto su una macchina pulita: se passa lì, non dipende dal mio PC.
- *"Perché i test in CI girano in Chrome?"* → In locale sono costretto (Windows blocca il tester nativo); in CI ho tenuto lo stesso comando perché l'app è solo web e così il risultato è identico. Il costo: ~20 secondi di avvio del browser.
- *"Hai messo dei segreti nel repository?"* → No, e prima di pubblicare l'ho verificato cercando chiavi e token in tutti i file. L'app non ne contiene per progetto: l'accesso Battle.net lo gestisce il backend.
- *"Perché hai cambiato l'email nei commit?"* → Per non esporre un indirizzo personale in un repository pubblico. Con `filter-branch`, prima della pubblicazione, controllando che i file non cambiassero.

**Limiti noti**: il repository è pubblico, quindi anche questi appunti, `CLAUDE.md` (con percorsi del mio PC) e gli sfondi dei raid, che sono grafica di Blizzard, copiata dal frontend React. La CI non fa deploy: l'app non è pubblicata online, si avvia in locale.

### Passo 12: icone, tooltip e layout largo (2026-12-20)

**Cosa abbiamo fatto**
- **Icone degli oggetti** (`ItemIcon`): quadrato con bordo del colore della qualità (viola per gli epici…) e un alone leggero, caricato da `wow.zamimg.com`, lo stesso CDN che usano il sito React e il bot Discord. Compare nel selettore del loot, nel pannello "Il tuo loot" e nell'elenco delle prenotazioni.
- **Tooltip in stile gioco** (`GameTooltip` + `ItemTooltip`): al passaggio del mouse (sul touch, pressione lunga) compare la scheda dell'oggetto: nome nel colore della qualità, item level in oro, statistiche, bonus "Equip" in verde, pezzi del set in grigio, probabilità di drop.
- **Dati**: `loot.json` ora tiene icona, item level, drop e le righe del tooltip, prese dal `raids.json` del frontend React (le avevo scartate al passo 7). Il file passa da 55 a 371 KB; i conteggi per raid restano uguali a quelli del backend e `check_loot_data.dart` controlla che ogni oggetto abbia icona e tooltip.
- **Grafica**: le card cliccabili si sollevano di 3 px col mouse sopra (`AnimatedContainer`); da 900 px l'elenco dei raid e il dettaglio passano a **due colonne** (dati e azioni a sinistra, roster a destra).
- Provato in un vero Chrome con un backend finto (icone, tooltip e colonne): 198 test.

**Ricerca di ispirazione**: ho guardato le tendenze 2026 (bento grid, tema scuro con profondità data dalla luminosità e non da ombre pesanti, vetro usato solo su alcune card) e i template Flutter disponibili. Quelli buoni sono a pagamento (CodeCanyon) o sono kit di widget che portano il loro tema. **Non ne ho importato nessuno**: avrei dovuto difendere dipendenze e uno stile che non ho scelto, e avrei perso la coerenza con il sito React. Ho preso le idee e le ho applicate al design system esistente.

**Equivalenti React/TS**

| Flutter | React / web |
|---|---|
| `Image.network(url, errorBuilder, loadingBuilder)` | `<img src onError>` + segnaposto |
| `Tooltip(richMessage: WidgetSpan(...))` | un popover (Radix `Tooltip`) con contenuto JSX; in React qui c'è lo script di Wowhead |
| `AnimatedContainer(transform, decoration)` | `transition` CSS + `hover:-translate-y-1` |
| `InkWell(onHover: ...)` + `setState` | `onMouseEnter/Leave` + `useState`, o `:hover` |
| `LayoutBuilder` | `ResizeObserver` / container query: larghezza del *contenitore*, non della finestra |
| `Column(crossAxisAlignment: stretch)` | `align-items: stretch` (in una `Column` non è il default) |

**Concetti nuovi**
- **CORS e immagini.** Il browser carica un'immagine da un altro dominio solo se il server lo permette (o se si usa un `<img>` semplice). Ho controllato che `zamimg.com` risponda con `Access-Control-Allow-Origin: *` e l'ho visto funzionare in Chrome. Se un domani non fosse raggiungibile, l'app mostra un segnaposto e le righe non cambiano altezza.
- **Nei test niente rete.** Il test runner è un vero Chrome: un `Image.network` farebbe richieste vere. Un provider (`itemIconsOnlineProvider`), spento nei test, lo evita. È lo stesso schema dei font (`useWebFontsProvider`): la dipendenza esterna è un'impostazione che i test sostituiscono.
- **`Tooltip` accetta widget, non solo testo.** `richMessage` prende un `InlineSpan`, e un `WidgetSpan` può contenere qualsiasi widget: qui il `GameTooltip`. Posizione, ritardo (250 ms), chiusura e pressione lunga li gestisce il framework. Per l'accessibilità l'ho escluso dagli screen reader: il nome dell'oggetto è già accanto.
- **`LayoutBuilder` e non `MediaQuery`** per le due colonne: `MediaQuery` dà la larghezza della finestra, `LayoutBuilder` quella che la schermata ha davvero. Per il banner della scheda uso ancora `MediaQuery` (al passo 10), che qui è un'approssimazione accettabile.
- **Il compromesso della lista a due colonne**: con `ListView.builder` si costruiscono solo le schede visibili; con due colonne affiancate (`Row` di due `Column`) le costruisco tutte. Con poche decine di raid non cambia nulla, ma è una scelta consapevole.
- **`Column` non allarga i figli.** In un `ListView` le card riempiono la larghezza; in una `Column` restano larghe quanto il loro contenuto, a meno di `crossAxisAlignment: stretch`. L'ho visto nell'anteprima: due card nella stessa colonna con larghezze diverse. Ora c'è un test che le confronta.

**Domande possibili**
- *"Come hai fatto i tooltip degli oggetti?"* → Il widget `Tooltip` di Material, con un widget mio come contenuto. I dati (statistiche, righe colorate) arrivano dal progetto React e sono inclusi nell'app. Col mouse compare al passaggio, sul telefono con la pressione lunga.
- *"Perché i dati sono nell'app e non si chiedono a Wowhead?"* → Il backend accetta solo id, e i dati che servono (statistiche, righe del tooltip) li avevo già nel progetto React. Chiederli a un servizio di terzi a ogni apertura aggiunge una dipendenza e una richiesta per oggetto. Costo: 371 KB in più nel bundle (circa 44 KB compressi), scaricati una volta sola. Contro: se gli oggetti cambiano, va rigenerato il file.
- *"Come hai deciso la grafica?"* → Ho cercato le tendenze e i template, e ho scelto di non importarne: nessuno era adatto e mi sarebbe costato coerenza e dipendenze. Ho aggiunto solo ciò che serviva: profondità al passaggio del mouse, colori di qualità, layout largo.
- *"Come testi un hover?"* → Il test crea un mouse finto (`createGesture(kind: mouse)`), lo sposta sopra il testo, lascia passare 400 ms e controlla che il tooltip sia comparso; poi lo sposta via e controlla che sia sparito.

**Limiti noti**: i tooltip sono in inglese (i dati vengono da lì). Le icone dipendono da un servizio esterno. La pressione lunga sul telefono l'ho testata solo con il test, non su un dispositivo vero. Nell'anteprima il banner della scheda mostra il centro dell'immagine (ritaglia la scritta del raid): è un difetto di taglio, non l'ho corretto.

### Passo 13: accesso come ospite (demo in sola lettura) (2026-12-21)

**Cosa abbiamo fatto**
- Sotto "Accedi con Battle.net" c'è **"Entra come ospite (sola lettura)"**. Chiama `POST /api/auth/demo`, che il backend aveva già per il sito React, e apre la sessione con il token che riceve. Serve al colloquio: chi guarda l'app la può provare senza un account Battle.net.
- `AuthRepository.loginDemo()`. Le tre chiamate di accesso (staff, primo accesso Battle.net, demo) rispondono tutte con `accessToken`, quindi il controllo del token ora sta in un metodo privato, `_tokenFrom`, invece di essere ripetuto tre volte.
- `CurrentUser.isDemo` (da `"demo": true` in `/auth/me`). Il pannello iscrizione mostra una frase al posto dei pulsanti e il pannello loot sparisce: non mostro azioni che il backend rifiuterebbe con un 403.
- 5 test: due sul repository (URL e metodo; demo spenta = `ApiException` con 404), uno sul modello, due widget test (l'ospite entra e non vede pulsanti; con la demo spenta l'errore si vede e si può riprovare).

**Perché il pulsante è un widget a parte (`_DemoLoginButton`)**
Ha bisogno di uno stato locale: richiesta in corso e messaggio d'errore. Se lo mettevo in `LoginScreen`, tutta la schermata diventava `ConsumerStatefulWidget` solo per un pulsante. Così `LoginScreen` resta senza stato e lo stato vive dove serve. ≈ in React, estrarre un componente perché i suoi `useState` non facciano ri-renderizzare il genitore.

**Equivalenti React/TS**

| Flutter | React |
|---|---|
| `ConsumerStatefulWidget` + `setState` per `_busy` / `_error` | componente con due `useState` |
| `onPressed: _busy ? null : _enter` | `disabled={busy}` |
| `if (!mounted) return;` dopo un `await` | il controllo "componente ancora montato" (o l'`AbortController`) in un `useEffect` |
| `ref.read(sessionProvider.notifier).signIn(token)` | `useSession.getState().login(token)` in Zustand |

**La sicurezza non sta nel client.** Nascondere i pulsanti è una cortesia verso l'utente, non una protezione. Il token demo ha `demo: true` e il middleware del backend rifiuta ogni scrittura: anche chiamando l'API a mano non si modifica niente.

**Domande possibili**
- *"Se un utente demo chiama l'API di iscrizione a mano?"* → Il backend risponde 403 "Account demo: solo lettura". Il client nasconde i pulsanti solo per non mostrare azioni che fallirebbero. I permessi li decide il server.
- *"Perché `if (!mounted) return;`?"* → Dopo un `await` la schermata può essere già sparita (l'utente è andato altrove). Chiamare `setState` su uno `State` smontato è un errore. In caso di successo non serve: si chiama `signIn` sul provider, non `setState`, e il router cambia pagina.

### Passo 14: versione online su GitHub Pages (2026-12-21)

**Cosa abbiamo fatto**
- Un secondo workflow (`.github/workflows/pages.yml`): a ogni push su main compila l'app per il web e la pubblica su `https://mattiacamplese.github.io/wow-looter-flutter/`.
- `--base-href /wow-looter-flutter/`: il sito non sta nella radice del dominio, e senza questo `index.html` cercherebbe gli script nel posto sbagliato. ≈ `base` in `vite.config.ts`.
- `404.html` uguale a `index.html`: Pages non conosce le rotte di Flutter. Aprendo `/wow-looter-flutter/raids/<id>` serve la 404, che però carica l'app, e go_router apre la pagina giusta. Lo stesso trucco si usa con React Router su Pages.
- `BNET_LOGIN=false` solo nella versione online. Il backend, dopo Battle.net, rimanda a `<origine>/auth/bnet` senza il percorso del sito, quindi online il ritorno finirebbe su una pagina inesistente. Online si entra come ospite; in locale non cambia niente.
- Lato backend serve `https://mattiacamplese.github.io` in `FRONTEND_URL`, altrimenti il browser blocca le chiamate per CORS.

**Domande possibili**
- *"Come la pubblichi?"* → GitHub Actions: compila con `flutter build web` e carica la cartella `build/web` su Pages. Sono file statici (HTML, JS, WebAssembly e asset): non serve un server Node.
- *"Cos'è `bool.fromEnvironment`?"* → Una costante risolta in compilazione, come `API_URL`. ≈ `import.meta.env` di Vite. Essendo `const`, il compilatore elimina anche il ramo che non serve.

### Passo 15: immagini di WoW (sfondi dei raid, icone di classe, pallini dei ruoli) (2026-12-21)

**Cosa abbiamo fatto**
- **Sfondo dei raid**: nella scheda del raid c'era il banner con il nome, e in uno spazio stretto si leggeva solo un pezzo della scritta ("TEN" di Molten Core). Ora c'è lo sfondo del raid preso dal diario delle spedizioni di WoW, un paesaggio senza scritte, come nella `RaidCard` del sito React. Il banner incluso nell'app resta come riserva.
- **Pallini dei ruoli**: le icone tonde del Group Finder di WoW (scudo, croce, spada) nei chip "Tank 2/2" e nei titoli del roster. Sono le stesse di `ROLE_IMG` nel frontend React.
- **Icone di classe**: un quadratino con l'icona della classe accanto a ogni nome, nel roster e nelle prenotazioni del loot, come la `ClassBadge` del sito.
- Tutto sta in un file, `wow_images.dart`: gli indirizzi delle immagini e due widget (`RoleIcon`, `ClassIcon`). L'interruttore per la rete, che si chiamava `itemIconsOnlineProvider`, ora è `wowImagesOnlineProvider`, perché non vale più solo per gli oggetti.

**Il fallback come scelta di progetto.** Ogni immagine di rete ha un `errorBuilder`: il pallino torna l'icona Material, la classe diventa un quadrato del suo colore, il raid torna il banner incluso nell'app. Se il CDN di Wowhead non risponde l'app resta usabile, e nei test (rete spenta) si vedono proprio i fallback. ≈ in React, l'`onError` di `WowIcon` che mostra l'icona lucide.

**Equivalenti React/TS**

| Flutter | React |
|---|---|
| `Image.network(url, errorBuilder: …)` | `<img src onError={() => setFailed(true)}>` |
| `ClipRRect(borderRadius: …)` | `rounded-md overflow-hidden` |
| `switch` che restituisce un valore (`switch (raidId) { 'mc' => …, _ => null }`) | una mappa `Record<string, string>` con il caso `undefined` |

**Domande possibili**
- *"Perché le immagini non sono nell'app, come i dati del loot?"* → Sono decine di icone (9 classi, 3 ruoli, 7 sfondi). Il sito React le prende già dallo stesso CDN, e il CDN permette il CORS. In più c'è il fallback. Il banner locale l'ho tenuto per avere un'immagine anche offline.
- *"Come testi un'immagine di rete?"* → Non la testo: nei test la rete è spenta. Testo gli indirizzi, che sono funzioni pure, e il fallback, cioè quello che si vede quando l'immagine non c'è.

### Passo 16: il guscio web pronto per il telefono (2026-12-21)

**Cosa abbiamo fatto**
- `web/index.html` e `web/manifest.json` avevano ancora i valori di default di Flutter: titolo "wow_looter", barra blu `#0175C2`. Ora: titolo e nome "WoW Looter", `theme-color` e sfondo `#0F172A` (lo stesso del tema scuro), `lang: it`.
- Le icone dell'app (192 e 512, normali e "maskable") e la favicon erano il logo di Flutter. Le ho rifatte come il sigillo dell'app (`BrandMark`): disco blu con scudo su fondo scuro. Le "maskable" hanno il disco più piccolo, perché Android ritaglia l'icona con la sua forma (cerchio, squircle) e consuma i bordi.
- `html, body { background: #0F172A }`: prima che Flutter parta la pagina era bianca, ora è già scura (niente lampo bianco).

**Cos'è una PWA.** Un sito con un manifest (nome, icone, colori, `display: standalone`) che il telefono può "aggiungere alla home" e aprire senza barra del browser, come un'app. Flutter web genera già il manifest: va solo personalizzato. È l'equivalente di `manifest.webmanifest` in un progetto Vite con `vite-plugin-pwa`. Qui manca un service worker per l'uso offline: l'app c'è, ma senza rete non mostra i raid.

**Domande possibili**
- *"Come la fai diventare un'app vera?"* → Due strade. Veloce: PWA, già pronta, installabile dal browser. Completa: `flutter create --platforms android,ios` e la stessa base di codice diventa app nativa; il login Battle.net andrebbe riprogettato con un deep link, perché oggi torna a un URL web.
- *"Cos'è un'icona maskable?"* → Un'icona con un'area sicura al centro: il sistema operativo la ritaglia con la forma che preferisce, e tutto ciò che sta fuori dall'80% centrale può sparire.

### Passo 17: "tira per aggiornare" (2026-12-21)

**Cosa abbiamo fatto**
- Elenco dei raid e dettaglio sono avvolti in un `RefreshIndicator`: tirando la pagina verso il basso con il dito si rileggono i dati dal server, come nelle app da telefono. Il bottone ⟳ resta per chi usa il mouse.
- Le liste hanno `AlwaysScrollableScrollPhysics`: se il contenuto è più corto dello schermo (due raid) la lista normalmente non scorre, e il gesto non partirebbe.
- In `index.html`, `overscroll-behavior: none`: senza, Chrome su Android interpreta lo stesso gesto come "ricarica la pagina" e butta via lo stato dell'app.
- `_refresh` cattura gli errori: dentro `onRefresh` un'eccezione non catturata resterebbe senza gestore. L'errore si vede comunque, perché `ref.refresh` mette il provider in errore e la schermata mostra "Riprova".

**Equivalenti React/TS**: non c'è un componente nativo. In React si usa una libreria (`react-simple-pull-to-refresh`) o la si scrive con gli eventi `touchstart/touchmove`. In Flutter il widget è già nella libreria Material, e funziona con qualunque lista scorrevole che sta sotto di lui (`ScrollNotification` che risalgono l'albero).

**Domande possibili**
- *"Perché `invalidate` e poi `await ref.read(provider.future)`?"* → `invalidate` segna il provider come da rifare ma ritorna subito; `onRefresh` deve però aspettare la nuova risposta per sapere quando togliere la rotellina, quindi leggo il `Future` subito dopo. (`ref.refresh` fa le due cose insieme, ma l'analyzer protesta se non si usa il valore restituito.)
- *"Come hai testato un gesto?"* → `tester.drag(find.byType(ListView), Offset(0, 300))` simula il dito. Poi controllo sul backend finto che sia partita una seconda richiesta. Lo schermo di prova è basso perché la soglia del gesto è un quarto dell'altezza.

### Passo 18: il dettaglio del raid come sul sito (2026-12-21)

**Cosa abbiamo fatto**
- **Intestazione con l'immagine** (`_RaidHero`): lo sfondo del raid con sopra data, titolo e chip (Community, "Iscrizioni chiuse", raid leader), come l'intestazione di `EventDialog` nel frontend React. Il banner della lista (`RaidBanner`) è stato reso pubblico e riusato: un widget, due usi.
- **Interruttore Roster / Loot** sul telefono: il roster ha fino a 40 righe e il loot sta sotto, quindi prima era una colonna lunghissima. Ora c'è un `SegmentedButton` e si vede una cosa alla volta. La mia iscrizione resta sempre sopra, visibile.
- Da 900 px in su resta il layout a due colonne (iscrizione e loot a sinistra, roster a destra): lì lo spazio c'è e non serve nascondere niente.
- La scheda scelta sta in un provider (`detailTabProvider`), non in uno `State` locale: andando a "Scegli gli oggetti" e tornando indietro la pagina si ricostruisce, e con uno stato locale si ripartirebbe sempre da "Roster".

**Equivalenti React/TS**

| Flutter | React |
|---|---|
| `SegmentedButton<DetailTab>` + `enum` | le `Tabs` di shadcn/ui con `useState<"roster" \| "loot">` |
| `Notifier` + `NotifierProvider` | uno store Zustand con una proprietà e un setter |
| `Stack` + `Positioned.fill` | `relative` con figli `absolute inset-0` |
| `ClipRRect` | `rounded-2xl overflow-hidden` |

**Domande possibili**
- *"Perché lo stato della scheda non è nel widget?"* → Il widget del dettaglio viene smontato quando si apre la scelta del loot (è un'altra rotta) e ricostruito al ritorno: uno stato locale andrebbe perso. Un provider vive finché vive l'app.
- *"Perché non due `TabBar` con `TabBarView`?"* → Il `TabBarView` ha uno scroll suo, e dentro un `ListView` che scorre già servirebbe un `NestedScrollView`. L'interruttore con un `if` è più semplice e basta per due schede.
- *"Come hai evitato di rompere i test?"* → Il pannello del loot ora sta nella seconda scheda: i test che lo cercano passano prima dal tocco su "Loot". L'ho messo in una funzione sola (`apriDettaglio`), non in ogni test.
