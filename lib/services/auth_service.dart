import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firestore_document_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static String? rememberedUserName;
  static String? rememberedUserEmail;
  static String? rememberedBaroInfo;
  static bool isLoggedIn = false;
  static bool hasSeenOnboarding = false;
  static final Map<String, Map<String, String>> _registeredUsers = {};

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  static bool _googleInitialized = false;

  static Directory _getPersistentDir() {
    try {
      final parentDir = Directory.systemTemp.parent;
      final docsDir = Directory('${parentDir.path}/Documents');
      if (docsDir.existsSync()) return docsDir;
      final filesDir = Directory('${parentDir.path}/files');
      if (!filesDir.existsSync()) {
        filesDir.createSync(recursive: true);
      }
      return filesDir;
    } catch (_) {
      return Directory.systemTemp;
    }
  }

  static File _getSessionFile() {
    return File('${_getPersistentDir().path}/dava_zekasi_session.json');
  }

  static String _sanitizeProfileKey(String raw) {
    final cleaned = raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_-]'), '_');
    return cleaned.isEmpty ? 'default_user' : cleaned;
  }

  static File _getUserProfileFile(String ownerId) {
    final key = _sanitizeProfileKey(ownerId);
    return File('${_getPersistentDir().path}/user_profile_$key.json');
  }

  static Future<Map<String, String>?> loadUserProfile(String ownerId) async {
    try {
      final file = _getUserProfileFile(ownerId);
      if (!file.existsSync()) return null;
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final name = (decoded['name'] ?? '').toString().trim();
      final baroInfo = (decoded['baroInfo'] ?? '').toString().trim();
      final email = (decoded['email'] ?? '').toString().trim();
      return {
        'name': name,
        'baroInfo': baroInfo,
        'email': email,
      };
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveUserProfile({
    required String ownerId,
    required String name,
    required String baroInfo,
    String? email,
  }) async {
    final cleanName = name.trim();
    final cleanBaro = baroInfo.trim();
    final cleanEmail = (email ?? rememberedUserEmail ?? '').trim();

    if (cleanName.isNotEmpty) {
      rememberedUserName = cleanName;
    }
    if (cleanBaro.isNotEmpty) {
      rememberedBaroInfo = cleanBaro;
    }

    final payload = jsonEncode({
      'name': cleanName,
      'baroInfo': cleanBaro,
      'email': cleanEmail,
      'updatedAt': DateTime.now().toIso8601String(),
    });

    try {
      final primaryFile = _getUserProfileFile(ownerId);
      await primaryFile.writeAsString(payload, flush: true);
      if (cleanEmail.isNotEmpty) {
        final emailKeyFile = _getUserProfileFile(cleanEmail.toLowerCase());
        if (emailKeyFile.path != primaryFile.path) {
          await emailKeyFile.writeAsString(payload, flush: true);
        }
        final emailKey = cleanEmail.toLowerCase();
        if (_registeredUsers.containsKey(emailKey) && cleanName.isNotEmpty) {
          _registeredUsers[emailKey]!['name'] = cleanName;
        }
      }
    } catch (_) {}

    try {
      final fbUser = FirebaseAuth.instance.currentUser;
      if (fbUser != null) {
        if (cleanName.isNotEmpty) {
          await fbUser.updateDisplayName(cleanName);
        }
        await FirestoreDocumentService.instance.saveUserProfile(
          uid: fbUser.uid,
          name: cleanName,
          baroInfo: cleanBaro,
          email: cleanEmail.isNotEmpty ? cleanEmail : fbUser.email,
        );
      }
    } catch (_) {}

    await saveSession();
  }

  static Future<void> restoreActiveUserProfile({
    String? uid,
    String? email,
  }) async {
    Map<String, String>? profile;
    if (uid != null && uid.trim().isNotEmpty) {
      profile = await FirestoreDocumentService.instance
          .loadUserProfile(uid.trim());
      profile ??= await loadUserProfile(uid.trim());
    }
    if (profile == null && email != null && email.trim().isNotEmpty) {
      profile = await loadUserProfile(email.trim().toLowerCase());
    }
    if (profile != null) {
      if ((profile['name'] ?? '').isNotEmpty) {
        rememberedUserName = profile['name'];
      }
      if ((profile['baroInfo'] ?? '').isNotEmpty) {
        rememberedBaroInfo = profile['baroInfo'];
      }
    }
  }

  static Future<void> initSession() async {
    try {
      final file = _getSessionFile();
      if (file.existsSync()) {
        final raw = await file.readAsString();
        final data = jsonDecode(raw) as Map<String, dynamic>;
        isLoggedIn = data['isLoggedIn'] == true;
        hasSeenOnboarding = data['hasSeenOnboarding'] == true;
        final savedName = data['userName'] as String?;
        final savedEmail = data['userEmail'] as String?;
        if (savedName != null && savedName.trim().isNotEmpty) {
          rememberedUserName = savedName.trim();
        }
        if (savedEmail != null && savedEmail.trim().isNotEmpty) {
          rememberedUserEmail = savedEmail.trim();
        }
        final usersRaw = data['registeredUsers'];
        if (usersRaw is Map) {
          _registeredUsers.clear();
          usersRaw.forEach((key, value) {
            if (value is Map) {
              _registeredUsers[key.toString()] = {
                'name': (value['name'] ?? '').toString(),
                'email': (value['email'] ?? '').toString(),
                'password': (value['password'] ?? '').toString(),
              };
            }
          });
        }
      }

      final fbUser = FirebaseAuth.instance.currentUser;
      if (fbUser != null && !isLoggedIn) {
        if (!file.existsSync()) {
          isLoggedIn = true;
          if (fbUser.displayName != null && fbUser.displayName!.isNotEmpty) {
            rememberedUserName ??= fbUser.displayName;
          }
          if (fbUser.email != null && fbUser.email!.isNotEmpty) {
            rememberedUserEmail ??= fbUser.email;
          }
          await saveSession();
        }
      }
      if (isLoggedIn) {
        await restoreActiveUserProfile(
          uid: fbUser?.uid,
          email: rememberedUserEmail ?? fbUser?.email,
        );
      }
    } catch (_) {}
  }

  static Future<void> saveSession() async {
    try {
      final file = _getSessionFile();
      final payload = {
        'isLoggedIn': isLoggedIn,
        'hasSeenOnboarding': hasSeenOnboarding,
        'userName': rememberedUserName ?? '',
        'userEmail': rememberedUserEmail ?? '',
        'registeredUsers': _registeredUsers,
      };
      await file.writeAsString(jsonEncode(payload), flush: true);
    } catch (_) {}
  }

  static Future<void> markOnboardingSeen() async {
    hasSeenOnboarding = true;
    await saveSession();
  }

  static bool isValidEmail(String email) {
    return validateStrongEmail(email) == null;
  }

  static String? validateStrongEmail(String email) {
    final trimmed = email.trim();
    if (trimmed.isEmpty) {
      return 'Lütfen e-postanızı giriniz';
    }
    if (trimmed.contains(' ') || trimmed.contains('..')) {
      return 'E-posta adresinde boşluk veya ardışık nokta olamaz';
    }
    final parts = trimmed.split('@');
    if (parts.length != 2) {
      return 'Geçerli bir e-posta adresi giriniz (örn: ad.soyad@gmail.com)';
    }
    final local = parts[0];
    final domain = parts[1].toLowerCase();

    if (local.length < 3) {
      return 'E-posta kullanıcı adı (@ öncesi) en az 3 karakter olmalıdır';
    }
    if (local.startsWith('.') || local.endsWith('.')) {
      return 'E-posta kullanıcı adı nokta ile başlayamaz veya bitemez';
    }
    if (RegExp(r'^[0-9]+$').hasMatch(local)) {
      return 'E-posta kullanıcı adı yalnızca rakamlardan oluşamaz';
    }
    if (!RegExp(r'^[a-zA-Z0-9._%+-]+$').hasMatch(local)) {
      return 'E-posta adresinde geçersiz karakter bulunuyor';
    }
    if (!domain.contains('.')) {
      return 'Geçerli bir alan adı giriniz (örn: @gmail.com, @baro.org.tr)';
    }
    final domainParts = domain.split('.');
    if (domainParts.any((p) => p.isEmpty)) {
      return 'Geçersiz e-posta alan adı formatı';
    }
    final hostName = domainParts.first;
    final tld = domainParts.last;
    if (hostName.length < 2) {
      return 'E-posta sağlayıcı adı en az 2 karakter olmalıdır';
    }
    const blockedProviders = {
      'test',
      'ornek',
      'example',
      'asd',
      'qwe',
      'deneme',
      'fake',
    };
    if (blockedProviders.contains(hostName)) {
      return 'Lütfen gerçek bir e-posta sağlayıcısı kullanınız (örn: gmail.com, outlook.com)';
    }
    const commonTlds = {
      'com',
      'net',
      'org',
      'edu',
      'gov',
      'tr',
      'io',
      'co',
      'info',
      'av',
      'biz',
      'me',
    };
    if (tld.length < 2 || !commonTlds.contains(tld)) {
      return 'Geçerli bir e-posta uzantısı giriniz (.com, .org.tr, .av.tr, .net vb.)';
    }
    if ((hostName == 'gmail' ||
            hostName == 'hotmail' ||
            hostName == 'outlook' ||
            hostName == 'icloud' ||
            hostName == 'yahoo') &&
        tld != 'com' &&
        tld != 'tr') {
      return '$hostName için geçerli uzantı giriniz ($hostName.com)';
    }
    return null;
  }

  static bool hasMinLength(String password) => password.length >= 8;
  static bool hasUppercase(String password) =>
      RegExp(r'[A-ZÇĞİÖŞÜ]').hasMatch(password);
  static bool hasLowercase(String password) =>
      RegExp(r'[a-zçğıöşü]').hasMatch(password);
  static bool hasDigit(String password) => RegExp(r'[0-9]').hasMatch(password);

  static int passwordStrengthScore(String password) {
    var score = 0;
    if (hasMinLength(password)) score++;
    if (hasUppercase(password)) score++;
    if (hasLowercase(password)) score++;
    if (hasDigit(password)) score++;
    return score;
  }

  static String? validateStrongPassword(String password, {String? email}) {
    if (password.isEmpty) {
      return 'Lütfen şifrenizi giriniz';
    }
    if (!hasMinLength(password)) {
      return 'Şifre en az 8 karakter olmalıdır';
    }
    if (!hasUppercase(password)) {
      return 'Şifre en az 1 büyük harf (A-Z) içermelidir';
    }
    if (!hasLowercase(password)) {
      return 'Şifre en az 1 küçük harf (a-z) içermelidir';
    }
    if (!hasDigit(password)) {
      return 'Şifre en az 1 rakam (0-9) içermelidir';
    }
    if (email != null && email.contains('@')) {
      final local = email.split('@').first.trim().toLowerCase();
      if (local.length >= 3 && password.toLowerCase().contains(local)) {
        return 'Güvenliğiniz için şifreniz e-posta adresinizi içeremez';
      }
    }
    return null;
  }

  Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(
          clientId: (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
              ? '608053481812-p318l4sdh4l7shi85n9ag5ogcfhhr45a.apps.googleusercontent.com'
              : null,
          serverClientId:
              '608053481812-ms0cfeqf8olpjit7k0aql6gsacq1d1kh.apps.googleusercontent.com',
        );
        _googleInitialized = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        return {
          'success': false,
          'error': 'Google kimlik doğrulama belirteci alınamadı.',
        };
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final result = await _auth.signInWithCredential(credential);
      if (result.user?.displayName != null &&
          result.user!.displayName!.isNotEmpty) {
        rememberedUserName = result.user!.displayName;
      }
      if (result.user?.email != null && result.user!.email!.isNotEmpty) {
        rememberedUserEmail = result.user!.email;
      }
      await restoreActiveUserProfile(
        uid: result.user?.uid,
        email: result.user?.email,
      );
      isLoggedIn = true;
      hasSeenOnboarding = true;
      await saveSession();
      return {'success': true, 'user': result.user};
    } on GoogleSignInException catch (e) {
      debugPrint('GoogleSignInException: ${e.code} - ${e.description}');
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return {'success': false, 'cancelled': true};
      }
      return {
        'success': false,
        'error': 'Google ile giriş iptal edildi veya tamamlanamadı.',
      };
    } on FirebaseAuthException catch (e) {
      debugPrint('Google FirebaseAuthException: ${e.code} - ${e.message}');
      return {'success': false, 'error': _getErrorMessage(e.code)};
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      return {
        'success': false,
        'error': 'Google ile giriş sırasında bir sorun oluştu.',
      };
    }
  }

  Future<Map<String, dynamic>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    final emailKey = cleanEmail.toLowerCase();

    final localAccount = _registeredUsers[emailKey];
    if (localAccount != null) {
      final savedPassword = localAccount['password'] ?? '';
      if (savedPassword != password) {
        return {
          'success': false,
          'error':
              'Hatalı şifre! Şifreniz büyük/küçük harf ve rakam duyarlıdır.',
        };
      }
      final savedName = localAccount['name'] ?? '';
      if (savedName.isNotEmpty) {
        rememberedUserName = savedName;
      }
      rememberedUserEmail = cleanEmail;
      isLoggedIn = true;
      hasSeenOnboarding = true;
      await saveSession();

      try {
        await _auth.signInWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
      } catch (_) {}

      await restoreActiveUserProfile(
        uid: _auth.currentUser?.uid,
        email: cleanEmail,
      );
      await saveSession();

      return {'success': true, 'user': _auth.currentUser};
    }

    final emailErr = validateStrongEmail(cleanEmail);
    if (emailErr != null) {
      return {'success': false, 'error': emailErr};
    }

    final passError = validateStrongPassword(password, email: cleanEmail);
    if (passError != null) {
      return {
        'success': false,
        'error': 'Hatalı şifre! ($passError)',
      };
    }

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      if (credential.user?.displayName != null &&
          credential.user!.displayName!.isNotEmpty) {
        rememberedUserName = credential.user!.displayName;
      } else {
        final prefix = cleanEmail.split('@').first;
        if (prefix.isNotEmpty) {
          rememberedUserName ??=
              prefix[0].toUpperCase() + prefix.substring(1);
        }
      }
      rememberedUserEmail = cleanEmail;
      _registeredUsers[emailKey] = {
        'name': rememberedUserName ?? '',
        'email': cleanEmail,
        'password': password,
      };
      isLoggedIn = true;
      hasSeenOnboarding = true;
      await restoreActiveUserProfile(
        uid: credential.user?.uid,
        email: cleanEmail,
      );
      await saveSession();
      return {'success': true, 'user': credential.user};
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthException: ${e.code} - ${e.message}');
      return {'success': false, 'error': _getErrorMessage(e.code)};
    } catch (e) {
      debugPrint('Auth generic error: $e');
      return {
        'success': false,
        'error':
            'Bu e-posta ile kayıtlı hesap bulunamadı veya şifre hatalı. Lütfen önce Üye Ol sekmesinden kayıt olun.',
      };
    }
  }

  Future<Map<String, dynamic>> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim();
    final emailKey = cleanEmail.toLowerCase();

    final emailErr = validateStrongEmail(cleanEmail);
    if (emailErr != null) {
      return {'success': false, 'error': emailErr};
    }

    final passError = validateStrongPassword(password, email: cleanEmail);
    if (passError != null) {
      return {'success': false, 'error': passError};
    }

    if (_registeredUsers.containsKey(emailKey)) {
      return {
        'success': false,
        'error': 'Bu e-posta adresi zaten kullanımda. Giriş yapabilirsiniz.',
      };
    }

    rememberedUserName = cleanName;
    rememberedUserEmail = cleanEmail;
    _registeredUsers[emailKey] = {
      'name': cleanName,
      'email': cleanEmail,
      'password': password,
    };
    isLoggedIn = true;
    hasSeenOnboarding = true;
    await saveSession();

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      await credential.user?.updateDisplayName(cleanName);
      return {'success': true, 'user': credential.user};
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        try {
          final cred = await _auth.signInWithEmailAndPassword(
            email: cleanEmail,
            password: password,
          );
          return {'success': true, 'user': cred.user};
        } catch (_) {}
      }
      return {'success': true, 'user': null};
    } catch (e) {
      return {'success': true, 'user': null};
    }
  }

  Future<Map<String, dynamic>> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return {'success': true};
    } on FirebaseAuthException catch (e) {
      debugPrint('Reset password error: ${e.code} - ${e.message}');
      return {'success': false, 'error': _getErrorMessage(e.code)};
    } catch (e) {
      debugPrint('Reset generic error: $e');
      return {'success': true, 'isDemo': true};
    }
  }

  Future<void> signOut() async {
    isLoggedIn = false;
    hasSeenOnboarding = false;
    rememberedUserName = null;
    rememberedUserEmail = null;
    rememberedBaroInfo = null;
    await saveSession();
    try {
      await _auth.signOut();
      if (_googleInitialized) await GoogleSignIn.instance.signOut();
    } catch (e) {
      debugPrint('SignOut error: $e');
    }
  }

  String _getErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'Bu e-posta adresi ile kayıtlı kullanıcı bulunamadı.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Hatalı şifre veya e-posta. Şifreniz büyük/küçük harf duyarlıdır.';
      case 'email-already-in-use':
        return 'Bu e-posta adresi zaten kullanımda.';
      case 'invalid-email':
        return 'Geçersiz e-posta adresi formatı.';
      case 'weak-password':
        return 'Şifreniz en az 8 karakter, büyük/küçük harf ve rakam içermelidir.';
      default:
        return 'Giriş bilgileri doğrulanamadı. Lütfen e-posta ve şifrenizi kontrol edin.';
    }
  }
}
