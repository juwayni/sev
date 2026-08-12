import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/data_provider.dart';
import '../utils/cities.dart';
import 'bottom_dropdown.dart';

class FilterBottomSheet extends StatelessWidget {
  const FilterBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20.0),
          topRight: Radius.circular(20.0),
        ),
      ),
      padding: const EdgeInsets.all(20.0),
      child: Consumer<DataProvider>(
        builder: (context, dataProvider, child) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Filtre Ayarla',
                    style: TextStyle(
                      fontSize: 18.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      dataProvider.clearFilters();
                    },
                    child: const Text(
                      'Temizle',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 10.0),
              // İlgilendiklerim (Gender Selection)
              const Text(
                'İlgilendiklerim',
                style: TextStyle(
                  fontSize: 14.0,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 10.0),
              Row(
                children: [
                  Expanded(
                    child: _buildGenderButton(
                      context: context,
                      label: 'Erkek',
                      isSelected: dataProvider.gender == 1,
                      onTap: () => dataProvider.gender = 1,
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: _buildGenderButton(
                      context: context,
                      label: 'Kadın',
                      isSelected: dataProvider.gender == 0,
                      onTap: () => dataProvider.gender = 0,
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: _buildGenderButton(
                      context: context,
                      label: 'Herkes',
                      isSelected: dataProvider.gender == -1,
                      onTap: () => dataProvider.gender = -1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20.0),

              // Şehir (City Selection)
              const Text(
                'Şehir',
                style: TextStyle(
                  fontSize: 14.0,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 10.0),
              InkWell(
                onTap: () {
                  showCupertinoModalPopup(
                    context: context,
                    builder: (context) => BottomDropdown(
                      items: Cities.cities,
                      onChanged: (val) {
                        dataProvider.city = val;
                      },
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        dataProvider.city ?? 'Şehir seçiniz',
                        style: TextStyle(
                          color: dataProvider.city != null ? Colors.black : Colors.grey,
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20.0),

              // Uzaklık (Distance Selection)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Uzaklık ${dataProvider.isDistanceFiltered ? "(Devre Dışı)" : "(${dataProvider.distance.round()} km)"}',
                    style: const TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Switch(
                    value: !dataProvider.isDistanceFiltered,
                    activeColor: const Color(0xFFFE3C72),
                    onChanged: (val) {
                      dataProvider.isDistanceFiltered = !val;
                    },
                  ),
                ],
              ),
              if (!dataProvider.isDistanceFiltered) ...[
                Slider(
                  value: dataProvider.distance,
                  min: 1.0,
                  max: 100.0,
                  activeColor: const Color(0xFFFE3C72),
                  inactiveColor: Colors.grey.shade300,
                  onChanged: (val) {
                    dataProvider.distance = val;
                  },
                ),
              ],
              const SizedBox(height: 20.0),

              // Yaş (Age Selection)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Yaş ${dataProvider.isAgeFiltered ? "(Devre Dışı)" : "(${dataProvider.ageStart.round()} - ${dataProvider.ageEnd.round()} yaş)"}',
                    style: const TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Switch(
                    value: !dataProvider.isAgeFiltered,
                    activeColor: const Color(0xFFFE3C72),
                    onChanged: (val) {
                      dataProvider.isAgeFiltered = !val;
                    },
                  ),
                ],
              ),
              if (!dataProvider.isAgeFiltered) ...[
                RangeSlider(
                  values: RangeValues(dataProvider.ageStart, dataProvider.ageEnd),
                  min: 18.0,
                  max: 60.0,
                  activeColor: const Color(0xFFFE3C72),
                  inactiveColor: Colors.grey.shade300,
                  labels: RangeLabels(
                    dataProvider.ageStart.round().toString(),
                    dataProvider.ageEnd.round().toString(),
                  ),
                  onChanged: (val) {
                    dataProvider.ageStart = val.start;
                    dataProvider.ageEnd = val.end;
                  },
                ),
              ],
              const SizedBox(height: 30.0),

              // Filtrele / Kaydet Button
              ElevatedButton(
                onPressed: () {
                  dataProvider.getUsers();
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFE3C72),
                  padding: const EdgeInsets.symmetric(vertical: 14.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                ),
                child: const Text(
                  'Filtrele',
                  style: TextStyle(
                    fontSize: 16.0,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGenderButton({
    required BuildContext context,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10.0),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFE3C72) : Colors.white,
          border: Border.all(
            color: isSelected ? const Color(0xFFFE3C72) : Colors.grey.shade300,
          ),
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.black87,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
