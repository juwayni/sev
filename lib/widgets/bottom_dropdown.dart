import 'package:flutter/material.dart';
import 'my_textfield.dart';
import 'my_list_tile.dart';

class BottomDropdown extends StatefulWidget {
  final List<String> items;
  final ValueChanged<String> onChanged;

  const BottomDropdown({
    super.key,
    required this.items,
    required this.onChanged,
  });

  @override
  _BottomDropdownState createState() => _BottomDropdownState();
}

class _BottomDropdownState extends State<BottomDropdown> {
  String searchText = '';

  @override
  Widget build(BuildContext context) {
    final filteredItems = widget.items
        .where((item) => item.toLowerCase().contains(searchText.toLowerCase()))
        .toList();

    final screenHeight = MediaQuery.of(context).size.height;

    return Material(
      type: MaterialType.canvas,
      color: Colors.white,
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(20.0),
        topRight: Radius.circular(20.0),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: true,
        bottom: false,
        child: Container(
          height: screenHeight * 0.75,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: MyTextField(
                      hintText: 'Ara',
                      obscureText: false,
                      onChanged: (val) {
                        setState(() {
                          searchText = val;
                        });
                      },
                      margin: EdgeInsets.zero,
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20.0),
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: filteredItems.length,
                  separatorBuilder: (context, index) => const Divider(height: 10.0),
                  itemBuilder: (context, index) {
                    final item = filteredItems[index];
                    return MyListTile(
                      title: Text(item),
                      onTap: () {
                        Navigator.pop(context);
                        widget.onChanged(item);
                      },
                    );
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
