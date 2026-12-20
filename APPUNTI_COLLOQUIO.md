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
