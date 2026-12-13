import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/document_item.dart';
import '../theme/app_theme.dart';

class DocumentPage extends StatefulWidget {
  final List<DocumentItem> documents;
  final bool isDark;
  final VoidCallback onUploadTap;
  final void Function(DocumentItem doc) onOpenDocument;
  final Future<void> Function(DocumentItem doc) onDeleteDocument;

  const DocumentPage({
    super.key,
    required this.documents,
    required this.isDark,
    required this.onUploadTap,
    required this.onOpenDocument,
    required this.onDeleteDocument,
  });

  @override
  State<DocumentPage> createState() => _DocumentPageState();
}

class _DocumentPageState extends State<DocumentPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static const List<String> _categories = [
    'Tümü',
    'İş Hukuku',
    'Borçlar Hukuku',
    'Ticaret Hukuku',
    'Diğer',
  ];

  String _selectedCategory = 'Tümü';
  String _searchQuery = '';

  List<DocumentItem> get _filteredDocuments {
    return widget.documents.where((doc) {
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

  Future<bool> _confirmDeleteDocument(DocumentItem doc) async {
    HapticFeedback.mediumImpact();
    final isDark = widget.isDark;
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

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = widget.isDark;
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
                      'Toplam ${widget.documents.length} kayıtlı hukuki belge',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: widget.onUploadTap,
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
        onDismissed: (_) => widget.onDeleteDocument(doc),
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
              widget.onOpenDocument(doc);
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
