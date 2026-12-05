import 'package:flutter/material.dart';

class LawArticle {
  final String id;
  final String lawCode;
  final String lawFullName;
  final String articleNumber;
  final String title;
  final String summary;
  final String fullText;
  final List<String> keywords;
  final Color accentColor;

  const LawArticle({
    required this.id,
    required this.lawCode,
    required this.lawFullName,
    required this.articleNumber,
    required this.title,
    required this.summary,
    required this.fullText,
    required this.keywords,
    required this.accentColor,
  });

  String get badgeLabel => '$lawCode m. $articleNumber';

  bool matches(String query, String selectedLaw) {
    if (selectedLaw != 'Tümü' && lawCode != selectedLaw) {
      return false;
    }
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return lawCode.toLowerCase().contains(q) ||
        lawFullName.toLowerCase().contains(q) ||
        articleNumber.toLowerCase().contains(q) ||
        badgeLabel.toLowerCase().contains(q) ||
        title.toLowerCase().contains(q) ||
        summary.toLowerCase().contains(q) ||
        fullText.toLowerCase().contains(q) ||
        keywords.any((k) => k.toLowerCase().contains(q));
  }
}

class LegislationRepository {
  static const List<String> lawCategories = [
    'Tümü',
    'TCK',
    'CMK',
    'HMK',
    'İş Kanunu',
    'TBK',
    'TMK',
    'İİK',
    'TTK',
  ];

  static Color lawColor(String lawCode) {
    switch (lawCode) {
      case 'TCK':
      case 'CMK':
        return const Color(0xFF991B1B);
      case 'İİK':
      case 'TTK':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF7F1D1D);
    }
  }

  static const List<LawArticle> articles = [
    LawArticle(
      id: 'tck_86',
      lawCode: 'TCK',
      lawFullName: '5237 Sayılı Türk Ceza Kanunu',
      articleNumber: '86',
      title: 'Kasten Yaralama',
      summary: 'Vücuda acı verme veya sağlığın bozulmasına neden olma suçunun temel ve nitelikli halleri.',
      fullText:
          '(1) Kasten başkasının vücuduna acı veren veya sağlığının ya da algılama yeteneğinin bozulmasına neden olan kişi, bir yıldan üç yıla kadar hapis cezası ile cezalandırılır.\n\n'
          '(2) Kasten yaralama fiilinin kişi üzerindeki etkisinin basit bir tıbbî müdahaleyle giderilebilecek ölçüde hafif olması hâlinde, mağdurun şikâyeti üzerine, dört aydan bir yıla kadar hapis veya adlî para cezasına hükmolunur. Suçun kadına karşı işlenmesi hâlinde cezanın alt sınırı altı aydan az olamaz.\n\n'
          '(3) Kasten yaralama suçunun; üstsoya, altsoya, eşe, boşandığı eşe veya kardeşe karşı, beden veya ruh bakımından kendisini savunamayacak durumda bulunan kişiye karşı, kişinin yerine getirdiği kamu görevi nedeniyle, kamu görevlisinin sahip bulunduğu nüfuz kötüye kullanılmak suretiyle, silahla veya canavarca hisle işlenmesi hâlinde, şikâyet aranmaksızın, verilecek ceza yarı oranında, canavarca hisle işlenmesi hâlinde ise bir kat artırılır.',
      keywords: ['yaralama', 'btm', 'silahla', 'şikayet', 'ceza'],
      accentColor: Color(0xFFE11D48),
    ),
    LawArticle(
      id: 'tck_125',
      lawCode: 'TCK',
      lawFullName: '5237 Sayılı Türk Ceza Kanunu',
      articleNumber: '125',
      title: 'Hakaret',
      summary: 'Onur, şeref ve saygınlığı rencide edebilecek nitelikte somut fiil isnadı veya sövme.',
      fullText:
          '(1) Bir kimseye onur, şeref ve saygınlığını rencide edebilecek nitelikte somut bir fiil veya olgu isnat eden veya sövmek suretiyle bir kimsenin onur, şeref ve saygınlığına saldıran kişi, üç aydan iki yıla kadar hapis veya adlî para cezası ile cezalandırılır. Mağdurun gıyabında hakaretin cezalandırılabilmesi için fiilin en az üç kişiyle ihtilat ederek işlenmesi gerekir.\n\n'
          '(2) Fiilin, mağduru muhatap alan sesli, yazılı veya görüntülü bir iletiyle işlenmesi hâlinde, yukarıdaki fıkrada belirtilen cezaya hükmolunur.\n\n'
          '(3) Hakaret suçunun kamu görevlisine karşı görevinden dolayı işlenmesi hâlinde cezanın alt sınırı bir yıldan az olamaz.\n\n'
          '(4) Hakaretin alenen işlenmesi hâlinde ceza altıda biri oranında artırılır.',
      keywords: ['hakaret', 'sövme', 'ihtilat', 'alenen', 'kamu görevlisi'],
      accentColor: Color(0xFFE11D48),
    ),
    LawArticle(
      id: 'tck_142',
      lawCode: 'TCK',
      lawFullName: '5237 Sayılı Türk Ceza Kanunu',
      articleNumber: '142',
      title: 'Nitelikli Hırsızlık',
      summary: 'Bina/eklenti içinde muhafaza altına alınmış eşya, bilişim sistemleri veya gece vakti hırsızlık.',
      fullText:
          '(1) Hırsızlık suçunun; kamu kurum ve kuruluşlarında veya ibadete ayrılmış yerlerde bulunan eşya hakkında, halkın yararlanmasına sunulmuş ulaşım aracı içinde, afet veya genel bir felaketin meydana getirebileceği zararları önlemek amacıyla hazırlanan eşya hakkında işlenmesi hâlinde üç yıldan yedi yıla kadar hapis cezasına hükmolunur.\n\n'
          '(2) Suçun; kişinin malını koruyamayacak durumda olmasından yararlanarak, elde veya üstte taşınan eşyayı çekip almak suretiyle, bilişim sistemlerinin kullanılması suretiyle, bina veya eklentileri içinde muhafaza altına alınmış olan eşya hakkında işlenmesi hâlinde beş yıldan on yıla kadar hapis cezasına hükmolunur.\n\n'
          'Not: TCK m. 143 uyarınca suçun gece vakti işlenmesi hâlinde verilecek ceza yarı oranında artırılır.',
      keywords: ['hırsızlık', 'nitelikli', 'bilişim', 'gece vakti', 'bina'],
      accentColor: Color(0xFFE11D48),
    ),
    LawArticle(
      id: 'tck_158',
      lawCode: 'TCK',
      lawFullName: '5237 Sayılı Türk Ceza Kanunu',
      articleNumber: '158',
      title: 'Nitelikli Dolandırıcılık',
      summary: 'Bilişim sistemleri, banka/kredi kurumları veya kamu kurumları aracı kılınarak işlenen dolandırıcılık.',
      fullText:
          '(1) Dolandırıcılık suçunun; dinî inanç ve duyguların istismar edilmesi suretiyle, kamu kurum ve kuruluşlarının zararına olarak, bilişim sistemlerinin, banka veya kredi kurumlarının araç olarak kullanılması suretiyle, tacir veya şirket yöneticisi olan kişilerin ticari faaliyetleri sırasında işlenmesi hâlinde üç yıldan on yıla kadar hapis ve beşbin güne kadar adlî para cezasına hükmolunur.\n\n'
          'Ancak (e), (f), (j), (k) ve (l) bentlerinde sayılan hâllerde hapis cezasının alt sınırı dört yıldan, adlî para cezasının miktarı suçtan elde edilen menfaatin iki katından az olamaz.',
      keywords: ['dolandırıcılık', 'banka', 'bilişim', 'ağır ceza'],
      accentColor: Color(0xFFE11D48),
    ),
    LawArticle(
      id: 'cmk_100',
      lawCode: 'CMK',
      lawFullName: '5271 Sayılı Ceza Muhakemesi Kanunu',
      articleNumber: '100',
      title: 'Tutuklama Nedenleri',
      summary: 'Kuvvetli suç şüphesi, kaçma veya delilleri karartma şüphesi ile katalog suçlar.',
      fullText:
          '(1) Kuvvetli suç şüphesinin varlığını gösteren somut delillerin ve bir tutuklama nedeninin bulunması halinde, şüpheli veya sanık hakkında tutuklama kararı verilebilir. İşin önemi, verilmesi beklenen ceza veya güvenlik tedbiri ile ölçülü olmaması halinde, tutuklama kararı verilemez.\n\n'
          '(2) Aşağıdaki hallerde bir tutuklama nedeni var sayılabilir:\n'
          'a) Şüpheli veya sanığın kaçması, saklanması veya kaçacağı şüphesini uyandıran somut olgular varsa.\n'
          'b) Şüpheli veya sanığın davranışları; delilleri yok etme, gizleme veya değiştirme, tanık veya mağdur üzerinde baskı yapılması girişiminde bulunma hususlarında kuvvetli şüphe oluşturuyorsa.\n\n'
          '(3) Kanunda sayılan katalog suçların işlendiği hususunda somut delillere dayanan kuvvetli şüphe sebeplerinin varlığı halinde tutuklama nedeni var sayılabilir.',
      keywords: ['tutuklama', 'kuvvetli şüphe', 'katalog suç', 'ölçülülük'],
      accentColor: Color(0xFFF43F5E),
    ),
    LawArticle(
      id: 'cmk_148',
      lawCode: 'CMK',
      lawFullName: '5271 Sayılı Ceza Muhakemesi Kanunu',
      articleNumber: '148',
      title: 'İfade Alma ve Sorguda Yasak Usuller',
      summary: 'Özgür iradeyi bozan yöntemler ve müdafi hazır bulunmaksızın kollukta alınan ifadenin delil değeri.',
      fullText:
          '(1) Şüphelinin ve sanığın beyanı özgür iradesine dayanmalıdır. Bunu engelleyici nitelikte kötü davranma, işkence, ilâç verme, yorma, aldatma, cebir veya tehditte bulunma, bazı araçları kullanma gibi bedensel veya ruhsal müdahaleler yapılamaz.\n\n'
          '(3) Yasak usullerle elde edilen ifadeler rıza ile verilmiş olsa da delil olarak değerlendirilemez.\n\n'
          '(4) Müdafi hazır bulunmaksızın kollukça alınan ifade, hâkim veya mahkeme huzurunda şüpheli veya sanık tarafından doğrulanmadıkça hükme esas alınamaz.',
      keywords: ['ifade', 'sorgu', 'yasak delil', 'müdafi', 'kolluk'],
      accentColor: Color(0xFFF43F5E),
    ),
    LawArticle(
      id: 'cmk_206',
      lawCode: 'CMK',
      lawFullName: '5271 Sayılı Ceza Muhakemesi Kanunu',
      articleNumber: '206',
      title: 'Delillerin Ortaya Konulması ve Reddi',
      summary: 'Hukuka aykırı elde edilen delillerin reddi ve duruşmada delil tartışması.',
      fullText:
          '(1) Sanığın sorguya çekilmesinden sonra delillerin ortaya konulmasına başlanır.\n\n'
          '(2) Ortaya konulması istenilen bir delil aşağıda yazılı hâllerde reddolunur:\n'
          'a) Delil, kanuna aykırı olarak elde edilmişse.\n'
          'b) Delil ile ispat edilmek istenilen olayın karara etkisi yoksa.\n'
          'c) İstem, sadece davayı uzatmak maksadıyla yapılmışsa.',
      keywords: ['delil', 'hukuka aykırı', 'duruşma', 'ret'],
      accentColor: Color(0xFFF43F5E),
    ),
    LawArticle(
      id: 'hmk_114',
      lawCode: 'HMK',
      lawFullName: '6100 Sayılı Hukuk Muhakemeleri Kanunu',
      articleNumber: '114',
      title: 'Dava Şartları',
      summary: 'Görev, kesin yetki, hukuki yarar, gider avansı ve zorunlu arabuluculuk gibi resen gözetilen şartlar.',
      fullText:
          '(1) Dava şartları şunlardır:\n'
          'a) Türk mahkemelerinin yargı hakkının bulunması.\n'
          'b) Yargı yolunun caiz olması.\n'
          'c) Mahkemenin görevli olması.\n'
          'ç) Yetkinin kesin olduğu hâllerde, mahkemenin yetkili bulunması.\n'
          'd) Tarafların, taraf ve dava ehliyetine sahip olmaları.\n'
          'g) Davacının yatırması gereken gider avansının yatırılmış olması.\n'
          'ğ) Teminat gösterilmesine ilişkin kararın gereğinin yerine getirilmesi.\n'
          'h) Davacının, dava açmakta hukuki yararının bulunması.\n'
          'ı) Aynı davanın, daha önceden açılmış ve hâlen görülmekte olmaması (derdestlik).\n'
          'i) Aynı davanın, daha önceden kesin hükme bağlanmamış olması.',
      keywords: ['dava şartı', 'görev', 'yetki', 'hukuki yarar', 'derdestlik'],
      accentColor: Color(0xFF7F1D1D),
    ),
    LawArticle(
      id: 'hmk_127',
      lawCode: 'HMK',
      lawFullName: '6100 Sayılı Hukuk Muhakemeleri Kanunu',
      articleNumber: '127',
      title: 'Cevap Dilekçesini Verme Süresi',
      summary: 'Dava dilekçesinin tebliğinden itibaren 2 haftalık kesin cevap süresi ve ek süre talebi.',
      fullText:
          '(1) Cevap dilekçesini verme süresi, dava dilekçesinin davalıya tebliğinden itibaren iki haftadır. Ancak, durum ve koşullara göre cevap dilekçesinin bu süre içinde hazırlanmasının çok zor yahut imkânsız olduğu durumlarda, yine bu süre zarfında mahkemeye başvuran davalıya, cevap süresinin bitiminden itibaren işlemeye başlamak, bir defaya mahsus olmak ve bir ayı geçmemek üzere ek bir süre verilebilir. Ek cevap süresi talebi hakkında verilen karar taraflara derhâl bildirilir.',
      keywords: ['cevap süresi', 'iki hafta', 'ek süre', 'tebliğ'],
      accentColor: Color(0xFF7F1D1D),
    ),
    LawArticle(
      id: 'hmk_141',
      lawCode: 'HMK',
      lawFullName: '6100 Sayılı Hukuk Muhakemeleri Kanunu',
      articleNumber: '141',
      title: 'İddia ve Savunmanın Genişletilmesi veya Değiştirilmesi',
      summary: 'Dilekçeler aşaması sonrası teksif ilkesi, karşı tarafın açık muvafakati ve ıslah.',
      fullText:
          '(1) Taraflar, cevaba cevap ve ikinci cevap dilekçeleri ile serbestçe iddia veya savunmalarını genişletebilir yahut değiştirebilirler. Dilekçelerin karşılıklı verilmesinden sonra iddia veya savunma genişletilemez yahut değiştirilemez.\n\n'
          '(2) İddia ve savunmanın genişletilip değiştirilmesi konusunda ıslah ve karşı tarafın açık muvafakati hükümleri saklıdır.',
      keywords: ['ıslah', 'genişletme', 'muvafakat', 'ön inceleme'],
      accentColor: Color(0xFF7F1D1D),
    ),
    LawArticle(
      id: 'hmk_345',
      lawCode: 'HMK',
      lawFullName: '6100 Sayılı Hukuk Muhakemeleri Kanunu',
      articleNumber: '345',
      title: 'İstinaf Başvuru Süresi',
      summary: 'Gerekçeli kararın taraflara tebliğinden itibaren 2 haftalık istinaf kanun yolu süresi.',
      fullText:
          '(1) İstinaf yoluna başvuru süresi iki haftadır. Bu süre, ilamın usulen taraflardan her birine tebliğiyle işlemeye başlar. İstinaf yoluna başvuru süresine ilişkin özel kanun hükümleri saklıdır.',
      keywords: ['istinaf', 'süre', 'iki hafta', 'kanun yolu', 'tebliğ'],
      accentColor: Color(0xFF7F1D1D),
    ),
    LawArticle(
      id: 'is_17',
      lawCode: 'İş Kanunu',
      lawFullName: '4857 Sayılı İş Kanunu',
      articleNumber: '17',
      title: 'Süreli Fesih ve İhbar Süreleri',
      summary: 'Kıdeme göre 2, 4, 6 ve 8 haftalık bildirim süreleri ile ihbar tazminatı esasları.',
      fullText:
          'Belirsiz süreli iş sözleşmelerinin feshinden önce durumun diğer tarafa bildirilmesi gerekir.\n\n'
          'İş sözleşmeleri;\n'
          'a) İşi altı aydan az sürmüş olan işçi için, bildirimin diğer tarafa yapılmasından başlayarak iki hafta sonra,\n'
          'b) İşi altı aydan birbuçuk yıla kadar sürmüş olan işçi için, dört hafta sonra,\n'
          'c) İşi birbuçuk yıldan üç yıla kadar sürmüş olan işçi için, altı hafta sonra,\n'
          'd) İşi üç yıldan fazla sürmüş işçi için, sekiz hafta sonra feshedilmiş sayılır.\n\n'
          'Bildirim şartına uymayan taraf, bildirim süresine ilişkin ücret tutarında tazminat (ihbar tazminatı) ödemek zorundadır.',
      keywords: ['ihbar', 'fesih', 'süreli fesih', 'kıdem', 'tazminat'],
      accentColor: Color(0xFF10B981),
    ),
    LawArticle(
      id: 'is_18',
      lawCode: 'İş Kanunu',
      lawFullName: '4857 Sayılı İş Kanunu',
      articleNumber: '18',
      title: 'Feshin Geçerli Sebebe Dayandırılması (İş Güvencesi)',
      summary: '30+ işçi, 6 ay kıdem şartı ve işe iade davasında geçerli fesih nedenleri.',
      fullText:
          'Otuz veya daha fazla işçi çalıştıran işyerlerinde en az altı aylık kıdemi olan işçinin belirsiz süreli iş sözleşmesini fesheden işveren, işçinin yeterliliğinden veya davranışlarından ya da işletmenin, işyerinin veya işin gereklerinden kaynaklanan geçerli bir sebebe dayanmak zorundadır.\n\n'
          'Özellikle sendika üyeliği, mevzuattan doğan hakları takip etmek için işveren aleyhine başvuruda bulunmak, ırk, renk, cinsiyet, medeni hal, hamilelik, doğum, din ve siyasi görüş fesih için geçerli bir sebep oluşturmaz.',
      keywords: ['işe iade', 'iş güvencesi', 'geçerli sebep', 'otuz işçi'],
      accentColor: Color(0xFF10B981),
    ),
    LawArticle(
      id: 'is_24',
      lawCode: 'İş Kanunu',
      lawFullName: '4857 Sayılı İş Kanunu',
      articleNumber: '24',
      title: 'İşçinin Haklı Nedenle Derhal Fesih Hakkı',
      summary: 'Ücretin ödenmemesi, SGK prim eksikliği, ahlak ve iyi niyet kurallarına aykırılık halleri.',
      fullText:
          'Süresi belirli olsun veya olmasın işçi, aşağıda yazılı hallerde iş sözleşmesini sürenin bitiminden önce veya bildirim süresini beklemeksizin feshedebilir:\n\n'
          'I. Sağlık sebepleri\n'
          'II. Ahlak ve iyiniyet kurallarına uymayan haller ve benzerleri:\n'
          '- İşveren tarafından işçinin ücreti kanun hükümleri veya sözleşme şartlarına uygun olarak hesap edilmez veya ödenmezse (m. 24/II-e),\n'
          '- İşveren işçinin veya ailesi üyelerinden birinin şeref ve namusuna dokunacak şekilde sözler söyler, davranışlarda bulunursa,\n'
          '- Çalışma şartları uygulanmazsa.\n'
          'III. Zorlayıcı sebepler.',
      keywords: ['haklı fesih', 'kıdem tazminatı', 'ücret', 'fazla mesai', 'mobbing'],
      accentColor: Color(0xFF10B981),
    ),
    LawArticle(
      id: 'is_25',
      lawCode: 'İş Kanunu',
      lawFullName: '4857 Sayılı İş Kanunu',
      articleNumber: '25',
      title: 'İşverenin Haklı Nedenle Derhal Fesih Hakkı',
      summary: 'Devamsızlık, doğruluk ve bağlılığa uymayan davranışlar ile 6 iş günlük hak düşürücü süre.',
      fullText:
          'Süresi belirli olsun veya olmasın işveren, aşağıda yazılı hallerde iş sözleşmesini sürenin bitiminden önce veya bildirim süresini beklemeksizin feshedebilir:\n\n'
          'II. Ahlak ve iyi niyet kurallarına uymayan haller:\n'
          '- İşçinin işverenin güvenini kötüye kullanmak, hırsızlık yapmak, işverenin meslek sırlarını ortaya atmak gibi doğruluk ve bağlılığa uymayan davranışlarda bulunması (25/II-e),\n'
          '- İşçinin işverenden izin almaksızın ardı ardına iki işgünü veya bir ay içinde üç işgünü işine devam etmemesi (25/II-g),\n'
          '- İşçinin yapmakla ödevli bulunduğu görevleri kendisine hatırlatıldığı halde yapmamakta ısrar etmesi (25/II-h).\n\n'
          'Not: m. 26 gereği öğrenmeden itibaren 6 iş günü ve her halde 1 yıl içinde kullanılmalıdır.',
      keywords: ['devamsızlık', 'haklı fesih', 'altı iş günü', 'işveren'],
      accentColor: Color(0xFF10B981),
    ),
    LawArticle(
      id: 'tbk_49',
      lawCode: 'TBK',
      lawFullName: '6098 Sayılı Türk Borçlar Kanunu',
      articleNumber: '49',
      title: 'Haksız Fiil Sorumluluğu',
      summary: 'Kusurlu ve hukuka aykırı bir fiille başkasına zarar verenin tazminat yükümlülüğü.',
      fullText:
          'Kusurlu ve hukuka aykırı bir fiille başkasına zarar veren, bu zararı gidermekle yükümlüdür.\n\n'
          'Zarar verici fiili yasaklayan bir hukuk kuralı bulunmasa bile, ahlaka aykırı bir fiille başkasına kasten zarar veren de, bu zararı gidermekle yükümlüdür.',
      keywords: ['haksız fiil', 'tazminat', 'kusur', 'zarar'],
      accentColor: Color(0xFF6366F1),
    ),
    LawArticle(
      id: 'tbk_315',
      lawCode: 'TBK',
      lawFullName: '6098 Sayılı Türk Borçlar Kanunu',
      articleNumber: '315',
      title: 'Kiracının Temerrüdü (Tahliye İhtarı)',
      summary: 'Konut ve çatılı işyeri kiralarında 30 günlük yazılı ödeme ve tahliye ihtarı.',
      fullText:
          'Kiracı, kiralananın tesliminden sonra muaccel olan kira bedelini veya yan gideri ödeme borcunu ifa etmezse, kiraya veren kiracıya yazılı olarak bir süre verip, bu sürede de ifa etmeme durumunda, sözleşmeyi feshedeceğini bildirebilir.\n\n'
          'Kiracıya verilecek süre en az on gün, konut ve çatılı işyeri kiralarında ise en az otuz gündür. Bu süre, kiracıya yazılı bildirimin yapıldığı tarihi izleyen günden itibaren işlemeye başlar.',
      keywords: ['kira', 'temerrüt', 'tahliye', 'otuz gün', 'ihtar'],
      accentColor: Color(0xFF6366F1),
    ),
    LawArticle(
      id: 'tbk_344',
      lawCode: 'TBK',
      lawFullName: '6098 Sayılı Türk Borçlar Kanunu',
      articleNumber: '344',
      title: 'Kira Bedelinin Belirlenmesi ve 5 Yıl Kuralı',
      summary: 'TÜFE 12 aylık ortalama sınırı ve 5 yıldan uzun süreli sözleşmelerde kira tespit davası.',
      fullText:
          'Tarafların yenilenen kira dönemlerinde uygulanacak kira bedeline ilişkin anlaşmaları, bir önceki kira yılında tüketici fiyat endeksindeki oniki aylık ortalamalara göre değişim oranını geçmemek koşuluyla geçerlidir.\n\n'
          'Taraflarca bu konuda bir anlaşma yapılıp yapılmadığına bakılmaksızın, beş yıldan uzun süreli veya beş yıldan sonra yenilenen kira sözleşmelerinde ve bundan sonraki her beş yılın sonunda, yeni kira yılında uygulanacak kira bedeli, hâkim tarafından TÜFE oranı, kiralananın durumu ve emsal kira bedelleri göz önünde tutularak hakkaniyete uygun biçimde belirlenir.',
      keywords: ['kira tespit', 'tüfe', 'beş yıl', 'emsal', 'artış'],
      accentColor: Color(0xFF6366F1),
    ),
    LawArticle(
      id: 'tmk_166',
      lawCode: 'TMK',
      lawFullName: '4721 Sayılı Türk Medeni Kanunu',
      articleNumber: '166',
      title: 'Evlilik Birliğinin Sarsılması (Boşanma)',
      summary: 'Çekişmeli ve 1 yıl süren evliliklerde anlaşmalı boşanma koşulları.',
      fullText:
          'Evlilik birliği, ortak hayatı sürdürmeleri kendilerinden beklenmeyecek derecede temelinden sarsılmış olursa, eşlerden her biri boşanma davası açabilir.\n\n'
          'Davacının kusuru daha ağır ise, davalının açılan davaya itiraz hakkı vardır. Bununla beraber bu itiraz, hakkın kötüye kullanılması niteliğinde ise ve evlilik birliğinin devamında davalı ve çocuklar bakımından korunmaya değer bir yarar kalmamışsa boşanmaya karar verilebilir.\n\n'
          'Evlilik en az bir yıl sürmüş ise, eşlerin birlikte başvurması ya da bir eşin diğerinin davasını kabul etmesi hâlinde, evlilik birliği temelinden sarsılmış sayılır (Anlaşmalı Boşanma).',
      keywords: ['boşanma', 'anlaşmalı', 'kusur', 'evlilik birliği'],
      accentColor: Color(0xFF991B1B),
    ),
    LawArticle(
      id: 'tmk_175',
      lawCode: 'TMK',
      lawFullName: '4721 Sayılı Türk Medeni Kanunu',
      articleNumber: '175',
      title: 'Yoksulluk Nafakası',
      summary: 'Boşanma yüzünden yoksulluğa düşecek ve kusuru daha ağır olmayan tarafın nafaka hakkı.',
      fullText:
          'Boşanma yüzünden yoksulluğa düşecek taraf, kusuru daha ağır olmamak koşuluyla geçimi için diğer taraftan malî gücü oranında süresiz olarak nafaka isteyebilir.\n\n'
          'Nafaka yükümlüsünün kusuru aranmaz.',
      keywords: ['nafaka', 'yoksulluk', 'boşanma', 'kusur'],
      accentColor: Color(0xFF991B1B),
    ),
    LawArticle(
      id: 'iik_62',
      lawCode: 'İİK',
      lawFullName: '2004 Sayılı İcra ve İflas Kanunu',
      articleNumber: '62',
      title: 'Ödeme Emrine İtiraz Süresi ve Şekli',
      summary: 'İlamsız icra takibinde 7 günlük itiraz süresi, kısmi itiraz ve imzaya itiraz kuralları.',
      fullText:
          'İtiraz etmek isteyen borçlu, itirazını, ödeme emrinin tebliği tarihinden itibaren yedi gün içinde dilekçe ile veya sözlü olarak icra dairesine bildirmeye mecburdur.\n\n'
          'Borcun bir kısmına itiraz eden borçlunun o kısmın cihet ve miktarını açıkça göstermesi lazımdır. Aksi takdirde itiraz edilmemiş sayılır.\n\n'
          'Borçlu itirazında imzayı ayrıca ve açıkça inkar etmezse takip yönünden senetteki imzayı kabul etmiş sayılır.',
      keywords: ['icra', 'ödeme emri', 'itiraz', 'yedi gün', 'imza'],
      accentColor: Color(0xFFF59E0B),
    ),
    LawArticle(
      id: 'iik_67',
      lawCode: 'İİK',
      lawFullName: '2004 Sayılı İcra ve İflas Kanunu',
      articleNumber: '67',
      title: 'İtirazın İptali Davası ve İcra İnkar Tazminatı',
      summary: 'İtirazın tebliğinden itibaren 1 yıllık dava süresi ve %20 icra inkar tazminatı.',
      fullText:
          'Takip talebine itiraz edilen alacaklı, itirazın tebliği tarihinden itibaren bir sene içinde mahkemeye başvurarak, genel hükümler dairesinde alacağının varlığını ispat suretiyle itirazın iptalini dava edebilir.\n\n'
          'Bu davada borçlunun itirazının haksızlığına karar verilirse borçlu; takibinde haksız ve kötü niyetli görülürse alacaklı; diğer tarafın talebi üzerine iki tarafın durumuna, davanın ve hükmolunan şeyin tahammülüne göre, red veya hükmolunan meblağın yüzde yirmisinden aşağı olmamak üzere, uygun bir tazminatla mahkum edilir.',
      keywords: ['itirazın iptali', 'icra inkar', 'yüzde yirmi', 'bir yıl'],
      accentColor: Color(0xFFF59E0B),
    ),
    LawArticle(
      id: 'iik_89',
      lawCode: 'İİK',
      lawFullName: '2004 Sayılı İcra ve İflas Kanunu',
      articleNumber: '89',
      title: 'Üçüncü Kişilerdeki Hak ve Alacakların Haczi (89/1-2-3)',
      summary: 'Birinci, ikinci ve üçüncü haciz ihbarnamelerinde 7 ve 15 günlük kesin süreler.',
      fullText:
          'Hamiline ait olmayan veya cirosu kabil bir senetle müstenit bulunmayan alacak veya sair bir talep hakkı veya borçlunun üçüncü şahıs elindeki taşınır bir malı haczedilirse icra memuru; borçlu olan hakiki veya hükmi şahsa bundan böyle borcunu yalnız icra dairesine ödeyebileceğini bildirir (Birinci Haciz İhbarnamesi - 89/1).\n\n'
          'Üçüncü şahıs; borcu olmadığını veya malın yedinde bulunmadığını ihbarnamenin tebliğinden itibaren yedi gün içinde icra dairesine bildirmeye mecburdur. Aksi halde borç zimmetinde sayılır ve ikinci (89/2) ile üçüncü (89/3 - 15 gün menfi tespit süresi) ihbarname süreçleri işler.',
      keywords: ['haciz ihbarnamesi', '89/1', 'üçüncü kişi', 'menfi tespit'],
      accentColor: Color(0xFFF59E0B),
    ),
    LawArticle(
      id: 'ttk_18',
      lawCode: 'TTK',
      lawFullName: '6102 Sayılı Türk Ticaret Kanunu',
      articleNumber: '18',
      title: 'Tacir Olmanın Hükümleri ve İhtar Şekli',
      summary: 'Basiretli iş adamı gibi hareket etme ve tacirler arası temerrüt/fesih ihtarlarının şekil şartı.',
      fullText:
          '(2) Her tacirin, ticaretine ait bütün faaliyetlerinde basiretli bir iş adamı gibi hareket etmesi gerekir.\n\n'
          '(3) Tacirler arasında, diğer tarafı temerrüde düşürmeye, sözleşmeyi feshe, sözleşmeden dönmeye ilişkin ihbarlar veya ihtarlar noter aracılığıyla, taahhütlü mektupla, telgrafla veya güvenli elektronik imza kullanılarak kayıtlı elektronik posta (KEP) sistemi ile yapılır.',
      keywords: ['tacir', 'basiretli', 'ihtar', 'noter', 'kep', 'fesih'],
      accentColor: Color(0xFFD97706),
    ),
    LawArticle(
      id: 'ttk_23',
      lawCode: 'TTK',
      lawFullName: '6102 Sayılı Türk Ticaret Kanunu',
      articleNumber: '23',
      title: 'Fatura ve Teyit Mektubu (8 Gün Kuralı)',
      summary: 'Faturayı alan kişinin 8 gün içinde itiraz etmemesi halinde içeriğini kabul etmiş sayılması.',
      fullText:
          '(2) Bir fatura alan kişi aldığı tarihten itibaren sekiz gün içinde, faturanın içeriği hakkında bir itirazda bulunmamışsa bu içeriği kabul etmiş sayılır.\n\n'
          '(3) Telefonla, telgrafla, herhangi bir iletişim veya bilişim aracıyla veya diğer bir teknik araçla ya da sözlü olarak kurulan sözleşmelerle yapılan açıklamaların içeriğini doğrulayan bir yazıyı alan kişi, bunu aldığı tarihten itibaren sekiz gün içinde itirazda bulunmamışsa, söz konusu teyit mektubunun yapılan sözleşmeye veya açıklamalara uygun olduğunu kabul etmiş sayılır.',
      keywords: ['fatura', 'sekiz gün', 'itiraz', 'teyit mektubu', 'ticari'],
      accentColor: Color(0xFFD97706),
    ),
  ];
}
