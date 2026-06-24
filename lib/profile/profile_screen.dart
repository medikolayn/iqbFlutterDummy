import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutkit/helpers/theme/app_notifier.dart';
import 'package:flutkit/helpers/theme/app_theme.dart';
import 'package:flutkit/helpers/theme/theme_type.dart';
import 'package:flutkit/providers/auth_provider.dart';

import '../../services/biometric_service.dart';
import '../../services/cache_service.dart';
import '../features/auth/screens/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _biometricAvailable = false;
  BiometricType _biometricType = BiometricType.none;
  bool _notificationsEnabled = true;
  int _cacheSize = 0;

  @override
  void initState() {
    super.initState();
    _checkBiometric();
    _loadSettings();
  }

  Future<void> _checkBiometric() async {
    final available = await BiometricService.isAvailable();
    if (available) {
      final type = await BiometricService.getPrimaryBiometricType();
      if (mounted) {
        setState(() {
          _biometricAvailable = true;
          _biometricType = type;
        });
      }
    }
  }

  void _loadSettings() {
    setState(() {
      _cacheSize = CacheService.cacheCount;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final appNotifier = context.watch<AppNotifier>();
    final user = auth.currentUser;
    final theme = AppTheme.employeeCommunication;
    final colorScheme = theme.colorScheme;
    final isDark = appNotifier.themeMode == ThemeMode.dark;

    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(title: Text('Profil', style: TextStyle(fontWeight: FontWeight.w700, color: colorScheme.secondary))),
        
        body: ListView(
          children: [
            _buildProfileHeader(user?.name ?? 'Kullanıcı', user?.email ?? ''),
            const SizedBox(height: 8),
            _buildSection('Güvenlik', [
              if (_biometricAvailable)
                _buildSwitchTile(
                  icon: _biometricType == BiometricType.face ? Icons.face_outlined : Icons.fingerprint,
                  title: BiometricService.getBiometricName(_biometricType),
                  subtitle: 'Biyometrik ile hızlı giriş',
                  color: colorScheme.secondary,
                  value: auth.biometricEnabled,
                  onChanged: (value) async {
                    if (value) {
                      final result = await BiometricService.authenticate(
                        reason: 'Biyometrik girişi etkinleştirmek için doğrulayın',
                      );
                      if (result.success) {
                        auth.setBiometricEnabled(true);
                        _showSnackBar('Biyometrik giriş etkinleştirildi!');
                      } else {
                        _showSnackBar(result.errorMessage ?? 'Doğrulama başarısız', isError: true);
                      }
                    } else {
                      auth.setBiometricEnabled(false);
                      _showSnackBar('Biyometrik giriş devre dışı bırakıldı.');
                    }
                  },
                ),
              _buildNavTile(
                icon: Icons.lock_outline,
                title: 'Şifremi Değiştir',
                subtitle: 'Hesap güvenliği',
                color: colorScheme.secondary,
                onTap: _showChangePasswordDialog,
              ),
            ]),
            const SizedBox(height: 8),
            _buildSection('Tercihler', [
              _buildSwitchTile(
                icon: Icons.dark_mode_outlined,
                title: 'Karanlık Mod',
                subtitle: 'Arayüz teması',
                color: colorScheme.primary,
                value: isDark,
                onChanged: (v) {
                  context.read<AppNotifier>().updateTheme(v ? ThemeType.dark : ThemeType.light);
                },
              ),
            ]),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton.icon(
                onPressed: _signOut,
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Çıkış Yap'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.error,
                  side: BorderSide(color: colorScheme.error),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader(String name, String email) {
    final theme = AppTheme.employeeCommunication;
    final colorScheme = theme.colorScheme;

    return Theme(
      data: theme,
      child: Container(
        color:  theme.scaffoldBackgroundColor,
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: colorScheme.primary,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: colorScheme.onSurface),
                  ),
                  const SizedBox(height: 4),
                  Text(email, style: TextStyle(fontSize: 14, color: colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colorScheme.secondary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified, size: 12, color: colorScheme.secondary),
                        const SizedBox(width: 4),
                        Text(
                          'Doğrulanmış Hesap',
                          style: TextStyle(fontSize: 11, color: colorScheme.secondary, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.edit_outlined, color: colorScheme.onSurfaceVariant),
              onPressed: _showEditProfileDialog,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    final colorScheme = AppTheme.employeeCommunication.colorScheme 
;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Container(
          color: colorScheme.surface,
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildNavTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    final theme = AppTheme.employeeCommunication;
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: colorScheme.onSurface),
                  ),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            trailing ?? Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
   final theme = AppTheme.employeeCommunication;
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colorScheme.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: colorScheme.onSurface),
                ),
                Text(subtitle, style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: colorScheme.primary,
          ),
        ],
      ),
    );
  }

  void _signOut() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Çıkış Yap'),
        content: const Text('Hesabınızdan çıkış yapmak istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<AuthProvider>().signOut();
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog() {
    final nameController = TextEditingController(text: context.read<AuthProvider>().currentUser?.name);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Profili Düzenle'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(labelText: 'Ad Soyad', hintText: 'Adınızı girin'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showSnackBar('Profil güncellendi!');
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Şifre Değiştir'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            TextField(obscureText: true, decoration: InputDecoration(labelText: 'Mevcut Şifre')),
            SizedBox(height: 12),
            TextField(obscureText: true, decoration: InputDecoration(labelText: 'Yeni Şifre')),
            SizedBox(height: 12),
            TextField(obscureText: true, decoration: InputDecoration(labelText: 'Yeni Şifre (Tekrar)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showSnackBar('Şifre değiştirildi!');
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }
  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }
}