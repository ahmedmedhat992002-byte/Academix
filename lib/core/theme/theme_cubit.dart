import 'package:flutter_bloc/flutter_bloc.dart';
import '../logging/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeCubit extends Cubit<bool> {
  static const String _kDarkModeKey = 'pref_dark_mode';

  ThemeCubit() : super(false) {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool(_kDarkModeKey) ?? false;
      emit(isDark);
    } catch (error, stack) {
      AppLogger.warning('theme.load', error, stack);
    }
  }

  Future<void> toggleTheme() async {
    final next = !state;
    emit(next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kDarkModeKey, next);
    } catch (error, stack) {
      AppLogger.error('theme.save', error, stack);
    }
  }

  Future<void> setDarkMode(bool isDark) async {
    emit(isDark);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kDarkModeKey, isDark);
    } catch (error, stack) {
      AppLogger.error('theme.save', error, stack);
    }
  }
}

