import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmesh/widgets/mindmesh_avatar.dart';

void main() {
  testWidgets('MindMeshAvatar renders successfully with seed', (WidgetTester tester) async {
    await tester.pumpWidget(
      const TestWidgetWrapper(
        child: MindMeshAvatar(seed: 'Cosmic Thinker #408', radius: 30),
      ),
    );

    expect(find.byType(MindMeshAvatar), findsOneWidget);
  });
}

class TestWidgetWrapper extends StatelessWidget {
  final Widget child;
  const TestWidgetWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(child: child),
      ),
    );
  }
}
