import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../../providers/purchases_provider.dart';
import '../../widgets/blurred_progress_indicator.dart';
import '../../widgets/pulse_loading.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  StoreProduct? _selectedProduct;

  final List<String> _premiumFeatures = [
    'Görüntülü ve sesli arama özelliklerini kullan',
    'Seni beğenen ve profilini ziyaret eden üyeleri gör',
    'Diğer üyelerin profillerindeki özel iletişim adreslerini görüntüle',
    'Detaylı filtreleme araçlarını kullan',
    'Keşfet sayfasında en üstte görün',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final purchasesProvider = Provider.of<PurchasesProvider>(context, listen: false);
      await purchasesProvider.getData();
      _selectDefaultProduct(purchasesProvider);
    });
  }

  void _selectDefaultProduct(PurchasesProvider provider) {
    if (provider.premiumProducts.isNotEmpty) {
      final monthly = provider.premiumProducts.firstWhere(
        (p) => p.identifier.contains('vip30') || p.identifier.contains('30'),
        orElse: () => provider.premiumProducts.first,
      );
      setState(() {
        _selectedProduct = monthly;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final purchasesProvider = Provider.of<PurchasesProvider>(context);
    final premiumProducts = purchasesProvider.premiumProducts;

    if (_selectedProduct == null && premiumProducts.isNotEmpty) {
      _selectDefaultProduct(purchasesProvider);
    }

    return BlurredProgressIndicator(
      isLoading: purchasesProvider.isLoading,
      text: 'Satın Alma İşlemi Yapılıyor...',
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20.0),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Premium Üyelik',
            style: GoogleFonts.inter(
              color: Colors.black,
              fontSize: 20.0,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  children: [
                    const SizedBox(height: 10.0),
                    // Subtitle
                    Text(
                      'Birçok ek özelliği erişime aç, eğlenceyi katla!',
                      style: GoogleFonts.inter(
                        fontSize: 14.0,
                        color: Colors.grey,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20.0),
                    Divider(height: 1.0, thickness: 1.0, color: Colors.grey.shade100),
                    const SizedBox(height: 20.0),

                    // Bulleted Premium Features list
                    ..._premiumFeatures.map((feature) => _buildFeatureRow(feature)),

                    const SizedBox(height: 20.0),
                    Divider(height: 1.0, thickness: 1.0, color: Colors.grey.shade100),
                    const SizedBox(height: 20.0),

                    // Premium Products Package Selector
                    if (premiumProducts.isEmpty)
                      const Center(child: PulseLoading(size: 40.0))
                    else
                      ...premiumProducts.map((product) => _buildProductCard(product)),

                    const SizedBox(height: 20.0),

                    // Disclaimer text
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10.0),
                      child: Text(
                        'Aboneliğiniz siz iptal etmediğiniz sürece seçtiğiniz periyotlarda otomatik olarak yenilenir. Google Play üzerinden aboneliğinizi iptal edebilirsiniz.',
                        style: GoogleFonts.inter(
                          fontSize: 11.0,
                          color: Colors.grey,
                          height: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 20.0),
                  ],
                ),
              ),

              // Bottom floating Action Buy Button
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: GestureDetector(
                  onTap: () {
                    if (_selectedProduct != null) {
                      purchasesProvider.purchasePremium(_selectedProduct!);
                    }
                  },
                  child: Container(
                    height: 55.0,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15.0),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFFF5A5F),
                          Color(0xFFFE3C72),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFE3C72).withOpacity(0.3),
                          blurRadius: 8.0,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        'Satın Al',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 16.0,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureRow(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(
            'lib/assets/images/check.png',
            height: 18.0,
            width: 18.0,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 18.0,
            ),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 14.0,
                color: Colors.black87,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(StoreProduct product) {
    final bool isSelected = _selectedProduct?.identifier == product.identifier;

    // Package readable names mapping
    String packageTitle = 'Premium Üyelik';
    if (product.identifier.contains('7')) {
      packageTitle = '1 Haftalık Premium Üyelik';
    } else if (product.identifier.contains('30')) {
      packageTitle = '1 Aylık Premium Üyelik';
    } else if (product.identifier.contains('90')) {
      packageTitle = '3 Aylık Premium Üyelik';
    }

    final bool isMostPopular = product.identifier.contains('30');

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                _selectedProduct = product;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15.0),
                border: Border.all(
                  color: isSelected ? const Color(0xFFFE3C72) : Colors.grey.shade200,
                  width: isSelected ? 2.0 : 1.0,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: const Color(0xFFFE3C72).withOpacity(0.08),
                          blurRadius: 8.0,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          packageTitle,
                          style: GoogleFonts.inter(
                            fontSize: 15.0,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          product.description,
                          style: GoogleFonts.inter(
                            fontSize: 12.0,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  Text(
                    product.priceString,
                    style: GoogleFonts.inter(
                      fontSize: 16.0,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? const Color(0xFFFE3C72) : Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isMostPopular)
            Positioned(
              top: -12.0,
              right: 16.0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFFF5A5F),
                      Color(0xFFFE3C72),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Text(
                  'En Popüler',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 10.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
