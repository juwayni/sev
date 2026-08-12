import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/purchases_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/blurred_progress_indicator.dart';
import '../../widgets/pulse_loading.dart';

class CreditScreen extends StatefulWidget {
  const CreditScreen({super.key});

  @override
  State<CreditScreen> createState() => _CreditScreenState();
}

class _CreditScreenState extends State<CreditScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PurchasesProvider>(context, listen: false).getData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final purchasesProvider = Provider.of<PurchasesProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    final currentUser = userProvider.user;

    final coinProducts = purchasesProvider.coinProducts;

    return BlurredProgressIndicator(
      isLoading: purchasesProvider.isLoading,
      text: 'Satın Alma İşlemi Yapılıyor...',
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(
            'Cüzdanım',
            style: GoogleFonts.inter(
              color: Colors.black,
              fontSize: 18.0,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
          backgroundColor: Colors.white,
          elevation: 0.0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20.0),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              children: [
                // Top wallet card with coin icon and total balance
                Container(
                  height: 116.0,
                  width: double.infinity,
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(color: Colors.grey.shade200, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 5.0,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          'lib/assets/images/coin.png',
                          height: 48.0,
                          errorBuilder: (context, error, stackTrace) => const Icon(
                            Icons.monetization_on,
                            color: Colors.amber,
                            size: 48.0,
                          ),
                        ),
                        const SizedBox(height: 10.0),
                        Text(
                          '${currentUser?.credit ?? 0} jetona sahipsiniz.',
                          style: GoogleFonts.inter(
                            color: Colors.black87,
                            fontSize: 14.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20.0),

                // Separated list of coin products
                Expanded(
                  child: coinProducts.isEmpty
                      ? const Center(
                          child: PulseLoading(size: 50.0),
                        )
                      : ListView.separated(
                          itemCount: coinProducts.length,
                          separatorBuilder: (context, index) => Divider(
                            height: 1.0,
                            thickness: 1.0,
                            color: Colors.grey.shade100,
                          ),
                          itemBuilder: (context, index) {
                            final product = coinProducts[index];
                            final cleanTitle = product.title.split('(').first.trim();

                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(vertical: 8.0),
                              leading: Image.asset(
                                'lib/assets/images/coin.png',
                                height: 32.0,
                                errorBuilder: (context, error, stackTrace) => const Icon(
                                  Icons.monetization_on,
                                  color: Colors.amber,
                                  size: 32.0,
                                ),
                              ),
                              title: Text(
                                cleanTitle,
                                style: GoogleFonts.inter(
                                  fontSize: 15.0,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              subtitle: Text(
                                product.description,
                                style: GoogleFonts.inter(
                                  fontSize: 12.0,
                                  color: Colors.grey,
                                ),
                              ),
                              trailing: GestureDetector(
                                onTap: () => purchasesProvider.purchaseCoin(product),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0,
                                    vertical: 8.0,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20.0),
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFFF5A5F),
                                        Color(0xFFFE3C72),
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFFE3C72).withOpacity(0.2),
                                        blurRadius: 5.0,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    product.priceString,
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: 14.0,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 10.0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
