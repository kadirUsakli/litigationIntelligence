import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class StatuteItem {
  final String kanunVeMadde;
  final String uygulamaYorumu;

  const StatuteItem({
    required this.kanunVeMadde,
    required this.uygulamaYorumu,
  });

  factory StatuteItem.fromJson(Map<String, dynamic> json) {
    return StatuteItem(
      kanunVeMadde: (json['kanun_ve_madde'] ?? '').toString().trim(),
      uygulamaYorumu: (json['uygulama_yorumu'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toJson() => {
        'kanun_ve_madde': kanunVeMadde,
        'uygulama_yorumu': uygulamaYorumu,
      };
}

class RiskItem {
  final String seviye;
  final String aciklama;

  const RiskItem({
    required this.seviye,
    required this.aciklama,
  });

  factory RiskItem.fromJson(Map<String, dynamic> json) {
    return RiskItem(
      seviye: (json['seviye'] ?? 'Orta').toString().trim(),
      aciklama: (json['aciklama'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toJson() => {
        'seviye': seviye,
        'aciklama': aciklama,
      };
}

class LegalAnalysisResponse {
  final String baslik;
  final String kategori;
  final String ozet;
  final List<StatuteItem> ilgiliKanunMaddeleri;
  final List<RiskItem> riskAnalizi;
  final List<String> stratejiOnerileri;
  final int sayfaSayisi;
  final String? dosyaAdi;

  const LegalAnalysisResponse({
    required this.baslik,
    required this.kategori,
    required this.ozet,
    required this.ilgiliKanunMaddeleri,
    required this.riskAnalizi,
    required this.stratejiOnerileri,
    required this.sayfaSayisi,
    this.dosyaAdi,
  });

  factory LegalAnalysisResponse.fromJson(Map<String, dynamic> json) {
    final rawStatutes = json['ilgili_kanun_maddeleri'];
    final statutes = <StatuteItem>[];
    if (rawStatutes is List) {
      for (final item in rawStatutes) {
        if (item is Map<String, dynamic>) {
          statutes.add(StatuteItem.fromJson(item));
        } else if (item is Map) {
          statutes.add(
            StatuteItem.fromJson(Map<String, dynamic>.from(item)),
          );
        } else if (item is String && item.trim().isNotEmpty) {
          statutes.add(
            StatuteItem(kanunVeMadde: item.trim(), uygulamaYorumu: ''),
          );
        }
      }
    }

    final rawRisks = json['risk_analizi'];
    final risks = <RiskItem>[];
    if (rawRisks is List) {
      for (final item in rawRisks) {
        if (item is Map<String, dynamic>) {
          risks.add(RiskItem.fromJson(item));
        } else if (item is Map) {
          risks.add(RiskItem.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    final rawStrategies = json['strateji_onerileri'];
    final strategies = <String>[];
    if (rawStrategies is List) {
      for (final item in rawStrategies) {
        final s = item?.toString().trim() ?? '';
        if (s.isNotEmpty) {
          strategies.add(s);
        }
      }
    }

    final rawPages = json['sayfa_sayisi'];
    final parsedPages = rawPages is int
        ? rawPages
        : (int.tryParse(rawPages?.toString() ?? '') ?? 1);

    final rawDosyaAdi = json['dosya_adi']?.toString().trim();

    return LegalAnalysisResponse(
      baslik: (json['baslik'] ?? 'Hukuki Evrak Analizi').toString().trim(),
      kategori: (json['kategori'] ?? 'Diğer').toString().trim(),
      ozet: (json['ozet'] ?? '').toString().trim(),
      ilgiliKanunMaddeleri: statutes,
      riskAnalizi: risks,
      stratejiOnerileri: strategies,
      sayfaSayisi: parsedPages > 0 ? parsedPages : 1,
      dosyaAdi: (rawDosyaAdi != null && rawDosyaAdi.isNotEmpty)
          ? rawDosyaAdi
          : null,
    );
  }
}

class LegalApiService {
  LegalApiService._();
  static final LegalApiService instance = LegalApiService._();

  static const String hostPort = '10.196.134.83:8000';
  static String get baseUrl => Uri.http(hostPort).toString();

  Future<LegalAnalysisResponse> analyzeText({
    required String text,
    int sayfaSayisi = 1,
  }) async {
    final sanitizedText = text
        .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), ' ')
        .trim();
    if (sanitizedText.isEmpty) {
      throw const FormatException(
        'Görsellerden metin okunamadı, lütfen daha net çekin',
      );
    }

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 30);
    try {
      final uri = Uri.http(hostPort, '/analyze-text');
      final request = await client.postUrl(uri);
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=UTF-8',
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');

      final bodyBytes = utf8.encode(
        jsonEncode({
          'text': sanitizedText,
          'sayfa_sayisi': sayfaSayisi > 0 ? sayfaSayisi : 1,
        }),
      );
      request.contentLength = bodyBytes.length;
      request.add(bodyBytes);

      final response = await request.close().timeout(
        const Duration(seconds: 90),
      );
      final responseBytes = await response.fold<List<int>>(
        <int>[],
        (prev, element) => prev..addAll(element),
      );
      final responseBody = utf8.decode(responseBytes, allowMalformed: true);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(responseBody);
        if (decoded is Map<String, dynamic>) {
          return LegalAnalysisResponse.fromJson(decoded);
        } else if (decoded is Map) {
          return LegalAnalysisResponse.fromJson(
            Map<String, dynamic>.from(decoded),
          );
        }
        throw const FormatException('Geçersiz JSON yanıt formatı.');
      } else {
        String detailMessage = responseBody;
        try {
          final errJson = jsonDecode(responseBody);
          if (errJson is Map && errJson['detail'] != null) {
            detailMessage = errJson['detail'].toString();
          }
        } catch (_) {}
        throw HttpException(
          'Sunucu hatası (${response.statusCode}): $detailMessage',
          uri: uri,
        );
      }
    } finally {
      client.close(force: true);
    }
  }

  Future<LegalAnalysisResponse> analyzePdf({
    String? filePath,
    Uint8List? bytes,
    String? fileName,
  }) async {
    Uint8List fileBytes;
    if (bytes != null && bytes.isNotEmpty) {
      fileBytes = bytes;
    } else if (filePath != null && filePath.trim().isNotEmpty) {
      final file = File(filePath);
      if (!file.existsSync()) {
        throw FileSystemException('PDF dosyası bulunamadı', filePath);
      }
      fileBytes = await file.readAsBytes();
    } else {
      throw const FormatException('PDF verisi okunamadı.');
    }

    final effectiveFileName =
        (fileName != null && fileName.trim().isNotEmpty)
            ? fileName.trim()
            : 'evrak.pdf';

    final uri = Uri.http(hostPort, '/analyze-pdf');
    final request = http.MultipartRequest('POST', uri);
    request.headers['Accept'] = 'application/json';
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: effectiveFileName,
      ),
    );

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 90),
    );
    final response = await http.Response.fromStream(streamedResponse);
    final responseBody = utf8.decode(response.bodyBytes, allowMalformed: true);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) {
        return LegalAnalysisResponse.fromJson(decoded);
      } else if (decoded is Map) {
        return LegalAnalysisResponse.fromJson(
          Map<String, dynamic>.from(decoded),
        );
      }
      throw const FormatException('Geçersiz JSON yanıt formatı.');
    } else {
      throw HttpException(
        'Sunucu hatası (${response.statusCode}): $responseBody',
        uri: uri,
      );
    }
  }

  Future<LegalAnalysisResponse> analyzeImage({
    String? filePath,
    Uint8List? bytes,
    String? fileName,
  }) async {
    Uint8List fileBytes;
    if (bytes != null && bytes.isNotEmpty) {
      fileBytes = bytes;
    } else if (filePath != null && filePath.trim().isNotEmpty) {
      final file = File(filePath);
      if (!file.existsSync()) {
        throw FileSystemException('Görsel dosyası bulunamadı', filePath);
      }
      fileBytes = await file.readAsBytes();
    } else {
      throw const FormatException('Görsel verisi okunamadı.');
    }

    final effectiveFileName =
        (fileName != null && fileName.trim().isNotEmpty)
            ? fileName.trim()
            : 'evrak.jpg';

    for (final endpoint in ['/analyze-image', '/analyze-pdf']) {
      try {
        final uri = Uri.http(hostPort, endpoint);
        final request = http.MultipartRequest('POST', uri);
        request.headers['Accept'] = 'application/json';
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            fileBytes,
            filename: effectiveFileName,
          ),
        );

        final streamedResponse = await request.send().timeout(
          const Duration(seconds: 90),
        );
        final response = await http.Response.fromStream(streamedResponse);
        final responseBody =
            utf8.decode(response.bodyBytes, allowMalformed: true);

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(responseBody);
          if (decoded is Map<String, dynamic>) {
            return LegalAnalysisResponse.fromJson(decoded);
          } else if (decoded is Map) {
            return LegalAnalysisResponse.fromJson(
              Map<String, dynamic>.from(decoded),
            );
          }
        }
      } catch (_) {}
    }
    throw const FormatException(
      'Fotoğraftan yeterli metin okunamadı, lütfen belgeyi daha net ve aydınlık çekin.',
    );
  }
}
