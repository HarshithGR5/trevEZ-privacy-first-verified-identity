import 'package:flutter_test/flutter_test.dart';

import 'package:foreignagent/main.dart';
import 'package:foreignagent/state/app_state.dart';

void main() {
  testWidgets('app boots to the role-select screen', (tester) async {
    await tester.pumpWidget(ForeignAgentApp(state: AppState()));
    await tester.pump();
    expect(find.text('trevEZ'), findsOneWidget);
    expect(find.text('I am a Traveler'), findsOneWidget);
    expect(find.text('I am a Vendor'), findsOneWidget);
  });
}
