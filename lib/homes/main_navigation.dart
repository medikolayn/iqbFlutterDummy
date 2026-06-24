import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../providers/connectivity_provider.dart';
import 'package:flutkit/helpers/theme/app_theme.dart';
import '../../../features/auth/screens/qr/qr_screen.dart';
import '../../location/location_map_screen.dart';
import '../../profile/profile_screen.dart';
import 'home_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const QRScreen(),
    const LocationMapScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<ConnectivityProvider>(
      builder: (context, connectivity, child) {
        final theme = AppTheme.employeeCommunication;
        final colorScheme = theme.colorScheme;

        return Theme(
          data: theme,
          child: Scaffold(
          body: Column(
            children: [
              // Offline Banner
              AnimatedContainer(
                duration: const Duration(milliseconds: 10),
                height: connectivity.isOnline ? 0 : 40,
                color: AppTheme.customTheme.colorWarning,
                
                child: connectivity.isOnline
                    ? null
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.wifi_off, size: 16, color: Colors.white),
                          const SizedBox(width: 8),
                          const Text(
                            'Çevrimdışı — Önbellek verileri gösteriliyor',
                            style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
              ),
              Expanded(child: _screens[_currentIndex]),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              border: Border(
                top: BorderSide(color: AppTheme.customTheme.border, width: 0.5),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(0, Icons.home_outlined, Icons.home, 'Ana Sayfa', colorScheme),
                    _buildNavItem(1, Icons.qr_code_scanner_outlined, Icons.qr_code_scanner, 'QR Kod', colorScheme),
                    _buildNavItem(2, Icons.map_outlined, Icons.map, 'Harita', colorScheme),
                    _buildNavItem(3, Icons.person_outline, Icons.person, 'Profil', colorScheme),
                  ],
                ),
              ),
            ),
          ),
        ));
      },
    );
  }

  Widget _buildNavItem(int index, IconData icon, IconData activeIcon, String label, ColorScheme colorScheme) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? colorScheme.primary.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? colorScheme.primary : colorScheme.onSurfaceVariant,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive ? colorScheme.primary : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}