import 'package:flutter/material.dart';
import 'app_state.dart';
import 'theme.dart';
import 'screens/details_screen.dart';
import 'screens/home_shell.dart';
import 'screens/intro_screen.dart';
import 'screens/onboarding_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MajhaLabhApp());
}

class MajhaLabhApp extends StatelessWidget {
  const MajhaLabhApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuilt on every AppState change so a theme or language switch takes
    // effect at once.
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) => MaterialApp(
        title: 'MajhaLabh',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: app.themeMode,
        home: const _Bootstrap(),
      ),
    );
  }
}

/// Loads the content, then sends the user to wherever they actually are.
class _Bootstrap extends StatefulWidget {
  const _Bootstrap();
  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  late final Future<void> _future = app.load();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return FutureBuilder(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Scaffold(
            body: Center(
              child: SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: c.coralDeep),
              ),
            ),
          );
        }
        if (snap.hasError) {
          // The content is bundled, so this is a build problem rather than a
          // network one — but the user still gets a plain sentence, not a stack
          // trace.
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off_outlined, size: 40, color: c.inkSoft),
                    const SizedBox(height: 14),
                    Text(
                      'Could not open the scheme list.\nयोजनांची यादी उघडता आली नाही.',
                      textAlign: TextAlign.center,
                      style: AppText.bodyText(context),
                    ),
                    const SizedBox(height: 10),
                    Text('${snap.error}',
                        textAlign: TextAlign.center,
                        style: AppText.micro(context)),
                  ],
                ),
              ),
            ),
          );
        }

        // Four doors: never seen the app, stopped at the details form, part
        // way through the questions, or a returning user who should land on
        // their own home screen rather than the tutorial.
        //
        // Nobody is asked to pick a language before they know what the app is.
        // It opens in Marathi on the story, with the toggle in the corner.
        if (!app.hasSeenIntro) return const IntroScreen();
        if (!app.detailsComplete) return const DetailsScreen();
        if (!app.onboardingComplete) return const OnboardingScreen();
        return const HomeShell();
      },
    );
  }
}
