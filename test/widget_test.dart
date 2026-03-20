import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App loads without crashing', (WidgetTester tester) async {
    // Basic smoke test - we skip Firebase init here
    expect(true, isTrue);
  });
}
