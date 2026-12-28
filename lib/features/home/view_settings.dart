import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ViewSettingsController extends ChangeNotifier {
  static const _fontKey = 'interceptor_list_font';
  static const _zoomKey = 'interceptor_list_zoom';
  static const _showExtKey = 'interceptor_show_ext';
  static const _showSizeKey = 'interceptor_show_size';
  static const _showDateKey = 'interceptor_show_date';
  static const _showPathKey = 'interceptor_show_path';
  static const _normalizeNamesKey = 'interceptor_normalize_names';

  String _fontFamily = 'Segoe UI';
  double _zoom = 1.0;
  bool _showExtension = true;
  bool _showSize = true;
  bool _showDate = true;
  bool _showPath = false;
  bool _normalizeNames = false;

  String get fontFamily => _fontFamily;
  double get zoom => _zoom;
  double get rowHeight => 44 * _zoom;
  double get baseFontSize => 13 * _zoom;

  bool get showExtension => _showExtension;
  bool get showSize => _showSize;
  bool get showDate => _showDate;
  bool get showPath => _showPath;
  bool get normalizeNames => _normalizeNames;

  ViewSettingsController() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _fontFamily = prefs.getString(_fontKey) ?? 'Segoe UI';
    _zoom = prefs.getDouble(_zoomKey) ?? 1.0;
    _showExtension = prefs.getBool(_showExtKey) ?? true;
    _showSize = prefs.getBool(_showSizeKey) ?? true;
    _showDate = prefs.getBool(_showDateKey) ?? true;
    _showPath = prefs.getBool(_showPathKey) ?? false;
    _normalizeNames = prefs.getBool(_normalizeNamesKey) ?? false;
    notifyListeners();
  }

  Future<void> setFont(String family) async {
    if (_fontFamily == family) return;
    _fontFamily = family;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_fontKey, family);
  }

  Future<void> setZoom(double z) async {
    final clamped = z.clamp(0.7, 1.8);
    if ((_zoom - clamped).abs() < 0.001) return;
    _zoom = clamped;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_zoomKey, clamped);
  }

  Future<void> setShowExtension(bool v) async {
    if (_showExtension == v) return;
    _showExtension = v;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_showExtKey, v);
  }

  Future<void> setShowSize(bool v) async {
    if (_showSize == v) return;
    _showSize = v;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_showSizeKey, v);
  }

  Future<void> setShowDate(bool v) async {
    if (_showDate == v) return;
    _showDate = v;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_showDateKey, v);
  }

  Future<void> setShowPath(bool v) async {
    if (_showPath == v) return;
    _showPath = v;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_showPathKey, v);
  }

  Future<void> setNormalizeNames(bool v) async {
    if (_normalizeNames == v) return;
    _normalizeNames = v;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_normalizeNamesKey, v);
  }
}