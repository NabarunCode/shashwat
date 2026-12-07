import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/verse_library.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final results = await Future.wait([AppState.load(), VerseLibrary.load()]);
  runApp(
    ShashwatApp(
      state: results[0] as AppState,
      library: results[1] as VerseLibrary,
    ),
  );
}
