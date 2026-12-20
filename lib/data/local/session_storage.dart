import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionStorage {
  static const String _keyActiveUserId = 'kaudal_active_user_id';
  static const String _keyHideBalance = 'kaudal_hide_balance';
  static const String _keyDisplayCurrency = 'kaudal_display_currency';
  static const String _keyThemeMode = 'kaudal_theme_mode';

  Future<String?> getActiveUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_keyActiveUserId);
    if (id == null || id.trim().isEmpty) return null;
    return id;
  }

  Future<void> saveActiveUserId(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyActiveUserId, userId);
  }

  Future<void> clearActiveUserId() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyActiveUserId);
  }

  Future<bool> getHideBalance() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHideBalance) ?? false;
  }

  Future<void> setHideBalance(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHideBalance, value);
  }

  Future<String> getDisplayCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyDisplayCurrency) ?? 'USD';
  }

  Future<void> setDisplayCurrency(String currency) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDisplayCurrency, currency.toUpperCase());
  }

  Future<ThemeMode> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyThemeMode);
    return switch (raw) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeMode, mode.name);
  }
}
