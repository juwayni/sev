import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';
import '../../services/dio_service.dart';
import '../../widgets/my_textfield.dart';
import '../../widgets/buttons/default_button.dart';
import '../../utils/snackbar.dart';

class AboutMeScreen extends StatefulWidget {
  const AboutMeScreen({super.key});

  @override
  _AboutMeScreenState createState() => _AboutMeScreenState();
}

class _AboutMeScreenState extends State<AboutMeScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _aboutController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    _aboutController = TextEditingController(text: userProvider.user?.about ?? '');
  }

  @override
  void dispose() {
    _aboutController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await DioService().request(
        'user/update',
        method: Method.POST,
        data: {
          'about': _aboutController.text.trim(),
        },
      );

      setState(() {
        _isLoading = false;
      });

      if (response.isSuccessful) {
        MySnackbar.show('Başarıyla güncellendi!', title: 'Başarılı');
        if (mounted) {
          await Provider.of<UserProvider>(context, listen: false).getUser();
          if (mounted) {
            Navigator.pop(context);
          }
        }
      } else {
        MySnackbar.show(response.message, title: 'Hata');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      MySnackbar.show('Güncelleme sırasında hata oluştu: $e', title: 'Hata');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text(
          'Kendinizi tanıtınız',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Birkaç cümle ile kendinizi nasıl en iyi tanıtabilirseniz, o şekilde kendinizi tanıtmanızı bekliyoruz sizden :)',
                        style: TextStyle(
                          fontSize: 16.0,
                          color: Colors.grey,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 30.0),
                      MyTextField(
                        controller: _aboutController,
                        hintText: 'Kendinizi tanıtınız...',
                        maxLines: 6,
                        maxLength: 500,
                        margin: EdgeInsets.zero,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Lütfen kendinizi tanıtınız';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 40.0),
                      DefaultButton(
                        text: 'Kaydet',
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
