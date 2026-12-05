import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'legal_api_service.dart';

class PdfReportData {
  final String title;
  final String category;
  final String sourceType;
  final String date;
  final String summary;
  final List<StatuteItem> statuteDetails;
  final List<String> statutes;
  final List<RiskItem> risks;
  final List<String> recommendations;
  final String? fileName;
  final String? lawyerName;
  final String? baroInfo;

  const PdfReportData({
    required this.title,
    required this.category,
    required this.sourceType,
    required this.date,
    required this.summary,
    this.statuteDetails = const [],
    this.statutes = const [],
    this.risks = const [],
    this.recommendations = const [],
    this.fileName,
    this.lawyerName,
    this.baroInfo,
  });
}

class PdfReportService {
  PdfReportService._();
  static final PdfReportService instance = PdfReportService._();

  static const PdfColor _bordeauxDark = PdfColor.fromInt(0xFF7F1D1D);
  static const PdfColor _bordeauxLight = PdfColor.fromInt(0xFF991B1B);
  static const PdfColor _goldAccent = PdfColor.fromInt(0xFFD97706);
  static const PdfColor _inkPrimary = PdfColor.fromInt(0xFF1C1917);
  static const PdfColor _inkSecondary = PdfColor.fromInt(0xFF57534E);
  static const PdfColor _surfaceTint = PdfColor.fromInt(0xFFF8F7F4);
  static const PdfColor _borderColor = PdfColor.fromInt(0xFFE5E2DC);
  static const PdfColor _softBordeauxBg = PdfColor.fromInt(0xFFFEF2F2);
  static const PdfColor _softGoldBg = PdfColor.fromInt(0xFFFFFBEB);

  Future<File> generateAnalysisPdf(PdfReportData data) async {
    pw.Font regularFont;
    pw.Font boldFont;
    try {
      regularFont = await PdfGoogleFonts.notoSansRegular();
      boldFont = await PdfGoogleFonts.notoSansBold();
    } catch (_) {
      regularFont = pw.Font.helvetica();
      boldFont = pw.Font.helveticaBold();
    }

    final now = DateTime.now();
    final formattedNow =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final fileDateStamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';

    final pdf = pw.Document(
      title: data.title,
      author: data.lawyerName ?? 'Dava Zekası',
      creator: 'Dava Zekası Hukuk Asistanı',
      theme: pw.ThemeData.withFont(
        base: regularFont,
        bold: boldFont,
      ),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 26, 32, 28),
        header: (context) => _buildHeader(data, formattedNow),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          _buildUnbreakableBlock(_buildSummaryBox(data)),
          pw.SizedBox(height: 12),
          _buildUnbreakableBlock(
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _buildSectionTitle('1. Yapay Zeka Hukuki Değerlendirmesi'),
                pw.SizedBox(height: 8),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(14),
                  decoration: pw.BoxDecoration(
                    color: _surfaceTint,
                    borderRadius: pw.BorderRadius.circular(8),
                    border: pw.Border.all(color: _borderColor, width: 0.8),
                  ),
                  child: pw.Text(
                    data.summary.isNotEmpty
                        ? data.summary
                        : 'Hukuki değerlendirme özeti bulunamadı.',
                    style: const pw.TextStyle(
                      color: _inkPrimary,
                      fontSize: 10.5,
                      lineSpacing: 4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (data.risks.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _buildUnbreakableBlock(
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _buildSectionTitle('2. Risk Analizi'),
                  pw.SizedBox(height: 8),
                  _buildRiskRow(data.risks.first),
                ],
              ),
            ),
            ...data.risks.skip(1).map((r) => _buildUnbreakableBlock(_buildRiskRow(r))),
          ],
          if (data.statuteDetails.isNotEmpty || data.statutes.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            if (data.statuteDetails.isNotEmpty) ...[
              _buildUnbreakableBlock(
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionTitle(
                      data.risks.isNotEmpty
                          ? '3. İlgili Kanun Maddeleri ve Uygulama Yorumları'
                          : '2. İlgili Kanun Maddeleri ve Uygulama Yorumları',
                    ),
                    pw.SizedBox(height: 8),
                    _buildStatuteDetailCard(data.statuteDetails.first),
                  ],
                ),
              ),
              ...data.statuteDetails
                  .skip(1)
                  .map((s) => _buildUnbreakableBlock(_buildStatuteDetailCard(s))),
            ] else ...[
              _buildUnbreakableBlock(
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionTitle(
                      data.risks.isNotEmpty
                          ? '3. İlgili Kanun Maddeleri ve Uygulama Yorumları'
                          : '2. İlgili Kanun Maddeleri ve Uygulama Yorumları',
                    ),
                    pw.SizedBox(height: 8),
                    _buildSimpleStatuteRow(data.statutes.first),
                  ],
                ),
              ),
              ...data.statutes
                  .skip(1)
                  .map((s) => _buildUnbreakableBlock(_buildSimpleStatuteRow(s))),
            ],
          ],
          if (data.recommendations.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _buildUnbreakableBlock(
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _buildSectionTitle('Strateji Önerileri ve Hukuki Uyarılar'),
                  pw.SizedBox(height: 8),
                  _buildRecommendationRow(1, data.recommendations.first),
                ],
              ),
            ),
            ...data.recommendations.asMap().entries.skip(1).map(
                  (entry) => _buildUnbreakableBlock(
                    _buildRecommendationRow(entry.key + 1, entry.value),
                  ),
                ),
          ],
        ],
      ),
    );

    final tempDir = await getTemporaryDirectory();
    final pdfFile = File(
      '${tempDir.path}/Dava_Zekasi_Analiz_Raporu_$fileDateStamp.pdf',
    );
    final pdfBytes = await pdf.save();
    await pdfFile.writeAsBytes(pdfBytes, flush: true);
    return pdfFile;
  }

  Future<void> shareAnalysisPdf(PdfReportData data) async {
    final pdfFile = await generateAnalysisPdf(data);
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            pdfFile.path,
            mimeType: 'application/pdf',
            name: pdfFile.uri.pathSegments.last,
          ),
        ],
        subject: 'Dava Zekası - ${data.title}',
        text: 'Dava Zekası Hukuki Analiz Raporu (${data.category})',
      ),
    );
  }

  pw.Widget _buildHeader(PdfReportData data, String formattedNow) {
    final hasLawyer =
        data.lawyerName != null && data.lawyerName!.trim().isNotEmpty;
    final hasBaro = data.baroInfo != null && data.baroInfo!.trim().isNotEmpty;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: pw.BoxDecoration(
            color: _bordeauxDark,
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'DAVA ZEKASI',
                      style: pw.TextStyle(
                        color: _goldAccent,
                        fontSize: 9.5,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 1.4,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Dava Zekası - Hukuki Analiz Raporu',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 15,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    formattedNow,
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (hasLawyer) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      data.lawyerName!.trim(),
                      style: const pw.TextStyle(
                        color: PdfColor.fromInt(0xFFFDE68A),
                        fontSize: 9,
                      ),
                    ),
                  ],
                  if (hasBaro) ...[
                    pw.SizedBox(height: 1),
                    pw.Text(
                      data.baroInfo!.trim(),
                      style: const pw.TextStyle(
                        color: PdfColor.fromInt(0xFFE5E7EB),
                        fontSize: 8,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        pw.Container(
          height: 3,
          margin: const pw.EdgeInsets.only(top: 3),
          decoration: pw.BoxDecoration(
            color: _goldAccent,
            borderRadius: pw.BorderRadius.circular(2),
          ),
        ),
        pw.SizedBox(height: 12),
      ],
    );
  }

  pw.Widget _buildUnbreakableBlock(pw.Widget child) {
    return pw.Wrap(
      children: [
        pw.Container(
          width: double.infinity,
          child: child,
        ),
      ],
    );
  }

  pw.Widget _buildSummaryBox(PdfReportData data) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: _borderColor, width: 1),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'BELGE ÖZETİ',
            style: pw.TextStyle(
              color: _bordeauxDark,
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            data.title,
            style: pw.TextStyle(
              color: _inkPrimary,
              fontSize: 13.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            children: [
              _buildMetaBadge('Hukuk Dalı', data.category, _softBordeauxBg, _bordeauxDark),
              pw.SizedBox(width: 10),
              _buildMetaBadge('Kaynak Türü', data.sourceType, _softGoldBg, _goldAccent),
              if (data.fileName != null && data.fileName!.trim().isNotEmpty) ...[
                pw.SizedBox(width: 10),
                pw.Expanded(
                  child: _buildMetaBadge(
                    'Belge Adı',
                    data.fileName!.trim(),
                    _surfaceTint,
                    _inkSecondary,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildMetaBadge(
    String label,
    String value,
    PdfColor bg,
    PdfColor accent,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: pw.BoxDecoration(
        color: bg,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _borderColor, width: 0.6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(
              color: _inkSecondary,
              fontSize: 7.5,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            value,
            style: pw.TextStyle(
              color: accent,
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSectionTitle(String title) {
    return pw.Row(
      children: [
        pw.Container(
          width: 4,
          height: 14,
          decoration: pw.BoxDecoration(
            color: _bordeauxDark,
            borderRadius: pw.BorderRadius.circular(2),
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Text(
          title,
          style: pw.TextStyle(
            color: _bordeauxDark,
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildRiskRow(RiskItem risk) {
    final s = risk.seviye.toLowerCase();
    PdfColor badgeColor = _goldAccent;
    PdfColor bg = _softGoldBg;
    if (s.contains('yüksek') || s.contains('yuksek')) {
      badgeColor = _bordeauxLight;
      bg = _softBordeauxBg;
    } else if (s.contains('düşük') || s.contains('dusuk')) {
      badgeColor = const PdfColor.fromInt(0xFF15803D);
      bg = const PdfColor.fromInt(0xFFF0FDF4);
    }

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 7),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: bg,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _borderColor, width: 0.7),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: pw.BoxDecoration(
              color: badgeColor,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Text(
              risk.seviye.toUpperCase(),
              style: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Text(
              risk.aciklama,
              style: const pw.TextStyle(
                color: _inkPrimary,
                fontSize: 10,
                lineSpacing: 3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildStatuteDetailCard(StatuteItem item) {
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(bottom: 8),
      padding: const pw.EdgeInsets.all(11),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _borderColor, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            item.kanunVeMadde,
            style: pw.TextStyle(
              color: _bordeauxDark,
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          if (item.uygulamaYorumu.isNotEmpty) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              item.uygulamaYorumu,
              style: const pw.TextStyle(
                color: _inkPrimary,
                fontSize: 9.8,
                lineSpacing: 3,
              ),
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildSimpleStatuteRow(String statuteText) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            '• ',
            style: pw.TextStyle(
              color: _bordeauxDark,
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              statuteText,
              style: const pw.TextStyle(
                color: _inkPrimary,
                fontSize: 10,
                lineSpacing: 3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildRecommendationRow(int index, String rec) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 6),
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        color: _surfaceTint,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _borderColor, width: 0.6),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            '$index. ',
            style: pw.TextStyle(
              color: _goldAccent,
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              rec,
              style: const pw.TextStyle(
                color: _inkPrimary,
                fontSize: 10,
                lineSpacing: 3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: _borderColor, width: 0.8),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Text(
              'Bu rapor Dava Zekası Yapay Zeka Hukuk Asistanı tarafından ön değerlendirme amacıyla oluşturulmuştur.',
              style: const pw.TextStyle(
                color: _inkSecondary,
                fontSize: 7.8,
              ),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Text(
            'Sayfa ${context.pageNumber} / ${context.pagesCount}',
            style: pw.TextStyle(
              color: _bordeauxDark,
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
