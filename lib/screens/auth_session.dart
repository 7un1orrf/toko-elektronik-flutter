class AuthSession {
  static String? token;
  static String? name;
  static String? email;
  static final Map<String, String> _phonesByEmail = {};

  static void savePhone(String? userEmail, String? phone) {
    if (userEmail != null &&
        userEmail.trim().isNotEmpty &&
        phone != null &&
        phone.trim().isNotEmpty) {
      _phonesByEmail[userEmail.trim().toLowerCase()] = phone.trim();
    }
  }

  static String? getPhone(String? userEmail) {
    if (userEmail == null) return null;
    return _phonesByEmail[userEmail.trim().toLowerCase()];
  }

  static void clear() {
    token = null;
    name = null;
    email = null;
  }
}