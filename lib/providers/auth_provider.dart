import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';
import 'package:crypto/crypto.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class UserModel {
  final String id;
  final String email;
  final String name;
  final String? avatarUrl;
  final String? token;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    this.avatarUrl,
    this.token,
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      avatarUrl: map['avatarUrl'],
      token: map['token'],
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'avatarUrl': avatarUrl,
      'token': token,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? avatarUrl,
    String? token,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      token: token ?? this.token,
      createdAt: createdAt,
    );
  }
}

class AuthProvider extends ChangeNotifier {
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  AuthStatus _status = AuthStatus.unknown;
  UserModel? _currentUser;
  String? _errorMessage;
  bool _isLoading = false;
  bool _biometricEnabled = false;

  AuthStatus get status => _status;
  UserModel? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get biometricEnabled => _biometricEnabled;

  AuthProvider() {
    _initAuth();
  }

  Future<void> _initAuth() async {
    await _checkExistingSession();
    _biometricEnabled = await _isBiometricEnabled();
  }

  // Check if user has existing valid session (offline support)
  Future<void> _checkExistingSession() async {
    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token != null) {
        // Try to get cached user from Hive
        final userBox = Hive.box('userBox');
        final cachedUserJson = userBox.get('currentUser');
        if (cachedUserJson != null) {
          final userMap = jsonDecode(cachedUserJson) as Map<String, dynamic>;
          _currentUser = UserModel.fromMap(userMap);
          _status = AuthStatus.authenticated;
          notifyListeners();
          return;
        }
      }
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  Future<bool> _isBiometricEnabled() async {
    try {
      final value = await _secureStorage.read(key: 'biometric_enabled');
      return value == 'true';
    } catch (e) {
      return false;
    }
  }

  // Hash password using SHA-256
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Sign in with email + password
  Future<bool> signIn({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Simulate API call with 1.5s delay
      await Future.delayed(const Duration(milliseconds: 1500));

      // Demo validation (replace with actual API call)
      if (email.isEmpty || password.isEmpty) {
        _errorMessage = 'Email ve şifre boş olamaz.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (!email.contains('@')) {
        _errorMessage = 'Geçerli bir email adresi girin.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (password.length < 6) {
        _errorMessage = 'Şifre en az 6 karakter olmalıdır.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Simulate successful auth response
      final mockToken = 'jwt_${_hashPassword(email + password).substring(0, 32)}';
      final user = UserModel(
        id: 'user_${DateTime.now().millisecondsSinceEpoch}',
        email: email,
        name: email.split('@').first.capitalize(),
        token: mockToken,
        createdAt: DateTime.now(),
      );

      await _saveSession(user, mockToken);
      _currentUser = user;
      _status = AuthStatus.authenticated;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Bağlantı hatası. Lütfen tekrar deneyin.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Register new user
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await Future.delayed(const Duration(milliseconds: 1500));

      if (name.isEmpty || email.isEmpty || password.isEmpty) {
        _errorMessage = 'Tüm alanları doldurun.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (password.length < 8) {
        _errorMessage = 'Şifre en az 8 karakter olmalıdır.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final mockToken = 'jwt_${_hashPassword(email + password).substring(0, 32)}';
      final user = UserModel(
        id: 'user_${DateTime.now().millisecondsSinceEpoch}',
        email: email,
        name: name,
        token: mockToken,
        createdAt: DateTime.now(),
      );

      await _saveSession(user, mockToken);
      _currentUser = user;
      _status = AuthStatus.authenticated;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Kayıt sırasında bir hata oluştu.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Save session to secure storage + Hive cache
  Future<void> _saveSession(UserModel user, String token) async {
    // Save token to secure storage (encrypted)
    await _secureStorage.write(key: 'auth_token', value: token);
    await _secureStorage.write(key: 'user_id', value: user.id);

    // Cache user data to Hive for offline access
    final userBox = Hive.box('userBox');
    await userBox.put('currentUser', jsonEncode(user.toMap()));
  }

  // Enable/disable biometric
  Future<void> setBiometricEnabled(bool enabled) async {
    _biometricEnabled = enabled;
    await _secureStorage.write(
      key: 'biometric_enabled',
      value: enabled.toString(),
    );
    notifyListeners();
  }

  // Sign out
  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _secureStorage.deleteAll();
      final userBox = Hive.box('userBox');
      await userBox.clear();
      final cacheBox = Hive.box('cacheBox');
      await cacheBox.clear();
    } catch (e) {
      debugPrint('Sign out error: $e');
    }

    _currentUser = null;
    _status = AuthStatus.unauthenticated;
    _isLoading = false;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Refresh token (call this in background)
  Future<void> refreshToken() async {
    try {
      // Simulate token refresh API call
      await Future.delayed(const Duration(milliseconds: 500));
      final newToken = 'jwt_refreshed_${DateTime.now().millisecondsSinceEpoch}';
      await _secureStorage.write(key: 'auth_token', value: newToken);
      if (_currentUser != null) {
        _currentUser = _currentUser!.copyWith(token: newToken);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Token refresh failed: $e');
    }
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return this[0].toUpperCase() + substring(1).toLowerCase();
  }
}