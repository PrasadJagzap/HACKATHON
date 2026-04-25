import 'package:flutter/material.dart';

class EncyclopediaScreen extends StatefulWidget {
  const EncyclopediaScreen({super.key});
  @override
  State<EncyclopediaScreen> createState() => _EncyclopediaScreenState();
}

class _EncyclopediaScreenState extends State<EncyclopediaScreen> {
  String _query = '';

  static const List<Map<String, dynamic>> _diseases = [
    {'name': 'Apple Scab', 'crop': 'Apple 🍎', 'type': 'Fungal',
     'desc': 'Dark, scabby lesions on leaves and fruit. Caused by Venturia inaequalis.',
     'treatment': 'Apply captan or myclobutanil fungicide. Remove infected debris.',
     'prevention': 'Prune for airflow. Rake fallen leaves in autumn.',
     'severity': 'Medium', 'color': 0xFFE53935},
    {'name': 'Black Rot', 'crop': 'Apple / Grape 🍎🍇', 'type': 'Fungal',
     'desc': 'Causes black lesions on fruit, leaves, and stems.',
     'treatment': 'Remove infected parts. Copper-based fungicide.',
     'prevention': 'Avoid overhead watering. Good drainage.',
     'severity': 'High', 'color': 0xFF212121},
    {'name': 'Cedar Apple Rust', 'crop': 'Apple 🍎', 'type': 'Fungal',
     'desc': 'Bright orange spots on leaves. Requires two host plants.',
     'treatment': 'Fungicide at bud break. Remove nearby cedar trees.',
     'prevention': 'Plant rust-resistant apple varieties.',
     'severity': 'Medium', 'color': 0xFFEF6C00},
    {'name': 'Powdery Mildew', 'crop': 'Cherry / Squash 🍒', 'type': 'Fungal',
     'desc': 'White powdery coating on leaf surfaces.',
     'treatment': 'Sulfur or potassium bicarbonate spray.',
     'prevention': 'Avoid overcrowding. Improve air circulation.',
     'severity': 'Low', 'color': 0xFF90A4AE},
    {'name': 'Common Rust', 'crop': 'Corn 🌽', 'type': 'Fungal',
     'desc': 'Orange-brown pustules on leaf surfaces.',
     'treatment': 'Foliar fungicide early. Remove severely infected plants.',
     'prevention': 'Plant resistant hybrids.',
     'severity': 'Medium', 'color': 0xFFBF360C},
    {'name': 'Northern Leaf Blight', 'crop': 'Corn 🌽', 'type': 'Fungal',
     'desc': 'Long gray-green cigar-shaped lesions on leaves.',
     'treatment': 'Foliar fungicide. Remove crop debris after harvest.',
     'prevention': 'Resistant varieties. Crop rotation.',
     'severity': 'High', 'color': 0xFF558B2F},
    {'name': 'Haunglongbing (Citrus Greening)', 'crop': 'Orange 🍊', 'type': 'Bacterial',
     'desc': 'Yellowing of shoots and leaves. No cure exists.',
     'treatment': 'Remove and destroy infected trees immediately.',
     'prevention': 'Control psyllid insect vectors. Certified disease-free plants.',
     'severity': 'Critical', 'color': 0xFFF9A825},
    {'name': 'Bacterial Spot', 'crop': 'Peach / Pepper / Tomato 🍑', 'type': 'Bacterial',
     'desc': 'Water-soaked spots turning brown. Affects leaves and fruit.',
     'treatment': 'Copper bactericide spray. Remove infected tissue.',
     'prevention': 'Resistant varieties. Avoid overhead watering.',
     'severity': 'Medium', 'color': 0xFF6D4C41},
    {'name': 'Early Blight', 'crop': 'Potato / Tomato 🥔🍅', 'type': 'Fungal',
     'desc': 'Dark spots with concentric rings (bullseye pattern).',
     'treatment': 'Chlorothalonil or mancozeb fungicide.',
     'prevention': 'Crop rotation. Mulch around base.',
     'severity': 'Medium', 'color': 0xFFFF8F00},
    {'name': 'Late Blight', 'crop': 'Potato / Tomato 🥔🍅', 'type': 'Oomycete',
     'desc': 'Water-soaked lesions turn brown-black rapidly. Very destructive.',
     'treatment': 'Apply fungicide immediately. Remove infected plants.',
     'prevention': 'Avoid wet conditions. Resistant varieties.',
     'severity': 'Critical', 'color': 0xFF4527A0},
    {'name': 'Septoria Leaf Spot', 'crop': 'Tomato 🍅', 'type': 'Fungal',
     'desc': 'Small circular spots with dark borders and gray centers.',
     'treatment': 'Fungicide application. Remove lower infected leaves.',
     'prevention': 'Avoid wetting leaves. Crop rotation.',
     'severity': 'Medium', 'color': 0xFF00838F},
    {'name': 'Spider Mites', 'crop': 'Tomato 🍅', 'type': 'Pest',
     'desc': 'Tiny mites cause yellow stippling and webbing on leaves.',
     'treatment': 'Miticide or neem oil spray.',
     'prevention': 'Keep plants well watered. Avoid dusty conditions.',
     'severity': 'Medium', 'color': 0xFFD32F2F},
    {'name': 'Yellow Leaf Curl Virus', 'crop': 'Tomato 🍅', 'type': 'Viral',
     'desc': 'Causes yellowing and upward curling of leaves.',
     'treatment': 'No cure. Remove and destroy infected plants.',
     'prevention': 'Control whitefly vectors. Resistant varieties.',
     'severity': 'High', 'color': 0xFFF57F17},
    {'name': 'Tomato Mosaic Virus', 'crop': 'Tomato 🍅', 'type': 'Viral',
     'desc': 'Mosaic yellow-green pattern on leaves.',
     'treatment': 'No cure. Remove infected plants promptly.',
     'prevention': 'Control aphids. Disinfect tools between plants.',
     'severity': 'High', 'color': 0xFF1B5E20},
    {'name': 'Leaf Scorch', 'crop': 'Strawberry 🍓', 'type': 'Fungal',
     'desc': 'Purple-red spots causing leaf scorching.',
     'treatment': 'Fungicide application. Remove infected leaves.',
     'prevention': 'Avoid overhead irrigation. Proper plant spacing.',
     'severity': 'Low', 'color': 0xFFAD1457},
    {'name': 'Esca (Black Measles)', 'crop': 'Grape 🍇', 'type': 'Fungal',
     'desc': 'Complex disease causing stripe pattern and berry discoloration.',
     'treatment': 'No cure. Remove infected wood.',
     'prevention': 'Avoid pruning in wet weather. Wound sealant.',
     'severity': 'High', 'color': 0xFF6A1B9A},
  ];

  List<Map<String, dynamic>> get _filtered {
    if (_query.isEmpty) return _diseases;
    final q = _query.toLowerCase();
    return _diseases.where((d) =>
      d['name'].toString().toLowerCase().contains(q) ||
      d['crop'].toString().toLowerCase().contains(q) ||
      d['type'].toString().toLowerCase().contains(q)
    ).toList();
  }

  Color _severityColor(String s) {
    switch (s) {
      case 'Critical': return Colors.red.shade700;
      case 'High': return Colors.orange.shade700;
      case 'Medium': return Colors.amber.shade700;
      default: return Colors.green.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        title: const Text('Disease Encyclopedia', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search diseases, crops...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF2E7D32)),
                filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(children: [
              Text('${_filtered.length} diseases', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
            ]),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: _filtered.length,
              itemBuilder: (ctx, i) => _buildCard(_filtered[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> d) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          leading: Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: Color(d['color'] as int).withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
            child: Center(child: Text(d['crop'].toString().split(' ').last, style: const TextStyle(fontSize: 22))),
          ),
          title: Text(d['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          subtitle: Row(children: [
            Text(d['crop'], style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(color: _severityColor(d['severity']).withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
              child: Text(d['severity'], style: TextStyle(fontSize: 10, color: _severityColor(d['severity']), fontWeight: FontWeight.bold)),
            ),
          ]),
          children: [
            _row('🔬 Type', d['type']),
            const Divider(height: 16),
            _row('📋 Description', d['desc']),
            const SizedBox(height: 8),
            _row('💊 Treatment', d['treatment']),
            const SizedBox(height: 8),
            _row('🛡️ Prevention', d['prevention']),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Color(0xFF2E7D32))),
      const SizedBox(height: 2),
      Text(value, style: const TextStyle(fontSize: 13, color: Colors.black87)),
    ],
  );
}