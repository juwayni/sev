import 'package:flutter/material.dart';

class MyListTile extends StatelessWidget {
  final Widget? leading;
  final Widget title;
  final VoidCallback? onTap;

  const MyListTile({
    super.key,
    this.leading,
    required this.title,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final List<Widget> rowChildren = [];
    if (leading != null) {
      rowChildren.add(leading!);
    }
    rowChildren.add(
      Expanded(
        child: Align(
          alignment: Alignment.centerLeft,
          child: title,
        ),
      ),
    );

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15.0),
          shape: BoxShape.rectangle,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.max,
          children: rowChildren,
        ),
      ),
    );
  }
}
