import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/account.dart';
import 'local_database.dart';

abstract class AuthRepository {
  Future<Account?> restore();
  Future<Account> signIn(String phone, String password);
  Future<Account> register(String name, String phone, String password);
  Future<void> signOut();
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._firestore, this._database);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final LocalDatabase _database;

  String _email(String phone) => '$phone@cargo.invalid';

  DocumentReference<Map<String, dynamic>> _profile(String uid) =>
      _firestore.collection('users').doc(uid);

  Future<Account?> _readAccount(String uid) async {
    final profile = await _profile(uid)
        .get(const GetOptions(source: Source.server));
    final data = profile.data();
    if (data == null) return null;
    final name = data['name'];
    final phone = data['phone'];
    final role = data['role'];
    if (name is! String ||
        phone is! String ||
        (role != 'user' && role != 'admin')) {
      throw const AuthFailure('Бүртгэлийн мэдээлэл буруу байна.');
    }
    final account = Account(
      id: uid,
      name: name,
      phone: phone,
      role: role == 'admin' ? AccountRole.admin : AccountRole.user,
    );
    await _database.saveAccount(account);
    return account;
  }

  @override
  Future<Account?> restore() async {
    final user = await _auth.authStateChanges().first;
    if (user == null) return null;
    final account = await _readAccount(user.uid);
    if (account == null) await signOut();
    return account;
  }

  @override
  Future<Account> signIn(String phone, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: _email(phone),
      password: password,
    );
    try {
      final account = await _readAccount(credential.user!.uid);
      if (account != null) return account;
      throw const AuthFailure(
        'Бүртгэл дутуу байна. Бүртгүүлэх хэсгээс гүйцээнэ үү.',
      );
    } catch (_) {
      await signOut();
      rethrow;
    }
  }

  @override
  Future<Account> register(String name, String phone, String password) async {
    UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: _email(phone),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      if (error.code != 'email-already-in-use') rethrow;
      // Auth бүртгэгдээд Firestore профайл бичигдээгүй үед дахин оролдоно.
      try {
        credential = await _auth.signInWithEmailAndPassword(
          email: _email(phone),
          password: password,
        );
      } on FirebaseAuthException catch (signInError) {
        if (const {
          'invalid-credential',
          'wrong-password',
          'user-not-found',
        }.contains(signInError.code)) {
          throw const AuthFailure('Энэ утасны дугаар бүртгэлтэй байна.');
        }
        rethrow;
      }
    }

    try {
      final uid = credential.user!.uid;
      final profile = _profile(uid);
      await _firestore.runTransaction((transaction) async {
        if ((await transaction.get(profile)).exists) {
          throw const AuthFailure('Энэ утасны дугаар бүртгэлтэй байна.');
        }
        transaction.set(profile, {
          'name': name,
          'phone': phone,
          'role': 'user',
        });
      });
      final account = await _readAccount(uid);
      if (account != null) return account;
      throw const AuthFailure('Бүртгэлийн мэдээллийг уншиж чадсангүй.');
    } catch (_) {
      await signOut();
      rethrow;
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
