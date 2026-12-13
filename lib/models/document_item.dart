import '../services/legal_api_service.dart';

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
