import 'dart:convert';

class ScanResult {
  final String id;
  final String cropName;
  final String cropEmoji;
  final String diseaseName;
  final double confidence;
  final bool isHealthy;
  final DateTime scannedAt;
  final String? imagePath;

  ScanResult({
    required this.id,
    required this.cropName,
    required this.cropEmoji,
    required this.diseaseName,
    required this.confidence,
    required this.isHealthy,
    required this.scannedAt,
    this.imagePath,
  });

  // Health score: maps confidence to 0-100, healthy plants score high
  int get healthScore {
    if (isHealthy) {
      return (60 + (confidence * 40)).round().clamp(60, 100);
    } else {
      return (100 - (confidence * 60)).round().clamp(20, 60);
    }
  }

  String get healthGrade {
    final s = healthScore;
    if (s >= 85) return 'Excellent';
    if (s >= 70) return 'Good';
    if (s >= 55) return 'Fair';
    return 'Needs Attention';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'cropName': cropName,
        'cropEmoji': cropEmoji,
        'diseaseName': diseaseName,
        'confidence': confidence,
        'isHealthy': isHealthy,
        'scannedAt': scannedAt.toIso8601String(),
        'imagePath': imagePath,
      };

  factory ScanResult.fromJson(Map<String, dynamic> j) => ScanResult(
        id: j['id'],
        cropName: j['cropName'],
        cropEmoji: j['cropEmoji'],
        diseaseName: j['diseaseName'],
        confidence: j['confidence'],
        isHealthy: j['isHealthy'],
        scannedAt: DateTime.parse(j['scannedAt']),
        imagePath: j['imagePath'],
      );

  static List<ScanResult> listFromJson(String raw) {
    final list = jsonDecode(raw) as List;
    return list.map((e) => ScanResult.fromJson(e)).toList();
  }

  static String listToJson(List<ScanResult> results) =>
      jsonEncode(results.map((e) => e.toJson()).toList());
}