import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'Sim/halaman_sim.dart';
import 'dokumen/halaman_dokumen.dart';
import 'kendaraan/view/halaman_kendaraan_view.dart';
import 'profile/halaman_profil.dart';
import 'riwayat/view/halaman_riwayat.dart';
import 'service_locator.dart';
import 'services/api_service.dart';
import 'services/update_service.dart';
import 'tamu/view/halaman_tamu.dart';
import 'theme/app_theme.dart';
import 'truk/view/halaman_truk.dart';
import 'tugas Ob/view/tugas_ob_page.dart';
import 'tugas umum/view/laporan_tugas_umum_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  // Lazy-load tab Riwayat & Profil agar tidak menembak banyak API/Keystore saat baru login
  final List<Widget?> _pages = [const HalamanBeranda(), null, null];

  @override
  void initState() {
    super.initState();
    _checkForUpdate();
  }

  Future<void> _checkForUpdate() async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(seconds: 4));
      if (mounted) {
        UpdateService().checkForUpdate(context);
      }
    });
  }

  void _onDestinationSelected(int index) {
    setState(() {
      _selectedIndex = index;
      if (index == 1 && _pages[1] == null) {
        _pages[1] = const HistoryScreen();
      } else if (index == 2 && _pages[2] == null) {
        _pages[2] = const ProfileScreen();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          for (final page in _pages) page ?? const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: AppTheme.borderSubtle, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onDestinationSelected,
          height: 68,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: AppTheme.textSecondary),
              selectedIcon: Icon(Icons.home_rounded, color: AppTheme.navy),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined, color: AppTheme.textSecondary),
              selectedIcon: Icon(Icons.history_rounded, color: AppTheme.navy),
              label: 'Riwayat',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline, color: AppTheme.textSecondary),
              selectedIcon: Icon(Icons.person_rounded, color: AppTheme.navy),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Halaman Beranda (Home Page)
// ============================================================================

class HalamanBeranda extends StatefulWidget {
  const HalamanBeranda({super.key});

  @override
  State<HalamanBeranda> createState() => _HalamanBerandaState();
}

class _HalamanBerandaState extends State<HalamanBeranda> {
  final ApiService _apiService = locator<ApiService>();
  String _userName = '';
  String? _weatherInfo;
  IconData? _weatherIcon;

  static const List<_MenuItem> _menuItems = [
    _MenuItem(
      title: 'Formulir Tamu',
      subtitle: 'Catat tamu berkunjung',
      icon: Icons.people_alt_rounded,
      color: Color(0xFFEA580C),
      page: GuestMenuScreen(),
    ),
    _MenuItem(
      title: 'Kendaraan',
      subtitle: 'Inventaris keluar/masuk',
      icon: Icons.local_shipping_rounded,
      color: Color(0xFF1D4ED8),
      page: HalamanKendaraanView(),
    ),
    _MenuItem(
      title: 'Cek Truk',
      subtitle: 'Kondisi truk masuk/keluar',
      icon: Icons.fire_truck_rounded,
      color: Color(0xFFDC2626),
      page: TruckPage(),
    ),
    _MenuItem(
      title: 'Dokumen',
      subtitle: 'Serah terima surat & paket',
      icon: Icons.article_rounded,
      color: Color(0xFF15803D),
      page: DocumentHandoverScreen(),
    ),
    _MenuItem(
      title: 'Serah SIM',
      subtitle: 'Serah terima SIM sopir',
      icon: Icons.badge_rounded,
      color: Color(0xFF0F766E),
      page: SimHandoverScreen(),
    ),
    _MenuItem(
      title: 'Tugas Umum',
      subtitle: 'Tugas & inventaris',
      icon: Icons.assignment_ind_rounded,
      color: Color(0xFFD97706),
      page: LaporanTugasUmumPage(),
    ),
    _MenuItem(
      title: 'Tugas OB',
      subtitle: 'Pekerjaan Office Boy',
      icon: Icons.cleaning_services_rounded,
      color: Color(0xFF7E22CE),
      page: TugasObPage(),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadUser();
    // Tunda fetch cuaca supaya frame pertama Home langsung tampil mulus
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) _fetchWeather();
    });
  }

  Future<void> _fetchWeather() async {
    try {
      double lat = -6.2088;
      double lon = 106.8456;

      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        final LocationPermission permission =
            await Geolocator.checkPermission();
        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          Position? position;
          try {
            position = await Geolocator.getLastKnownPosition();
          } catch (_) {}

          if (position == null) {
            try {
              position = await Geolocator.getCurrentPosition(
                desiredAccuracy: LocationAccuracy.low,
                timeLimit: const Duration(seconds: 3),
              );
            } catch (_) {}
          }

          if (position != null) {
            lat = position.latitude;
            lon = position.longitude;
          }
        }
      }

      final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current_weather=true',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final current = data['current_weather'];
        final temp = (current['temperature'] as num).round();
        final code = current['weathercode'] as int;

        IconData icon = Icons.wb_sunny_rounded;
        String desc = 'Cerah';

        if (code == 0) {
          icon = Icons.wb_sunny_rounded;
          desc = 'Cerah';
        } else if (code >= 1 && code <= 3) {
          icon = Icons.cloud_rounded;
          desc = 'Berawan';
        } else if (code == 45 || code == 48) {
          icon = Icons.foggy;
          desc = 'Berkabut';
        } else if (code >= 51 && code <= 67) {
          icon = Icons.grain_rounded;
          desc = 'Gerimis';
        } else if (code >= 71 && code <= 77) {
          icon = Icons.ac_unit_rounded;
          desc = 'Salju';
        } else if (code >= 80 && code <= 82) {
          icon = Icons.water_drop_rounded;
          desc = 'Hujan';
        } else if (code >= 95 && code <= 99) {
          icon = Icons.thunderstorm_rounded;
          desc = 'Badai';
        }

        if (mounted) {
          setState(() {
            _weatherInfo = '$temp°C $desc';
            _weatherIcon = icon;
          });
        }
      }
    } catch (_) {
      // Abaikan error cuaca
    }
  }

  Future<void> _loadUser() async {
    try {
      final user = await _apiService.getCurrentUser();
      if (mounted && user.nama != 'N/A') {
        setState(() => _userName = user.nama);
      }
    } catch (_) {}
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr = DateFormat('EEE, d MMM yyyy', 'id_ID').format(now);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _buildHeader(dateStr, textTheme)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 20,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlue,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Menu Operasional',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                mainAxisExtent: 152,
              ),
              delegate: SliverChildBuilderDelegate((context, index) {
                final item = _menuItems[index];
                return _MenuGridCard(
                  item: item,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => item.page),
                  ),
                );
              }, childCount: _menuItems.length),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(String dateStr, TextTheme textTheme) {
    final greeting = _getGreeting();
    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Aksen lingkaran halus ringan (tanpa asset PNG)
          Positioned(
            right: -32,
            top: -28,
            child: Container(
              width: 148,
              height: 148,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            right: 28,
            bottom: -44,
            child: Container(
              width: 108,
              height: 108,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Image.asset('assets/logo.png', width: 24),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MPPM',
                            style: textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              height: 1.05,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            'GENERAL AFFAIR',
                            style: textTheme.labelSmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _userName.isNotEmpty ? '$greeting, $_userName' : greeting,
                    style: textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 19,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _HeaderChip(
                        icon: Icons.calendar_today_rounded,
                        label: dateStr,
                      ),
                      if (_weatherInfo != null && _weatherIcon != null)
                        _HeaderChip(icon: _weatherIcon!, label: _weatherInfo!),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeaderChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w500,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Widget page;

  const _MenuItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.page,
  });
}

class _MenuGridCard extends StatelessWidget {
  final _MenuItem item;
  final VoidCallback onTap;

  const _MenuGridCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: AppTheme.cardDecoration(radius: 18),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          splashColor: item.color.withValues(alpha: 0.12),
          highlightColor: item.color.withValues(alpha: 0.05),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: item.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(item.icon, color: item.color, size: 23),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppTheme.textMuted.withValues(alpha: 0.8),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  item.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  item.subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary,
                    fontSize: 11.5,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
