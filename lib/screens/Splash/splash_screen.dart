import 'package:flutter/material.dart';
import '../../services/secure_storage_service.dart';
import '../../services/dio_service.dart';
import '../../services/app_update_service.dart';
import '../../services/pending_purchase_service.dart';
import '../../widgets/app_update_dialog.dart';
import '../BottomNavBar/bottom_nav_bar.dart';
import '../Welcome/welcome_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(seconds: 2));

    try {
      final String? token = await SecureStorageService().get('token');
      await DioService.init();

      final AppUpdateResult updateResult = await AppUpdateService.check();
      if (context.mounted && updateResult.status != UpdateStatus.noUpdate) {
        await showDialog(
          context: context,
          barrierDismissible: updateResult.status == UpdateStatus.softUpdate,
          builder: (context) => AppUpdateDialog(
            status: updateResult.status,
            storeUrl: updateResult.storeUrl,
          ),
        );
        if (updateResult.status == UpdateStatus.forceUpdate) {
          return; // Prevent proceeding if it is a force update
        }
      }

      if (context.mounted) {
        if (token != null && token.isNotEmpty) {
          try {
            await PendingPurchaseService().retryPendingPurchases();
          } catch (e) {
            debugPrint('[SplashScreen] retryPendingPurchases error: $e');
          }
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const BottomNavBar()),
            (route) => false,
          );
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const WelcomeScreen()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      debugPrint('[SplashScreen] Navigation error: $e');
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      body: Center(
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: Image.asset(
            'lib/assets/images/logo/splash.png',
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
