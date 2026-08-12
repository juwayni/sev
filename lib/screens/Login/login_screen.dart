import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/google_auth_profile.dart';
import '../../providers/register_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/dio_service.dart';
import '../../services/secure_storage_service.dart';
import '../../widgets/buttons/default_button.dart';
import '../../widgets/buttons/default_button2.dart';
import '../../widgets/my_textfield.dart';
import '../BottomNavBar/bottom_nav_bar.dart';
import '../Register/new_register.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await DioService().request(
        'user/login',
        method: Method.POST,
        data: {
          'email': emailController.text.trim(),
          'password': passwordController.text,
        },
      );

      setState(() {
        _isLoading = false;
      });

      if (response.isSuccessful && response.data != null) {
        final data = response.data;
        final String? token = data['token']?.toString();
        if (token != null) {
          await SecureStorageService().set('token', token);
          if (mounted) {
            await Provider.of<UserProvider>(context, listen: false).getUser();
            if (mounted) {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const BottomNavBar()),
                (route) => false,
              );
            }
          }
        } else {
          _showError(data['message']?.toString() ?? 'Giriş başarısız');
        }
      } else {
        _showError(response.message);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Giriş yapılırken hata oluştu: $e');
    }
  }

  Future<void> googleLogin() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final outcome = await Provider.of<UserProvider>(context, listen: false).googleLogin();

      setState(() {
        _isLoading = false;
      });

      if (!mounted) return;

      switch (outcome.result) {
        case GoogleLoginResult.success:
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const BottomNavBar()),
            (route) => false,
          );
          break;
        case GoogleLoginResult.needsRegister:
          final profile = outcome.profile!;
          final registerProvider = Provider.of<RegisterProvider>(context, listen: false);
          registerProvider.googleIdToken = profile.idToken;
          registerProvider.nameController.text = profile.name;
          registerProvider.emailController.text = profile.email;
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const NewRegisterScreen()),
          );
          break;
        case GoogleLoginResult.failed:
          _showError('Google ile giriş başarısız oldu');
          break;
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Google ile giriş yapılırken hata oluştu: $e');
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 36.0),
                      Center(
                        child: Image.asset(
                          'lib/assets/images/logo/logo.png',
                          height: 100.0,
                          width: 100.0,
                        ),
                      ),
                      const SizedBox(height: 10.0),
                      const Center(
                        child: Text(
                          'Sevgilim',
                          style: TextStyle(
                            fontSize: 28.0,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFE3C72),
                          ),
                        ),
                      ),
                      const SizedBox(height: 40.0),
                      MyTextField(
                        controller: emailController,
                        hintText: 'E-posta',
                        prefixIcon: Image.asset('lib/assets/images/new_email.png'),
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Lütfen e-posta adresinizi giriniz';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 15.0),
                      MyTextField(
                        controller: passwordController,
                        hintText: 'Şifre',
                        obscureText: true,
                        prefixIcon: Image.asset('lib/assets/images/new_password.png'),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Lütfen şifrenizi giriniz';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 30.0),
                      DefaultButton(
                        text: 'Giriş Yap',
                        onPressed: _login,
                      ),
                      const SizedBox(height: 20.0),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Hesabın yok mu? ',
                            style: TextStyle(color: Colors.grey),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const NewRegisterScreen()),
                              );
                            },
                            child: const Text(
                              'Kayıt ol',
                              style: TextStyle(
                                color: Color(0xFFFE3C72),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30.0),
                      Row(
                        children: const [
                          Expanded(child: Divider()),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10.0),
                            child: Text(
                              'veya',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                          Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 30.0),
                      DefaultButton2(
                        imagePath: 'lib/assets/images/google2.png',
                        onPressed: googleLogin,
                      ),
                      const SizedBox(height: 20.0),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
