import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('MindMesh: Firebase initialized successfully.');
  } catch (e) {
    debugPrint('MindMesh: Firebase initialization error: $e');
  }

  runApp(const MindMeshApp());
}
