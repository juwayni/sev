import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/user_provider.dart';
import '../../../services/image_service.dart';
import '../../../utils/gifts.dart';

/// Bottom sheet for picking a gift to send in a chat. Calls back with
/// (giftId, price) once the user confirms — [ChatDetail] then spends the
/// credits and sends it via [ChatDetailProvider.sendGift].
class GiftPicker extends StatelessWidget {
  final void Function(String giftId, int price) onGiftSelected;

  const GiftPicker({super.key, required this.onGiftSelected});

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final int credit = userProvider.user?.credit ?? 0;
    final gifts = Gifts.giftData;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20.0),
          topRight: Radius.circular(20.0),
        ),
      ),
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Hediye Gönder',
                style: TextStyle(fontSize: 18.0, fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  const Icon(Icons.monetization_on, color: Color(0xFFFA976D), size: 18.0),
                  const SizedBox(width: 4.0),
                  Text('$credit', style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16.0),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12.0,
            crossAxisSpacing: 12.0,
            children: gifts.entries.map((entry) {
              final giftId = entry.key;
              final data = entry.value;
              final int price = data['price'] as int;
              final bool canAfford = credit >= price;

              return GestureDetector(
                onTap: canAfford ? () => onGiftSelected(giftId, price) : null,
                child: Opacity(
                  opacity: canAfford ? 1.0 : 0.4,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(14.0),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          ImageService.gift(data['image'] as String),
                          width: 40.0,
                          height: 40.0,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.card_giftcard, size: 32.0, color: Color(0xFFFE3C72)),
                        ),
                        const SizedBox(height: 6.0),
                        Text(
                          data['name'] as String,
                          style: const TextStyle(fontSize: 12.0, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          '$price',
                          style: TextStyle(
                            fontSize: 11.0,
                            color: canAfford ? const Color(0xFFFA976D) : Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10.0),
        ],
      ),
    );
  }
}
