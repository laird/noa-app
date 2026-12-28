import 'package:material_ui/material_ui.dart';
import 'package:noa/core/theme/app_theme.dart';
import 'package:noa/core/utils/tap_outside_unfocus.dart';
import 'package:noa/features/local_hermes/ui/pages/local_hermes_chat_page.dart';

/// Standalone Local Hermes shell: no Brilliant Labs login, LiveKit, or JWT.
class LocalHermesApp extends StatelessWidget {
  const LocalHermesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      themeMode: ThemeMode.light,
      actions: tapOutsideUnfocusActions,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.noScaling),
          child: child!,
        );
      },
      home: const LocalHermesChatPage(),
    );
  }
}
