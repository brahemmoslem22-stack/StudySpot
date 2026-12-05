import 'package:material_ui/material_ui.dart';

import 'screens/auth/welcome_screen.dart';
import 'screens/home_shell.dart';
import 'session.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  session.restore();
  runApp(const StudySpotApp());
}

class StudySpotApp extends StatelessWidget {
  const StudySpotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Study Spot',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Shows the right first screen: loading, welcome (logged out) or the app.
      home: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          if (session.loading) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return session.loggedIn
              ? HomeShell(key: ValueKey(session.user!.id))
              : const WelcomeScreen();
        },
      ),
    );
  }
}
