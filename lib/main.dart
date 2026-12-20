import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';

void main() {
  // ProviderScope è il "contenitore" dei provider: ≈ <Provider> di Redux
  // o il context provider in cima all'albero.
  runApp(const ProviderScope(child: WowLooterApp()));
}
