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

  factory ScanResult.fromJson(Map<String, dynamic> json) => ScanResult(
        id: json['id'],
        cropName: json['cropName'],
        cropEmoji: json['cropEmoji'],
        diseaseName: json['diseaseName'],
        confidence: (json['confidence'] as num).toDouble(),
        isHealthy: json['isHealthy'],
        scannedAt: DateTime.parse(json['scannedAt']),
        imagePath: json['imagePath'],
      );
}