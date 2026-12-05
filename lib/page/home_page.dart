import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../models/legislation_data.dart';
import '../services/auth_service.dart';
import '../services/firestore_document_service.dart';
import '../services/legal_api_service.dart';
import '../services/pdf_report_service.dart';
import 'multi_page_scan_page.dart';
import 'onboarding_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const MethodChannel _nativeChannel =
      MethodChannel('dava_zekasi/camera_control');

  final AuthService _authService = AuthService();
  final PageController _tabPageController = PageController();
  int _currentTabIndex = 0;
  String _selectedCategory = 'Tümü';
  String _searchQuery = '';
  String _selectedLawCode = 'Tümü';
  String _lawSearchQuery = '';
  String _baroInfo = '';
  bool _autoOcrEnabled = true;
  bool _notificationsEnabled = true;
  Stream<List<DocumentItem>>? _cloudDocumentsStream;

  @override
  void initState() {
    super.initState();
    _initCloudDocumentsStream();
    _loadUserProfile();
    if (_authService.currentUser == null) {
      _loadSavedDocuments();
    }
  }

  void _initCloudDocumentsStream() {
    final fbUid = _authService.currentUser?.uid;
    if (fbUid != null && fbUid.trim().isNotEmpty) {
      _cloudDocumentsStream = FirestoreDocumentService.instance
          .watchUserDocuments(fbUid.trim())
          .map((items) {
        final docs = <DocumentItem>[];
        for (final raw in items) {
          final doc = DocumentItem.fromJson(raw);
          if (!_legacyMockTitles.contains(doc.title.trim())) {
            docs.add(doc);
          }
        }
        return docs;
      });
    } else {
      _cloudDocumentsStream = null;
    }
  }

  Future<void> _loadUserProfile() async {
    final ownerId = _activeOwnerId;
    final profile = await AuthService.loadUserProfile(ownerId) ??
        await AuthService.loadUserProfile(_userEmail.toLowerCase());
    if (profile != null) {
      if ((profile['name'] ?? '').isNotEmpty) {
        AuthService.rememberedUserName = profile['name'];
      }
      if ((profile['baroInfo'] ?? '').isNotEmpty) {
        AuthService.rememberedBaroInfo = profile['baroInfo'];
      }
      if (mounted) {
        setState(() {
          if ((profile['baroInfo'] ?? '').isNotEmpty) {
            _baroInfo = profile['baroInfo']!;
          }
        });
      }
    } else if (AuthService.rememberedBaroInfo != null &&
        AuthService.rememberedBaroInfo!.isNotEmpty) {
      if (mounted) {
        setState(() => _baroInfo = AuthService.rememberedBaroInfo!);
      }
    }
  }

  @override
  void dispose() {
    _tabPageController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_currentTabIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _currentTabIndex = index);
    if (_tabPageController.hasClients) {
      _tabPageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  static const List<String> _categories = [
    'Tümü',
    'İş Hukuku',
    'Borçlar Hukuku',
    'Ticaret Hukuku',
    'Diğer',
  ];

  String get _userName {
    final remembered = AuthService.rememberedUserName;
    if (remembered != null && remembered.trim().isNotEmpty) {
      final clean = remembered.trim();
      return clean.toLowerCase().startsWith('av.') ? clean : 'Av. $clean';
    }
    final user = _authService.currentUser;
    if (user != null) {
      if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
        final name = user.displayName!.trim();
        return name.toLowerCase().startsWith('av.') ? name : 'Av. $name';
      }
      if (user.email != null && user.email!.isNotEmpty) {
        final prefix = user.email!.split('@').first;
        final capitalized = prefix[0].toUpperCase() + prefix.substring(1);
        return 'Av. $capitalized';
      }
    }
    return 'Av. Kerem';
  }

  String get _userEmail {
    final rememberedEmail = AuthService.rememberedUserEmail;
    if (rememberedEmail != null && rememberedEmail.trim().isNotEmpty) {
      return rememberedEmail.trim();
    }
    final user = _authService.currentUser;
    if (user?.email != null && user!.email!.isNotEmpty) {
      return user.email!;
    }
    return 'avukat@davazekasi.com';
  }

  String get _activeOwnerId {
    final user = _authService.currentUser;
    if (user != null && user.uid.trim().isNotEmpty) {
      return user.uid.trim();
    }
    final rememberedEmail = AuthService.rememberedUserEmail;
    if (rememberedEmail != null && rememberedEmail.trim().isNotEmpty) {
      return rememberedEmail.trim().toLowerCase();
    }
    if (user?.email != null && user!.email!.trim().isNotEmpty) {
      return user.email!.trim().toLowerCase();
    }
    return 'anonymous_user';
  }

  String get _safeUserStorageKey {
    final raw = _activeOwnerId.toLowerCase();
    final sanitized = raw.replaceAll(RegExp(r'[^a-z0-9_-]'), '_');
    return sanitized.isEmpty ? 'anonymous_user' : sanitized;
  }

  final List<DocumentItem> _recentDocuments = [];

  static const Set<String> _legacyMockTitles = {
    'Ahmet Yılmaz - İş Davası',
    'Mehmet Kaya - İhtarname',
    'Mahal Sanar - Dava Layihası',
    'Demir İnşaat - Sözleşme Feshi',
  };

  File _getDocumentsStorageFile() {
    final fileName = 'documents_$_safeUserStorageKey.json';
    try {
      final parentDir = Directory.systemTemp.parent;
      final docsDir = Directory('${parentDir.path}/Documents');
      if (docsDir.existsSync()) {
        return File('${docsDir.path}/$fileName');
      }
      final filesDir = Directory('${parentDir.path}/files');
      if (filesDir.existsSync()) {
        return File('${filesDir.path}/$fileName');
      }
      filesDir.createSync(recursive: true);
      return File('${filesDir.path}/$fileName');
    } catch (_) {
      return File('${Directory.systemTemp.path}/$fileName');
    }
  }

  Future<void> _loadSavedDocuments() async {
    final activeOwner = _activeOwnerId;
    if (mounted) {
      setState(() {
        _recentDocuments.clear();
      });
    }
    try {
      final file = _getDocumentsStorageFile();
      if (!file.existsSync()) return;
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final loaded = <DocumentItem>[];
      var needsRewrite = false;
      for (final item in decoded) {
        if (item is Map) {
          final doc = DocumentItem.fromJson(Map<String, dynamic>.from(item));
          if (_legacyMockTitles.contains(doc.title.trim())) {
            needsRewrite = true;
            continue;
          }
          if (doc.ownerId.isNotEmpty && doc.ownerId != activeOwner) {
            needsRewrite = true;
            continue;
          }
          loaded.add(
            doc.ownerId.isEmpty ? doc.copyWithOwner(activeOwner) : doc,
          );
        }
      }
      if (mounted) {
        setState(() {
          _recentDocuments
            ..clear()
            ..addAll(loaded);
        });
      }
      if (needsRewrite) {
        await _persistDocuments();
      }
    } catch (_) {}
  }

  Future<void> _persistDocuments() async {
    try {
      final file = _getDocumentsStorageFile();
      final listJson = _recentDocuments.map((d) => d.toJson()).toList();
      await file.writeAsString(jsonEncode(listJson), flush: true);
    } catch (_) {}
  }

  String _resolveDocumentSourceType(DocumentItem doc) {
    if (doc.isTextAnalysis) return 'Metin Analizi';
    final file = (doc.dosyaAdi ?? '').toLowerCase();
    final sub = doc.subtitle.toLowerCase();
    if (file.endsWith('.pdf') || sub.contains('.pdf')) return 'PDF Belgesi';
    if (doc.pageCount > 1) return 'Çoklu Kamera Taraması';
    return 'Kamera / Görsel Taraması';
  }

  Future<void> _saveDocumentToStorage(DocumentItem doc) async {
    final fbUid = _authService.currentUser?.uid;
    final ownerId = (fbUid != null && fbUid.trim().isNotEmpty)
        ? fbUid.trim()
        : _activeOwnerId;
    final ownedDoc = doc.copyWithOwner(ownerId);

    setState(() {
      final existingIdx =
          _recentDocuments.indexWhere((d) => d.id == ownedDoc.id);
      if (existingIdx >= 0) {
        _recentDocuments[existingIdx] = ownedDoc;
      } else {
        _recentDocuments.insert(0, ownedDoc);
      }
    });
    await _persistDocuments();

    if (fbUid != null && fbUid.trim().isNotEmpty) {
      final payload = ownedDoc.toJson();
      payload['sourceType'] = _resolveDocumentSourceType(ownedDoc);
      payload['createdAtMs'] = DateTime.now().millisecondsSinceEpoch;
      FirestoreDocumentService.instance
          .saveDocument(
            uid: fbUid.trim(),
            docId: ownedDoc.id,
            data: payload,
          )
          .catchError((_) {});
    }
  }

  Future<void> _deleteDocumentFromStorage(DocumentItem doc) async {
    final fbUid = _authService.currentUser?.uid;
    if (fbUid != null && fbUid.trim().isNotEmpty) {
      await FirestoreDocumentService.instance.deleteDocument(
        uid: fbUid.trim(),
        docId: doc.id,
      );
    } else {
      setState(() {
        _recentDocuments.removeWhere((d) => d.id == doc.id);
      });
      await _persistDocuments();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        content: Text(
          '"${doc.title}" evrakı silindi.',
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  Future<bool> _confirmDeleteDocument(DocumentItem doc) async {
    HapticFeedback.mediumImpact();
    final isDark = AppTheme.isDark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppTheme.secondaryNavy : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.08),
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFEF4444),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Evrakı Sil',
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          '"${doc.title}" evrakını kalıcı olarak silmek istediğinize emin misiniz?',
          style: TextStyle(
            color: isDark ? AppTheme.textMuted : const Color(0xFF475569),
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Vazgeç',
              style: TextStyle(
                color: isDark ? AppTheme.textMuted : const Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              minimumSize: const Size(84, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  List<DocumentItem> get _filteredDocuments {
    return _recentDocuments.where((doc) {
      final matchesCategory =
          _selectedCategory == 'Tümü' || doc.category == _selectedCategory;
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          doc.title.toLowerCase().contains(q) ||
          doc.subtitle.toLowerCase().contains(q) ||
          doc.category.toLowerCase().contains(q);
      return matchesCategory && matchesSearch;
    }).toList();
  }

  int get _totalScannedPages {
    var sum = 0;
    for (final doc in _recentDocuments) {
      if (!doc.isTextAnalysis) {
        sum += doc.pageCount;
      }
    }
    return sum;
  }

  List<LawArticle> get _filteredLawArticles {
    return LegislationRepository.articles
        .where((article) => article.matches(_lawSearchQuery, _selectedLawCode))
        .toList();
  }

  Color _categoryColor(String category) {
    switch (category) {
      case 'İş Hukuku':
        return AppTheme.bordeaux;
      case 'Borçlar Hukuku':
        return AppTheme.bordeauxDark;
      case 'Ticaret Hukuku':
        return AppTheme.courtroomAmber;
      case 'Ceza Hukuku':
        return AppTheme.bordeauxLight;
      case 'Gayrimenkul Hukuku':
        return AppTheme.courtroomGold;
      case 'Diğer':
        return AppTheme.bordeaux;
      default:
        return AppTheme.bordeauxDark;
    }
  }

  void _signOut() async {
    HapticFeedback.lightImpact();
    final isDark = AppTheme.isDark;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppTheme.secondaryNavy : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.08),
          ),
        ),
        title: Text(
          'Çıkış Yap',
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Hesabınızdan çıkış yapmak istediğinize emin misiniz?',
          style: TextStyle(
            color: isDark ? AppTheme.textMuted : const Color(0xFF475569),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Vazgeç',
              style: TextStyle(
                color: isDark ? AppTheme.textMuted : const Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              minimumSize: const Size(96, 42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (mounted) {
        setState(() {
          _cloudDocumentsStream = null;
          _recentDocuments.clear();
          _selectedCategory = 'Tümü';
          _searchQuery = '';
        });
      }
      await _authService.signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const OnboardingPage()),
          (route) => false,
        );
      }
    }
  }

  void _showEditProfileDialog() {
    final nameCtrl = TextEditingController(
      text: _userName.replaceFirst(RegExp(r'^Av\.\s*', caseSensitive: false), ''),
    );
    final baroCtrl = TextEditingController(text: _baroInfo);
    final isDark = AppTheme.isDark;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppTheme.secondaryNavy : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Profil Bilgilerini Düzenle',
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
              decoration: const InputDecoration(
                labelText: 'Ad Soyad',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: baroCtrl,
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
              decoration: const InputDecoration(
                labelText: 'Baro & Sicil Bilgisi',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = nameCtrl.text.trim();
              final newBaro = baroCtrl.text.trim();
              setState(() {
                if (newName.isNotEmpty) {
                  AuthService.rememberedUserName = newName;
                }
                if (newBaro.isNotEmpty) {
                  _baroInfo = newBaro;
                  AuthService.rememberedBaroInfo = newBaro;
                }
              });
              await AuthService.saveUserProfile(
                ownerId: _activeOwnerId,
                name: newName.isNotEmpty ? newName : _userName,
                baroInfo: newBaro.isNotEmpty ? newBaro : _baroInfo,
                email: _userEmail,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.bordeauxDark,
              foregroundColor: Colors.white,
              minimumSize: const Size(96, 42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  Future<ScannedCameraPage?> _captureSingleCameraPage() async {
    try {
      final res = await _nativeChannel
          .invokeMapMethod<String, dynamic>('takePhotoWithCamera');
      if (res == null) return null;
      final rawName = (res['name'] as String?) ??
          'Kamera_Sayfa_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final imagePath = (res['imagePath'] as String?)?.trim() ?? '';
      final ocrExcerpt = (res['excerpt'] as String?)?.trim() ?? '';
      if (imagePath.isEmpty && ocrExcerpt.isEmpty) return null;
      return ScannedCameraPage(
        imagePath: imagePath,
        fileName: rawName,
        initialOcrText: ocrExcerpt,
      );
    } on PlatformException catch (e) {
      if (!mounted) return null;
      String errorMessage;
      if (e.code == 'camera_access_denied') {
        errorMessage =
            'Kamera izni reddedildi, lütfen uygulama ayarlarından izin verin.';
      } else if (e.code == 'no_available_camera') {
        errorMessage =
            'Bu cihazda kamera donanımı bulunamadı (Simülatör).';
      } else {
        errorMessage = e.message ?? 'Kamera hatası: ${e.code}';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF7F1D1D),
          behavior: SnackBarBehavior.floating,
          content: Text(
            errorMessage,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
      return null;
    } catch (e) {
      if (!mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF7F1D1D),
          behavior: SnackBarBehavior.floating,
          content: Text(
            '$e',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
      return null;
    }
  }

  Future<void> _openCameraScan() async {
    HapticFeedback.mediumImpact();
    final firstPage = await _captureSingleCameraPage();
    if (firstPage == null || !mounted) return;

    final confirmedPages = await Navigator.of(context).push<List<ScannedCameraPage>>(
      MaterialPageRoute(
        builder: (context) => MultiPageScanReviewPage(
          initialPages: [firstPage],
          onCapturePage: _captureSingleCameraPage,
        ),
      ),
    );

    if (confirmedPages == null || confirmedPages.isEmpty || !mounted) return;

    final pageCount = confirmedPages.length;
    _showLoadingOverlay(
      pageCount == 1
          ? 'Belge okunuyor ve analiz ediliyor...'
          : '$pageCount sayfa OCR ile okunuyor ve analiz ediliyor...',
    );

    try {
      final pageSections = <String>[];
      for (var i = 0; i < confirmedPages.length; i++) {
        final page = confirmedPages[i];
        var pageText = page.initialOcrText.trim();
        if (pageText.isEmpty && page.imagePath.isNotEmpty) {
          final recognized = await _nativeChannel.invokeMethod<String>(
            'recognizeTextFromPath',
            {'path': page.imagePath},
          );
          if (recognized != null && recognized.trim().isNotEmpty) {
            pageText = recognized.trim();
          }
        }
        final cleanedPage = pageText
            .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), ' ')
            .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
            .trim();
        if (cleanedPage.isNotEmpty) {
          pageSections.add('--- Sayfa ${i + 1} ---\n$cleanedPage');
        }
      }

      var combinedText = pageSections.join('\n\n').trim();
      final meaningfulText = combinedText
          .replaceAll(RegExp(r'--- Sayfa \d+ ---'), '')
          .trim();

      if (meaningfulText.isEmpty || meaningfulText.length < 15) {
        if (mounted) Navigator.of(context, rootNavigator: true).pop();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF7F1D1D),
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Görsellerden metin okunamadı, lütfen daha net çekin',
              style: TextStyle(color: Colors.white),
            ),
          ),
        );
        return;
      }

      if (combinedText.length > 12000) {
        combinedText = combinedText.substring(0, 12000);
      }

      final apiRes = await LegalApiService.instance.analyzeText(
        text: combinedText,
        sayfaSayisi: pageCount,
      );
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      final newDoc = DocumentItem.fromApiResponse(
        apiRes,
        imagePath: confirmedPages.first.imagePath.isNotEmpty
            ? confirmedPages.first.imagePath
            : null,
        fallbackFileName: pageCount > 1
            ? 'Kamera_Taramasi_${pageCount}_Sayfa'
            : confirmedPages.first.fileName,
        overridePageCount: pageCount,
        isTextAnalysis: false,
      );
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => CelseAIReportPage(
            document: newDoc,
            isSaved: false,
            onSaveDocument: _saveDocumentToStorage,
          ),
        ),
      );
    } catch (e) {
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF7F1D1D),
          behavior: SnackBarBehavior.floating,
          content: Text(
            'FastAPI (/analyze-text) bağlantı hatası: $e',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }
  }

  void _openUploadSheet() {
    HapticFeedback.selectionClick();
    final isDark = AppTheme.isDark;
    final sheetBg = isDark ? AppTheme.secondaryNavy : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? AppTheme.textMuted : const Color(0xFF64748B);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 30),
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.black.withValues(alpha: 0.08),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: textSecondary.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.accentCyan.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.upload_file_rounded,
                        color: AppTheme.accentCyan,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PDF / Fotoğraf Ekle',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'PDF dosyası veya galeriden belge fotoğrafı seçin',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                _buildUploadOptionTile(
                  isDark: isDark,
                  icon: Icons.picture_as_pdf_rounded,
                  iconColor: const Color(0xFFEF4444),
                  title: 'PDF Dosyası Seç',
                  subtitle: 'Cihazdan .pdf seçerek POST /analyze-pdf ile analiz et',
                  onTap: () async {
                    Navigator.pop(sheetCtx);
                    await _pickNativeDocument();
                  },
                ),
                const SizedBox(height: 12),

                _buildUploadOptionTile(
                  isDark: isDark,
                  icon: Icons.photo_library_rounded,
                  iconColor: AppTheme.accentCyan,
                  title: 'Galeriden Fotoğraf Seç',
                  subtitle: 'Fotoğraftaki metni OCR ile okuyup POST /analyze-text ile analiz et',
                  onTap: () async {
                    Navigator.pop(sheetCtx);
                    await _pickNativeGalleryImage();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildUploadOptionTile({
    required bool isDark,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? AppTheme.textMuted : const Color(0xFF64748B);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: isDark
                ? AppTheme.surfaceNavy
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.07),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: textSecondary,
                size: 15,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLoadingOverlay(String message) {
    final isDark = AppTheme.isDark;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: isDark ? AppTheme.secondaryNavy : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: AppTheme.accentCyan.withValues(alpha: 0.35),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 38,
                  height: 38,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppTheme.accentCyan,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'FastAPI + RAG Türk Hukuku Motoru (${LegalApiService.baseUrl})',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark ? AppTheme.textMuted : const Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openTextAnalyzeSheet() {
    final textCtrl = TextEditingController();
    final isDark = AppTheme.isDark;
    final sheetBg = isDark ? AppTheme.secondaryNavy : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? AppTheme.textMuted : const Color(0xFF64748B);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final bottomInset = MediaQuery.of(sheetCtx).viewInsets.bottom;
        return Container(
          padding: EdgeInsets.fromLTRB(22, 16, 22, 24 + bottomInset),
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.black.withValues(alpha: 0.08),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: textSecondary.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF34D399).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Color(0xFF34D399),
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Dava / Dilekçe Metni Analiz Et',
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'POST /analyze-text uç noktasına doğrudan gönderilir',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: textCtrl,
                    maxLines: 6,
                    minLines: 5,
                    style: TextStyle(color: textPrimary, fontSize: 13.5),
                    decoration: InputDecoration(
                      labelText: 'Dava veya Dilekçe Metni',
                      alignLabelWithHint: true,
                      filled: true,
                      fillColor: isDark
                          ? AppTheme.surfaceNavy
                          : const Color(0xFFF8FAFC),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final rawText = textCtrl.text.trim();
                      if (rawText.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Lütfen analiz edilecek hukuki metni giriniz.'),
                          ),
                        );
                        return;
                      }
                      Navigator.pop(sheetCtx);
                      await _analyzeTextWithBackend(
                        text: rawText,
                        sayfaSayisi: 1,
                        sourceLabel: 'Metin ile Hızlı Analiz',
                        isTextAnalysis: true,
                      );
                    },
                    icon: const Icon(Icons.bolt_rounded, size: 20),
                    label: const Text('Analiz Et'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.courtroomEmerald,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _analyzeTextWithBackend({
    required String text,
    required int sayfaSayisi,
    required String sourceLabel,
    String? imagePath,
    String? fileName,
    bool isTextAnalysis = false,
  }) async {
    _showLoadingOverlay('Metin RAG Motoru ile Analiz Ediliyor...');
    try {
      final apiRes = await LegalApiService.instance.analyzeText(
        text: text,
        sayfaSayisi: sayfaSayisi,
      );
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      final newDoc = DocumentItem.fromApiResponse(
        apiRes,
        imagePath: imagePath,
        fallbackFileName: fileName ?? sourceLabel,
        overridePageCount: isTextAnalysis ? 0 : null,
        isTextAnalysis: isTextAnalysis,
      );
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => CelseAIReportPage(
            document: newDoc,
            isSaved: false,
            onSaveDocument: _saveDocumentToStorage,
          ),
        ),
      );
    } catch (e) {
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF7F1D1D),
          content: Text(
            'FastAPI (/analyze-text) bağlantı hatası: $e',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }
  }

  Future<void> _pickNativeDocument() async {
    try {
      final res =
          await _nativeChannel.invokeMapMethod<String, dynamic>('pickDocument');
      if (res == null) return;
      final rawName = (res['name'] as String?)?.trim().isNotEmpty == true
          ? (res['name'] as String).trim()
          : 'UYAP_Dava_Evraki.pdf';
      final filePath = (res['path'] as String?)?.trim() ?? '';
      final imagePath = (res['imagePath'] as String?)?.trim() ?? '';

      Uint8List? pdfBytes;
      if (filePath.startsWith('content://')) {
        final nativeBytes = await _nativeChannel.invokeMethod<Uint8List>(
          'readContentUriBytes',
          {'uri': filePath},
        );
        if (nativeBytes != null && nativeBytes.isNotEmpty) {
          pdfBytes = nativeBytes;
        }
      } else if (filePath.isNotEmpty) {
        final file = File(filePath);
        if (file.existsSync()) {
          pdfBytes = await file.readAsBytes();
        }
      }

      if (pdfBytes == null || pdfBytes.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF7F1D1D),
            behavior: SnackBarBehavior.floating,
            content: Text(
              'PDF dosyası okunamadı. Lütfen başka bir PDF seçin.',
              style: TextStyle(color: Colors.white),
            ),
          ),
        );
        return;
      }

      if (!mounted) return;
      _showLoadingOverlay('PDF Dosyası FastAPI + RAG ile Analiz Ediliyor...');
      try {
        final apiRes = await LegalApiService.instance.analyzePdf(
          bytes: pdfBytes,
          fileName: rawName,
        );
        if (mounted) Navigator.of(context, rootNavigator: true).pop();
        final newDoc = DocumentItem.fromApiResponse(
          apiRes,
          imagePath: imagePath.isNotEmpty ? imagePath : null,
          fallbackFileName: rawName,
        );
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => CelseAIReportPage(
              document: newDoc,
              isSaved: false,
              onSaveDocument: _saveDocumentToStorage,
            ),
          ),
        );
      } catch (e) {
        if (mounted) Navigator.of(context, rootNavigator: true).pop();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF7F1D1D),
            behavior: SnackBarBehavior.floating,
            content: Text(
              'FastAPI (/analyze-pdf) bağlantı hatası: $e',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF7F1D1D),
          behavior: SnackBarBehavior.floating,
          content: Text(
            'PDF seçim hatası: $e',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }
  }

  Future<void> _pickNativeGalleryImage() async {
    try {
      final res =
          await _nativeChannel.invokeMapMethod<String, dynamic>('pickImage');
      if (res == null) return;
      final rawName = (res['name'] as String?) ?? 'Galeri_Tutanak.jpg';
      final imagePath = (res['imagePath'] as String?)?.trim() ?? '';
      var ocrExcerpt = (res['excerpt'] as String?)?.trim() ?? '';

      if (!mounted) return;
      _showLoadingOverlay('Belge okunuyor ve analiz ediliyor...');

      if (ocrExcerpt.isEmpty && imagePath.isNotEmpty) {
        final recognized = await _nativeChannel.invokeMethod<String>(
          'recognizeTextFromPath',
          {'path': imagePath},
        );
        if (recognized != null && recognized.trim().isNotEmpty) {
          ocrExcerpt = recognized.trim();
        }
      }

      ocrExcerpt = ocrExcerpt.trim();
      if (ocrExcerpt.length < 15) {
        if (mounted) Navigator.of(context, rootNavigator: true).pop();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF7F1D1D),
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Fotoğraftan yeterli metin okunamadı, lütfen belgeyi daha net ve aydınlık çekin.',
              style: TextStyle(color: Colors.white),
            ),
          ),
        );
        return;
      }

      final apiRes = await LegalApiService.instance.analyzeText(
        text: ocrExcerpt,
        sayfaSayisi: 1,
      );
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      final newDoc = DocumentItem.fromApiResponse(
        apiRes,
        imagePath: imagePath.isNotEmpty ? imagePath : null,
        fallbackFileName: rawName,
      );
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => CelseAIReportPage(
            document: newDoc,
            isSaved: false,
            onSaveDocument: _saveDocumentToStorage,
          ),
        ),
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF7F1D1D),
          behavior: SnackBarBehavior.floating,
          content: Text(
            e.message ?? 'Hata: ${e.code}',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    } catch (e) {
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF7F1D1D),
          behavior: SnackBarBehavior.floating,
          content: Text(
            'FastAPI (/analyze-text) bağlantı hatası: $e',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeModeNotifier,
      builder: (context, themeMode, _) {
        final isDark = themeMode == ThemeMode.dark;
        final bgColor =
            isDark ? AppTheme.primaryNavy : AppTheme.lightBackground;

        return Scaffold(
          backgroundColor: bgColor,
          extendBody: true,
          body: Stack(
            fit: StackFit.expand,
            children: [
              if (isDark) ...[
                Positioned(
                  top: -70,
                  left: -50,
                  child: IgnorePointer(
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppTheme.bordeaux.withValues(alpha: 0.16),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 220,
                  right: -80,
                  child: IgnorePointer(
                    child: Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppTheme.courtroomGold.withValues(alpha: 0.08),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              SafeArea(
                bottom: false,
                child: StreamBuilder<List<DocumentItem>>(
                  stream: _cloudDocumentsStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      _recentDocuments
                        ..clear()
                        ..addAll(snapshot.data!);
                    }
                    return PageView(
                      controller: _tabPageController,
                      physics: const BouncingScrollPhysics(),
                      onPageChanged: (index) {
                        if (_currentTabIndex != index) {
                          HapticFeedback.selectionClick();
                          setState(() => _currentTabIndex = index);
                        }
                      },
                      children: [
                        _buildHomeTab(isDark),
                        _buildArchiveTab(isDark),
                        _buildProfileTab(isDark),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildModernTabBar(isDark),
        );
      },
    );
  }

  Widget _buildHomeTab(bool isDark) {
    final laws = _filteredLawArticles;
    final textPrimary = isDark ? AppTheme.textLight : AppTheme.lightInkPrimary;
    final textSecondary =
        isDark ? AppTheme.textMuted : AppTheme.lightInkSecondary;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hoş Geldiniz,',
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _userName,
                          maxLines: 1,
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    AppTheme.toggleTheme();
                  },
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.secondaryNavy : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : Colors.black.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Icon(
                      isDark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                      color: isDark
                          ? Colors.amberAccent
                          : const Color(0xFF0F172A),
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                GestureDetector(
                  onTap: () => _selectTab(2),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.85),
                        width: 1.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFD4AF37).withValues(alpha: 0.25),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Transform.scale(
                        scale: 1.45,
                        child: Image.asset(
                          'assets/images/adalet-terazisi-yuvarlak-cam-tablo-gla-f5c4d2.jpg',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(
                            child: Icon(
                              Icons.balance_rounded,
                              color: Color(0xFFD4AF37),
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
            child: _buildStatsStrip(isDark),
          ),
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: _buildActionTile(
                    icon: Icons.document_scanner_rounded,
                    badgeText: 'Çoklu OCR',
                    ctaText: 'Kamerayı Aç',
                    title: 'Kameradan\nTara',
                    subtitle: 'Çoklu Sayfa Tarama',
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF7F1D1D), Color(0xFF991B1B)],
                    ),
                    borderColor: isDark
                        ? AppTheme.bordeauxLight.withValues(alpha: 0.65)
                        : AppTheme.bordeauxDark.withValues(alpha: 0.45),
                    accentColor:
                        isDark ? AppTheme.courtroomGoldBright : Colors.white,
                    titleColor: Colors.white,
                    subtitleColor: Colors.white.withValues(alpha: 0.86),
                    badgeBgColor: Colors.white.withValues(alpha: 0.16),
                    badgeBorderColor: Colors.white.withValues(alpha: 0.34),
                    iconBoxBgColor: Colors.white.withValues(alpha: 0.16),
                    iconBoxBorderColor: Colors.white.withValues(alpha: 0.32),
                    shadowColor: AppTheme.bordeauxDark
                        .withValues(alpha: isDark ? 0.36 : 0.24),
                    onTap: _openCameraScan,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildActionTile(
                    icon: Icons.upload_file_rounded,
                    badgeText: 'PDF & Galeri',
                    ctaText: 'Belge / Görsel',
                    title: 'PDF /\nFotoğraf Ekle',
                    subtitle: 'PDF veya Galeriden Seç',
                    gradient: isDark
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF181B20), Color(0xFF181B20)],
                          )
                        : const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
                          ),
                    borderColor: isDark
                        ? AppTheme.darkBorder
                        : AppTheme.lightBorder,
                    accentColor: isDark
                        ? const Color(0xFFEF4444)
                        : AppTheme.bordeaux,
                    titleColor: isDark
                        ? AppTheme.textLight
                        : AppTheme.lightInkPrimary,
                    subtitleColor: isDark
                        ? AppTheme.textMuted
                        : AppTheme.lightInkSecondary,
                    badgeBgColor: AppTheme.bordeaux
                        .withValues(alpha: isDark ? 0.20 : 0.10),
                    badgeBorderColor: AppTheme.bordeaux
                        .withValues(alpha: isDark ? 0.42 : 0.25),
                    iconBoxBgColor: AppTheme.bordeaux
                        .withValues(alpha: isDark ? 0.20 : 0.10),
                    iconBoxBorderColor: AppTheme.bordeaux
                        .withValues(alpha: isDark ? 0.42 : 0.25),
                    shadowColor: Colors.black
                        .withValues(alpha: isDark ? 0.22 : 0.05),
                    onTap: _openUploadSheet,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 14)),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _buildQuickTextAnalysisCard(isDark),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 24)),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hızlı Mevzuat & Kritik Maddeler',
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Duruşma ve dosya inceleme anında hızlı kanun erişimi',
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.courtroomRed.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.courtroomRed.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    '${laws.length} Madde',
                    style: TextStyle(
                      color: isDark
                          ? AppTheme.courtroomRose
                          : AppTheme.courtroomRed,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 12)),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? AppTheme.secondaryNavy : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
                ),
                boxShadow: isDark
                    ? null
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: TextField(
                onChanged: (val) => setState(() => _lawSearchQuery = val),
                style: TextStyle(color: textPrimary, fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'Kanun veya madde ara',
                  hintStyle: TextStyle(color: textSecondary, fontSize: 12.5),
                  prefixIcon: Icon(
                    Icons.gavel_rounded,
                    color: isDark
                        ? AppTheme.courtroomGold
                        : AppTheme.bordeaux,
                    size: 20,
                  ),
                  fillColor: Colors.transparent,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                ),
              ),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 12)),

        SliverToBoxAdapter(
          child: SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: LegislationRepository.lawCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final lawCode = LegislationRepository.lawCategories[index];
                final isSelected = _selectedLawCode == lawCode;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedLawCode = lawCode);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.bordeauxDark
                          : (isDark ? AppTheme.secondaryNavy : Colors.white),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.bordeauxLight
                            : (isDark
                                ? AppTheme.darkBorder
                                : AppTheme.lightBorder),
                      ),
                    ),
                    child: Text(
                      lawCode,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSelected ? Colors.white : textSecondary,
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 14)),

        if (laws.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.secondaryNavy : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.06),
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.search_off_rounded,
                      color: textSecondary,
                      size: 32,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Aramanızla eşleşen kanun maddesi bulunamadı.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _buildLawArticleCard(laws[index], isDark),
                childCount: laws.length,
              ),
            ),
          ),

        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }

  Widget _buildArchiveTab(bool isDark) {
    final docs = _filteredDocuments;
    final textPrimary = isDark ? AppTheme.textLight : AppTheme.lightInkPrimary;
    final textSecondary =
        isDark ? AppTheme.textMuted : AppTheme.lightInkSecondary;
    final cardColor = isDark ? AppTheme.secondaryNavy : Colors.white;
    final borderColor = isDark ? AppTheme.darkBorder : AppTheme.lightBorder;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Evrak Arşivi',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Toplam ${_recentDocuments.length} kayıtlı hukuki belge',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: _openUploadSheet,
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: const Text('Dosya Yükle'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.bordeauxDark,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(118, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              style: TextStyle(color: textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Dava adı, müvekkil veya kategori ara...',
                hintStyle: TextStyle(color: textSecondary, fontSize: 13.5),
                prefixIcon: Icon(Icons.search_rounded, color: textSecondary),
                fillColor: Colors.transparent,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = _selectedCategory == category;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedCategory = category);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.bordeauxDark
                          : (isDark ? AppTheme.secondaryNavy : Colors.white),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.bordeauxLight
                            : borderColor,
                      ),
                    ),
                    child: Text(
                      category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSelected ? Colors.white : textSecondary,
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          Expanded(
            child: docs.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: 115),
                      child: _buildEmptyDocumentsState(isDark),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 115),
                    physics: const BouncingScrollPhysics(),
                    itemCount: docs.length,
                    itemBuilder: (context, index) =>
                        _buildDocumentTile(docs[index], isDark),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileTab(bool isDark) {
    final textPrimary = isDark ? AppTheme.textLight : AppTheme.lightInkPrimary;
    final textSecondary =
        isDark ? AppTheme.textMuted : AppTheme.lightInkSecondary;
    final cardColor = isDark ? AppTheme.secondaryNavy : Colors.white;
    final borderColor = isDark ? AppTheme.darkBorder : AppTheme.lightBorder;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Profil & Ayarlar',
            style: TextStyle(
              color: textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: isDark
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF7F1D1D), Color(0xFF181B20)],
                    )
                  : const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF7F1D1D), Color(0xFF450A0A)],
                    ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppTheme.courtroomGold.withValues(alpha: 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.bordeauxDark
                      .withValues(alpha: isDark ? 0.30 : 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFD4AF37),
                          width: 2,
                        ),
                      ),
                      child: ClipOval(
                        child: Transform.scale(
                          scale: 1.45,
                          child: Image.asset(
                            'assets/images/adalet-terazisi-yuvarlak-cam-tablo-gla-f5c4d2.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Center(
                              child: Icon(
                                Icons.balance_rounded,
                                color: Color(0xFFD4AF37),
                                size: 28,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              _userName,
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _userEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppTheme.accentCyan.withValues(alpha: 0.16)
                                  : Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(8),
                              border: isDark
                                  ? null
                                  : Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.35),
                                    ),
                            ),
                            child: Text(
                              _baroInfo,
                              style: TextStyle(
                                color:
                                    isDark ? AppTheme.accentCyan : Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _showEditProfileDialog,
                      icon: const Icon(
                        Icons.edit_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          Text(
                            '${_recentDocuments.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Kayıtlı Evrak',
                            style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                      Column(
                        children: [
                          Text(
                            '$_totalScannedPages',
                            style: const TextStyle(
                              color: Color(0xFF34D399),
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Toplam Sayfa',
                            style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                      const Column(
                        children: [
                          Text(
                            'Pro AI',
                            style: TextStyle(
                              color: Color(0xFFFBBF24),
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Hukuk Asistanı',
                            style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Text(
            'Görünüm & Ana Tema',
            style: TextStyle(
              color: textPrimary,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildThemeOptionCard(
                    title: 'Koyu Tema',
                    subtitle: 'Gece Laciverti',
                    icon: Icons.dark_mode_rounded,
                    selected: isDark,
                    isDark: isDark,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      AppTheme.setDark(true);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildThemeOptionCard(
                    title: 'Açık Tema',
                    subtitle: 'Aydınlık Görünüm',
                    icon: Icons.light_mode_rounded,
                    selected: !isDark,
                    isDark: isDark,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      AppTheme.setDark(false);
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Text(
            'Uygulama Ayarları',
            style: TextStyle(
              color: textPrimary,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Material(
              color: cardColor,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: borderColor),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    value: _autoOcrEnabled,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppTheme.bordeauxDark,
                    onChanged: (v) => setState(() => _autoOcrEnabled = v),
                    secondary: Icon(
                      Icons.document_scanner_rounded,
                      color: isDark
                          ? const Color(0xFFEF4444)
                          : AppTheme.bordeaux,
                    ),
                    title: Text(
                      'Otomatik OCR Metin Çözümleme',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Kamera ile çekilen belgeleri anında metne dönüştür',
                      style: TextStyle(color: textSecondary, fontSize: 12),
                    ),
                  ),
                  Divider(height: 1, color: borderColor),
                  SwitchListTile(
                    value: _notificationsEnabled,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppTheme.bordeauxDark,
                    onChanged: (v) => setState(() => _notificationsEnabled = v),
                    secondary: Icon(
                      Icons.notifications_active_rounded,
                      color: isDark
                          ? AppTheme.courtroomGold
                          : AppTheme.courtroomAmber,
                    ),
                    title: Text(
                      'Süre & Celse Hatırlatıcıları',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Kesin süre ve itiraz tarihleri için bildirim al',
                      style: TextStyle(color: textSecondary, fontSize: 12),
                    ),
                  ),
                  Divider(height: 1, color: borderColor),
                  ListTile(
                    onTap: _showEditProfileDialog,
                    leading: const Icon(
                      Icons.person_rounded,
                      color: Color(0xFFD4AF37),
                    ),
                    title: Text(
                      'Avukat & Baro Bilgilerini Güncelle',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          ElevatedButton.icon(
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded, size: 20),
            label: const Text(
              'Hesaptan Çıkış Yap',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.bordeauxDark,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOptionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final textPrimary = isDark ? AppTheme.textLight : AppTheme.lightInkPrimary;
    final textSecondary =
        isDark ? AppTheme.textMuted : AppTheme.lightInkSecondary;
    final activeBorder = isDark ? AppTheme.bordeauxLight : AppTheme.bordeauxDark;
    final activeIcon = isDark ? AppTheme.courtroomGold : AppTheme.bordeauxDark;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.bordeauxDark.withValues(alpha: isDark ? 0.28 : 0.08)
              : (isDark ? AppTheme.primaryNavy : AppTheme.lightBackground),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? activeBorder
                : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  icon,
                  color: selected ? activeIcon : textSecondary,
                  size: 22,
                ),
                if (selected)
                  Icon(
                    Icons.check_circle_rounded,
                    color: activeIcon,
                    size: 18,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                color: textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                color: textSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernTabBar(bool isDark) {
    final bgColor =
        isDark ? AppTheme.primaryNavy : AppTheme.lightBackground;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            bgColor.withValues(alpha: 0.0),
            bgColor.withValues(alpha: 0.88),
            bgColor,
          ],
          stops: const [0.0, 0.35, 1.0],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                height: 68,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppTheme.secondaryNavy.withValues(alpha: 0.96)
                      : Colors.white.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isDark
                        ? AppTheme.darkBorder
                        : AppTheme.lightBorder,
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color:
                          Colors.black.withValues(alpha: isDark ? 0.52 : 0.10),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final tabWidth = constraints.maxWidth / 3;
                    return Stack(
                      children: [
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 380),
                          curve: Curves.easeOutBack,
                          left: _currentTabIndex * tabWidth,
                          top: 0,
                          bottom: 0,
                          width: tabWidth,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF881337),
                                  Color(0xFF991B1B),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: AppTheme.courtroomGold
                                    .withValues(alpha: 0.35),
                                width: 1.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.bordeauxDark
                                      .withValues(alpha: 0.42),
                                  blurRadius: 14,
                                  spreadRadius: 0.5,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Container(
                                width: 26,
                                height: 3,
                                margin: const EdgeInsets.only(top: 3),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(2),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.white.withValues(alpha: 0.7),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            _buildTabBarItem(
                              index: 0,
                              icon: Icons.home_rounded,
                              label: 'Ana Sayfa',
                              isDark: isDark,
                            ),
                            _buildTabBarItem(
                              index: 1,
                              icon: Icons.folder_copy_rounded,
                              label: 'Evraklarım',
                              isDark: isDark,
                            ),
                            _buildTabBarItem(
                              index: 2,
                              icon: Icons.person_rounded,
                              label: 'Profil',
                              isDark: isDark,
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabBarItem({
    required int index,
    required IconData icon,
    required String label,
    required bool isDark,
  }) {
    final isSelected = _currentTabIndex == index;
    final inactiveColor =
        isDark ? AppTheme.textMuted : const Color(0xFF64748B);

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _selectTab(index),
        child: SizedBox(
          height: double.infinity,
          child: AnimatedScale(
            scale: isSelected ? 1.05 : 0.96,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            child: AnimatedSlide(
              offset: Offset(0, isSelected ? -0.02 : 0.0),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedRotation(
                    turns: isSelected ? 0.0 : -0.02,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutBack,
                    child: Icon(
                      icon,
                      size: 20,
                      color: isSelected ? Colors.white : inactiveColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 240),
                      style: TextStyle(
                        color: isSelected ? Colors.white : inactiveColor,
                        fontSize: isSelected ? 12.8 : 12.2,
                        fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatsStrip(bool isDark) {
    final textPrimary = isDark ? AppTheme.textLight : AppTheme.lightInkPrimary;
    final textSecondary =
        isDark ? AppTheme.textMuted : AppTheme.lightInkSecondary;

    Widget item({
      required IconData icon,
      required Color color,
      required String value,
      required String label,
    }) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, color: color, size: 15),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value,
                        maxLines: 1,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget divider() {
      return Container(
        width: 1,
        height: 36,
        color: isDark
            ? Colors.white.withValues(alpha: 0.09)
            : Colors.black.withValues(alpha: 0.08),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.secondaryNavy : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          item(
            icon: Icons.folder_special_rounded,
            color: isDark ? const Color(0xFFEF4444) : AppTheme.bordeaux,
            value: '${_recentDocuments.length}',
            label: 'Toplam Evrak',
          ),
          divider(),
          item(
            icon: Icons.auto_stories_rounded,
            color: isDark ? AppTheme.courtroomGold : AppTheme.courtroomAmber,
            value: '$_totalScannedPages',
            label: 'Taranan Sayfa',
          ),
          divider(),
          item(
            icon: Icons.auto_awesome_rounded,
            color: isDark ? AppTheme.courtroomGoldBright : AppTheme.courtroomAmber,
            value: 'Aktif',
            label: 'Yapay Zeka',
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String badgeText,
    required String ctaText,
    required String title,
    required String subtitle,
    required LinearGradient gradient,
    required Color borderColor,
    required Color accentColor,
    required Color titleColor,
    required Color subtitleColor,
    required Color badgeBgColor,
    required Color badgeBorderColor,
    required Color iconBoxBgColor,
    required Color iconBoxBorderColor,
    required Color shadowColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 174,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: borderColor, width: 1.3),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -14,
                bottom: -14,
                child: IgnorePointer(
                  child: Icon(
                    icon,
                    size: 96,
                    color: accentColor.withValues(alpha: 0.08),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: iconBoxBgColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: iconBoxBorderColor,
                              width: 0.9,
                            ),
                          ),
                          child: Icon(icon, color: accentColor, size: 22),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBgColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: badgeBorderColor,
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            badgeText,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                            height: 1.18,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: subtitleColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              ctaText,
                              style: TextStyle(
                                color: accentColor,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: accentColor,
                              size: 13,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickTextAnalysisCard(bool isDark) {
    final textPrimary = isDark ? AppTheme.textLight : AppTheme.lightInkPrimary;
    final textSecondary =
        isDark ? AppTheme.textMuted : AppTheme.lightInkSecondary;
    final accent = isDark ? AppTheme.courtroomGold : AppTheme.courtroomAmber;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          _openTextAnalyzeSheet();
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.secondaryNavy : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.05),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: accent.withValues(alpha: isDark ? 0.40 : 0.30),
                  ),
                ),
                child: Icon(
                  Icons.edit_note_rounded,
                  color: accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Metin ile Hızlı Analiz',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Dilekçe veya olay metni yapıştırarak analiz et',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.16 : 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: accent,
                  size: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLawArticleCard(LawArticle article, bool isDark) {
    final cardColor = isDark ? AppTheme.secondaryNavy : Colors.white;
    final borderColor = isDark ? AppTheme.darkBorder : AppTheme.lightBorder;
    final textPrimary = isDark ? AppTheme.textLight : AppTheme.lightInkPrimary;
    final textSecondary =
        isDark ? AppTheme.textMuted : AppTheme.lightInkSecondary;
    final badgeAccent =
        isDark ? AppTheme.courtroomGold : AppTheme.courtroomAmber;

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            _openLawReaderSheet(article);
          },
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor, width: 1.1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeAccent
                            .withValues(alpha: isDark ? 0.18 : 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: badgeAccent.withValues(alpha: 0.42),
                        ),
                      ),
                      child: Text(
                        article.badgeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: badgeAccent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        article.lawFullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.menu_book_rounded,
                      color: isDark
                          ? const Color(0xFFEF4444)
                          : AppTheme.bordeaux,
                      size: 18,
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  article.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  article.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openLawReaderSheet(LawArticle article) {
    final isDark = AppTheme.isDark;
    final sheetBg = isDark ? AppTheme.secondaryNavy : Colors.white;
    final textPrimary = isDark ? AppTheme.textLight : AppTheme.lightInkPrimary;
    final textSecondary =
        isDark ? AppTheme.textMuted : AppTheme.lightInkSecondary;
    final accent = isDark ? AppTheme.courtroomGold : AppTheme.courtroomAmber;
    double fontSize = 15.5;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              expand: false,
              builder: (context, scrollController) {
                return Container(
                  decoration: BoxDecoration(
                    color: sheetBg,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(28)),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.4),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: textSecondary.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                article.badgeLabel,
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              tooltip: 'Yazıyı Küçült',
                              onPressed: () {
                                setModalState(() {
                                  fontSize = (fontSize - 1.5).clamp(12.5, 24.0);
                                });
                              },
                              icon: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : Colors.black.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'A-',
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Yazıyı Büyüt',
                              onPressed: () {
                                setModalState(() {
                                  fontSize = (fontSize + 1.5).clamp(12.5, 24.0);
                                });
                              },
                              icon: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : Colors.black.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'A+',
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scrollController,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(22, 4, 22, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                article.lawFullName,
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                article.title,
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppTheme.primaryNavy
                                      : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : Colors.black.withValues(alpha: 0.07),
                                  ),
                                ),
                                child: SelectableText(
                                  article.fullText,
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: fontSize,
                                    height: 1.65,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                          child: SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                HapticFeedback.lightImpact();
                                final copyText =
                                    '${article.lawFullName} - ${article.badgeLabel} (${article.title})\n\n${article.fullText}';
                                await Clipboard.setData(
                                  ClipboardData(text: copyText),
                                );
                                if (!sheetCtx.mounted) return;
                                Navigator.pop(sheetCtx);
                                if (!mounted) return;
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: const Color(0xFF1E293B),
                                    behavior: SnackBarBehavior.floating,
                                    content: Text(
                                      '${article.badgeLabel} metni panoya kopyalandı.',
                                      style:
                                          const TextStyle(color: Colors.white),
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              label: const Text(
                                'Metni Kopyala',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.bordeauxDark,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyDocumentsState(bool isDark) {
    final cardColor = isDark ? AppTheme.secondaryNavy : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? AppTheme.textMuted : const Color(0xFF64748B);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.07),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.accentCyan.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.folder_open_rounded,
              color: AppTheme.accentCyan,
              size: 30,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Henüz Kayıtlı Evrak Bulunmuyor',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textPrimary,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Kameradan tarayarak, PDF/fotoğraf yükleyerek veya metin yapıştırarak ilk yapay zeka hukuk analizinizi başlatıp kaydedebilirsiniz.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textSecondary,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentTile(DocumentItem doc, bool isDark) {
    final textPrimary = isDark ? AppTheme.textLight : AppTheme.lightInkPrimary;
    final textSecondary =
        isDark ? AppTheme.textMuted : AppTheme.lightInkSecondary;
    final cardColor = isDark ? AppTheme.secondaryNavy : Colors.white;
    final catColor = _categoryColor(doc.category);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: ValueKey('doc_${doc.id}'),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) => _confirmDeleteDocument(doc),
        onDismissed: (_) => _deleteDocumentFromStorage(doc),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(
            color: const Color(0xFFEF4444).withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFEF4444).withValues(alpha: 0.45),
              width: 1,
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Sil',
                style: TextStyle(
                  color: Color(0xFFF87171),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 6),
              Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFF87171),
                size: 22,
              ),
            ],
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => CelseAIReportPage(
                    document: doc,
                    isSaved: true,
                    onSaveDocument: _saveDocumentToStorage,
                    onDeleteDocument: _deleteDocumentFromStorage,
                  ),
                ),
              );
            },
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.06),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.05),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: catColor.withValues(alpha: 0.30),
                      ),
                    ),
                    child: (doc.imagePath != null && doc.imagePath!.isNotEmpty)
                        ? Image.file(
                            File(doc.imagePath!),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Center(
                              child: Icon(
                                Icons.description_rounded,
                                color: catColor,
                                size: 22,
                              ),
                            ),
                          )
                        : Center(
                            child: Icon(
                              Icons.description_rounded,
                              color: catColor,
                              size: 22,
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doc.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.1,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          doc.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: catColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  doc.category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: catColor,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 11,
                              color: AppTheme.textDim.withValues(alpha: 0.9),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                doc.date,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textDim,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                doc.isTextAnalysis
                                    ? '• Metin Analizi'
                                    : '• ${doc.pageCount} syf',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: doc.isTextAnalysis
                                      ? (isDark
                                          ? AppTheme.courtroomGold
                                          : AppTheme.courtroomAmber)
                                      : AppTheme.textDim,
                                  fontSize: 11,
                                  fontWeight: doc.isTextAnalysis
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.04),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: textSecondary,
                      size: 19,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CameraScanPage extends StatefulWidget {
  final Function(DocumentItem) onDocumentScanned;
  const CameraScanPage({super.key, required this.onDocumentScanned});

  @override
  State<CameraScanPage> createState() => _CameraScanPageState();
}

class _CameraScanPageState extends State<CameraScanPage>
    with SingleTickerProviderStateMixin {
  static const MethodChannel _cameraChannel =
      MethodChannel('dava_zekasi/camera_control');

  bool _isMultiPage = false;
  bool _isFlashOn = false;
  bool _isFrontCamera = false;
  bool _isScanning = false;
  bool _nativeCameraReady = false;
  int? _androidTextureId;
  late final AnimationController _scanLineController;

  @override
  void initState() {
    super.initState();
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _initNativeCamera();
  }

  Future<void> _initNativeCamera() async {
    try {
      final ok = await _cameraChannel.invokeMethod<bool>('startCamera');
      int? texId;
      if (ok == true &&
          !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android) {
        texId = await _cameraChannel.invokeMethod<int>('getTextureId');
      }
      if (mounted) {
        setState(() {
          _nativeCameraReady = ok == true;
          _androidTextureId = texId;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _nativeCameraReady = false);
      }
    }
  }

  Future<void> _toggleCameraDirection() async {
    HapticFeedback.selectionClick();
    try {
      final pos = await _cameraChannel.invokeMethod<String>('switchCamera');
      if (mounted) {
        setState(() => _isFrontCamera = (pos == 'front'));
      }
    } catch (_) {
      setState(() => _isFrontCamera = !_isFrontCamera);
    }
  }

  Future<void> _toggleFlash() async {
    HapticFeedback.selectionClick();
    final next = !_isFlashOn;
    try {
      final state = await _cameraChannel.invokeMethod<bool>(
        'setFlash',
        {'enabled': next},
      );
      if (mounted) {
        setState(() => _isFlashOn = state ?? next);
      }
    } catch (_) {
      setState(() => _isFlashOn = next);
    }
  }

  @override
  void dispose() {
    _cameraChannel.invokeMethod('stopCamera').ignore();
    _scanLineController.dispose();
    super.dispose();
  }

  Future<void> _captureDocument() async {
    if (_isScanning) return;
    HapticFeedback.heavyImpact();
    setState(() => _isScanning = true);

    String? capturedPath;
    try {
      capturedPath = await _cameraChannel.invokeMethod<String>('capturePhoto');
    } catch (_) {
      capturedPath = null;
    }

    final pageCount = _isMultiPage ? 3 : 1;
    const sampleOcrText =
        'İSTANBUL NÖBETÇİ İŞ MAHKEMESİ HAKİMLİĞİNE. '
        'DAVACI: Ahmet Yılmaz. DAVALI: ABC Teknoloji A.Ş. '
        'KONU: İş sözleşmesinin işveren tarafından haklı ve geçerli bir neden olmaksızın '
        'feshedilmesi nedeniyle kıdem tazminatı, ihbar tazminatı, fazla mesai ücreti ve '
        'yıllık izin alacaklarının tahsili talebidir.';

    try {
      final apiRes = await LegalApiService.instance.analyzeText(
        text: sampleOcrText,
        sayfaSayisi: pageCount,
      );
      if (!mounted) return;
      final scannedDoc = DocumentItem.fromApiResponse(
        apiRes,
        imagePath: (capturedPath != null && capturedPath.isNotEmpty)
            ? capturedPath
            : null,
        fallbackFileName: _isMultiPage
            ? 'Kamera Taraması (Çoklu Sayfa)'
            : 'Kamera Taraması (Tek Sayfa)',
      );
      widget.onDocumentScanned(scannedDoc);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => CelseAIReportPage(document: scannedDoc),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isScanning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF7F1D1D),
          content: Text(
            'FastAPI (/analyze-text) bağlantı hatası: $e',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }
  }

  Future<void> _pickGalleryFromCamera() async {
    if (_isScanning) return;
    HapticFeedback.selectionClick();
    try {
      final res =
          await _cameraChannel.invokeMapMethod<String, dynamic>('pickImage');
      if (res == null || !mounted) return;
      final rawName = (res['name'] as String?) ?? 'Galeri_Belgesi.jpg';
      final imagePath = (res['imagePath'] as String?)?.trim() ?? '';
      final ocrExcerpt = (res['excerpt'] as String?)?.trim() ?? '';
      final textToSend = ocrExcerpt.isNotEmpty
          ? ocrExcerpt
          : 'Kira sözleşmesi uyarınca ödenmeyen kira bedellerinin 30 günlük yasal süre içerisinde ödenmesi, aksi halde tahliye davası açılacağına ilişkin ihtarname ($rawName).';

      setState(() => _isScanning = true);
      final apiRes = await LegalApiService.instance.analyzeText(
        text: textToSend,
        sayfaSayisi: 1,
      );
      if (!mounted) return;
      final doc = DocumentItem.fromApiResponse(
        apiRes,
        imagePath: imagePath.isNotEmpty ? imagePath : null,
        fallbackFileName: rawName,
      );
      widget.onDocumentScanned(doc);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => CelseAIReportPage(document: doc),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isScanning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF7F1D1D),
          content: Text(
            'FastAPI (/analyze-text) bağlantı hatası: $e',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
            const Positioned.fill(
              child: UiKitView(
                viewType: 'dava_zekasi/native_camera',
              ),
            )
          else if (!kIsWeb &&
              defaultTargetPlatform == TargetPlatform.android &&
              _androidTextureId != null)
            Positioned.fill(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: 720,
                  height: 1280,
                  child: Texture(textureId: _androidTextureId!),
                ),
              ),
            ),

          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.55),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.75),
                    ],
                    stops: const [0.0, 0.2, 0.75, 1.0],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildTopIconButton(
                        icon: Icons.close_rounded,
                        onTap: () => Navigator.pop(context),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Color(0xFF22C55E),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              _isFrontCamera
                                  ? 'Ön Kamera Aktif'
                                  : 'Arka Kamera Aktif',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildTopIconButton(
                        icon: _isFlashOn
                            ? Icons.flash_on_rounded
                            : Icons.flash_off_rounded,
                        iconColor:
                            _isFlashOn ? Colors.amberAccent : Colors.white,
                        onTap: _toggleFlash,
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 16,
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            if (!_nativeCameraReady)
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.12),
                                    ),
                                  ),
                                  child: const Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.cameraswitch_rounded,
                                        color: AppTheme.accentCyan,
                                        size: 36,
                                      ),
                                      SizedBox(height: 10),
                                      Text(
                                        'Canlı Kamera Önizlemesi',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(height: 6),
                                      Text(
                                        'Evrakı yeşil çerçeve içerisine hizalayıp çekim yapabilirsiniz.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: AppTheme.textMuted,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            AnimatedBuilder(
                              animation: _scanLineController,
                              builder: (context, _) {
                                final topPos = 12 +
                                    (_scanLineController.value *
                                        (constraints.maxHeight - 28));
                                return Positioned(
                                  top: topPos,
                                  left: 10,
                                  right: 10,
                                  child: Container(
                                    height: 2.5,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF22C55E),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF22C55E)
                                              .withValues(alpha: 0.8),
                                          blurRadius: 12,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),

                            CustomPaint(
                              painter: _ScannerBracketPainter(),
                              child: const SizedBox.expand(),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 12),
                  child: Text(
                    _isScanning
                        ? 'Belge taranıyor ve OCR ile çözümleniyor...'
                        : 'Evrakı yeşil çerçeve içerisine hizalayın',
                    style: TextStyle(
                      color: _isScanning
                          ? const Color(0xFF34D399)
                          : Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                Container(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B1324).withValues(alpha: 0.92),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    border: Border(
                      top: BorderSide(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryNavy,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildModePill(
                              title: 'Tek Sayfa',
                              selected: !_isMultiPage,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _isMultiPage = false);
                              },
                            ),
                            _buildModePill(
                              title: 'Çoklu Sayfa',
                              selected: _isMultiPage,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _isMultiPage = true);
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          GestureDetector(
                            onTap: _pickGalleryFromCamera,
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: AppTheme.secondaryNavy,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.12),
                                ),
                              ),
                              child: const Icon(
                                Icons.photo_library_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),

                          GestureDetector(
                            onTap: _captureDocument,
                            child: Container(
                              width: 74,
                              height: 74,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppTheme.accentCyan,
                                  width: 3.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.accentCyan
                                        .withValues(alpha: 0.35),
                                    blurRadius: 16,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.all(5),
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: _isScanning
                                    ? const Padding(
                                        padding: EdgeInsets.all(16),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Color(0xFF0F172A),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.camera_alt_rounded,
                                        color: Color(0xFF0F172A),
                                        size: 26,
                                      ),
                              ),
                            ),
                          ),

                          GestureDetector(
                            onTap: _toggleCameraDirection,
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: AppTheme.secondaryNavy,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.12),
                                ),
                              ),
                              child: const Icon(
                                Icons.cameraswitch_rounded,
                                color: Colors.white,
                                size: 23,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopIconButton({
    required IconData icon,
    required VoidCallback onTap,
    Color iconColor = Colors.white,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: Icon(icon, color: iconColor, size: 21),
      ),
    );
  }

  Widget _buildModePill({
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppTheme.accentCyan : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class CelseAIReportPage extends StatefulWidget {
  final DocumentItem document;
  final bool isSaved;
  final Future<void> Function(DocumentItem)? onSaveDocument;
  final Future<void> Function(DocumentItem)? onDeleteDocument;

  const CelseAIReportPage({
    super.key,
    required this.document,
    this.isSaved = false,
    this.onSaveDocument,
    this.onDeleteDocument,
  });

  @override
  State<CelseAIReportPage> createState() => _CelseAIReportPageState();
}

class _CelseAIReportPageState extends State<CelseAIReportPage> {
  late bool _saved;
  bool _isGeneratingPdf = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _saved = widget.isSaved;
  }

  DocumentItem get document => widget.document;

  String _resolveSourceType() {
    if (document.isTextAnalysis) {
      return 'Metin Analizi';
    }
    final sub = document.subtitle.toLowerCase();
    final file = (document.dosyaAdi ?? '').toLowerCase();
    if (file.endsWith('.pdf') || sub.contains('.pdf')) {
      return 'PDF Belgesi (${document.pageCount} Sayfa)';
    }
    if (document.pageCount > 1) {
      return 'Çoklu Kamera Taraması (${document.pageCount} Sayfa)';
    }
    return 'Kamera / Görsel Taraması (${document.pageCount} Sayfa)';
  }


  Future<void> _handleShareReport() async {
    if (_isGeneratingPdf) return;
    HapticFeedback.lightImpact();
    setState(() => _isGeneratingPdf = true);
    try {
      final rawName = AuthService.rememberedUserName?.trim();
      final lawyerName = (rawName != null && rawName.isNotEmpty)
          ? (rawName.toLowerCase().startsWith('av.') ? rawName : 'Av. $rawName')
          : null;
      final reportData = PdfReportData(
        title: document.title,
        category: document.category,
        sourceType: _resolveSourceType(),
        date: document.date,
        summary: document.aiSummary,
        statuteDetails: document.statuteDetails,
        statutes: document.statute,
        risks: document.riskAnalizi,
        recommendations: document.recommendations,
        fileName: document.dosyaAdi,
        lawyerName: lawyerName,
        baroInfo: AuthService.rememberedBaroInfo ?? 'İstanbul Barosu • Dava Zekası',
      );
      await PdfReportService.instance.shareAnalysisPdf(reportData);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF7F1D1D),
          behavior: SnackBarBehavior.floating,
          content: Text(
            'PDF raporu oluşturulamadı: $e',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isGeneratingPdf = false);
      }
    }
  }

  Future<void> _handleSaveReport() async {
    if (_isSaving) return;
    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);
    try {
      if (widget.onSaveDocument != null) {
        await widget.onSaveDocument!(document);
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _saved = true;
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              backgroundColor: Color(0xFF15803D),
              behavior: SnackBarBehavior.floating,
              content: Text(
                'Cihaza kaydedildi.',
                style: TextStyle(color: Colors.white),
              ),
            ),
          );
      }
    }
  }

  Color _riskColor(String seviye) {
    final s = seviye.toLowerCase();
    if (s.contains('yüksek') || s.contains('yuksek')) {
      return const Color(0xFFEF4444);
    }
    if (s.contains('düşük') || s.contains('dusuk')) {
      return const Color(0xFF34D399);
    }
    return const Color(0xFFF59E0B);
  }


  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark;
    final bgColor =
        isDark ? AppTheme.primaryNavy : AppTheme.lightBackground;
    final textPrimary = isDark ? AppTheme.textLight : AppTheme.lightInkPrimary;
    final textSecondary =
        isDark ? AppTheme.textMuted : AppTheme.lightInkSecondary;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Yapay Zeka Analiz Raporu',
          style: TextStyle(
            color: textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF7F1D1D), Color(0xFF181B20)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppTheme.courtroomGold.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color:
                                    AppTheme.accentCyan.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.description_rounded,
                                color: AppTheme.accentCyan,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    document.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    document.isTextAnalysis
                                        ? '${document.category} • Metin Analizi • ${document.date}'
                                        : '${document.category} • ${document.pageCount} Sayfa • ${document.date}',
                                    style: const TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (document.dosyaAdi != null &&
                                      document.dosyaAdi!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Dosya: ${document.dosyaAdi}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.accentCyan,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      if (document.imagePath != null &&
                          document.imagePath!.isNotEmpty) ...[
                        _buildReportCard(
                          isDark: isDark,
                          icon: Icons.image_rounded,
                          iconColor: AppTheme.accentCyan,
                          title: 'Taranan / Yüklenen Belge Önizlemesi',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 280),
                              child: Image.file(
                                File(document.imagePath!),
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      _buildReportCard(
                        isDark: isDark,
                        icon: Icons.summarize_rounded,
                        iconColor: AppTheme.accentCyan,
                        title: 'Dosya Özeti',
                        trailing: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Clipboard.setData(
                              ClipboardData(text: document.aiSummary),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Dosya özeti panoya kopyalandı.'),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.accentCyan.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.copy_rounded,
                                  size: 13,
                                  color: AppTheme.accentCyan,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Kopyala',
                                  style: TextStyle(
                                    color: AppTheme.accentCyan,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        child: Text(
                          document.aiSummary,
                          style: TextStyle(
                            color: isDark
                                ? const Color(0xFFE2E8F0)
                                : const Color(0xFF334155),
                            fontSize: 13.5,
                            height: 1.55,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      if (document.riskAnalizi.isNotEmpty) ...[
                        _buildReportCard(
                          isDark: isDark,
                          icon: Icons.shield_outlined,
                          iconColor: const Color(0xFFEF4444),
                          title: 'Risk Analizi',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: document.riskAnalizi.map((risk) {
                              final rColor = _riskColor(risk.seviye);
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: rColor.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: rColor.withValues(alpha: 0.30),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                rColor.withValues(alpha: 0.18),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Risk Seviyesi: ${risk.seviye}',
                                            style: TextStyle(
                                              color: rColor,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      risk.aciklama,
                                      style: TextStyle(
                                        color: isDark
                                            ? const Color(0xFFE2E8F0)
                                            : const Color(0xFF334155),
                                        fontSize: 13,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      _buildReportCard(
                        isDark: isDark,
                        icon: Icons.gavel_rounded,
                        iconColor: AppTheme.bordeaux,
                        title: 'İlgili Mevzuat & Kanun Maddeleri',
                        child: document.statuteDetails.isNotEmpty
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: document.statuteDetails.map((st) {
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF0B1426)
                                          : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppTheme.accentCyan
                                            .withValues(alpha: 0.22),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Padding(
                                              padding: EdgeInsets.only(top: 2),
                                              child: Icon(
                                                Icons.balance_rounded,
                                                size: 16,
                                                color: AppTheme.accentCyan,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                st.kanunVeMadde,
                                                style: TextStyle(
                                                  color: textPrimary,
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (st.uygulamaYorumu.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            st.uygulamaYorumu,
                                            style: TextStyle(
                                              color: textSecondary,
                                              fontSize: 12.5,
                                              height: 1.45,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
                                }).toList(),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: document.statute
                                    .map(
                                      (item) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 8),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Padding(
                                              padding: EdgeInsets.only(top: 3),
                                              child: Icon(
                                                Icons
                                                    .check_circle_outline_rounded,
                                                size: 16,
                                                color: AppTheme.accentCyan,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                item,
                                                style: TextStyle(
                                                  color: textPrimary,
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                      ),
                      const SizedBox(height: 14),

                      _buildReportCard(
                        isDark: isDark,
                        icon: Icons.tips_and_updates_rounded,
                        iconColor: const Color(0xFFFBBF24),
                        title: 'Strateji Önerileri & Hukuki Uyarılar',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: document.recommendations
                              .map(
                                (rec) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.only(top: 2),
                                        child: Icon(
                                          Icons.warning_amber_rounded,
                                          size: 17,
                                          color: Color(0xFFFBBF24),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          rec,
                                          style: TextStyle(
                                            color: isDark
                                                ? const Color(0xFFE2E8F0)
                                                : const Color(0xFF334155),
                                            fontSize: 13.5,
                                            height: 1.45,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.only(top: 10, bottom: 4),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: OutlinedButton.icon(
                        onPressed: _isGeneratingPdf ? null : _handleShareReport,
                        icon: _isGeneratingPdf
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: isDark
                                      ? AppTheme.courtroomGold
                                      : AppTheme.bordeauxDark,
                                ),
                              )
                            : Icon(
                                Icons.picture_as_pdf_rounded,
                                size: 18,
                                color: isDark
                                    ? AppTheme.courtroomGold
                                    : AppTheme.bordeauxDark,
                              ),
                        label: Text(
                          _isGeneratingPdf ? 'Hazırlanıyor...' : 'PDF Paylaş',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isDark
                                ? AppTheme.courtroomGold
                                : AppTheme.bordeauxDark,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark
                              ? AppTheme.courtroomGold
                              : AppTheme.bordeauxDark,
                          backgroundColor: isDark
                              ? AppTheme.secondaryNavy
                              : Colors.white,
                          minimumSize: const Size(0, 52),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          side: BorderSide(
                            color: isDark
                                ? AppTheme.courtroomGold.withValues(alpha: 0.55)
                                : AppTheme.bordeauxDark.withValues(alpha: 0.45),
                            width: 1.3,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 5,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _handleSaveReport,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                _saved
                                    ? Icons.check_circle_rounded
                                    : Icons.bookmark_add_rounded,
                                size: 18,
                              ),
                        label: Text(
                          _isSaving
                              ? 'Kaydediliyor...'
                              : (_saved ? 'Rapor Kaydedildi' : 'Raporu Kaydet'),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _saved
                              ? const Color(0xFF15803D)
                              : AppTheme.bordeauxDark,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 52),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportCard({
    required bool isDark,
    required IconData icon,
    required Color iconColor,
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.secondaryNavy : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.07),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class DocumentItem {
  final String id;
  final String ownerId;
  final String title;
  final String subtitle;
  final String date;
  final String category;
  final int pageCount;
  final bool isTextAnalysis;
  final String aiSummary;
  final List<String> statute;
  final List<StatuteItem> statuteDetails;
  final List<RiskItem> riskAnalizi;
  final List<String> recommendations;
  final String? imagePath;
  final String? dosyaAdi;

  DocumentItem({
    String? id,
    this.ownerId = '',
    required this.title,
    required this.subtitle,
    required this.date,
    required this.category,
    required this.pageCount,
    this.isTextAnalysis = false,
    required this.aiSummary,
    required this.statute,
    required this.recommendations,
    this.statuteDetails = const [],
    this.riskAnalizi = const [],
    this.imagePath,
    this.dosyaAdi,
  }) : id = id ?? 'doc_${DateTime.now().microsecondsSinceEpoch}';

  DocumentItem copyWithOwner(String newOwnerId) {
    return DocumentItem(
      id: id,
      ownerId: newOwnerId,
      title: title,
      subtitle: subtitle,
      date: date,
      category: category,
      pageCount: pageCount,
      isTextAnalysis: isTextAnalysis,
      aiSummary: aiSummary,
      statute: statute,
      statuteDetails: statuteDetails,
      riskAnalizi: riskAnalizi,
      recommendations: recommendations,
      imagePath: imagePath,
      dosyaAdi: dosyaAdi,
    );
  }

  factory DocumentItem.fromApiResponse(
    LegalAnalysisResponse res, {
    String? imagePath,
    String? fallbackFileName,
    int? overridePageCount,
    bool isTextAnalysis = false,
  }) {
    final now = DateTime.now();
    const months = [
      'Oca',
      'Şub',
      'Mar',
      'Nis',
      'May',
      'Haz',
      'Tem',
      'Ağu',
      'Eyl',
      'Eki',
      'Kas',
      'Ara',
    ];
    final formattedDate =
        '${now.day} ${months[now.month - 1]} ${now.year}';

    final effectiveFile = res.dosyaAdi ?? fallbackFileName;
    final subtitleText =
        (effectiveFile != null && effectiveFile.trim().isNotEmpty)
            ? 'RAG Analizi • $effectiveFile'
            : '${res.kategori} • RAG Hukuk Analizi';

    final simpleStatutes = res.ilgiliKanunMaddeleri
        .map(
          (s) => s.uygulamaYorumu.isNotEmpty
              ? '${s.kanunVeMadde}: ${s.uygulamaYorumu}'
              : s.kanunVeMadde,
        )
        .toList();

    return DocumentItem(
      title: res.baslik.isNotEmpty ? res.baslik : 'Hukuki Evrak Analizi',
      subtitle: subtitleText,
      date: formattedDate,
      category: res.kategori.isNotEmpty ? res.kategori : 'Diğer',
      pageCount: isTextAnalysis
          ? 0
          : (overridePageCount ?? res.sayfaSayisi),
      isTextAnalysis: isTextAnalysis,
      aiSummary: res.ozet.isNotEmpty
          ? res.ozet
          : 'Belge FastAPI + RAG motoru tarafından başarıyla analiz edilmiştir.',
      statute: simpleStatutes,
      statuteDetails: res.ilgiliKanunMaddeleri,
      riskAnalizi: res.riskAnalizi,
      recommendations: res.stratejiOnerileri,
      imagePath: imagePath,
      dosyaAdi: res.dosyaAdi,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerId': ownerId,
        'title': title,
        'subtitle': subtitle,
        'date': date,
        'category': category,
        'pageCount': pageCount,
        'isTextAnalysis': isTextAnalysis,
        'aiSummary': aiSummary,
        'statute': statute,
        'statuteDetails': statuteDetails.map((s) => s.toJson()).toList(),
        'riskAnalizi': riskAnalizi.map((r) => r.toJson()).toList(),
        'recommendations': recommendations,
        'imagePath': imagePath,
        'dosyaAdi': dosyaAdi,
      };

  factory DocumentItem.fromJson(Map<String, dynamic> json) {
    final rawStatuteDetails = json['statuteDetails'];
    final parsedStatuteDetails = <StatuteItem>[];
    if (rawStatuteDetails is List) {
      for (final item in rawStatuteDetails) {
        if (item is Map) {
          parsedStatuteDetails.add(
            StatuteItem.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawRisks = json['riskAnalizi'];
    final parsedRisks = <RiskItem>[];
    if (rawRisks is List) {
      for (final item in rawRisks) {
        if (item is Map) {
          parsedRisks.add(
            RiskItem.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawStatute = json['statute'];
    final parsedStatute = <String>[];
    if (rawStatute is List) {
      for (final item in rawStatute) {
        if (item != null) parsedStatute.add(item.toString());
      }
    }

    final rawRecs = json['recommendations'];
    final parsedRecs = <String>[];
    if (rawRecs is List) {
      for (final item in rawRecs) {
        if (item != null) parsedRecs.add(item.toString());
      }
    }

    return DocumentItem(
      id: json['id']?.toString(),
      ownerId: (json['ownerId'] ?? '').toString(),
      title: (json['title'] ?? 'Hukuki Evrak Analizi').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      date: (json['date'] ?? 'Bugün').toString(),
      category: (json['category'] ?? 'Diğer').toString(),
      pageCount: (json['pageCount'] is int)
          ? json['pageCount'] as int
          : (int.tryParse(json['pageCount']?.toString() ?? '') ?? 1),
      isTextAnalysis: json['isTextAnalysis'] == true,
      aiSummary: (json['aiSummary'] ?? '').toString(),
      statute: parsedStatute,
      statuteDetails: parsedStatuteDetails,
      riskAnalizi: parsedRisks,
      recommendations: parsedRecs,
      imagePath: json['imagePath']?.toString(),
      dosyaAdi: json['dosyaAdi']?.toString(),
    );
  }
}

class _ScannerBracketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF22C55E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    const cornerLength = 32.0;

    canvas.drawLine(const Offset(0, 0), const Offset(cornerLength, 0), paint);
    canvas.drawLine(const Offset(0, 0), const Offset(0, cornerLength), paint);

    canvas.drawLine(
      Offset(size.width, 0),
      Offset(size.width - cornerLength, 0),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, 0),
      Offset(size.width, cornerLength),
      paint,
    );

    canvas.drawLine(
      Offset(0, size.height),
      Offset(cornerLength, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height),
      Offset(0, size.height - cornerLength),
      paint,
    );

    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width - cornerLength, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width, size.height - cornerLength),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
