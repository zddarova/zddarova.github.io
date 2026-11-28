import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final progressStoreProvider = Provider((ref) => ProgressStore());

class ProgressStore {
  Future<bool> read(String key) async =>
      (await SharedPreferences.getInstance()).getBool(key) ?? false;

  Future<void> write(String key, bool value) async {
    await (await SharedPreferences.getInstance()).setBool(key, value);
  }
}
