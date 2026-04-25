// lib/screens/market_screen.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';

class MarketScreen extends StatefulWidget {
  final String languageCode;
  const MarketScreen({super.key, required this.languageCode});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  static const String _apiKey = '579b464db66ec23bdd000001716fe86efa024c2e63ff3b4b7a312667';
  static const String _baseUrl = 'https://api.data.gov.in/resource/9ef84268-d588-465a-a308-a864a43d0070';

  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _loading = false;
  String? _error;
  String _searchedCrop = '';

  // All candidate quick crops
  static const List<Map<String, String>> _allQuickCrops = [
    {'en': 'Tomato',     'mr': 'टोमॅटो',    'query': 'Tomato'},
    {'en': 'Onion',      'mr': 'कांदा',      'query': 'Onion'},
    {'en': 'Potato',     'mr': 'बटाटा',      'query': 'Potato'},
    {'en': 'Wheat',      'mr': 'गहू',        'query': 'Wheat'},
    {'en': 'Soybean',    'mr': 'सोयाबीन',    'query': 'Soyabean'},
    {'en': 'Cotton',     'mr': 'कापूस',      'query': 'Cotton'},
    {'en': 'Rice',       'mr': 'भात',        'query': 'Rice'},
    {'en': 'Maize',      'mr': 'मका',        'query': 'Maize'},
    {'en': 'Chickpea',   'mr': 'हरभरा',      'query': 'Gram'},
    {'en': 'Groundnut',  'mr': 'शेंगदाणे',   'query': 'Groundnut'},
    {'en': 'Sugarcane',  'mr': 'ऊस',         'query': 'Sugarcane'},
    {'en': 'Garlic',     'mr': 'लसूण',       'query': 'Garlic'},
    {'en': 'Cauliflower','mr': 'फुलकोबी',    'query': 'Cauliflower'},
    {'en': 'Brinjal',    'mr': 'वांगी',      'query': 'Brinjal'},
    {'en': 'Banana',     'mr': 'केळी',       'query': 'Banana'},
  ];

  // Only crops confirmed to have data
  List<Map<String, String>> _validQuickCrops = [];
  bool _loadingChips = true;
  String? _commodityField;
  List<Map<String, dynamic>> _allApiRecords = [];

  @override
  void initState() {
    super.initState();
    _prefetchAndFilterChips();
  }

  /// Fetch once, cache records, then filter which quick crops have data
  Future<void> _prefetchAndFilterChips() async {
    setState(() => _loadingChips = true);
    try {
      final url = '$_baseUrl?api-key=$_apiKey&format=json&limit=500';
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) { setState(() => _loadingChips = false); return; }

      final data = jsonDecode(res.body);
      final records = (data['records'] as List?) ?? [];
      if (records.isEmpty) { setState(() => _loadingChips = false); return; }

      final first = records[0] as Map<String, dynamic>;
      _commodityField = first.keys.firstWhere(
        (k) => k.toLowerCase().contains('commodity'), orElse: () => 'commodity',
      );
      _allApiRecords = records.map((r) => r as Map<String, dynamic>).toList();

      // Keep only crops that match at least one record
      final valid = _allQuickCrops.where((c) {
        final q = c['query']!.toLowerCase();
        return _allApiRecords.any((r) =>
          (r[_commodityField]?.toString() ?? '').toLowerCase().contains(q));
      }).toList();

      setState(() { _validQuickCrops = valid; _loadingChips = false; });
    } catch (_) {
      setState(() => _loadingChips = false);
    }
  }

  Future<void> _search(String crop) async {
    if (crop.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() { _loading = true; _error = null; _results = []; _searchedCrop = crop.trim(); });

    try {
      // Use cached records if available, else fetch
      List<Map<String, dynamic>> records = _allApiRecords;
      String? field = _commodityField;

      if (records.isEmpty) {
        final url = '$_baseUrl?api-key=$_apiKey&format=json&limit=500';
        final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
        if (res.statusCode != 200) {
          setState(() { _error = 'API Error ${res.statusCode}'; _loading = false; });
          return;
        }
        final data = jsonDecode(res.body);
        records = ((data['records'] as List?) ?? []).map((r) => r as Map<String, dynamic>).toList();
        if (records.isNotEmpty) {
          field = records[0].keys.firstWhere(
            (k) => k.toLowerCase().contains('commodity'), orElse: () => 'commodity',
          );
          _allApiRecords = records;
          _commodityField = field;
        }
      }

      if (records.isEmpty) {
        setState(() { _error = 'No data in dataset.'; _loading = false; });
        return;
      }

      final filtered = records
          .where((r) => (r[field]?.toString() ?? '')
              .toLowerCase()
              .contains(crop.trim().toLowerCase()))
          .toList();

      if (filtered.isEmpty) {
        final available = records
            .map((r) => r[field]?.toString() ?? '')
            .toSet().take(5).join(', ');
        setState(() {
          _error = 'No data for "${crop.trim()}".\nAvailable: $available';
          _loading = false;
        });
      } else {
        setState(() { _results = filtered; _loading = false; });
        _checkPriceAlert(filtered);
      }
    } catch (e) {
      setState(() { _error = 'Error: $e'; _loading = false; });
    }
  }

  void _checkPriceAlert(List<Map<String, dynamic>> records) {
    final trend = _futureTrend(records);
    if (trend.contains('trending UP') || trend.contains('वाढत आहे')) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Text('📈', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(child: Text(trend, style: const TextStyle(fontSize: 12))),
        ]),
        backgroundColor: Colors.green.shade700,
        duration: const Duration(seconds: 4),
      ));
    } else if (trend.contains('trending DOWN') || trend.contains('घसरत आहे')) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Text('📉', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(child: Text(trend, style: const TextStyle(fontSize: 12))),
        ]),
        backgroundColor: Colors.red.shade700,
        duration: const Duration(seconds: 4),
      ));
    }
  }

  void _shareMarketReport() {
    if (_results.isEmpty) return;
    final summary = _priceAnalysis(_results);
    final trend = _futureTrend(_results);
    final buf = StringBuffer();
    buf.writeln('📊 Market Price Report - $_searchedCrop');
    buf.writeln('📅 ${DateFormat('dd MMM yyyy').format(DateTime.now())}');
    buf.writeln('');
    buf.writeln('💰 Summary: $summary');
    if (trend.isNotEmpty) buf.writeln('📈 Trend: $trend');
    buf.writeln('');
    buf.writeln('Market-wise Prices (₹/Quintal):');
    for (final r in _results.take(10)) {
      final market = r['market'] ?? r['apmc'] ?? '-';
      final modal = r['modal_price'] ?? '-';
      final min = r['min_price'] ?? '-';
      final max = r['max_price'] ?? '-';
      buf.writeln('  $market: Min ₹$min | Modal ₹$modal | Max ₹$max');
    }
    buf.writeln('');
    buf.writeln('Source: Agmarknet (Govt. of India)');
    buf.writeln('From KisanAI App');
    Share.share(buf.toString(), subject: '$_searchedCrop Market Price Report');
  }

  String _priceAnalysis(List<Map<String, dynamic>> records) {
    if (records.isEmpty) return '';
    final prices = records
        .map((r) => double.tryParse(r['modal_price']?.toString() ?? '') ?? 0)
        .where((p) => p > 0).toList();
    if (prices.isEmpty) return '';
    final avg = prices.reduce((a, b) => a + b) / prices.length;
    final max = prices.reduce((a, b) => a > b ? a : b);
    final min = prices.reduce((a, b) => a < b ? a : b);
    final isMr = widget.languageCode == 'mr';
    if (isMr) return 'सरासरी: ₹${avg.toStringAsFixed(0)}/क्विंटल • किमान: ₹${min.toStringAsFixed(0)} • कमाल: ₹${max.toStringAsFixed(0)}';
    return 'Avg: ₹${avg.toStringAsFixed(0)}/qtl • Min: ₹${min.toStringAsFixed(0)} • Max: ₹${max.toStringAsFixed(0)}';
  }

  String _futureTrend(List<Map<String, dynamic>> records) {
    if (records.length < 3) return '';
    final prices = records
        .map((r) => double.tryParse(r['modal_price']?.toString() ?? '') ?? 0)
        .where((p) => p > 0).toList();
    if (prices.length < 3) return '';
    final mid = prices.length ~/ 2;
    final recentAvg = prices.sublist(0, mid).reduce((a, b) => a + b) / mid;
    final olderAvg = prices.sublist(mid).reduce((a, b) => a + b) / (prices.length - mid);
    final changePct = ((recentAvg - olderAvg) / olderAvg * 100);
    final isMr = widget.languageCode == 'mr';
    if (changePct > 5) {
      return isMr
          ? '📈 किंमत वाढत आहे (+${changePct.toStringAsFixed(1)}%) — विक्री थांबवण्याचा विचार करा.'
          : '📈 Price trending UP (+${changePct.toStringAsFixed(1)}%) — Consider holding stock.';
    } else if (changePct < -5) {
      return isMr
          ? '📉 किंमत घसरत आहे (${changePct.toStringAsFixed(1)}%) — लवकर विक्री करण्याचा विचार करा.'
          : '📉 Price trending DOWN (${changePct.toStringAsFixed(1)}%) — Consider selling soon.';
    }
    return isMr ? '➡️ किंमत स्थिर आहे — बाजार पाहत राहा.' : '➡️ Price is stable — Monitor the market.';
  }

  Color _priceColor(String? modal, String? min, String? max) {
    final mo = double.tryParse(modal ?? '') ?? 0;
    final mn = double.tryParse(min ?? '') ?? 0;
    final mx = double.tryParse(max ?? '') ?? 0;
    if (mx == mn) return Colors.grey;
    final ratio = (mo - mn) / (mx - mn);
    if (ratio > 0.66) return Colors.green.shade700;
    if (ratio > 0.33) return Colors.orange.shade700;
    return Colors.red.shade700;
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final isMr = widget.languageCode == 'mr';
    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        title: Row(children: [
          const Text('📊', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Text(isMr ? 'बाजार भाव' : 'Market Prices',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ]),
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          if (_results.isNotEmpty)
            IconButton(icon: const Icon(Icons.share, color: Colors.white), onPressed: _shareMarketReport, tooltip: 'Share'),
        ],
      ),
      body: Column(children: [
        // Search bar
        Container(
          color: const Color(0xFF2E7D32),
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: _search,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: isMr ? 'पीक शोधा (उदा. Tomato, Wheat)...' : 'Search crop (e.g. Tomato, Wheat)...',
                  hintStyle: const TextStyle(color: Colors.white60),
                  prefixIcon: const Icon(Icons.search, color: Colors.white70),
                  filled: true, fillColor: Colors.white24,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _loading ? null : () => _search(_searchCtrl.text),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white24),
                child: const Icon(Icons.search, color: Colors.white, size: 20),
              ),
            ),
          ]),
        ),

        // Quick crop chips — only valid ones
        if (_loadingChips)
          Container(
            height: 44,
            color: Colors.green.shade50,
            child: const Center(
              child: SizedBox(
                width: 16, height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2E7D32)),
              ),
            ),
          )
        else if (_validQuickCrops.isNotEmpty)
          Container(
            height: 44,
            color: Colors.green.shade50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: _validQuickCrops.map((c) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  label: Text(isMr ? c['mr']! : c['en']!, style: const TextStyle(fontSize: 12)),
                  backgroundColor: Colors.white,
                  side: BorderSide(color: Colors.green.shade300),
                  onPressed: () { _searchCtrl.text = c['en']!; _search(c['query']!); },
                ),
              )).toList(),
            ),
          ),

        Expanded(child: _buildBody(isMr)),
      ]),
    );
  }

  Widget _buildBody(bool isMr) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)));
    if (_error != null) {
      return Center(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('📊', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, fontSize: 14)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => _search(_searchedCrop),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E7D32)),
            child: const Text('Retry', style: TextStyle(color: Colors.white)),
          ),
        ]),
      ));
    }
    if (_results.isEmpty) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('🌾', style: TextStyle(fontSize: 56)),
        const SizedBox(height: 12),
        Text(isMr ? 'पीक शोधा आणि बाजारभाव पहा' : 'Search a crop to see market prices',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 15)),
        const SizedBox(height: 6),
        Text(isMr ? 'डेटा: अॅग्मार्कनेट (भारत सरकार)' : 'Data: Agmarknet (Govt. of India)',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11)),
      ]));
    }

    final trend = _futureTrend(_results);
    final summary = _priceAnalysis(_results);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(
                isMr ? '$_searchedCrop - बाजार सारांश' : '$_searchedCrop - Market Summary',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              )),
              GestureDetector(
                onTap: _shareMarketReport,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.share, color: Colors.white, size: 14),
                    SizedBox(width: 4),
                    Text('Share', style: TextStyle(color: Colors.white, fontSize: 11)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            Text(summary, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            if (trend.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
                child: Text(trend, style: const TextStyle(color: Colors.white, fontSize: 13)),
              ),
            ],
          ]),
        ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            const Icon(Icons.info_outline, color: Colors.blue, size: 14),
            const SizedBox(width: 6),
            Expanded(child: Text(
              isMr ? 'किंमती प्रति क्विंटल (₹) • स्रोत: अॅग्मार्कनेट' : 'Prices per quintal (₹) • Source: Agmarknet',
              style: TextStyle(fontSize: 11, color: Colors.blue.shade800),
            )),
          ]),
        ),

        const SizedBox(height: 12),

        Text(
          isMr ? 'बाजारनिहाय भाव (${_results.length} नोंदी)' : 'Market-wise Prices (${_results.length} records)',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),

        ..._results.map((r) => _buildPriceCard(r, isMr)),
      ],
    );
  }

  Widget _buildPriceCard(Map<String, dynamic> r, bool isMr) {
    final market = r['market'] ?? r['apmc'] ?? '-';
    final state = r['state'] ?? '';
    final district = r['district'] ?? '';
    final minP = r['min_price']?.toString() ?? '-';
    final maxP = r['max_price']?.toString() ?? '-';
    final modalP = r['modal_price']?.toString() ?? '-';
    final date = r['arrival_date'] ?? '';
    final color = _priceColor(modalP, minP, maxP);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(market, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            Text('$district${district.isNotEmpty && state.isNotEmpty ? ', ' : ''}$state',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
            child: Text('₹$modalP', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _priceChip(isMr ? 'किमान' : 'Min', '₹$minP', Colors.red.shade300),
          const SizedBox(width: 8),
          _priceChip(isMr ? 'सरासरी' : 'Modal', '₹$modalP', color),
          const SizedBox(width: 8),
          _priceChip(isMr ? 'कमाल' : 'Max', '₹$maxP', Colors.green.shade600),
          const Spacer(),
          Text(date, style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
        ]),
      ]),
    );
  }

  Widget _priceChip(String label, String val, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
      Text(val, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
    ],
  );
}