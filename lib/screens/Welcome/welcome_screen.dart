import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../models/google_auth_profile.dart';
import '../../providers/register_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/buttons/default_button2.dart';
import '../../widgets/buttons/default_button3.dart';
import '../Login/login_screen.dart';
import '../Register/new_register.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  _WelcomeScreenState createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const VideoBackground(),
          Container(
            color: Colors.black.withOpacity(0.55),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 20.0),
                  Center(
                    child: Image.asset(
                      'lib/assets/images/logo/logo_white.png',
                      height: 100.0,
                    ),
                  ),
                  const Spacer(),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(
                        'lib/assets/images/welcome-text-bg.png',
                        fit: BoxFit.fill,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          children: const [
                            Text(
                              'Hemen üye ol ve çevrendeki\nbayanlarla tanış.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22.0,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 15.0),
                            Text(
                              '50.000+ üye arasından kriterlerine en uygun kişileri görüntüle ve sevgilini bul!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DefaultButton2(
                        imagePath: 'lib/assets/images/google2.png',
                        onPressed: () => _handleGoogleButton(context),
                      ),
                      const SizedBox(height: 15.0),
                      DefaultButton3(
                        text: 'E-posta ile kayıt ol',
                        imagePath: 'lib/assets/images/email.png',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const NewRegisterScreen()),
                          );
                        },
                      ),
                      const SizedBox(height: 20.0),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Zaten bir hesabın var mı? ',
                            style: TextStyle(color: Colors.white70),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const LoginScreen()),
                              );
                            },
                            child: const Text(
                              'Giriş Yap',
                              style: TextStyle(
                                color: Color(0xFFFE3C72),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10.0),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleGoogleButton(BuildContext context) async {
    try {
      final outcome = await Provider.of<UserProvider>(context, listen: false).googleLogin();
      if (!context.mounted) return;

      switch (outcome.result) {
        case GoogleLoginResult.success:
          // UserProvider.getUser() already ran inside googleLogin(); the
          // app's root navigator (see main.dart/splash flow) picks up the
          // now-logged-in state from there, so nothing else to do here.
          break;
        case GoogleLoginResult.needsRegister:
          final GoogleAuthProfile profile = outcome.profile!;
          final registerProvider = Provider.of<RegisterProvider>(context, listen: false);
          // Prefill what we already verified from Google — name/email
          // stay editable on the registration form, but googleIdToken is
          // what actually authenticates the eventual POST /user/create.
          registerProvider.googleIdToken = profile.idToken;
          registerProvider.nameController.text = profile.name;
          registerProvider.emailController.text = profile.email;

          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const NewRegisterScreen()),
          );
          break;
        case GoogleLoginResult.failed:
          // Cancelled or genuinely failed — nothing to do, let the user
          // try again or pick a different sign-in method.
          break;
      }
    } catch (e) {
      debugPrint('[WelcomeScreen] Google sign-in error: $e');
    }
  }
}

class VideoBackground extends StatefulWidget {
  const VideoBackground({super.key});

  @override
  _VideoBackgroundState createState() => _VideoBackgroundState();
}

class _VideoBackgroundState extends State<VideoBackground> {
  late VideoPlayerController controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    initVideoPlayerController();
  }

  Future<void> initVideoPlayerController() async {
    controller = VideoPlayerController.asset('lib/assets/videos/welcome.mp4');
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.play();
      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      debugPrint('initVideoPlayerController error: $e');
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitialized && controller.value.isInitialized) {
      final size = MediaQuery.of(context).size;
      return SizedBox(
        width: size.width,
        height: size.height,
        child: AspectRatio(
          aspectRatio: controller.value.aspectRatio,
          child: VideoPlayer(controller),
        ),
      );
    } else {
      return Container(
        color: Colors.black,
      );
    }
  }
}
