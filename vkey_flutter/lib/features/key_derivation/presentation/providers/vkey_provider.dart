import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import '../../../../core/crypto/blake3.dart';
import '../../../../core/security/secure_buffer.dart';
import '../../../../core/utils/password_standardizer.dart';
import '../../../../shared/theme/app_theme.dart';

class DerivedKey {
  final String context;
  final Uint8List keyBytes;
  final String keyHex;
  final String password;
  final DateTime timestamp;
  final String category;
  final String? iconKey;

  DerivedKey({
    required this.context,
    required this.keyBytes,
    required this.keyHex,
    required this.password,
    required this.timestamp,
    this.category = 'ALL',
    this.iconKey,
  });

  Map<String, dynamic> toJson() {
    return {
      'context': context,
      'keyBytes': base64Encode(keyBytes),
      'keyHex': keyHex,
      'password': password,
      'timestamp': timestamp.toIso8601String(),
      'category': category,
      'iconKey': iconKey,
    };
  }

  factory DerivedKey.fromJson(Map<String, dynamic> json) {
    return DerivedKey(
      context: json['context'] as String,
      keyBytes: base64Decode(json['keyBytes'] as String),
      keyHex: json['keyHex'] as String,
      password: json['password'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      category: (json['category'] as String?) ?? 'ALL',
      iconKey: json['iconKey'] as String?,
    );
  }

  DerivedKey copyWith({String? category, String? iconKey}) {
    return DerivedKey(
      context: context,
      keyBytes: keyBytes,
      keyHex: keyHex,
      password: password,
      timestamp: timestamp,
      category: category ?? this.category,
      iconKey: iconKey ?? this.iconKey,
    );
  }
}

class VKeySessionState {
  final String? filePath;
  final Uint8List? fileHash;
  final SecureBuffer? masterSecret;
  final Uint8List? sessionIkm;
  final List<DerivedKey> history;
  final bool isActive;

  VKeySessionState({
    this.filePath,
    this.fileHash,
    this.masterSecret,
    this.sessionIkm,
    this.history = const [],
    this.isActive = false,
  });

  VKeySessionState copyWith({
    String? filePath,
    Uint8List? fileHash,
    SecureBuffer? masterSecret,
    Uint8List? sessionIkm,
    List<DerivedKey>? history,
    bool? isActive,
  }) {
    return VKeySessionState(
      filePath: filePath ?? this.filePath,
      fileHash: fileHash ?? this.fileHash,
      masterSecret: masterSecret ?? this.masterSecret,
      sessionIkm: sessionIkm ?? this.sessionIkm,
      history: history ?? this.history,
      isActive: isActive ?? this.isActive,
    );
  }
}

class VKeyProvider extends ChangeNotifier {
  VKeySessionState _state = VKeySessionState();
  final _storage = const FlutterSecureStorage();
  final _localAuth = LocalAuthentication();

  int _keyLength = 32;
  bool _clipboardAutoClear = true;
  bool _standardPassword = true;
  bool _isAuthenticated = false;
  bool _historyEnabled = true; // Default to true for better UX
  bool _usePin = true;
  bool _sanitizeContext = true;
  String _storedEmail = '';
  Color _accentColor = AppTheme.pastelPurple; // Default: Pastel Purple
  List<String> _categories = ['ALL']; // Dynamic Categories
  Timer? _clipboardTimer;

  VKeySessionState get state => _state;
  int get keyLength => _keyLength;
  bool get clipboardAutoClear => _clipboardAutoClear;
  bool get standardPassword => _standardPassword;
  bool get isAuthenticated => _isAuthenticated;
  bool get historyEnabled => _historyEnabled;
  bool get usePin => _usePin;
  bool get sanitizeContext => _sanitizeContext;
  String get storedEmail => _storedEmail;
  Color get accentColor => _accentColor;
  List<String> get categories => _categories;

  Future<bool> isBiometricAvailable() async {
    try {
      final canAuth = await _localAuth.canCheckBiometrics;
      final isDevice = await _localAuth.isDeviceSupported();
      return canAuth && isDevice;
    } catch (e) {
      return false;
    }
  }

  Future<bool> authenticateWithBiometrics() async {
    try {
      final available = await isBiometricAvailable();
      if (!available) return false;

      _isAuthenticated = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access NotVault',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
      notifyListeners();
      return _isAuthenticated;
    } catch (e) {
      return false;
    }
  }

  Future<void> loadPreferences() async {
    final lengthStr = await _storage.read(key: 'key_length');
    if (lengthStr != null) _keyLength = int.tryParse(lengthStr) ?? 32;

    final autoClear = await _storage.read(key: 'clipboard_auto_clear');
    _clipboardAutoClear = autoClear != 'false';

    final standard = await _storage.read(key: 'standard_password');
    _standardPassword = standard != 'false';

    final histEnabled = await _storage.read(key: 'history_enabled');
    _historyEnabled = histEnabled != 'false';

    _storedEmail = await _storage.read(key: 'stored_email') ?? '';
    final pinUsed = await _storage.read(key: 'use_pin');
    _usePin = pinUsed != 'false';

    final colorHex = await _storage.read(key: 'accent_color');
    if (colorHex != null) {
      _accentColor = Color(int.parse(colorHex, radix: 16));
    }

    final sanitizeCtx = await _storage.read(key: 'sanitize_context');
    if (sanitizeCtx != null) {
      _sanitizeContext = sanitizeCtx == 'true';
    }

    final categoriesStr = await _storage.read(key: 'categories');
    if (categoriesStr != null) {
      _categories = List<String>.from(jsonDecode(categoriesStr));
      if (!_categories.contains('ALL')) _categories.insert(0, 'ALL');
    }
  }

  Future<void> addCategory(String name) async {
    final cleanName = name.trim().toUpperCase();
    if (cleanName.isNotEmpty && !_categories.contains(cleanName)) {
      _categories.add(cleanName);
      await _storage.write(key: 'categories', value: jsonEncode(_categories));
      notifyListeners();
    }
  }

  Future<void> removeCategory(String name) async {
    if (name != 'ALL') {
      _categories.remove(name);
      final newHistory = _state.history.map((item) {
        if (item.category == name) return item.copyWith(category: 'ALL');
        return item;
      }).toList();
      _state = _state.copyWith(history: newHistory);
      await _storage.write(key: 'categories', value: jsonEncode(_categories));
      await saveSession();
      notifyListeners();
    }
  }

  Future<void> assignCategory(DerivedKey item, String category) async {
    final newHistory = _state.history.map((k) {
      if (k.context == item.context && k.timestamp == item.timestamp) {
        return k.copyWith(category: category);
      }
      return k;
    }).toList();
    _state = _state.copyWith(history: newHistory);
    await saveSession();
    notifyListeners();
  }

  Future<void> assignIcon(DerivedKey item, String? iconKey) async {
    final newHistory = _state.history.map((k) {
      if (k.context == item.context && k.timestamp == item.timestamp) {
        return k.copyWith(iconKey: iconKey);
      }
      return k;
    }).toList();
    _state = _state.copyWith(history: newHistory);
    await saveSession();
    notifyListeners();
  }

  Future<void> setStoredEmail(String email) async {
    _storedEmail = email;
    await _storage.write(key: 'stored_email', value: email);
    notifyListeners();
  }

  Future<void> setUsePin(bool value) async {
    _usePin = value;
    await _storage.write(key: 'use_pin', value: value.toString());
    notifyListeners();
  }

  Future<void> setAccentColor(Color color) async {
    _accentColor = color;
    await _storage.write(
      key: 'accent_color',
      value: color.value.toRadixString(16),
    );
    notifyListeners();
  }

  Future<void> setKeyLength(int length) async {
    _keyLength = length;
    await _storage.write(key: 'key_length', value: length.toString());
    notifyListeners();
  }

  Future<void> setClipboardAutoClear(bool value) async {
    _clipboardAutoClear = value;
    await _storage.write(key: 'clipboard_auto_clear', value: value.toString());
    notifyListeners();
  }

  Future<void> setStandardPassword(bool value) async {
    _standardPassword = value;
    await _storage.write(key: 'standard_password', value: value.toString());
    notifyListeners();
  }

  Future<void> setHistoryEnabled(bool value) async {
    _historyEnabled = value;
    await _storage.write(key: 'history_enabled', value: value.toString());
    notifyListeners();
  }

  Future<void> setSanitizeContext(bool value) async {
    _sanitizeContext = value;
    await _storage.write(key: 'sanitize_context', value: value.toString());
    notifyListeners();
  }

  Future<void> updateHistory(List<DerivedKey> history) async {
    _state = _state.copyWith(history: history);
    await saveSession();
    notifyListeners();
  }

  Future<void> removeKeyFromHistory(DerivedKey item) async {
    final newHistory = _state.history.where((k) {
      return k.context != item.context || k.timestamp != item.timestamp;
    }).toList();
    _state = _state.copyWith(history: newHistory);
    await saveSession();
    notifyListeners();
  }

  Future<bool> selectFile(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return false;

      final bytes = await file.readAsBytes();
      final hash = blake3Hash(bytes, length: 32);

      _state = _state.copyWith(filePath: path, fileHash: hash);
      await _storage.write(key: 'session_file_path', value: path);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  bool setMasterSecret(String password) {
    if (password.isEmpty || _state.fileHash == null) return false;

    final masterSecretValue = SecureBuffer(
      Uint8List.fromList(password.codeUnits),
    );
    final sessionIkm = Uint8List.fromList([
      ..._state.fileHash!,
      ...masterSecretValue.toBytes(),
    ]);

    _state = _state.copyWith(
      masterSecret: masterSecretValue,
      sessionIkm: sessionIkm,
      isActive: true,
    );
    _storage.write(key: 'session_master_secret', value: password);
    saveSession();
    notifyListeners();
    return true;
  }

  Future<bool> hasSavedSession() async {
    final sessionIkmStr = await _storage.read(key: 'session_ikm');
    return sessionIkmStr != null;
  }

  Future<DerivedKey?> deriveKey(
    String context, {
    String category = 'ALL',
    String? iconKey,
  }) async {
    if (_state.sessionIkm == null || context.isEmpty) return null;

    if (_sanitizeContext) {
      context = context.trim().toLowerCase();
    }

    final existingKey = _state.history
        .where(
          (key) => key.context == context && key.keyBytes.length == _keyLength,
        )
        .firstOrNull;

    if (existingKey != null) return existingKey;

    final keyBytes = deriveKeyInternal(_state.sessionIkm!, context, _keyLength);
    final keyHex = keyBytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    final password = _standardPassword
        ? standardizePassword(keyHex, _keyLength)
        : '';

    final derived = DerivedKey(
      context: context,
      keyBytes: keyBytes,
      keyHex: keyHex,
      password: password,
      timestamp: DateTime.now(),
      category: category,
      iconKey: iconKey,
    );

    if (_historyEnabled) {
      _state = _state.copyWith(history: [..._state.history, derived]);
    }
    await saveSession();
    notifyListeners();
    return derived;
  }

  Uint8List deriveKeyInternal(Uint8List ikm, String context, int length) {
    final ikmKey = blake3Hash(ikm, length: 32);
    if (length <= 32) {
      return blake3HashWithKey(
        ikmKey,
        Uint8List.fromList(context.codeUnits),
        length: length,
      );
    }
    final blocks = <int>[];
    for (var i = 0; i < ((length + 31) / 32).floor(); i++) {
      final blockContext = '$context${String.fromCharCode(i)}';
      final hash = blake3HashWithKey(
        ikmKey,
        Uint8List.fromList(blockContext.codeUnits),
        length: 32,
      );
      blocks.addAll(hash);
    }
    return Uint8List.fromList(blocks).sublist(0, length);
  }

  Future<bool> copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (_clipboardAutoClear) {
      _clipboardTimer?.cancel();
      _clipboardTimer = Timer(const Duration(seconds: 20), () {
        Clipboard.setData(const ClipboardData(text: ''));
      });
    }
    return true;
  }

  Future<void> saveSession() async {
    if (_state.sessionIkm != null && _state.isActive) {
      await _storage.write(
        key: 'session_ikm',
        value: base64Encode(_state.sessionIkm!),
      );
    }
    if (_state.history.isNotEmpty) {
      final historyJson = _state.history.map((k) => k.toJson()).toList();
      await _storage.write(
        key: 'session_history',
        value: jsonEncode(historyJson),
      );
    }
  }

  Future<bool> loadSession() async {
    final authenticated = await authenticateWithBiometrics();
    if (!authenticated) return false;

    final path = await _storage.read(key: 'session_file_path');
    final secret = await _storage.read(key: 'session_master_secret');

    if (path != null) {
      await selectFile(path);
      if (secret != null) setMasterSecret(secret);
    }

    final sessionIkmStr = await _storage.read(key: 'session_ikm');
    if (sessionIkmStr != null) {
      final sessionIkm = base64Decode(sessionIkmStr);
      _state = _state.copyWith(sessionIkm: sessionIkm, isActive: true);
    }

    final historyStr = await _storage.read(key: 'session_history');
    if (historyStr != null) {
      try {
        final historyJson = jsonDecode(historyStr) as List<dynamic>;
        final history = historyJson
            .map((json) => DerivedKey.fromJson(json as Map<String, dynamic>))
            .toList();
        _state = _state.copyWith(history: history);
      } catch (e) {}
    }

    notifyListeners();
    return true;
  }

  void wipeSession() {
    _state.masterSecret?.dispose();
    _state = VKeySessionState();
    _isAuthenticated = false;
    _clipboardTimer?.cancel();
    notifyListeners();
  }

  Future<void> wipeAllData() async {
    await _storage.deleteAll();
    _state.masterSecret?.dispose();
    _state = VKeySessionState();
    _isAuthenticated = false;
    _categories = ['ALL'];
    _accentColor = AppTheme.pastelPurple;
    _clipboardTimer?.cancel();
    notifyListeners();
  }

  @override
  void dispose() {
    _clipboardTimer?.cancel();
    _state.masterSecret?.dispose();
    super.dispose();
  }
}
