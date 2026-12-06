import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widget/justice_ai_graphic.dart';
import 'auth_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  double _pageOffset = 0;
  late AnimationController _ambientController;

  final List<OnboardingItem> _items = const [
    OnboardingItem(
      title: 'Evrak Analizi',
      subtitle: 'Saniyeler İçinde Akıllı Raporlama',
      description:
          'Dava dosyalarınızı, delil evraklarınızı ve tutanakları tarayın; yapay zeka kritik detayları anında tespit etsin.',
      tag: 'Yapay Zeka Destekli',
      icon: Icons.document_scanner_rounded,
      accentColor: Color(0xFFF59E0B),
      highlights: ['Çoklu OCR', 'PDF Analizi', 'Risk Tespiti'],
    ),
    OnboardingItem(
      title: 'Hızlı Mevzuat',
      subtitle: 'Duruşma Anında Kanun Desteği',
      description:
          'TCK, CMK, HMK, İş Kanunu, TBK, TMK, İİK ve TTK kritik maddelerine saniyeler içinde ulaşıp güvenle okuyun.',
      tag: '8 Temel Kanun',
      icon: Icons.gavel_rounded,
      accentColor: Color(0xFFFBBF24),
      highlights: ['Anlık Arama', 'Okuma Modu', 'Tek Tık Kopyala'],
    ),
    OnboardingItem(
      title: 'Kurumsal PDF Raporu',
      subtitle: 'Müvekkil ve Dosya İçin Hazır Çıktı',
      description:
          'Yapay zeka değerlendirmesi, ilgili kanun maddeleri ve strateji önerilerini tek dokunuşla PDF olarak paylaşın.',
      tag: 'Profesyonel Çıktı',
      icon: Icons.picture_as_pdf_rounded,
      accentColor: Color(0xFFD97706),
      highlights: ['Özel Şablon', 'Kanun Atıfları', 'Anında Paylaş'],
    ),
    OnboardingItem(
      title: 'Güvenli Evrak Arşivi',
      subtitle: 'Her An Elinizin Altında',
      description:
          'Tüm kayıtlı analizlerinize, baro profilinize ve dosya geçmişinize hesabınızla güvenle ve anında erişin.',
      tag: 'Kişisel Arşiv',
      icon: Icons.folder_special_rounded,
      accentColor: Color(0xFFF59E0B),
      highlights: ['Hesap İzolasyonu', 'Hızlı Filtre', 'Koyu & Açık Tema'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    _pageController.addListener(() {
      if (!_pageController.hasClients) return;
      setState(() => _pageOffset = _pageController.page ?? 0);
    });
  }

  bool get _isLast => _currentPage == _items.length - 1;

  void _onNext() {
    HapticFeedback.lightImpact();
    if (!_isLast) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    } else {
      _navigateToAuth();
    }
  }

  void _navigateToAuth() {
    HapticFeedback.mediumImpact();
    AuthService.markOnboardingSeen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const AuthPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 450),
      ),
    );
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = _items[_currentPage];

    return Scaffold(
      backgroundColor: AppTheme.primaryNavy,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0D0E12),
                  Color(0xFF181012),
                  Color(0xFF0B0C10),
                ],
                stops: [0.0, 0.52, 1.0],
              ),
            ),
          ),

          AnimatedBuilder(
            animation: _ambientController,
            builder: (context, child) {
              final val = _ambientController.value;
              return Stack(
                children: [
                  Positioned(
                    top: -90 + (val * 26),
                    left: -100 + _pageOffset * 38,
                    child: _glow(
                      AppTheme.bordeaux,
                      380,
                      0.22,
                    ),
                  ),
                  Positioned(
                    bottom: -110 - (val * 26),
                    right: -110 - _pageOffset * 34,
                    child: _glow(
                      AppTheme.bordeauxDark,
                      410,
                      0.24,
                    ),
                  ),
                  Positioned(
                    top: MediaQuery.of(context).size.height * 0.22,
                    left: MediaQuery.of(context).size.width * 0.5 - 165,
                    child: _glow(
                      currentItem.accentColor,
                      330,
                      0.11,
                    ),
                  ),
                ],
              );
            },
          ),

          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                const SizedBox(height: 6),

                Expanded(
                  flex: 5,
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final size = math.min(
                        270.0,
                        math.min(c.maxHeight, c.maxWidth) * 0.92,
                      );
                      return Center(
                        child: Transform.translate(
                          offset: Offset(
                            0,
                            math.sin(_pageOffset * math.pi) * -7,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: size * 0.82,
                                height: size * 0.82,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: currentItem.accentColor
                                          .withValues(alpha: 0.14),
                                      blurRadius: 46,
                                      spreadRadius: 6,
                                    ),
                                    BoxShadow(
                                      color: AppTheme.bordeauxDark
                                          .withValues(alpha: 0.22),
                                      blurRadius: 60,
                                      spreadRadius: 10,
                                    ),
                                  ],
                                ),
                              ),
                              JusticeAIGraphic(
                                size: size,
                                accentColor: currentItem.accentColor,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                Expanded(
                  flex: 5,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _items.length,
                    physics: const BouncingScrollPhysics(),
                    onPageChanged: (i) {
                      HapticFeedback.selectionClick();
                      setState(() => _currentPage = i);
                    },
                    itemBuilder: (context, index) => _buildPage(index),
                  ),
                ),

                const SizedBox(height: 14),
                _buildDots(),
                const SizedBox(height: 20),
                _buildBottomActions(),
                const SizedBox(height: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glow(Color color, double size, double alpha) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFD4AF37).withValues(alpha: 0.9),
                width: 1.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD4AF37).withValues(alpha: 0.28),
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
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Icon(
                      Icons.balance_rounded,
                      color: Color(0xFFD4AF37),
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: AppTheme.textLight,
                    ),
                    children: [
                      TextSpan(text: 'DAVA'),
                      TextSpan(
                        text: ' ZEKASI',
                        style: TextStyle(
                          color: AppTheme.courtroomGold,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Yapay Zeka Hukuk Asistanı',
                  style: TextStyle(
                    color: AppTheme.textMuted.withValues(alpha: 0.85),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            opacity: _isLast ? 0.0 : 1.0,
            child: InkWell(
              onTap: _isLast ? null : _navigateToAuth,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: AppTheme.secondaryNavy.withValues(alpha: 0.85),
                  border: Border.all(
                    color: AppTheme.courtroomGold.withValues(alpha: 0.28),
                    width: 1,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Atla',
                      style: TextStyle(
                        color: AppTheme.textLight,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 10.5,
                      color: AppTheme.courtroomGold,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPage(int index) {
    final item = _items[index];
    final distance = (_pageOffset - index).abs().clamp(0.0, 1.0);
    final opacity = (1.0 - distance).clamp(0.0, 1.0);
    final scale = 0.94 + (1.0 - distance) * 0.06;

    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: scale,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF1C191D).withValues(alpha: 0.92),
                      const Color(0xFF14151A).withValues(alpha: 0.94),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: item.accentColor.withValues(alpha: 0.28),
                    width: 1.15,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.42),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 36,
                      right: 36,
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              AppTheme.bordeauxLight.withValues(alpha: 0.8),
                              item.accentColor.withValues(alpha: 0.9),
                              AppTheme.bordeauxLight.withValues(alpha: 0.8),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                      child: Center(
                        child: SingleChildScrollView(
                          physics: const NeverScrollableScrollPhysics(),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppTheme.bordeauxDark
                                          .withValues(alpha: 0.45),
                                      item.accentColor.withValues(alpha: 0.16),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color:
                                        item.accentColor.withValues(alpha: 0.45),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      item.icon,
                                      size: 14,
                                      color: item.accentColor,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      item.tag,
                                      style: TextStyle(
                                        color: item.accentColor,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  item.title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppTheme.textLight,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.subtitle,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: item.accentColor,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              const SizedBox(height: 9),
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 330),
                                child: Text(
                                  item.description,
                                  textAlign: TextAlign.center,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppTheme.textMuted
                                        .withValues(alpha: 0.94),
                                    fontSize: 13,
                                    height: 1.44,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: item.highlights.asMap().entries.map((entry) {
                                    final idx = entry.key;
                                    final chip = entry.value;
                                    return Container(
                                      margin: EdgeInsets.only(
                                        right: idx < item.highlights.length - 1
                                            ? 7
                                            : 0,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.white.withValues(alpha: 0.05),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppTheme.darkBorder,
                                          width: 0.9,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 5,
                                            height: 5,
                                            decoration: BoxDecoration(
                                              color: item.accentColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            chip,
                                            maxLines: 1,
                                            style: TextStyle(
                                              color: AppTheme.textLight
                                                  .withValues(alpha: 0.88),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_items.length, (index) {
        final active = _currentPage == index;
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            _pageController.animateToPage(
              index,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
            );
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: active ? 30 : 7,
            height: 6.5,
            decoration: BoxDecoration(
              gradient: active
                  ? const LinearGradient(
                      colors: [
                        AppTheme.bordeauxLight,
                        AppTheme.courtroomGold,
                      ],
                    )
                  : null,
              color: active ? null : Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(4),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: AppTheme.courtroomGold.withValues(alpha: 0.45),
                        blurRadius: 8,
                        spreadRadius: 0.5,
                      ),
                    ]
                  : null,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildBottomActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Row(
        children: [
          if (_currentPage > 0) ...[
            InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                _pageController.previousPage(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppTheme.secondaryNavy,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.darkBorder,
                    width: 1.1,
                  ),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppTheme.textLight,
                  size: 18,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],

          Expanded(
            child: InkWell(
              onTap: _onNext,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.bordeauxDark,
                      AppTheme.bordeaux,
                      AppTheme.bordeauxLight,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.courtroomGold.withValues(alpha: 0.35),
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.bordeauxDark.withValues(alpha: 0.48),
                      blurRadius: 20,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        _isLast ? 'Hemen Başla' : 'Devam Et',
                        key: ValueKey(_isLast),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isLast
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        color: AppTheme.courtroomGoldBright,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OnboardingItem {
  final String title;
  final String subtitle;
  final String description;
  final String tag;
  final IconData icon;
  final Color accentColor;
  final List<String> highlights;

  const OnboardingItem({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.tag,
    required this.icon,
    required this.accentColor,
    required this.highlights,
  });
}
