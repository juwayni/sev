import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';
import 'package:sevgilim_app/main.dart'; // import original navigatorKey if needed, but we can access via global state or context

abstract class MySnackbar {
  static void show(String? message, {String? title}) {
    final String actualMessage = (message != null && message.trim().isNotEmpty)
        ? message.trim()
        : 'Bilgi mesajı bulunamadı';

    final Flushbar flushbar = Flushbar(
      title: title,
      message: actualMessage,
      backgroundColor: Colors.black.withOpacity(0.95), // or Color(0xFF...) mapped exactly
      borderRadius: BorderRadius.circular(20),
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(8),
      duration: const Duration(seconds: 3),
    );

    final NavigatorState? state = navigatorKey.currentState;
    if (state != null) {
      flushbar.show(state.context);
    }
  }

  static void showMessage(String? message, String? title, String? imageUrl, dynamic onTap) {
    final String actualMessage = (message != null && message.trim().isNotEmpty)
        ? message.trim()
        : 'Yeni mesajınız var';

    late Flushbar flushbar;

    final Widget iconWidget = (imageUrl != null && imageUrl.isNotEmpty)
        ? ClipOval(
            clipBehavior: Clip.antiAlias,
            child: Image.network(
              imageUrl,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(Icons.person);
              },
            ),
          )
        : const Icon(Icons.person);

    final Widget leadingWidget = CircleAvatar(
      backgroundColor: Color.lerp(Colors.black, Colors.white, 0.2),
      radius: 20,
      child: iconWidget,
    );

    flushbar = Flushbar(
      title: title,
      message: actualMessage,
      icon: leadingWidget,
      backgroundColor: Colors.black, // actually with lerped color or default
      borderRadius: BorderRadius.circular(10),
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(8),
      duration: const Duration(seconds: 5),
      dismissDirection: FlushbarDismissDirection.HORIZONTAL,
      mainButton: TextButton(
        onPressed: () {
          flushbar.dismiss();
          onTap?.call();
        },
        child: const Text('Cevapla', style: TextStyle(color: Colors.white)),
      ),
    );

    final NavigatorState? state = navigatorKey.currentState;
    if (state != null) {
      flushbar.show(state.context);
    }
  }
}
