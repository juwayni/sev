import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../screens/CreditScreen/credit_screen.dart';

class BuyCreditDialog extends StatelessWidget {
  final int neededCredit;

  const BuyCreditDialog({
    super.key,
    required this.neededCredit,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.0),
      ),
      elevation: 0.0,
      backgroundColor: Colors.transparent,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20.0),
        child: Container(
          color: Colors.white,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Image.asset(
                      'lib/assets/images/uzgun-surat.png',
                      height: 60.0,
                    ),
                    const SizedBox(height: 15.0),
                    const Text(
                      'Yetersiz Bakiye',
                      style: TextStyle(
                        fontSize: 20.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 10.0),
                    Text(
                      'Bu özelliği kullanabilmek için $neededCredit jeton eksik.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14.0,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 20.0),
                    GestureDetector(
                      onTap: () async {
                        await showCupertinoModalPopup(
                          context: context,
                          builder: (context) => const CreditScreen(),
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      },
                      child: Container(
                        height: 46.0,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10.0),
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFFF5A5F),
                              Color(0xFFFE3C72),
                            ],
                          ),
                        ),
                        child: const Center(
                          child: Text(
                            'Jeton Yükle',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16.0,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 5.0,
                right: 5.0,
                child: IconButton(
                  icon: Image.asset(
                    'lib/assets/images/close_bubble.png',
                    height: 24.0,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
