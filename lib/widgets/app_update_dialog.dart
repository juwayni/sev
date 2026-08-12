import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher_string.dart';
import '../services/app_update_service.dart';

class AppUpdateDialog extends StatelessWidget {
  final UpdateStatus status;
  final String storeUrl;

  const AppUpdateDialog({
    super.key,
    required this.status,
    required this.storeUrl,
  });

  void _onUpdatePressed(BuildContext context) async {
    try {
      if (status == UpdateStatus.softUpdate) {
        Navigator.pop(context);
      }
      await launchUrlString(storeUrl, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('[AppUpdateDialog] URL açma hatası: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isForceUpdate = status == UpdateStatus.forceUpdate;

    final dialogContent = Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.0),
      ),
      elevation: 0.0,
      backgroundColor: Colors.transparent,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.0),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'lib/assets/images/update_icon.svg',
                  height: 100.0,
                ),
                const SizedBox(height: 20.0),
                const Text(
                  'Yeni Sürüm Mevcut!',
                  style: TextStyle(
                    fontSize: 20.0,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10.0),
                Text(
                  isForceUpdate
                      ? 'Lütfen devam etmek için uygulamanızı en son sürüme güncelleyin.'
                      : 'Uygulamanızın en son sürümü mevcut. Şimdi güncellemek ister misiniz?',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14.0,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 20.0),
                GestureDetector(
                  onTap: () => _onUpdatePressed(context),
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
                        'GÜNCELLE',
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
          if (!isForceUpdate)
            Positioned(
              top: 10.0,
              right: 10.0,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Image.asset(
                  'lib/assets/images/close_bubble.png',
                  height: 30.0,
                ),
              ),
            ),
        ],
      ),
    );

    return PopScope(
      canPop: !isForceUpdate,
      child: dialogContent,
    );
  }
}
