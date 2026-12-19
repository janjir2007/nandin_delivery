import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'config.dart';
import 'screens/login_screen.dart';
import 'screens/shell.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final url = resolveApiUrl();
  if (url == null) {
    // Release build-ийг API_URL-гүй хийсэн: хаяг зохиохгүй, тодорхой алдаа харуулна
    FlutterError.reportError(
      FlutterErrorDetails(exception: StateError('API_URL is not set. Build with --dart-define=API_URL=https://...'), library: 'nandin_courier config'),
    );
    runApp(const ConfigErrorApp());
    return;
  }
  final state = CourierState(ApiClient(baseUrl: url));
  // Зөвхөн хадгалсан token-г уншаад шууд асна; жагсаалтууд ард нь ачаалагдана
  await state.start();
  runApp(CourierApp(state: state));
}

class CourierApp extends StatelessWidget {
  final CourierState state;
  const CourierApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return CourierScope(
      notifier: state,
      child: MaterialApp(
        title: 'Хүргэлт',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('mn'),
        supportedLocales: const [Locale('mn'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        navigatorKey: state.navigatorKey,
        scaffoldMessengerKey: state.messengerKey,
        home: const Root(),
      ),
    );
  }
}

/// Нэвтрээгүй → код + PIN; нэвтэрсэн → табууд
class Root extends StatelessWidget {
  const Root({super.key});

  @override
  Widget build(BuildContext context) => CourierScope.of(context).loggedIn ? const Shell() : const LoginScreen();
}

/// API_URL-гүй release build
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Тохиргооны алдаа: энэ хувилбарыг API_URL-гүйгээр build хийсэн байна.\n\n'
                'This build has no API_URL. Rebuild with --dart-define=API_URL=https://…',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
