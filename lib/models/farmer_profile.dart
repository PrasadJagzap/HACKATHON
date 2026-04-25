// lib/models/farmer_profile.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class FarmerProfile {
  final String name;
  final String location;
  final double? lat;
  final double? lon;
  final double landAcres;
  final List<String> crops;
  final Map<String, double> cropAcres; // crop -> acres
  final String soilType;
  final String irrigationType;
  final String farmingType;
  final String experienceYears;
  final DateTime? lastUpdated;

  const FarmerProfile({
    required this.name,
    required this.location,
    this.lat,
    this.lon,
    required this.landAcres,
    required this.crops,
    this.cropAcres = const {},
    required this.soilType,
    required this.irrigationType,
    required this.farmingType,
    required this.experienceYears,
    this.lastUpdated,
  });

  factory FarmerProfile.empty() => const FarmerProfile(
        name: '', location: '', landAcres: 2.0, crops: [],
        soilType: '', irrigationType: '', farmingType: 'conventional', experienceYears: '1-5',
      );

  bool get isEmpty => name.isEmpty && crops.isEmpty;

  Map<String, dynamic> toJson() => {
        'name': name,
        'location': location,
        'lat': lat,
        'lon': lon,
        'landAcres': landAcres,
        'crops': crops,
        'cropAcres': cropAcres,
        'soilType': soilType,
        'irrigationType': irrigationType,
        'farmingType': farmingType,
        'experienceYears': experienceYears,
        'lastUpdated': lastUpdated?.toIso8601String(),
      };

  factory FarmerProfile.fromJson(Map<String, dynamic> j) => FarmerProfile(
        name: j['name'] ?? '',
        location: j['location'] ?? '',
        lat: j['lat'] != null ? (j['lat'] as num).toDouble() : null,
        lon: j['lon'] != null ? (j['lon'] as num).toDouble() : null,
        landAcres: (j['landAcres'] as num?)?.toDouble() ?? 2.0,
        crops: (j['crops'] as List?)?.map((e) => e.toString()).toList() ?? [],
        cropAcres: (j['cropAcres'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(k, (v as num).toDouble())) ?? {},
        soilType: j['soilType'] ?? '',
        irrigationType: j['irrigationType'] ?? '',
        farmingType: j['farmingType'] ?? 'conventional',
        experienceYears: j['experienceYears'] ?? '1-5',
        lastUpdated: j['lastUpdated'] != null ? DateTime.tryParse(j['lastUpdated']) : null,
      );

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('farmer_profile', jsonEncode(toJson()));
  }

  static Future<FarmerProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('farmer_profile');
    if (raw == null) return FarmerProfile.empty();
    try {
      return FarmerProfile.fromJson(jsonDecode(raw));
    } catch (_) {
      return FarmerProfile.empty();
    }
  }

  static Future<void> delete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('farmer_profile');
  }

  String toPromptSummary() {
    if (isEmpty) return '';
    final acresInfo = cropAcres.isNotEmpty
        ? cropAcres.entries.map((e) => '${e.key}(${e.value.toStringAsFixed(1)}ac)').join(', ')
        : crops.join(', ');
    return 'Name: $name, Location: $location, '
        'Land: ${landAcres}acres, Crops: $acresInfo, '
        'Soil: $soilType, Irrigation: $irrigationType, '
        'Farming: $farmingType, Experience: $experienceYears yrs';
  }
}