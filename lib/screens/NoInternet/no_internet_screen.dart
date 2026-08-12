import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import '../../providers/user_provider.dart';
import '../../widgets/buttons/default_button.dart';

class NoInternetScreen extends StatefulWidget {
  const NoInternetScreen({super.key});

  @override
  State<NoInternetScreen> createState() => _NoInternetScreenState();
}

class _NoInternetScreenState extends State<NoInternetScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(),
              Lottie.asset(
                'lib/assets/lottie/no_internet.json',
                animate: false,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.wifi_off,
                  size: 100.0,
                  color: Color(0xFFFE3C72),
                ),
              ),
              const SizedBox(height: 30.0),
              Text(
                'Uyarı!',
                style: GoogleFonts.inter(
                  fontSize: 30.0,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 20.0),
              Text(
                'Uygulamaya devam edebilmek için bir internet bağlantısı gereklidir. Lütfen bağlantınızı kontrol ediniz.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                  fontSize: 14.0,
                ),
              ),
              const Spacer(),
              DefaultButton(
                text: 'Tekrar Dene',
                onPressed: () {
                  Provider.of<UserProvider>(context, listen: false).checkInternet();
                },
                gradient: true,
                textColor: Colors.white,
              ),
              const SizedBox(height: 100.0),
            ],
          ),
        ),
      ),
    );
  }
}
