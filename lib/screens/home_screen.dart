// lib/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../models/scan_result.dart';
import '../models/farmer_profile.dart';
import '../services/storage_service.dart';
import '../l10n/app_localizations.dart';
import 'chatbot_screen.dart';
import 'settings_screen.dart';
import 'weather_screen.dart';
import 'market_screen.dart';
import 'farm_dashboard_screen.dart';
import 'farmer_profile_screen.dart';
import 'expense_tracker_screen.dart';

const String _kWeatherApiKey = '886adeb4a21ae56795db0e4a81c91d26';

class HomeScreen extends StatefulWidget {
  final Widget scanWidget;
  const HomeScreen({super.key, required this.scanWidget});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String _languageCode = 'en';

  Map<String, dynamic>? _weather;
  bool _weatherLoading = false;
  String? _weatherError;
  Position? _position;
  String? _cityName;

  double _weatherLat = 19.2183;
  double _weatherLon = 72.9781;

  List<ScanResult> _history = [];
  FarmerProfile _farmerProfile = FarmerProfile.empty();
  bool _profileLoaded = false;
  bool _onboardingDismissed = false;

  // Pending alerts/notifications
  List<_AppAlert> _alerts = [];

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _fetchWeather();
    _loadHistory();
    _loadProfile();
    _loadOnboardingState();
  }

  Future<void> _loadOnboardingState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _onboardingDismissed = prefs.getBool('onboarding_dismissed') ?? false);
  }

  Future<void> _dismissOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_dismissed', true);
    setState(() => _onboardingDismissed = true);
  }

  Future<void> _loadProfile() async {
    final p = await FarmerProfile.load();
    if (mounted) {
      setState(() { _farmerProfile = p; _profileLoaded = true; });
      // Sync weather location from profile
      if (p.lat != null && p.lon != null) {
        _weatherLat = p.lat!;
        _weatherLon = p.lon!;
        _cityName = p.location.isNotEmpty ? p.location : null;
        _fetchWeather();
      }
    }
  }

  void _onProfileUpdated(FarmerProfile p) {
    setState(() => _farmerProfile = p);
    // Auto-sync weather if profile has location
    if (p.lat != null && p.lon != null) {
      _weatherLat = p.lat!;
      _weatherLon = p.lon!;
      if (p.location.isNotEmpty) _cityName = p.location;
      _fetchWeather();
    }
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _languageCode = prefs.getString('language') ?? 'en');
  }

  Future<void> _saveLanguage(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', code);
    setState(() => _languageCode = code);
  }

  Future<void> _loadHistory() async {
    final results = await StorageService.getResults();
    if (mounted) setState(() => _history = results);
  }

  void _onCityChanged(double lat, double lon, String cityDisplay) {
    _weatherLat = lat;
    _weatherLon = lon;
    _cityName = cityDisplay;
    _fetchWeather();
  }

  Future<void> _fetchWeather() async {
    setState(() { _weatherLoading = true; _weatherError = null; });
    try {
      double lat = _weatherLat;
      double lon = _weatherLon;

      // Only auto-detect if no profile location and no manual location
      if (lat == 19.2183 && lon == 72.9781 && _farmerProfile.lat == null) {
        try {
          LocationPermission perm = await Geolocator.checkPermission();
          if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
          if (perm != LocationPermission.deniedForever && perm != LocationPermission.denied) {
            final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.medium)
                .timeout(const Duration(seconds: 10));
            lat = pos.latitude; lon = pos.longitude;
            _weatherLat = lat; _weatherLon = lon;
            _position = pos;
          }
        } catch (_) {}
      }

      final url = 'https://api.openweathermap.org/data/2.5/forecast?lat=$lat&lon=$lon&units=metric&cnt=40&appid=$_kWeatherApiKey';
      final resp = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) throw Exception('API error ${resp.statusCode}');

      final data = jsonDecode(resp.body);
      if (_cityName == null || _cityName == 'Thane') {
        _cityName = data['city']?['name'] ?? 'Thane';
      }
      setState(() { _weather = data; _weatherLoading = false; });
      _generateWeatherAlerts();
    } catch (e) {
      setState(() { _weatherLoading = false; _weatherError = e.toString(); });
    }
  }

  void _generateWeatherAlerts() {
    if (_weather == null) return;
    final newAlerts = <_AppAlert>[];
    final current = _weather!['list']?[0];
    if (current == null) return;
    final temp = (current['main']?['temp'] as num?)?.toDouble() ?? 0;
    final humidity = (current['main']?['humidity'] as num?)?.toDouble() ?? 0;
    final desc = current['weather']?[0]?['description']?.toString() ?? '';
    final isMr = _languageCode == 'mr';

    if (desc.contains('rain') || desc.contains('storm')) {
      newAlerts.add(_AppAlert(
        icon: '🌧️', title: isMr ? 'पाऊस येत आहे' : 'Rain Expected',
        body: isMr ? 'फवारणी पुढे ढकला. पाणी साचणे टाळा.' : 'Postpone spraying. Ensure drainage.',
        color: Colors.blue, type: 'weather',
      ));
    }
    if (temp > 38) {
      newAlerts.add(_AppAlert(
        icon: '🌡️', title: isMr ? 'उष्णतेचा इशारा' : 'Heat Alert',
        body: isMr ? 'सकाळी सिंचन करा. झाडांना सावली द्या.' : 'Irrigate early morning. Provide shade.',
        color: Colors.orange, type: 'weather',
      ));
    }
    if (humidity > 85) {
      newAlerts.add(_AppAlert(
        icon: '🍄', title: isMr ? 'बुरशीचा धोका जास्त' : 'High Fungal Risk',
        body: isMr ? 'बुरशीनाशक फवारणी करा.' : 'Apply fungicide spray today.',
        color: Colors.red, type: 'disease',
      ));
    }
    setState(() => _alerts = newAlerts);
  }

  String get _weatherSummary {
    if (_weather == null) return '';
    final current = _weather!['list']?[0];
    if (current == null) return '';
    final temp = current['main']?['temp']?.toStringAsFixed(0) ?? '--';
    final desc = current['weather']?[0]?['description'] ?? '';
    final humidity = current['main']?['humidity'] ?? '--';
    return '$temp°C, $desc, Humidity: $humidity%';
  }

  String? get _lastScanSummary {
    if (_history.isEmpty) return null;
    final last = _history.first;
    return '${last.cropName}: ${last.diseaseName}';
  }

  // Nav items — 6 items to fit nicely
  static const List<_NavItem> _navItems = [
    _NavItem(Icons.home_outlined, Icons.home, 'home'),
    _NavItem(Icons.camera_alt_outlined, Icons.camera_alt, 'scan'),
    _NavItem(Icons.cloud_outlined, Icons.cloud, 'weather'),
    _NavItem(Icons.bar_chart_outlined, Icons.bar_chart, 'market'),
    _NavItem(Icons.agriculture_outlined, Icons.agriculture, 'my_farm'),
    _NavItem(Icons.smart_toy_outlined, Icons.smart_toy, 'chatbot'),
  ];

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations(_languageCode);

    final tabs = [
      _buildHomeTab(loc),
      widget.scanWidget,
      WeatherScreen(onCityChanged: _onCityChanged, initialLat: _farmerProfile.lat, initialLon: _farmerProfile.lon, initialCity: _farmerProfile.location),
      MarketScreen(languageCode: _languageCode),
      FarmDashboardScreen(
        profile: _farmerProfile,
        languageCode: _languageCode,
        weatherSummary: _weatherSummary,
        onProfileUpdated: _onProfileUpdated,
      ),
      ChatbotScreen(
        languageCode: _languageCode,
        lat: _position?.latitude ?? _weatherLat,
        lon: _position?.longitude ?? _weatherLon,
        cityName: _cityName,
        weatherSummary: _weatherSummary,
        lastScanResult: _lastScanSummary,
        farmerProfile: _farmerProfile,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: tabs),
      bottomNavigationBar: _buildBottomNav(loc),
    );
  }

  Widget _buildBottomNav(AppLocalizations loc) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, -2))],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(_navItems.length, (i) {
              final item = _navItems[i];
              final selected = _tab == i;
              final label = loc.t(item.labelKey);
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (i == 0) _loadHistory(); // refresh on home
                    setState(() => _tab = i);
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: selected ? 44 : 32,
                        height: selected ? 32 : 28,
                        decoration: BoxDecoration(
                          color: selected ? const Color(0xFF2E7D32).withOpacity(0.12) : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          selected ? item.selectedIcon : item.icon,
                          color: selected ? const Color(0xFF2E7D32) : Colors.grey.shade500,
                          size: selected ? 22 : 20,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
                          color: selected ? const Color(0xFF2E7D32) : Colors.grey.shade500,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildHomeTab(AppLocalizations loc) {
    final showSetupBanner = _profileLoaded && _farmerProfile.isEmpty && !_onboardingDismissed;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        title: Row(children: [
          const Text('🌿', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Text(loc.t('app_name'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ]),
        actions: [
          // Alerts bell
          if (_alerts.isNotEmpty)
            Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined, color: Colors.white),
                  onPressed: () => _showAlerts(),
                ),
                Positioned(
                  top: 8, right: 8,
                  child: Container(
                    width: 16, height: 16,
                    decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                    child: Center(child: Text('${_alerts.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold))),
                  ),
                ),
              ],
            ),
          if (!_farmerProfile.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: GestureDetector(
                onTap: () => setState(() => _tab = 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Text('👨‍🌾', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 4),
                    Text(
                      _farmerProfile.name.isNotEmpty ? _farmerProfile.name.split(' ')[0] : 'Farm',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ]),
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: _openSettings,
          ),
        ],
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: RefreshIndicator(
        onRefresh: () async { await _fetchWeather(); await _loadHistory(); },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (showSetupBanner) ...[ _buildSetupBanner(loc), const SizedBox(height: 14) ],
            if (!_farmerProfile.isEmpty) ...[ _buildFarmSummaryBanner(loc), const SizedBox(height: 14) ],
            // Alerts
            if (_alerts.isNotEmpty) ...[ _buildAlertsCard(loc), const SizedBox(height: 14) ],
            _buildWeatherSummaryCard(loc),
            const SizedBox(height: 16),
            _buildQuickActions(loc),
            const SizedBox(height: 16),
            if (_history.isNotEmpty) _buildRecentScansCard(loc),
          ],
        ),
      ),
    );
  }

  void _showAlerts() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.notifications, color: Color(0xFF2E7D32)),
              const SizedBox(width: 8),
              Text(_languageCode == 'mr' ? 'सूचना व इशारे' : 'Alerts & Notifications',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ]),
            const SizedBox(height: 12),
            ..._alerts.map((a) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: a.color.withOpacity(0.08), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: a.color.withOpacity(0.3)),
              ),
              child: Row(children: [
                Text(a.icon, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a.title, style: TextStyle(fontWeight: FontWeight.bold, color: a.color)),
                  Text(a.body, style: const TextStyle(fontSize: 12, color: Colors.black87)),
                ])),
              ]),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertsCard(AppLocalizations loc) {
    return GestureDetector(
      onTap: _showAlerts,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.orange.shade50, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.orange.shade300),
        ),
        child: Row(children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.orange),
          const SizedBox(width: 10),
          Expanded(child: Text(
            _languageCode == 'mr'
                ? '${_alerts.length} नवीन इशारे - टॅप करा'
                : '${_alerts.length} new alert${_alerts.length > 1 ? 's' : ''} — Tap to view',
            style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.orange),
          )),
          const Icon(Icons.chevron_right, color: Colors.orange),
        ]),
      ),
    );
  }

  Widget _buildSetupBanner(AppLocalizations loc) {
    final isMr = _languageCode == 'mr';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade700, Colors.green.shade500],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.25), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('🌾', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 10),
          Expanded(child: Text(
            isMr ? 'तुमची शेत प्रोफाइल तयार करा' : 'Set Up Your Farm Profile',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
          )),
          GestureDetector(onTap: _dismissOnboarding, child: const Icon(Icons.close, color: Colors.white70, size: 20)),
        ]),
        const SizedBox(height: 6),
        Text(
          isMr ? 'उत्पन्न अंदाज, वैयक्तिक AI सल्ला आणि हंगामी चेकलिस्ट मिळवा.' : 'Get yield predictions, personalized AI advice & seasonal checklists.',
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: ElevatedButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => FarmerProfileScreen(
                profile: FarmerProfile.empty(),
                onSaved: (p) { _onProfileUpdated(p); _dismissOnboarding(); },
                isOnboarding: true, languageCode: _languageCode,
              ),
            )),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white, foregroundColor: const Color(0xFF2E7D32),
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(isMr ? 'सुरुवात करा 🚀' : 'Get Started 🚀', style: const TextStyle(fontWeight: FontWeight.bold)),
          )),
          const SizedBox(width: 10),
          TextButton(onPressed: _dismissOnboarding,
              child: Text(isMr ? 'नंतर करा' : 'Skip for now', style: const TextStyle(color: Colors.white70, fontSize: 12))),
        ]),
      ]),
    );
  }

  Widget _buildFarmSummaryBanner(AppLocalizations loc) {
    final p = _farmerProfile;
    final healthy = _history.isEmpty ? 0 : _history.where((r) => r.isHealthy).length;
    final healthPct = _history.isEmpty ? 0 : ((healthy / _history.length) * 100).round();

    return GestureDetector(
      onTap: () => setState(() => _tab = 4),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2E7D32).withOpacity(0.3)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
        ),
        child: Row(children: [
          const Text('🌾', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              p.crops.isEmpty ? (loc.languageCode == 'mr' ? 'माझे शेत' : 'My Farm') : p.crops.take(3).join(' · '),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            Text(
              '${p.landAcres.toStringAsFixed(1)} acres · ${p.location.isNotEmpty ? p.location : p.soilType}',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(
              _history.isEmpty ? '—' : '$healthPct%',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18,
                  color: healthPct >= 70 ? Colors.green : Colors.orange),
            ),
            Text(loc.languageCode == 'mr' ? 'निरोगी' : 'healthy',
                style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
          ]),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ]),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => SettingsScreen(
        languageCode: _languageCode,
        onLanguageChanged: (code) { _saveLanguage(code); Navigator.pop(context); },
        farmerProfile: _farmerProfile,
        onProfileUpdated: _onProfileUpdated,
      ),
    ));
  }

  Widget _buildWeatherSummaryCard(AppLocalizations loc) {
    if (_weatherLoading) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(24),
        child: CircularProgressIndicator(color: Color(0xFF2E7D32)),
      ));
    }
    if (_weatherError != null || _weather == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.orange.shade50, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.orange.shade200),
        ),
        child: Row(children: [
          const Icon(Icons.cloud_off, color: Colors.orange),
          const SizedBox(width: 10),
          const Expanded(child: Text('Weather unavailable. Tap retry.', style: TextStyle(color: Colors.orange))),
          TextButton(onPressed: _fetchWeather, child: const Text('Retry')),
        ]),
      );
    }

    final current = _weather!['list'][0];
    final temp = current['main']['temp']?.toStringAsFixed(1) ?? '--';
    final desc = current['weather'][0]['description'] ?? '';
    final humidity = current['main']['humidity'] ?? '--';
    final wind = current['wind']['speed']?.toStringAsFixed(1) ?? '--';

    return GestureDetector(
      onTap: () => setState(() => _tab = 2),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: const Color(0xFF2E7D32).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.location_on, color: Colors.white70, size: 14),
            const SizedBox(width: 4),
            Text(_cityName ?? 'Thane', style: const TextStyle(color: Colors.white70, fontSize: 13)),
            if (_farmerProfile.lat != null)
              const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Text('📍 Farm location', style: TextStyle(color: Colors.white54, fontSize: 11)),
              ),
            const Spacer(),
            Text(DateFormat('MMM d').format(DateTime.now()), style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Text('$temp°C', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white)),
            const Spacer(),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(desc.toUpperCase(), style: const TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 0.5)),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.water_drop, color: Colors.white70, size: 14),
                Text(' $humidity%', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
              Row(children: [
                const Icon(Icons.air, color: Colors.white70, size: 14),
                Text(' $wind m/s', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ]),
          ]),
          const SizedBox(height: 8),
          Text(_getCropAdvice(temp, humidity, desc, loc),
              style: const TextStyle(color: Colors.white, fontSize: 13, fontStyle: FontStyle.italic)),
        ]),
      ),
    );
  }

  String _getCropAdvice(String temp, dynamic humidity, String desc, AppLocalizations loc) {
    final t = double.tryParse(temp) ?? 0;
    final h = humidity is int ? humidity : 0;
    final isMr = _languageCode == 'mr';
    if (desc.contains('rain') || desc.contains('drizzle')) return isMr ? '🌧️ पाऊस: बुरशीनाशक फवारणी टाळा. पाणी साचू देऊ नका.' : '🌧️ Rain: Avoid spraying. Ensure good drainage.';
    if (t > 38) return isMr ? '🌡️ अधिक उष्णता: सकाळी सिंचन करा. झाडांना सावली द्या.' : '🌡️ High heat: Irrigate early morning. Provide shade if possible.';
    if (h > 85) return isMr ? '💧 जास्त आर्द्रता: बुरशीजन्य रोगांचा धोका. हवा खेळती ठेवा.' : '💧 High humidity: Risk of fungal diseases. Ensure air circulation.';
    return isMr ? '✅ हवामान शेतीसाठी अनुकूल आहे.' : '✅ Weather is favorable for farming today.';
  }

  Widget _buildQuickActions(AppLocalizations loc) {
    final isMr = _languageCode == 'mr';
    final actions = [
      {'icon': Icons.camera_alt, 'label': loc.t('scan'), 'tab': 1, 'color': const Color(0xFF2E7D32)},
      {'icon': Icons.smart_toy, 'label': loc.t('chatbot'), 'tab': 5, 'color': const Color(0xFF1565C0)},
      {'icon': Icons.agriculture, 'label': loc.t('my_farm'), 'tab': 4, 'color': const Color(0xFF558B2F)},
      {'icon': Icons.bar_chart, 'label': loc.t('market'), 'tab': 3, 'color': const Color(0xFFE65100)},
      {'icon': Icons.account_balance_wallet, 'label': isMr ? 'खर्च' : 'Expenses', 'tab': -1, 'color': const Color(0xFF6A1B9A)},
      {'icon': Icons.cloud, 'label': loc.t('weather'), 'tab': 2, 'color': const Color(0xFF1565C0)},
    ];
    return GridView.count(
      shrinkWrap: true, crossAxisCount: 3, physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.1,
      children: actions.map((a) => GestureDetector(
        onTap: () {
          final tab = a['tab'] as int;
          if (tab == -1) {
            Navigator.push(context, MaterialPageRoute(
                builder: (_) => ExpenseTrackerScreen(languageCode: _languageCode)));
          } else {
            setState(() => _tab = tab);
          }
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: (a['color'] as Color).withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(a['icon'] as IconData, color: a['color'] as Color, size: 24),
            ),
            const SizedBox(height: 6),
            Text(a['label'] as String,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.black87),
                textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      )).toList(),
    );
  }

  Widget _buildRecentScansCard(AppLocalizations loc) {
    final recent = _history.take(3).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('🌿', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 6),
          Text(loc.t('history'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const Spacer(),
          TextButton(onPressed: () => setState(() => _tab = 1), child: Text(loc.t('scan'))),
        ]),
        const SizedBox(height: 8),
        ...recent.map((r) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Text(r.cropEmoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.cropName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              Text(r.diseaseName, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: r.isHealthy ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(r.isHealthy ? '✅' : '⚠️', style: const TextStyle(fontSize: 12)),
            ),
          ]),
        )),
      ]),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String labelKey;
  const _NavItem(this.icon, this.selectedIcon, this.labelKey);
}

class _AppAlert {
  final String icon;
  final String title;
  final String body;
  final Color color;
  final String type;
  const _AppAlert({required this.icon, required this.title, required this.body, required this.color, required this.type});
}