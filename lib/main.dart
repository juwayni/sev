import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:android_play_install_referrer/android_play_install_referrer.dart';

import 'package:sevgilim_app/services/notification_service.dart';
import 'package:sevgilim_app/providers/bottom_nav_bar_provider.dart';
import 'package:sevgilim_app/providers/home_provider.dart';
import 'package:sevgilim_app/providers/register_provider.dart';
import 'package:sevgilim_app/providers/user_provider.dart';
import 'package:sevgilim_app/providers/data_provider.dart';
import 'package:sevgilim_app/providers/story_provider.dart';
import 'package:sevgilim_app/providers/chats_provider.dart';
import 'package:sevgilim_app/providers/like_provider.dart';
import 'package:sevgilim_app/providers/util_provider.dart';
import 'package:sevgilim_app/providers/purchases_provider.dart';
import 'package:sevgilim_app/providers/voice_record_provider.dart';
import 'package:sevgilim_app/providers/socket_provider.dart';
import 'package:sevgilim_app/screens/Splash/splash_screen.dart';

/// Global Navigation Key
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // SECURITY: only bypass certificate validation in local debug builds
  // (e.g. testing against a self-signed dev server). This must NEVER
  // ship in a release build, or the app becomes vulnerable to MITM attacks.
  if (kDebugMode) {
    HttpOverrides.global = MyHttpOverrides();
  }

  // Firebase initialization
  await Firebase.initializeApp();

  // Initialize notification service with the global navigator key
  await NotificationService.instance.initialize(navigatorKey);

  // Preferred device orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // System UI overlay configuration
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle());

  // Install Referrer & Google Sign-In setup
  try {
    final referrerDetails = await AndroidPlayInstallReferrer.installReferrer;
    // static field 0x10a8 stored with referrerDetails.installReferrer
    
    // serverClientId must be your OAuth "Web" client ID (not the Android/iOS
    // one) from Google Cloud Console — it's what makes idToken non-null,
    // and the backend verifies that token against Google's public keys
    // rather than trusting client-supplied profile fields directly.
    await GoogleSignIn.instance.initialize(
      serverClientId: 'YOUR_GOOGLE_OAUTH_WEB_CLIENT_ID.apps.googleusercontent.com',
    );
  } catch (e) {
    print("GoogleSignIn initialize hatasi: $e");
  }

  runApp(const MainApp());
}

/// Custom HttpOverrides implementation
class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }
}

/// Root Application Widget
class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            // Dismiss keyboard when tapping outside input fields
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => BottomNavBarProvider()),
              ChangeNotifierProvider(create: (_) => HomeProvider()),
              ChangeNotifierProvider(create: (_) => RegisterProvider()),
              ChangeNotifierProvider(create: (_) => UserProvider()),
              ChangeNotifierProvider(create: (_) => DataProvider()),
              ChangeNotifierProvider(create: (_) => StoryProvider()),
              ChangeNotifierProvider(create: (_) => ChatsProvider()),
              ChangeNotifierProvider(create: (_) => LikeProvider()),
              ChangeNotifierProvider(create: (_) => UtilProvider()),
              ChangeNotifierProvider(create: (_) => PurchasesProvider()),
              ChangeNotifierProvider(create: (_) => VoiceRecordProvider()),
              ChangeNotifierProvider(create: (_) => SocketProvider()),
            ],
            child: MaterialApp(
              navigatorKey: navigatorKey,
              title: 'Sevgilim',
              debugShowCheckedModeBanner: false,
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [
                Locale('tr', 'TR'),
              ],
              theme: ThemeData(
                useMaterial3: true,
                primaryColor: const Color(0xFFFA976D),
                scaffoldBackgroundColor: const Color(0xFFFA976D),
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xFFFA976D),
                  brightness: Brightness.light,
                ),
                textTheme: GoogleFonts.ubuntuTextTheme(
                  Theme.of(context).textTheme,
                ),
                appBarTheme: const AppBarTheme(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  iconTheme: IconThemeData(color: Colors.white),
                  titleTextStyle: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              home: const SplashScreen(),
            ),
          ),
        );
      },
    );
  }
}