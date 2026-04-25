// lib/screens/farmer_profile_screen.dart
import 'package:flutter/material.dart';
import '../models/farmer_profile.dart';

class FarmerProfileScreen extends StatefulWidget {
  final FarmerProfile profile;
  final void Function(FarmerProfile) onSaved;
  final void Function()? onDeleted;
  final bool isOnboarding;
  final String languageCode;

  const FarmerProfileScreen({
    super.key,
    required this.profile,
    required this.onSaved,
    this.onDeleted,
    this.isOnboarding = false,
    this.languageCode = 'en',
  });

  @override
  State<FarmerProfileScreen> createState() => _FarmerProfileScreenState();
}

class _FarmerProfileScreenState extends State<FarmerProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _locationCtrl;
  late TextEditingController _latCtrl;
  late TextEditingController _lonCtrl;
  late double _acres;
  late List<String> _selectedCrops;
  // Map crop -> acres
  late Map<String, double> _cropAcres;
  late String _soilType;
  late String _irrigationType;
  late String _farmingType;
  late String _experienceYears;

  bool get _isMr => widget.languageCode == 'mr';

  static const List<String> _allCrops = [
    'Tomato', 'Potato', 'Onion', 'Wheat', 'Rice', 'Soybean',
    'Cotton', 'Maize', 'Apple', 'Grape', 'Orange', 'Sugarcane',
    'Chickpea', 'Groundnut', 'Sorghum', 'Pearl Millet',
  ];

  static const Map<String, String> _cropMr = {
    'Tomato': 'टोमॅटो', 'Potato': 'बटाटा', 'Onion': 'कांदा',
    'Wheat': 'गहू', 'Rice': 'भात', 'Soybean': 'सोयाबीन',
    'Cotton': 'कापूस', 'Maize': 'मका', 'Apple': 'सफरचंद',
    'Grape': 'द्राक्ष', 'Orange': 'संत्रा', 'Sugarcane': 'ऊस',
    'Chickpea': 'हरभरा', 'Groundnut': 'शेंगदाणे',
    'Sorghum': 'ज्वारी', 'Pearl Millet': 'बाजरी',
  };

  static const List<String> _soilTypes = [
    'Black Cotton', 'Red Laterite', 'Alluvial', 'Sandy Loam', 'Clay', 'Loamy', 'Mixed',
  ];
  static const Map<String, String> _soilTypesMr = {
    'Black Cotton': 'काळी माती', 'Red Laterite': 'लाल माती',
    'Alluvial': 'गाळाची माती', 'Sandy Loam': 'वालुकामिश्र',
    'Clay': 'चिकणमाती', 'Loamy': 'चिकणवालुका', 'Mixed': 'मिश्र',
  };

  static const List<String> _irrigationTypes = [
    'Drip', 'Sprinkler', 'Flood / Channel', 'Rainfed', 'Mixed',
  ];
  static const Map<String, String> _irrigationTypesMr = {
    'Drip': 'ठिबक', 'Sprinkler': 'तुषार', 'Flood / Channel': 'पूर / कालवा',
    'Rainfed': 'पावसावर अवलंबून', 'Mixed': 'मिश्र',
  };

  static const List<Map<String, String>> _farmingTypes = [
    {'value': 'organic', 'label_en': '🌿 Organic', 'label_mr': '🌿 सेंद्रिय'},
    {'value': 'conventional', 'label_en': '🧪 Conventional', 'label_mr': '🧪 पारंपरिक'},
    {'value': 'mixed', 'label_en': '🌾 Mixed', 'label_mr': '🌾 मिश्र'},
  ];

  static const List<String> _experienceOptions = ['< 1', '1-5', '5-10', '10-20', '20+'];

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameCtrl = TextEditingController(text: p.name);
    _locationCtrl = TextEditingController(text: p.location);
    _latCtrl = TextEditingController(text: p.lat?.toString() ?? '');
    _lonCtrl = TextEditingController(text: p.lon?.toString() ?? '');
    _acres = p.landAcres;
    _selectedCrops = List.from(p.crops);
    _cropAcres = Map.from(p.cropAcres);
    _soilType = p.soilType.isNotEmpty ? p.soilType : _soilTypes[0];
    _irrigationType = p.irrigationType.isNotEmpty ? p.irrigationType : _irrigationTypes[0];
    _farmingType = p.farmingType;
    _experienceYears = p.experienceYears;
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _locationCtrl.dispose();
    _latCtrl.dispose(); _lonCtrl.dispose();
    super.dispose();
  }

  String _t(String en, String mr) => _isMr ? mr : en;

  void _save() {
    if (_selectedCrops.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_t('Please select at least one crop.', 'किमान एक पीक निवडा.'))),
      );
      return;
    }
    final lat = double.tryParse(_latCtrl.text.trim());
    final lon = double.tryParse(_lonCtrl.text.trim());
    final updated = FarmerProfile(
      name: _nameCtrl.text.trim(),
      location: _locationCtrl.text.trim(),
      lat: lat,
      lon: lon,
      landAcres: _acres,
      crops: _selectedCrops,
      cropAcres: _cropAcres,
      soilType: _soilType,
      irrigationType: _irrigationType,
      farmingType: _farmingType,
      experienceYears: _experienceYears,
      lastUpdated: DateTime.now(),
    );
    updated.save();
    widget.onSaved(updated);
    Navigator.pop(context);
  }

  Future<void> _deleteProfile() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(_t('Delete Profile?', 'प्रोफाइल मिटवायची?')),
        content: Text(_t(
          'This will permanently delete your farm profile and all associated data.',
          'हे तुमची शेत प्रोफाइल आणि सर्व संबंधित डेटा कायमचे हटवेल.',
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'रद्द करा'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_t('Delete', 'मिटवा'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FarmerProfile.delete();
      widget.onDeleted?.call();
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        title: Text(
          widget.isOnboarding
              ? _t('🌾 Set Up Your Farm', '🌾 शेत प्रोफाइल तयार करा')
              : _t('✏️ Edit Farm Profile', '✏️ शेत प्रोफाइल संपादित करा'),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (widget.isOnboarding)
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_t('Skip', 'वगळा'), style: const TextStyle(color: Colors.white70)),
            )
          else
            IconButton(
              icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
              tooltip: _t('Delete Profile', 'प्रोफाइल मिटवा'),
              onPressed: _deleteProfile,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.isOnboarding) ...[
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Column(children: [
                const Text('👋', style: TextStyle(fontSize: 36)),
                const SizedBox(height: 8),
                Text(_t('Welcome to Plant Doctor!', 'Plant Doctor मध्ये स्वागत आहे!'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(
                  _t(
                    'Tell us about your farm to get personalized yield predictions, crop advice, and AI assistance.',
                    'उत्पन्न अंदाज, पीक सल्ला आणि AI मदतीसाठी तुमच्या शेताबद्दल सांगा.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ]),
            ),
          ],

          _sectionHeader(_t('👤 Personal', '👤 वैयक्तिक')),
          _card([
            _textField(_nameCtrl, _t('Your Name (optional)', 'तुमचे नाव (पर्यायी)'), Icons.person_outline),
            const Divider(height: 1),
            _textField(_locationCtrl, _t('Village / City', 'गाव / शहर'), Icons.location_on_outlined),
          ]),

          _sectionHeader(_t('📍 Farm Location (for weather sync)', '📍 शेत स्थान (हवामान sync साठी)')),
          _card([
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  _t('Enter your farm\'s GPS coordinates for accurate local weather.', 'अचूक स्थानिक हवामानासाठी GPS निर्देशांक द्या.'),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: TextField(
                    controller: _latCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    decoration: InputDecoration(
                      labelText: _t('Latitude', 'अक्षांश'),
                      hintText: '19.076',
                      prefixIcon: const Icon(Icons.explore, color: Color(0xFF2E7D32), size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      filled: true, fillColor: Colors.grey.shade100,
                    ),
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(
                    controller: _lonCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    decoration: InputDecoration(
                      labelText: _t('Longitude', 'रेखांश'),
                      hintText: '72.877',
                      prefixIcon: const Icon(Icons.explore, color: Color(0xFF2E7D32), size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      filled: true, fillColor: Colors.grey.shade100,
                    ),
                  )),
                ]),
              ]),
            ),
          ]),

          _sectionHeader(_t('🌱 Farm Details', '🌱 शेत तपशील')),
          _card([
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.crop_square, size: 18, color: Color(0xFF2E7D32)),
                  const SizedBox(width: 8),
                  Text(_t('Total Land Size', 'एकूण जमीन क्षेत्र'), style: const TextStyle(fontSize: 15)),
                  const Spacer(),
                  Text(
                    _isMr ? '${_acres.toStringAsFixed(1)} एकर' : '${_acres.toStringAsFixed(1)} acres',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                  ),
                ]),
                Slider(
                  value: _acres, min: 0.5, max: 50, divisions: 99,
                  activeColor: const Color(0xFF2E7D32),
                  onChanged: (v) => setState(() => _acres = v),
                ),
              ]),
            ),
          ]),

          _sectionHeader(_t('🌾 Your Crops & Acreage', '🌾 तुमची पिके व एकरे')),
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(
                spacing: 8, runSpacing: 8,
                children: _allCrops.map((crop) {
                  final selected = _selectedCrops.contains(crop);
                  final label = _isMr ? (_cropMr[crop] ?? crop) : crop;
                  return FilterChip(
                    label: Text(label, style: TextStyle(fontSize: 12, color: selected ? Colors.white : Colors.black87)),
                    selected: selected,
                    onSelected: (v) => setState(() {
                      if (v) {
                        _selectedCrops.add(crop);
                        _cropAcres.putIfAbsent(crop, () => 1.0);
                      } else {
                        _selectedCrops.remove(crop);
                        _cropAcres.remove(crop);
                      }
                    }),
                    selectedColor: const Color(0xFF2E7D32),
                    checkmarkColor: Colors.white,
                    backgroundColor: Colors.grey.shade100,
                    side: BorderSide(color: selected ? const Color(0xFF2E7D32) : Colors.grey.shade300),
                  );
                }).toList(),
              ),
              if (_selectedCrops.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  _t('Acres per crop:', 'प्रत्येक पिकासाठी एकरे:'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF2E7D32)),
                ),
                const SizedBox(height: 10),
                ..._selectedCrops.map((crop) {
                  final acres = _cropAcres[crop] ?? 1.0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(children: [
                      Text(_isMr ? (_cropMr[crop] ?? crop) : crop,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                      const Spacer(),
                      SizedBox(
                        width: 180,
                        child: Row(children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline, size: 20, color: Color(0xFF2E7D32)),
                            padding: EdgeInsets.zero, constraints: const BoxConstraints(),
                            onPressed: () => setState(() => _cropAcres[crop] = (acres - 0.5).clamp(0.5, 50)),
                          ),
                          const SizedBox(width: 4),
                          Expanded(child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(trackHeight: 3),
                            child: Slider(
                              value: acres, min: 0.5, max: 20, divisions: 39,
                              activeColor: const Color(0xFF2E7D32),
                              onChanged: (v) => setState(() => _cropAcres[crop] = v),
                            ),
                          )),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline, size: 20, color: Color(0xFF2E7D32)),
                            padding: EdgeInsets.zero, constraints: const BoxConstraints(),
                            onPressed: () => setState(() => _cropAcres[crop] = (acres + 0.5).clamp(0.5, 50)),
                          ),
                        ]),
                      ),
                      SizedBox(
                        width: 50,
                        child: Text(
                          _isMr ? '${acres.toStringAsFixed(1)}ac' : '${acres.toStringAsFixed(1)}ac',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF2E7D32)),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ]),
                  );
                }),
              ],
            ]),
          ),

          _sectionHeader(_t('🪨 Soil Type', '🪨 मातीचा प्रकार')),
          _card([
            ..._soilTypes.map((s) => RadioListTile<String>(
                  value: s, groupValue: _soilType,
                  title: Text(_isMr ? (_soilTypesMr[s] ?? s) : s, style: const TextStyle(fontSize: 14)),
                  activeColor: const Color(0xFF2E7D32), dense: true,
                  onChanged: (v) => setState(() => _soilType = v!),
                )),
          ]),

          _sectionHeader(_t('💧 Irrigation', '💧 सिंचन')),
          _card([
            ..._irrigationTypes.map((s) => RadioListTile<String>(
                  value: s, groupValue: _irrigationType,
                  title: Text(_isMr ? (_irrigationTypesMr[s] ?? s) : s, style: const TextStyle(fontSize: 14)),
                  activeColor: const Color(0xFF2E7D32), dense: true,
                  onChanged: (v) => setState(() => _irrigationType = v!),
                )),
          ]),

          _sectionHeader(_t('🌿 Farming Style', '🌿 शेतीची पद्धत')),
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
            ),
            child: Row(
              children: _farmingTypes.map((f) {
                final selected = _farmingType == f['value'];
                final labelStr = _isMr ? (f['label_mr'] ?? '') : (f['label_en'] ?? '');
                final parts = labelStr.split(' ');
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _farmingType = f['value']!),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: selected ? const Color(0xFF2E7D32).withOpacity(0.1) : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: selected ? Border.all(color: const Color(0xFF2E7D32)) : null,
                      ),
                      child: Column(children: [
                        Text(parts[0], style: const TextStyle(fontSize: 22)),
                        Text(parts.length > 1 ? parts.sublist(1).join(' ') : '', style: TextStyle(
                          fontSize: 12,
                          color: selected ? const Color(0xFF2E7D32) : Colors.grey,
                          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                        )),
                      ]),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          _sectionHeader(_t('📅 Experience', '📅 अनुभव')),
          _card([
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                children: _experienceOptions.map((e) {
                  final selected = _experienceYears == e;
                  return ChoiceChip(
                    label: Text(_isMr ? '$e वर्षे' : '$e yrs',
                        style: TextStyle(fontSize: 12, color: selected ? Colors.white : Colors.black87)),
                    selected: selected,
                    onSelected: (_) => setState(() => _experienceYears = e),
                    selectedColor: const Color(0xFF2E7D32),
                  );
                }).toList(),
              ),
            ),
          ]),

          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: Text(widget.isOnboarding
                  ? _t('Get Started 🚀', 'सुरुवात करा 🚀')
                  : _t('Save Profile', 'प्रोफाइल जतन करा')),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32), foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          if (!widget.isOnboarding) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _deleteProfile,
                icon: const Icon(Icons.delete_forever, color: Colors.red),
                label: Text(_t('Delete Profile', 'प्रोफाइल मिटवा'),
                    style: const TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8, top: 4),
        child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF2E7D32))),
      );

  Widget _card(List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
        ),
        child: Column(children: children),
      );

  Widget _textField(TextEditingController ctrl, String hint, IconData icon) => TextField(
        controller: ctrl,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: Icon(icon, color: const Color(0xFF2E7D32), size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        ),
      );
}