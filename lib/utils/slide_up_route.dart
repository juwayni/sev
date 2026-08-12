import 'package:flutter/cupertino.dart';

abstract class SlideUpRoute {
  static CupertinoPageRoute slideUpRoute(Widget page) {
    return CupertinoPageRoute(
      builder: (context) => page,
      fullscreenDialog: true,
    );
  }
}
