import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher_string.dart';
import '../../providers/register_provider.dart';
import '../../utils/image_picker.dart';
import '../../utils/cities.dart';
import '../../widgets/my_textfield.dart';
import '../../widgets/buttons/default_button.dart';
import '../../widgets/bottom_dropdown.dart';

class NewRegisterScreen extends StatefulWidget {
  const NewRegisterScreen({super.key});

  @override
  _NewRegisterScreenState createState() => _NewRegisterScreenState();
}

class _NewRegisterScreenState extends State<NewRegisterScreen> {
  bool _is18OrOlder = false;
  bool _isPrivacyPolicyAccepted = false;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<RegisterProvider>(
      create: (context) => RegisterProvider(),
      child: Consumer<RegisterProvider>(
        builder: (context, registerProvider, child) {
          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0.0,
              iconTheme: const IconThemeData(color: Colors.black),
              title: const Text(
                'Kayıt Ol',
                style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
              ),
            ),
            body: registerProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : SafeArea(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: Form(
                        key: registerProvider.formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 20.0),
                            // Profile Image Picker
                            Center(
                              child: GestureDetector(
                                onTap: () async {
                                  final file = await MyImagePicker.takeFromCamera(context);
                                  if (file != null) {
                                    registerProvider.profileImage = file;
                                  }
                                },
                                child: Stack(
                                  children: [
                                    CircleAvatar(
                                      radius: 60.0,
                                      backgroundColor: Colors.grey.shade200,
                                      backgroundImage: registerProvider.profileImage != null
                                          ? FileImage(registerProvider.profileImage!)
                                          : null,
                                      child: registerProvider.profileImage == null
                                          ? Image.asset(
                                              'lib/assets/images/person.png',
                                              height: 60.0,
                                              width: 60.0,
                                            )
                                          : null,
                                    ),
                                    Positioned(
                                      bottom: 0.0,
                                      right: 0.0,
                                      child: Image.asset(
                                        'lib/assets/images/camera.png',
                                        height: 36.0,
                                        width: 36.0,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 30.0),

                            // Name
                            MyTextField(
                              controller: registerProvider.nameController,
                              hintText: 'Ad Soyad',
                              prefixIcon: Image.asset('lib/assets/images/new_user.png'),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Ad Soyad boş bırakılamaz';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15.0),

                            // Email
                            MyTextField(
                              controller: registerProvider.emailController,
                              hintText: 'E-posta',
                              prefixIcon: Image.asset('lib/assets/images/new_email.png'),
                              keyboardType: TextInputType.emailAddress,
                              readOnly: registerProvider.googleIdToken != null,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Lütfen bir e-posta adresi giriniz';
                                }
                                final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                                if (!emailRegex.hasMatch(value.trim())) {
                                  return 'Lütfen geçerli bir e-posta adresi giriniz';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15.0),

                            // Password — not needed for Google signups,
                            // since the account is authenticated via the
                            // verified Google ID token instead.
                            if (registerProvider.googleIdToken == null) ...[
                              MyTextField(
                                controller: registerProvider.passwordController,
                                hintText: 'Parola',
                                obscureText: true,
                                prefixIcon: Image.asset('lib/assets/images/new_password.png'),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Lütfen bir şifre giriniz';
                                  }
                                  if (value.trim().length < 6) {
                                    return 'Şifreniz en az 6 karakter olmalıdır';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 15.0),
                            ],

                            // Gender Selector
                            InkWell(
                              onTap: () {
                                _showGenderDialog(context, registerProvider);
                              },
                              child: IgnorePointer(
                                child: MyTextField(
                                  controller: TextEditingController(
                                    text: registerProvider.gender == 0
                                        ? 'Kadın'
                                        : registerProvider.gender == 1
                                            ? 'Erkek'
                                            : 'Diğer',
                                  ),
                                  hintText: 'Cinsiyet',
                                  prefixIcon: Image.asset('lib/assets/images/new_gender.png'),
                                ),
                              ),
                            ),
                            const SizedBox(height: 15.0),

                            // Birth Date
                            InkWell(
                              onTap: () {
                                _showDatePicker(context, registerProvider);
                              },
                              child: IgnorePointer(
                                child: MyTextField(
                                  controller: TextEditingController(
                                    text: registerProvider.birthDate != null
                                        ? DateFormat('dd.MM.yyyy').format(registerProvider.birthDate!)
                                        : '',
                                  ),
                                  hintText: 'Doğum tarihi seçiniz',
                                  prefixIcon: Image.asset('lib/assets/images/new_birthdate.png'),
                                ),
                              ),
                            ),
                            const SizedBox(height: 15.0),

                            // City Selector
                            InkWell(
                              onTap: () {
                                showCupertinoModalPopup(
                                  context: context,
                                  builder: (context) => BottomDropdown(
                                    items: Cities.cities,
                                    onChanged: (val) {
                                      registerProvider.cityController.text = val;
                                      setState(() {});
                                    },
                                  ),
                                );
                              },
                              child: IgnorePointer(
                                child: MyTextField(
                                  controller: registerProvider.cityController,
                                  hintText: 'Şehir seçiniz...',
                                  prefixIcon: Image.asset('lib/assets/images/new_location.png'),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20.0),

                            // 18+ Checkbox
                            CheckboxListTile(
                              value: _is18OrOlder,
                              activeColor: const Color(0xFFFE3C72),
                              controlAffinity: ListTileControlAffinity.leading,
                              title: const Text(
                                '18 yaşından büyük olduğumu beyan ediyorum..',
                                style: TextStyle(fontSize: 14.0),
                              ),
                              onChanged: (val) {
                                setState(() {
                                  _is18OrOlder = val ?? false;
                                });
                              },
                            ),

                            // Privacy Policy Checkbox
                            CheckboxListTile(
                              value: _isPrivacyPolicyAccepted,
                              activeColor: const Color(0xFFFE3C72),
                              controlAffinity: ListTileControlAffinity.leading,
                              title: GestureDetector(
                                onTap: () async {
                                  const url = 'https://www.freeprivacypolicy.com/live/5952354f-b5c9-4255-9d2b-eab4254e0798';
                                  await launchUrlString(url, mode: LaunchMode.externalApplication);
                                },
                                child: const Text(
                                  'Gizlilik sözleşmesini okudum ve kabul ediyorum.',
                                  style: TextStyle(
                                    fontSize: 14.0,
                                    decoration: TextDecoration.underline,
                                    color: Color(0xFFFE3C72),
                                  ),
                                ),
                              ),
                              onChanged: (val) {
                                setState(() {
                                  _isPrivacyPolicyAccepted = val ?? false;
                                });
                              },
                            ),
                            const SizedBox(height: 30.0),

                            // Register Button
                            DefaultButton(
                              text: 'Kayıt Ol',
                              onPressed: (_is18OrOlder && _isPrivacyPolicyAccepted)
                                  ? () => registerProvider.quickRegister(
                                        google: registerProvider.googleIdToken != null,
                                      )
                                  : null,
                            ),
                            const SizedBox(height: 30.0),
                          ],
                        ),
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }

  void _showGenderDialog(BuildContext context, RegisterProvider registerProvider) {
    showDialog(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('Cinsiyet Seçin'),
          children: [
            SimpleDialogOption(
              onPressed: () {
                registerProvider.gender = 0; // Female
                Navigator.pop(context);
              },
              child: const Text('Kadın'),
            ),
            SimpleDialogOption(
              onPressed: () {
                registerProvider.gender = 1; // Male
                Navigator.pop(context);
              },
              child: const Text('Erkek'),
            ),
          ],
        );
      },
    );
  }

  void _showDatePicker(BuildContext context, RegisterProvider registerProvider) {
    showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFFE3C72),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    ).then((date) {
      if (date != null) {
        registerProvider.birthDate = date;
      }
    });
  }
}
