import 'package:flutter/foundation.dart';

class AppSection {
  static const int home = 0;
  static const int disks = 1;
  static const int settings = 2;
}

class NavigationController extends ChangeNotifier {
  int _index = AppSection.home;
  int get index => _index;

  bool _sidebarExpanded = true;
  bool get sidebarExpanded => _sidebarExpanded;

  void goTo(int i) {
    if (_index == i) return;
    _index = i;
    notifyListeners();
  }

  void toggleSidebar() {
    _sidebarExpanded = !_sidebarExpanded;
    notifyListeners();
  }
}