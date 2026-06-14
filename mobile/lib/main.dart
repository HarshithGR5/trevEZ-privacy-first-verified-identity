import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'screens/role_select_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();
  final state = AppState();
  await state.restore();
  runApp(ForeignAgentApp(state: state));
}

class ForeignAgentApp extends StatelessWidget {
  final AppState state;
  const ForeignAgentApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(
        title: 'trevEZ',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        home: const RoleSelectScreen(),
      ),
    );
  }
}
