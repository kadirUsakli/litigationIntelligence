import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class ProfilePage extends StatefulWidget {
  final bool isDark;
  final String userName;
  final String userEmail;
  final String baroInfo;
  final int totalDocuments;
  final int totalScannedPages;
  final Future<void> Function(String name, String baroInfo) onSaveProfile;
  final Future<void> Function() onSignOut;

  const ProfilePage({
    super.key,
    required this.isDark,
    required this.userName,
    required this.userEmail,
    required this.baroInfo,
    required this.totalDocuments,
    required this.totalScannedPages,
    required this.onSaveProfile,
    required this.onSignOut,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  bool _autoOcrEnabled = true;
  bool _notificationsEnabled = true;

  void _showEditProfileDialog() {
    final nameCtrl = TextEditingController(
      text: widget.userName
          .replaceFirst(RegExp(r'^Av\.\s*', caseSensitive: false), ''),
    );
    final baroCtrl = TextEditingController(text: widget.baroInfo);
    final isDark = widget.isDark;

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
              await widget.onSaveProfile(newName, newBaro);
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

  Future<void> _confirmSignOut() async {
    HapticFeedback.lightImpact();
    final isDark = widget.isDark;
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
      await widget.onSignOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = widget.isDark;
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
                              widget.userName,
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
                            widget.userEmail,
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
                              widget.baroInfo,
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
                            '${widget.totalDocuments}',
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
                            '${widget.totalScannedPages}',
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
            onPressed: _confirmSignOut,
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
}
