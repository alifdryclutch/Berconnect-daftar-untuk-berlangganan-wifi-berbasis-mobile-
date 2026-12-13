import '../../core/api/api_client.dart';
import '../models/models.dart';
import 'fragments.dart';

class AuthHasil {
  AuthHasil(this.token, this.user);

  final String token;
  final UserModel user;
}

class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  AuthHasil _hasil(Map<String, dynamic> d) =>
      AuthHasil(d['token'], UserModel.fromJson(d['user']));

  Future<AuthHasil> login(String email, String password) async {
    final d = await _api.query(
      '''
      mutation(\$e: String!, \$p: String!) { login(email: \$e, password: \$p) { token user { $userF } } }
    ''',
      {'e': email, 'p': password},
    );
    return _hasil(d['login']);
  }

  Future<AuthHasil> register(Map<String, dynamic> input) async {
    final d = await _api.query(
      '''
      mutation(\$i: RegisterInput!) { register(input: \$i) { token user { $userF } } }
    ''',
      {'i': input},
    );
    return _hasil(d['register']);
  }

  Future<UserModel> me() async {
    final d = await _api.query('{ me { $userF } }');
    return UserModel.fromJson(d['me']);
  }

  Future<UserModel> updateProfil(Map<String, dynamic> input) async {
    final d = await _api.query(
      '''
      mutation(\$i: UpdateProfilInput!) { updateProfil(input: \$i) { $userF } }
    ''',
      {'i': input},
    );
    return UserModel.fromJson(d['updateProfil']);
  }

  /// Mengembalikan token baru (sesi lain otomatis keluar).
  Future<String> ubahPassword(
    String lama,
    String baru,
    String konfirmasi,
  ) async {
    final d = await _api.query(
      '''
      mutation(\$l: String!, \$b: String!, \$k: String!) {
        ubahPassword(passwordLama: \$l, passwordBaru: \$b, konfirmasiPassword: \$k) { token }
      }
    ''',
      {'l': lama, 'b': baru, 'k': konfirmasi},
    );
    return d['ubahPassword']['token'];
  }

  Future<void> mintaResetPassword(String email) => _api.query(
    r'mutation($e: String!) { mintaResetPassword(email: $e) }',
    {'e': email},
  );

  Future<void> resetPassword(String token, String baru, String konfirmasi) =>
      _api.query(
        r'''
        mutation($t: String!, $b: String!, $k: String!) {
          resetPassword(token: $t, passwordBaru: $b, konfirmasiPassword: $k)
        }
      ''',
        {'t': token, 'b': baru, 'k': konfirmasi},
      );

  /// Kirim kode OTP 6 digit ke email (lupa password).
  Future<void> mintaOtpReset(String email) => _api.query(
    r'mutation($e: String!) { mintaOtpReset(email: $e) }',
    {'e': email},
  );

  Future<void> resetPasswordOtp(
    String email,
    String kode,
    String baru,
    String konfirmasi,
  ) => _api.query(
    r'''
        mutation($e: String!, $k: String!, $b: String!, $c: String!) {
          resetPasswordOtp(email: $e, kode: $k, passwordBaru: $b, konfirmasiPassword: $c)
        }
      ''',
    {'e': email, 'k': kode, 'b': baru, 'c': konfirmasi},
  );
}
