import 'package:flutter/widgets.dart';

import 'care_controller.dart';

class CareScope extends InheritedNotifier<CareController> {
  const CareScope({
    super.key,
    required CareController controller,
    required super.child,
  }) : super(notifier: controller);
  static CareController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CareScope>()!.notifier!;
}
