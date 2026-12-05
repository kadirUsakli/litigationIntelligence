import 'dart:math' as math;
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
          'Dava dosyalarınızı , delil evraklarınızı ve tutanakları tarayın; yapay zeka kritik detayları anında tespit etsin.',
      tag: 'Yapay Zeka Destekli',
      icon: Icons.document_scanner_rounded,
      color: Color(0xFF38B6FF),
    ),
    OnboardingItem(
      title: 'Dilekçe & Savunma',
      subtitle: 'Hukuki Dilde Hatasız Metinler',
      description:
          'Dava konusu ve taleplerinize özel dilekçeleri, itiraz ve savunma layihalarını dakikalar içinde hazırlayın.',
      tag: 'Otomatik Yazım',
      icon: Icons.edit_document,
      color: Color(0xFF00E5FF),
    ),
    OnboardingItem(
      title: 'İçtihat & Emsal Karar',
      subtitle: 'Yargıtay ve Danıştay Arşivi',
      description:
          'Milyonlarca içtihat ve emsal karar arasından davanızın lehindeki en güçlü hukuki argümanları keşfedin.',
      tag: 'Hukuki Bellek',
      icon: Icons.gavel_rounded,
      color: Color(0xFF818CF8),
    ),
    OnboardingItem(
      title: 'Celse ve Süre Takibi',
      subtitle: 'Hak Düşürücü Süreleri Kaçırmayın',
      description:
          'Duruşma günleri, itiraz ve temyiz sürelerini akıllı takvim ve hatırlatıcılarla güvenle yönetin.',
      tag: 'Zaman Yönetimi',
      icon: Icons.event_available_rounded,
      color: Color(0xFF34D399),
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
        pageBuilder: (context, animation, secondaryAnimation) => const AuthPage(),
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
                  Color(0xFF0F1115),
                  Color(0xFF1A1215),
                  Color(0xFF0A0B0E),
                ],
                stops: [0.0, 0.55, 1.0],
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
                    top: -100 + (val * 30),
                    left: -120 + _pageOffset * 50,
                    child: _glow(
                      currentItem.color,
                      400,
                      0.18,
                    ),
                  ),
                  Positioned(
                    bottom: -120 - (val * 30),
                    right: -130 - _pageOffset * 40,
                    child: _glow(
                      AppTheme.electricBlue,
                      420,
                      0.20,
                    ),
                  ),
                  Positioned(
                    top: MediaQuery.of(context).size.height * 0.35,
                    left: MediaQuery.of(context).size.width * 0.5 - 150,
                    child: _glow(
                      const Color(0xFF1E40AF),
                      300,
                      0.08,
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
                const SizedBox(height: 8),

                Expanded(
                  flex: 5,
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final size = math.min(300.0, math.min(c.maxHeight, c.maxWidth) * 0.95);
                      return Center(
                        child: Transform.translate(
                          offset: Offset(0, math.sin(_pageOffset * math.pi) * -8),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: size * 0.85,
                                height: size * 0.85,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: currentItem.color.withValues(alpha: 0.18),
                                      blurRadius: 50,
                                      spreadRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                              JusticeAIGraphic(
                                size: size,
                                accentColor: currentItem.color,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                Expanded(
                  flex: 4,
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

                const SizedBox(height: 12),
                _buildDots(),
                const SizedBox(height: 22),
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
      padding: const EdgeInsets.fromLTRB(24, 10, 16, 0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: _isLast ? 0.0 : 1.0,
                child: InkWell(
                  onTap: _isLast ? null : _navigateToAuth,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Colors.white.withValues(alpha: 0.04),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Atla',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 11,
                          color: AppTheme.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFD4AF37).withValues(alpha: 0.9),
                    width: 1.5,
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
                      errorBuilder: (context, error, stackTrace) =>
                          const Center(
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
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: Colors.white,
                  ),
                  children: [
                    TextSpan(text: 'DAVA'),
                    TextSpan(
                      text: ' ZEKASI',
                      style: TextStyle(
                        color: AppTheme.accentCyan,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
        ],
      ),
    );
  }

  Widget _buildPage(int index) {
    final item = _items[index];
    final distance = (_pageOffset - index).abs().clamp(0.0, 1.0);
    final opacity = (1.0 - distance).clamp(0.0, 1.0);
    final scale = 0.95 + (1.0 - distance) * 0.05;

    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: scale,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
            decoration: BoxDecoration(
              color: const Color(0xFF0D172B).withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: item.color.withValues(alpha: 0.28),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        item.color.withValues(alpha: 0.20),
                        item.color.withValues(alpha: 0.07),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: item.color.withValues(alpha: 0.45),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.icon, size: 15, color: item.color),
                      const SizedBox(width: 7),
                      Text(
                        item.tag,
                        style: TextStyle(
                          color: item.color,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item.subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: item.color.withValues(alpha: 0.95),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: Text(
                    item.description,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.textMuted.withValues(alpha: 0.95),
                      fontSize: 13.5,
                      height: 1.45,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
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
        final color = _items[index].color;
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
            width: active ? 28 : 7,
            height: 7,
            decoration: BoxDecoration(
              gradient: active
                  ? LinearGradient(
                      colors: [color, color.withValues(alpha: 0.7)],
                    )
                  : null,
              color: active ? null : Colors.white.withValues(alpha: 0.20),
              borderRadius: BorderRadius.circular(4),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.55),
                        blurRadius: 8,
                        spreadRadius: 1,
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
      padding: const EdgeInsets.symmetric(horizontal: 24),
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
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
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
                    colors: [
                      AppTheme.bordeauxDark,
                      AppTheme.bordeaux,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.bordeauxDark.withValues(alpha: 0.42),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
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
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      _isLast ? Icons.check_circle_rounded : Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 20,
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
  final Color color;

  const OnboardingItem({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.tag,
    required this.icon,
    required this.color,
  });
}
