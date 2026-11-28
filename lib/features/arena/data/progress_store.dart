import 'package:shared_preferences/shared_preferences.dart';

class ProgressStore {
  static const _key = 'trueModeUnlocked';
  Future<bool> isUnlocked() async =>
      (await SharedPreferences.getInstance()).getBool(_key) ?? false;
  Future<void> unlock() async {
    await (await SharedPreferences.getInstance()).setBool(_key, true);
  }
}
