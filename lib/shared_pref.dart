import 'package:shared_preferences/shared_preferences.dart';

class CachedHelper {
  static SharedPreferences? _sharedPreferences;

  static init() async {
    _sharedPreferences = await SharedPreferences.getInstance();
  }

  static Future<bool> setUserName(value) async {
    return await _sharedPreferences!.setString('user_name', value);
  }

  static String getUserName() {
    return _sharedPreferences!.getString('user_name') ?? '';
  }
}
