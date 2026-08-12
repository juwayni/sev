import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class MyLoadingWidget extends StatelessWidget {
  const MyLoadingWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Lottie.asset(
        'lib/assets/lottie/sevgilimloading.json',
        height: 100.0,
      ),
    );
  }
}
