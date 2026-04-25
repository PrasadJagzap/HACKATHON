// lib/screens/weather_screen.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

class WeatherScreen extends StatefulWidget {
  final void Function(double lat, double lon, String cityDisplay)? onCityChanged;
  final double? initialLat;
  final double? initialLon;
  final String? initialCity;

  const WeatherScreen({
    super.key,
    this.onCityChanged,
    this.initialLat,
    this.initialLon,
    this.initialCity,
  });

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  Map<String, dynamic>? _current;
  List<dynamic>? _forecast;
  bool _loading = true;
  String? _error;

  static const String _apiKey = '886adeb4a21ae56795db0e4a81c91d26';

  late double _lat;
  late double _lon;
  late String _cityDisplay;

  final TextEditingController _searchCtrl = TextEditingController();
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    // Use profile location if provided
    _lat = widget.initialLat ?? 19.2183;
    _lon = widget.initialLon ?? 72.9781;
    _cityDisplay = (widget.initialCity?.isNotEmpty == true) ? widget.initialCity! : 'Thane, Maharashtra';
    _fetch();
  }

  @override
  void didUpdateWidget(WeatherScreen old) {
    super.didUpdateWidget(old);
    // Sync if profile location changes
    if (widget.initialLat != null && widget.initialLon != null &&
        (widget.initialLat != old.initialLat || widget.initialLon != old.initialLon)) {
      _lat = widget.initialLat!;
      _lon = widget.initialLon!;
      if (widget.initialCity?.isNotEmpty == true) _cityDisplay = widget.initialCity!;
      _fetch();
    }
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    try {
      final curRes = await http.get(Uri.parse(
          'https://api.openweathermap.org/data/2.5/weather?lat=$_lat&lon=$_lon&units=metric&appid=$_apiKey'
      )).timeout(const Duration(seconds: 10));

      final fctRes = await http.get(Uri.parse(
          'https://api.openweathermap.org/data/2.5/forecast?lat=$_lat&lon=$_lon&units=metric&cnt=40&appid=$_apiKey'
      )).timeout(const Duration(seconds: 10));

      if (curRes.statusCode == 200 && fctRes.statusCode == 200) {
        setState(() {
          _current = jsonDecode(curRes.body);
          _forecast = (jsonDecode(fctRes.body) as Map)['list'] as List;
          _loading = false;
        });
      } else {
        final body = jsonDecode(curRes.body);
        setState(() { _error = body['message'] ?? 'Error ${curRes.statusCode}'; _loading = false; });
      }
    } catch (e) {
      setState(() { _error = 'Network error. Check your connection.'; _loading = false; });
    }
  }

  Future<void> _searchCity(String query) async {
    if (query.trim().isEmpty) return;
    setState(() => _searching = true);
    try {
      final res = await http.get(Uri.parse(
          'https://api.openweathermap.org/geo/1.0/direct?q=${Uri.encodeComponent(query)}&limit=5&appid=$_apiKey'
      )).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final results = jsonDecode(res.body) as List;
        if (results.isEmpty) {
          _showError('No results for "$query".');
        } else if (results.length == 1) {
          _applyLocation(results[0]);
        } else {
          _showLocationPicker(results);
        }
      } else {
        _showError('Could not search. Try again.');
      }
    } catch (e) {
      _showError('Network error during search.');
    } finally {
      setState(() => _searching = false);
    }
  }

  void _applyLocation(Map<String, dynamic> loc) {
    final name = loc['name'] as String;
    final state = loc['state'] as String? ?? '';
    final country = loc['country'] as String? ?? '';
    final newLat = (loc['lat'] as num).toDouble();
    final newLon = (loc['lon'] as num).toDouble();
    final newDisplay = [name, if (state.isNotEmpty) state, country].join(', ');

    setState(() { _lat = newLat; _lon = newLon; _cityDisplay = newDisplay; _searchCtrl.clear(); });
    widget.onCityChanged?.call(newLat, newLon, newDisplay);
    Navigator.pop(context);
    _fetch();
  }

  void _applyPreset(double lat, double lon, String display) {
    setState(() { _lat = lat; _lon = lon; _cityDisplay = display; _searchCtrl.clear(); });
    widget.onCityChanged?.call(lat, lon, display);
    Navigator.pop(context);
    _fetch();
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red.shade600));
  }

  void _shareWeather() {
    if (_current == null) return;
    final main = _current!['main'] as Map<String, dynamic>;
    final weather = (_current!['weather'] as List)[0];
    final wind = _current!['wind'] as Map<String, dynamic>;
    final temp = (main['temp'] as num).toStringAsFixed(1);
    final humidity = main['humidity'];
    final desc = weather['description'];
    final windSpeed = (wind['speed'] as num).toStringAsFixed(1);
    final risks = _getDiseaseRisks(
      (main['temp'] as num).toDouble(),
      (main['humidity'] as num).toDouble(),
      0,
    );
    final buf = StringBuffer();
    buf.writeln('🌾 Weather Report - $_cityDisplay');
    buf.writeln('📅 ${DateFormat('EEEE, MMM d yyyy').format(DateTime.now())}');
    buf.writeln('');
    buf.writeln('🌡️ Temperature: $temp°C');
    buf.writeln('💧 Humidity: $humidity%');
    buf.writeln('💨 Wind: ${windSpeed}m/s');
    buf.writeln('☁️ Condition: $desc');
    buf.writeln('');
    buf.writeln('🌱 Crop Disease Risk:');
    for (final r in risks) {
      buf.writeln('  ${r['icon']} ${r['disease']}: ${r['risk']}');
    }
    buf.writeln('');
    buf.writeln('From Plant Doctor App');
    Share.share(buf.toString(), subject: 'Weather & Crop Risk Report');
  }

  void _showLocationPicker(List results) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          const Text('Select a location', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          ...results.map((loc) {
            final name = loc['name'] as String;
            final state = loc['state'] as String? ?? '';
            final country = loc['country'] as String? ?? '';
            final label = [name, if (state.isNotEmpty) state, country].join(', ');
            return ListTile(
              leading: const Icon(Icons.location_on, color: Color(0xFF2E7D32)),
              title: Text(label),
              onTap: () => _applyLocation(loc),
            );
          }),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  void _openSearchSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Change Location', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 6),
              Text('Search any city in the world', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
              const SizedBox(height: 16),
              TextField(
                controller: _searchCtrl,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: _searchCity,
                decoration: InputDecoration(
                  hintText: 'e.g. Mumbai, Delhi, London...',
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF2E7D32)),
                  suffixIcon: _searching
                      ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                      : IconButton(icon: const Icon(Icons.send, color: Color(0xFF2E7D32)), onPressed: () => _searchCity(_searchCtrl.text)),
                  filled: true, fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Quick select', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8, runSpacing: 8,
                children: [
                  {'name': 'Mumbai', 'lat': 19.0760, 'lon': 72.8777, 'display': 'Mumbai, Maharashtra'},
                  {'name': 'Delhi', 'lat': 28.6139, 'lon': 77.2090, 'display': 'New Delhi, Delhi'},
                  {'name': 'Pune', 'lat': 18.5204, 'lon': 73.8567, 'display': 'Pune, Maharashtra'},
                  {'name': 'Bengaluru', 'lat': 12.9716, 'lon': 77.5946, 'display': 'Bengaluru, Karnataka'},
                  {'name': 'Hyderabad', 'lat': 17.3850, 'lon': 78.4867, 'display': 'Hyderabad, Telangana'},
                  {'name': 'Nashik', 'lat': 19.9975, 'lon': 73.7898, 'display': 'Nashik, Maharashtra'},
                  {'name': 'Nagpur', 'lat': 21.1458, 'lon': 79.0882, 'display': 'Nagpur, Maharashtra'},
                  {'name': 'Aurangabad', 'lat': 19.8762, 'lon': 75.3433, 'display': 'Aurangabad, Maharashtra'},
                ].map((city) => ActionChip(
                  label: Text(city['name'] as String),
                  backgroundColor: const Color(0xFF2E7D32).withOpacity(0.08),
                  labelStyle: const TextStyle(color: Color(0xFF2E7D32), fontSize: 12),
                  onPressed: () => _applyPreset(city['lat'] as double, city['lon'] as double, city['display'] as String),
                )).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _dailyForecast() {
    if (_forecast == null) return [];
    final seen = <String>{};
    final days = <Map<String, dynamic>>[];
    for (final slot in _forecast!) {
      final dt = DateTime.fromMillisecondsSinceEpoch((slot['dt'] as int) * 1000);
      final key = '${dt.year}-${dt.month}-${dt.day}';
      if (!seen.contains(key)) {
        seen.add(key);
        days.add(slot as Map<String, dynamic>);
        if (days.length == 5) break;
      }
    }
    return days;
  }

  List<Map<String, dynamic>> _getDiseaseRisks(double temp, double humidity, double rain) {
    final risks = <Map<String, dynamic>>[];
    if (humidity > 80 && temp > 20) {
      risks.add({'disease': 'Fungal Diseases', 'risk': 'High', 'reason': 'High humidity favors spore germination', 'icon': '🍄', 'color': 0xFFD32F2F});
    } else if (humidity > 60) {
      risks.add({'disease': 'Fungal Diseases', 'risk': 'Medium', 'reason': 'Moderate humidity present', 'icon': '🍄', 'color': 0xFFF57C00});
    } else {
      risks.add({'disease': 'Fungal Diseases', 'risk': 'Low', 'reason': 'Dry conditions limit fungal spread', 'icon': '🍄', 'color': 0xFF388E3C});
    }
    if (rain > 5) {
      risks.add({'disease': 'Late Blight', 'risk': 'High', 'reason': 'Rain creates ideal wet conditions', 'icon': '🌧️', 'color': 0xFFD32F2F});
      risks.add({'disease': 'Bacterial Spot', 'risk': 'High', 'reason': 'Splashing water spreads bacteria', 'icon': '🦠', 'color': 0xFFD32F2F});
    } else if (rain > 0.5) {
      risks.add({'disease': 'Bacterial Spot', 'risk': 'Medium', 'reason': 'Light rain can spread pathogens', 'icon': '🦠', 'color': 0xFFF57C00});
    }
    if (temp > 28 && humidity < 40) {
      risks.add({'disease': 'Spider Mites', 'risk': 'High', 'reason': 'Hot, dry conditions favor mites', 'icon': '🕷️', 'color': 0xFFD32F2F});
    } else if (temp > 25) {
      risks.add({'disease': 'Spider Mites', 'risk': 'Medium', 'reason': 'Warm weather increases mite activity', 'icon': '🕷️', 'color': 0xFFF57C00});
    }
    if (temp > 25 && humidity > 70) {
      risks.add({'disease': 'Powdery Mildew', 'risk': 'Medium', 'reason': 'Warm humid nights favor mildew', 'icon': '⬜', 'color': 0xFFF57C00});
    }
    return risks;
  }

  String _iconEmoji(String code) {
    if (code.startsWith('01')) return '☀️';
    if (code.startsWith('02') || code.startsWith('03')) return '⛅';
    if (code.startsWith('04')) return '☁️';
    if (code.startsWith('09') || code.startsWith('10')) return '🌧️';
    if (code.startsWith('11')) return '⛈️';
    if (code.startsWith('13')) return '❄️';
    return '🌫️';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1565C0),
        title: const Text('Weather & Disease Risk', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        automaticallyImplyLeading: false,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: const Icon(Icons.share, color: Colors.white), onPressed: _shareWeather, tooltip: 'Share'),
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _fetch),
        ],
      ),
      body: Column(
        children: [
          GestureDetector(
            onTap: _openSearchSheet,
            child: Container(
              width: double.infinity,
              color: const Color(0xFF0D47A1),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                const Icon(Icons.location_on, color: Colors.white70, size: 16),
                const SizedBox(width: 6),
                Expanded(child: Text(_cityDisplay,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.edit, color: Colors.white, size: 12),
                    SizedBox(width: 4),
                    Text('Change', style: TextStyle(color: Colors.white, fontSize: 11)),
                  ]),
                ),
              ]),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Text('🌦️', style: TextStyle(fontSize: 48)),
                          const SizedBox(height: 12),
                          Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                          const SizedBox(height: 16),
                          ElevatedButton(onPressed: _fetch, child: const Text('Retry')),
                        ])))
                    : _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final main = _current!['main'] as Map<String, dynamic>;
    final weather = (_current!['weather'] as List)[0] as Map<String, dynamic>;
    final wind = _current!['wind'] as Map<String, dynamic>;
    final rain = (_current!['rain'] as Map?)?['1h'] ?? 0.0;

    final temp = (main['temp'] as num).toDouble();
    final feelsLike = (main['feels_like'] as num).toDouble();
    final humidity = (main['humidity'] as num).toDouble();
    final windSpeed = (wind['speed'] as num).toDouble();
    final desc = weather['description'].toString();
    final icon = weather['icon'].toString();
    final rainD = (rain as num).toDouble();

    final risks = _getDiseaseRisks(temp, humidity, rainD);
    final daily = _dailyForecast();

    // Build alert banner if high risk
    final highRisks = risks.where((r) => r['risk'] == 'High').toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        // Alert banner
        if (highRisks.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50, borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade300),
            ),
            child: Row(children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.red),
              const SizedBox(width: 8),
              Expanded(child: Text(
                '⚠️ High Risk: ${highRisks.map((r) => r['disease']).join(', ')}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 13),
              )),
            ]),
          ),

        // Main weather card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(children: [
            Text(_iconEmoji(icon), style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 6),
            Text('${temp.toStringAsFixed(1)}°C',
                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white)),
            Text(desc[0].toUpperCase() + desc.substring(1),
                style: const TextStyle(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 4),
            Text('Feels like ${feelsLike.toStringAsFixed(1)}°C',
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _chip('💧 Humidity', '$humidity%'),
              _chip('🌧️ Rain/h', '${rainD}mm'),
              _chip('💨 Wind', '${windSpeed}m/s'),
            ]),
          ]),
        ),

        const SizedBox(height: 16),

        // 5-day forecast
        if (daily.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('5-Day Forecast', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: daily.map((slot) {
                  final dt = DateTime.fromMillisecondsSinceEpoch((slot['dt'] as int) * 1000);
                  final m = slot['main'] as Map<String, dynamic>;
                  final w = (slot['weather'] as List)[0] as Map<String, dynamic>;
                  final isToday = dt.day == DateTime.now().day;
                  final dayName = isToday ? 'Today' : ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][dt.weekday - 1];
                  return Column(children: [
                    Text(dayName, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(_iconEmoji(w['icon'].toString()), style: const TextStyle(fontSize: 22)),
                    const SizedBox(height: 2),
                    Text('${(m['temp_max'] ?? m['temp'] as num).round()}°',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    Text('${(m['temp_min'] ?? m['temp'] as num).round()}°',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                  ]);
                }).toList(),
              ),
            ]),
          ),

        const SizedBox(height: 16),

        // Disease risk
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFF2E7D32), size: 18),
              SizedBox(width: 6),
              Text('Today\'s Disease Risk Forecast', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ]),
            const SizedBox(height: 4),
            Text('Based on live weather in $_cityDisplay',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
            const SizedBox(height: 14),
            ...risks.map((r) => _riskRow(r)),
          ]),
        ),

        const SizedBox(height: 12),

        // Share / info footer
        Row(children: [
          Expanded(child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(Icons.info_outline, color: Colors.blue, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text('Weather: OpenWeatherMap • Risk: Agronomic models',
                  style: TextStyle(fontSize: 11, color: Colors.blue.shade800))),
            ]),
          )),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _shareWeather,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.share, color: Colors.green.shade700, size: 16),
                const SizedBox(width: 4),
                Text('Share', style: TextStyle(color: Colors.green.shade700, fontSize: 12, fontWeight: FontWeight.bold)),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 16),
      ]),
    );
  }

  Widget _chip(String label, String val) => Column(children: [
    Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
    Text(val, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
  ]);

  Widget _riskRow(Map<String, dynamic> r) {
    final color = Color(r['color'] as int);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withOpacity(0.06), borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3))),
      child: Row(children: [
        Text(r['icon'], style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r['disease'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          Text(r['reason'], style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
          child: Text(r['risk'], style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
        ),
      ]),
    );
  }
}