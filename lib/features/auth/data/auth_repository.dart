import '../../../core/api/plain_dio.dart';
import '../../../core/storage/secure_storage.dart';

class AuthRepository {
  Future<void> login(String email, String password) async {
    print("LOGIN API CALLED");

    final response = await plainDio.post(
      '/auth/login',
      data: {
        'email': email.trim(),
        'password': password.trim(),
      },
    );

    print("LOGIN RESPONSE: ${response.data}");

    await SecureStorage.saveTokens(
      accessToken: response.data['accessToken'],
      refreshToken: response.data['refreshToken'],
    );
  }

  Future<void> register(String email, String password) async {
    await plainDio.post(
      '/auth/register',
      data: {
        'email': email.trim(),
        'password': password.trim(),
      },
    );
  }

  Future<void> logout() async {
    final refreshToken = await SecureStorage.getRefreshToken();

    if (refreshToken != null) {
      await plainDio.post(
        '/auth/logout',
        data: {'refreshToken': refreshToken},
      );
    }

    await SecureStorage.clear();
  }
}
