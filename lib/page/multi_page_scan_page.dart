import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class ScannedCameraPage {
  final String imagePath;
  final String fileName;
  final String initialOcrText;

  const ScannedCameraPage({
    required this.imagePath,
    required this.fileName,
    this.initialOcrText = '',
  });
}

class MultiPageScanReviewPage extends StatefulWidget {
  final List<ScannedCameraPage> initialPages;
  final Future<ScannedCameraPage?> Function() onCapturePage;

  const MultiPageScanReviewPage({
    super.key,
    required this.initialPages,
    required this.onCapturePage,
  });

  @override
  State<MultiPageScanReviewPage> createState() =>
      _MultiPageScanReviewPageState();
}

class _MultiPageScanReviewPageState extends State<MultiPageScanReviewPage> {
  late final List<ScannedCameraPage> _pages;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _pages = List<ScannedCameraPage>.from(widget.initialPages);
  }

  Future<void> _addNewPage() async {
    if (_isCapturing) return;
    HapticFeedback.lightImpact();
    setState(() => _isCapturing = true);
    try {
      final captured = await widget.onCapturePage();
      if (captured != null && mounted) {
        setState(() => _pages.add(captured));
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Future<void> _retakePage(int index) async {
    if (_isCapturing) return;
    HapticFeedback.lightImpact();
    setState(() => _isCapturing = true);
    try {
      final captured = await widget.onCapturePage();
      if (captured != null && mounted) {
        setState(() => _pages[index] = captured);
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  void _removePage(int index) {
    HapticFeedback.mediumImpact();
    setState(() => _pages.removeAt(index));
  }

  void _movePage(int oldIndex, int newIndex) {
    if (newIndex < 0 || newIndex >= _pages.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      final item = _pages.removeAt(oldIndex);
      _pages.insert(newIndex, item);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark;
    final bgColor =
        isDark ? AppTheme.primaryNavy : AppTheme.lightBackground;
    final cardColor = isDark ? AppTheme.secondaryNavy : Colors.white;
    final textPrimary = isDark ? Colors.white : AppTheme.lightInkPrimary;
    final textSecondary =
        isDark ? AppTheme.textMuted : AppTheme.lightInkSecondary;
    final borderColor = isDark ? AppTheme.darkBorder : AppTheme.lightBorder;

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
          'Tarama Önizleme (${_pages.length} Sayfa)',
          style: TextStyle(
            color: textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: isDark
                      ? const LinearGradient(
                          colors: [Color(0xFF2A1417), Color(0xFF181B20)],
                        )
                      : const LinearGradient(
                          colors: [Color(0xFFFEF2F2), Color(0xFFFFFFFF)],
                        ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.bordeaux.withValues(
                      alpha: isDark ? 0.55 : 0.25,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppTheme.accentBlue.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_motion_rounded,
                        color: AppTheme.accentCyan,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Çok sayfalı dilekçe veya tutanaklar için yeni sayfalar ekleyin. Tüm sayfalar sırayla OCR ile birleştirilip analiz edilir.',
                        style: TextStyle(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.9)
                              : const Color(0xFF1E293B),
                          fontSize: 12.5,
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _pages.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: AppTheme.accentBlue
                                    .withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.document_scanner_rounded,
                                color: AppTheme.accentCyan,
                                size: 36,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Henüz Sayfa Eklenmedi',
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Aşağıdaki "+ Yeni Sayfa Ekle" butonuna basarak belge sayfası çekebilirsiniz.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      physics: const BouncingScrollPhysics(),
                      itemCount: _pages.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final page = _pages[index];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: borderColor),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark ? 0.22 : 0.05,
                                ),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: 66,
                                  height: 86,
                                  color: isDark
                                      ? AppTheme.primaryNavy
                                      : AppTheme.lightBackground,
                                  child: page.imagePath.isNotEmpty
                                      ? Image.file(
                                          File(page.imagePath),
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => const Icon(
                                            Icons.image_outlined,
                                            color: AppTheme.textMuted,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.image_outlined,
                                          color: AppTheme.textMuted,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.accentBlue
                                                .withValues(alpha: 0.16),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                              color: AppTheme.accentBlue
                                                  .withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: Text(
                                            'Sayfa ${index + 1}',
                                            style: const TextStyle(
                                              color: AppTheme.accentCyan,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        if (_pages.length > 1) ...[
                                          IconButton(
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 28,
                                              minHeight: 28,
                                            ),
                                            onPressed: index > 0
                                                ? () =>
                                                    _movePage(index, index - 1)
                                                : null,
                                            icon: Icon(
                                              Icons.arrow_upward_rounded,
                                              size: 17,
                                              color: index > 0
                                                  ? textSecondary
                                                  : textSecondary
                                                      .withValues(alpha: 0.3),
                                            ),
                                          ),
                                          IconButton(
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 28,
                                              minHeight: 28,
                                            ),
                                            onPressed: index < _pages.length - 1
                                                ? () =>
                                                    _movePage(index, index + 1)
                                                : null,
                                            icon: Icon(
                                              Icons.arrow_downward_rounded,
                                              size: 17,
                                              color: index < _pages.length - 1
                                                  ? textSecondary
                                                  : textSecondary
                                                      .withValues(alpha: 0.3),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      page.fileName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: textPrimary,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            onPressed: _isCapturing
                                                ? null
                                                : () => _retakePage(index),
                                            icon: const Icon(
                                              Icons.camera_alt_outlined,
                                              size: 15,
                                            ),
                                            label: const Text(
                                              'Yeniden Çek',
                                              style: TextStyle(fontSize: 12),
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  AppTheme.courtroomAmber,
                                              side: BorderSide(
                                                color: AppTheme.courtroomAmber
                                                    .withValues(alpha: 0.45),
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                vertical: 6,
                                              ),
                                              minimumSize: const Size(0, 34),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        OutlinedButton.icon(
                                          onPressed: _isCapturing
                                              ? null
                                              : () => _removePage(index),
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 15,
                                          ),
                                          label: const Text(
                                            'Sil',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                AppTheme.courtroomRose,
                                            side: BorderSide(
                                              color: AppTheme.courtroomRose
                                                  .withValues(alpha: 0.45),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 6,
                                            ),
                                            minimumSize: const Size(0, 34),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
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
                        );
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
              decoration: BoxDecoration(
                color: cardColor,
                border: Border(top: BorderSide(color: borderColor)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _isCapturing ? null : _addNewPage,
                      icon: _isCapturing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add_a_photo_rounded, size: 19),
                      label: const Text(
                        '+ Yeni Sayfa Ekle',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isDark
                            ? AppTheme.accentCyan
                            : AppTheme.accentBlue,
                        side: BorderSide(
                          color: AppTheme.accentBlue.withValues(alpha: 0.6),
                          width: 1.4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _pages.isEmpty || _isCapturing
                          ? null
                          : () {
                              HapticFeedback.mediumImpact();
                              Navigator.pop(
                                context,
                                List<ScannedCameraPage>.from(_pages),
                              );
                            },
                      icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                      label: Text(
                        'Analizi Başlat (${_pages.length} Sayfa)',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
