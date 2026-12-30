import 'package:material_ui/material_ui.dart';

import 'data/app_state.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(FanniApp(signedIn: await AppState.instance.restore()));
}

class FanniApp extends StatelessWidget {
  const FanniApp({super.key, this.signedIn = false});

  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'فنّي',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // Arabic locale makes every screen lay out right-to-left on its own.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // On wide screens (web, tablets) keep the app at phone width.
      builder: (context, child) => ColoredBox(
        color: AppColors.surface,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: ClipRect(child: child),
          ),
        ),
      ),
      home: signedIn ? const HomeShell() : const OnboardingScreen(),
    );
  }
}
