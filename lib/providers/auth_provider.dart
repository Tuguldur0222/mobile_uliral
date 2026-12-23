import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';
import '../models/account.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthRepository _repository;
  Account? account;
  bool restoring = true;
  bool busy = false;
  String? error;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> restore() async {
    if (busy) return;
    restoring = true;
    await _run(() async {
      account = await _repository.restore();
      restoring = false;
    });
  }

  Future<void> signIn(String phone, String password) => _run(() async {
    account = await _repository.signIn(phone.trim(), password);
  });

  Future<void> register(String name, String phone, String password) => _run(
    () async {
      account = await _repository.register(name.trim(), phone.trim(), password);
    },
  );

  Future<void> signOut() => _run(() async {
    await _repository.signOut();
    account = null;
    restoring = false;
  });

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
    } on AuthFailure catch (exception) {
      error = exception.message;
    } on FirebaseAuthException catch (exception) {
      error = switch (exception.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Утас эсвэл нууц үг буруу байна.',
        'email-already-in-use' => 'Энэ утасны дугаар бүртгэлтэй байна.',
        'weak-password' => 'Нууц үгийн шаардлагыг шалгана уу.',
        'too-many-requests' => 'Түр хүлээгээд дахин оролдоно уу.',
        'network-request-failed' => 'Интернэт холболтоо шалгана уу.',
        _ => 'Нэвтрэх үйлдэл амжилтгүй боллоо.',
      };
    } catch (_) {
      error = 'Холболт болон тохиргоогоо шалгаад дахин оролдоно уу.';
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }
}
