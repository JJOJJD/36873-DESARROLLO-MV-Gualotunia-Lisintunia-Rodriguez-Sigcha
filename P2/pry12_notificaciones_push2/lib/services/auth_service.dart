import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import 'cart_service.dart';

class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const String _sessionKey = 'auth_user_v1';

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _db.collection('users');

  AppUser? _currentUser;
  bool _loaded = false;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _currentUser = AppUser.fromJson(decoded);
        await CartService.instance.setAdminMode(_currentUser!.isAdmin);
      } catch (_) {
        _currentUser = null;
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final query = await _usersRef
        .where('email', isEqualTo: cleanEmail)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      throw Exception('No existe una cuenta registrada con ese correo.');
    }

    final doc = query.docs.first;
    final data = doc.data();
    final storedHash = (data['passwordHash'] ?? '').toString();
    final inputHash = _hashPassword(password, cleanEmail);

    if (storedHash != inputHash) {
      throw Exception('Contraseña incorrecta.');
    }

    final user = AppUser.fromFirestore(doc);
    await _setSession(user);
    return user;
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final existing = await _usersRef
        .where('email', isEqualTo: cleanEmail)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      throw Exception('Ya existe una cuenta con ese correo.');
    }

    final now = DateTime.now();
    final docRef = _usersRef.doc();
    final passwordHash = _hashPassword(password, cleanEmail);

    await docRef.set({
      'name': name.trim(),
      'email': cleanEmail,
      'role': role,
      'passwordHash': passwordHash,
      'createdAt': Timestamp.fromDate(now),
    });

    final user = AppUser(
      id: docRef.id,
      name: name.trim(),
      email: cleanEmail,
      role: role,
      createdAt: now,
    );
    await _setSession(user);
    return user;
  }

  Future<void> logout() async {
    _currentUser = null;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  Future<void> _setSession(AppUser user) async {
    _currentUser = user;
    await CartService.instance.setAdminMode(user.isAdmin);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(user.toJson()));
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt::$password::techcell_v1');
    int h1 = 0x811c9dc5;
    int h2 = 0x9e3779b9;
    for (final b in bytes) {
      h1 = (h1 ^ b).toUnsigned(32);
      h1 = _mul32(h1, 0x01000193);
      h2 = (((h2 << 5).toUnsigned(32)) + h2 + b).toUnsigned(32);
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
  }

  /// 32-bit multiplication safe on both 64-bit Dart VM (Android) and 53-bit JS (Web).
  int _mul32(int a, int b) {
    final aLo = a & 0xFFFF;
    final aHi = (a >> 16) & 0xFFFF;
    final bLo = b & 0xFFFF;
    final bHi = (b >> 16) & 0xFFFF;
    final lo = aLo * bLo;
    final mid = ((aHi * bLo) + (aLo * bHi)) & 0xFFFF;
    return (lo + ((mid << 16).toUnsigned(32))).toUnsigned(32);
  }
}
