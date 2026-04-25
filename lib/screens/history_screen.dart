import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/scan_result.dart';
import '../services/storage_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => HistoryScreenState(); // PUBLIC
}

class HistoryScreenState extends State<HistoryScreen> {
  List<ScanResult> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final h = await StorageService.loadHistory();
    if (mounted) setState(() { _history = h; _loading = false; });
  }

  // Called externally
  void refresh() => _load();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        title: const Text('Scan History', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _load),
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.white),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Clear History'),
                    content: const Text('Delete all scan history?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                    ],
                  ),
                );
                if (confirm == true) { await StorageService.clearHistory(); await _load(); }
              },
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _history.isEmpty
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Text('🌿', style: TextStyle(fontSize: 56)),
                  const SizedBox(height: 12),
                  Text('No scans yet', style: TextStyle(fontSize: 16, color: Colors.grey.shade600)),
                  const SizedBox(height: 4),
                  Text('Scan a leaf to get started', style: TextStyle(fontSize: 13, color: Colors.grey.shade400)),
                ]))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _history.length,
                    itemBuilder: (ctx, i) => _buildCard(_history[i]),
                  ),
                ),
    );
  }

  Widget _buildCard(ScanResult r) {
    final healthColor = r.isHealthy ? Colors.green : Colors.orange;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(children: [
        ClipRRect(
          borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
          child: r.imagePath != null && File(r.imagePath!).existsSync()
              ? Image.file(File(r.imagePath!), width: 80, height: 80, fit: BoxFit.cover)
              : Container(
                  width: 80, height: 80,
                  color: healthColor.withOpacity(0.1),
                  child: Center(child: Text(r.cropEmoji, style: const TextStyle(fontSize: 36))),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(r.cropName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: healthColor.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                child: Text(r.isHealthy ? 'Healthy' : 'Issue Found',
                    style: TextStyle(fontSize: 10, color: healthColor, fontWeight: FontWeight.bold)),
              ),
            ]),
            const SizedBox(height: 2),
            Text(r.diseaseName, style: const TextStyle(fontSize: 12, color: Colors.black87)),
            const SizedBox(height: 4),
            Text(DateFormat('MMM d, yyyy • h:mm a').format(r.scannedAt),
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
          ]),
        )),
        Container(
          margin: const EdgeInsets.only(right: 16),
          width: 48, height: 48,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: healthColor, width: 2.5)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('${r.healthScore}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: healthColor)),
            Text('pts', style: TextStyle(fontSize: 8, color: Colors.grey.shade400)),
          ]),
        ),
      ]),
    );
  }
}