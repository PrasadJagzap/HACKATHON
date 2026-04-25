// lib/main.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

import 'models/scan_result.dart';
import 'services/storage_service.dart';
import 'screens/home_screen.dart';
import 'l10n/app_localizations.dart';

void main() => runApp(const PlantDiseaseApp());

// ─── Disease info ────────────────────────────────────────────────────────────
const Map<String, Map<String, dynamic>> kDiseaseInfo = {
  'healthy': {
    'summary': 'Your plant looks healthy! 🎉',
    'treatment': 'Keep up regular watering and fertilization.',
    'prevention': 'Monitor regularly for early signs of disease.',
    'organic': 'Apply neem cake or compost to maintain soil health.',
    'chemical': 'No chemical treatment needed.',
    'biological': 'Introduce beneficial insects like ladybugs.',
    'cultural': 'Rotate crops yearly. Maintain proper spacing.',
    'summary_mr': 'तुमचे झाड निरोगी दिसते! 🎉',
    'treatment_mr': 'नियमित पाणी आणि खत द्या.',
    'prevention_mr': 'रोगाच्या सुरुवातीच्या लक्षणांसाठी नियमित तपासणी करा.',
    'organic_mr': 'जमिनीचे आरोग्य राखण्यासाठी निम केक किंवा कंपोस्ट वापरा.',
    'chemical_mr': 'कोणत्याही रासायनिक उपचाराची आवश्यकता नाही.',
    'biological_mr': 'लेडीबग सारखे उपयुक्त कीटक सोडा.',
    'cultural_mr': 'दरवर्षी पीक फेर करा. योग्य अंतर ठेवा.',
  },
  'apple_scab': {
    'summary': 'Fungal disease causing dark scabby spots.',
    'treatment': 'Apply fungicide (captan or myclobutanil). Remove infected leaves.',
    'prevention': 'Prune for air circulation. Rake fallen leaves.',
    'organic': 'Spray diluted neem oil (5ml/L). Apply sulfur dust in early season.',
    'chemical': 'Captan 50WP @2g/L or Myclobutanil @1ml/L every 10 days.',
    'biological': 'Apply Bacillus subtilis-based biofungicide (e.g. Serenade).',
    'cultural': 'Remove and destroy fallen leaves. Avoid overhead irrigation.',
    'summary_mr': 'बुरशीजन्य रोग - गडद खरखरीत डाग.',
    'treatment_mr': 'बुरशीनाशक (कॅप्टन किंवा मायकोब्युटानिल) वापरा. रोगट पाने काढा.',
    'prevention_mr': 'हवा खेळती राहण्यासाठी छाटणी करा. गळलेली पाने गोळा करा.',
    'organic_mr': 'निम तेल (५ मिली/लिटर) फवारा. सुरुवातीच्या हंगामात गंधक धूळ वापरा.',
    'chemical_mr': 'कॅप्टन ५०WP @ २ग्रॅम/लिटर किंवा मायकोब्युटानिल @ १ मिली/लिटर दर १० दिवसांनी.',
    'biological_mr': 'Bacillus subtilis आधारित जैविक बुरशीनाशक वापरा.',
    'cultural_mr': 'गळलेली पाने नष्ट करा. वर्षाव सिंचन टाळा.',
  },
  'black_rot': {
    'summary': 'Fungal rot causing black lesions on fruit and leaves.',
    'treatment': 'Remove infected parts. Apply copper-based fungicide.',
    'prevention': 'Avoid overhead watering. Ensure good drainage.',
    'organic': 'Copper sulfate spray (3g/L). Bordeaux mixture application.',
    'chemical': 'Mancozeb 75WP @2.5g/L or Carbendazim @1g/L.',
    'biological': 'Trichoderma viride soil application @ 4g/kg seed.',
    'cultural': 'Prune infected branches. Sanitize tools between plants.',
    'summary_mr': 'बुरशीजन्य कुज - फळे आणि पानांवर काळे व्रण.',
    'treatment_mr': 'रोगट भाग काढा. तांबेयुक्त बुरशीनाशक वापरा.',
    'prevention_mr': 'वर्षाव सिंचन टाळा. चांगला निचरा सुनिश्चित करा.',
    'organic_mr': 'कॉपर सल्फेट फवारणी (३ ग्रॅम/लिटर). बोर्डो मिश्रण वापरा.',
    'chemical_mr': 'मॅन्कोझेब ७५WP @ २.५ ग्रॅम/लिटर किंवा कार्बेंडाझिम @ १ ग्रॅम/लिटर.',
    'biological_mr': 'ट्रायकोडर्मा व्हिरिडी माती उपचार @ ४ ग्रॅम/किलो बियाणे.',
    'cultural_mr': 'रोगट फांद्या छाटा. झाडांमध्ये साधने निर्जंतुक करा.',
  },
  'powdery_mildew': {
    'summary': 'White powdery coating on leaves.',
    'treatment': 'Apply sulfur or potassium bicarbonate spray.',
    'prevention': 'Avoid overcrowding. Improve air circulation.',
    'organic': 'Spray baking soda solution (5g/L water + few drops soap). Neem oil 5ml/L.',
    'chemical': 'Wettable sulfur 80WP @3g/L or Hexaconazole @1ml/L.',
    'biological': 'Apply Ampelomyces quisqualis or Bacillus subtilis.',
    'cultural': 'Space plants well. Avoid nitrogen over-fertilization.',
    'summary_mr': 'पानांवर पांढरी पावडर.',
    'treatment_mr': 'गंधक किंवा पोटॅशियम बायकार्बोनेट फवारणी करा.',
    'prevention_mr': 'गर्दी टाळा. हवा खेळती ठेवा.',
    'organic_mr': 'बेकिंग सोडा द्रावण (५ ग्रॅम/लिटर + साबण) फवारा. निम तेल ५ मिली/लिटर.',
    'chemical_mr': 'ओले गंधक 80WP @ ३ ग्रॅम/लिटर किंवा हेक्साकोनाझोल @ १ मिली/लिटर.',
    'biological_mr': 'Ampelomyces quisqualis किंवा Bacillus subtilis वापरा.',
    'cultural_mr': 'झाडांमध्ये योग्य अंतर ठेवा. नत्र खताचा अतिरेक टाळा.',
  },
  'early_blight': {
    'summary': 'Dark spots with concentric rings (target pattern).',
    'treatment': 'Apply chlorothalonil or mancozeb fungicide.',
    'prevention': 'Crop rotation. Mulch around base.',
    'organic': 'Spray copper oxychloride (3g/L). Remove lower leaves touching soil.',
    'chemical': 'Chlorothalonil 75WP @2g/L or Mancozeb 75WP @2.5g/L every 7-10 days.',
    'biological': 'Bacillus amyloliquefaciens foliar spray.',
    'cultural': 'Avoid working with wet plants. Stake tomatoes to improve air flow.',
    'summary_mr': 'केंद्रित वर्तुळांसह गडद डाग (लक्ष्य नमुना).',
    'treatment_mr': 'क्लोरोथॅलोनिल किंवा मॅन्कोझेब बुरशीनाशक वापरा.',
    'prevention_mr': 'पीक फेर. मुळाभोवती आच्छादन.',
    'organic_mr': 'कॉपर ऑक्सीक्लोराइड (३ ग्रॅम/लिटर) फवारा. जमिनीला स्पर्श करणारी खालची पाने काढा.',
    'chemical_mr': 'क्लोरोथॅलोनिल 75WP @ २ ग्रॅम/लिटर दर ७-१० दिवसांनी.',
    'biological_mr': 'Bacillus amyloliquefaciens पर्णीय फवारणी.',
    'cultural_mr': 'ओल्या झाडांशी काम टाळा. हवा प्रवाहासाठी टोमॅटो बांधा.',
  },
  'late_blight': {
    'summary': 'Water-soaked lesions turning brown-black rapidly.',
    'treatment': 'Apply fungicide immediately. Remove infected plants.',
    'prevention': 'Avoid wet conditions. Use resistant varieties.',
    'organic': 'Copper-based fungicide (Bordeaux mix 1%). Remove and burn infected plants.',
    'chemical': 'Metalaxyl+Mancozeb (Ridomil Gold) @2.5g/L. Cymoxanil+Mancozeb @3g/L.',
    'biological': 'Pseudomonas fluorescens foliar spray @5g/L.',
    'cultural': 'Destroy infected crop debris. Avoid late evening irrigation.',
    'summary_mr': 'पाणी साचल्यासारखे व्रण जे लवकर तपकिरी-काळे होतात.',
    'treatment_mr': 'लगेच बुरशीनाशक लावा. रोगट झाडे काढा.',
    'prevention_mr': 'ओल्या परिस्थिती टाळा. प्रतिरोधक जाती वापरा.',
    'organic_mr': 'तांबेयुक्त बुरशीनाशक (बोर्डो मिश्रण १%). रोगट झाडे जाळा.',
    'chemical_mr': 'मेटालेक्सिल+मॅन्कोझेब (रिडोमिल गोल्ड) @ २.५ ग्रॅम/लिटर.',
    'biological_mr': 'Pseudomonas fluorescens पर्णीय फवारणी @ ५ ग्रॅम/लिटर.',
    'cultural_mr': 'रोगट पीक अवशेष नष्ट करा. संध्याकाळी उशिरा सिंचन टाळा.',
  },
  'bacterial_spot': {
    'summary': 'Water-soaked spots turning brown on leaves.',
    'treatment': 'Copper bactericide spray. Remove infected tissue.',
    'prevention': 'Use resistant varieties. Avoid overhead watering.',
    'organic': 'Copper hydroxide spray (3g/L). Garlic extract spray.',
    'chemical': 'Copper oxychloride 50WP @3g/L + Streptomycin @200ppm.',
    'biological': 'Bacillus subtilis foliar application.',
    'cultural': 'Use disease-free seeds. Avoid working in wet fields.',
    'summary_mr': 'पानांवर पाणी साचल्यासारखे डाग जे तपकिरी होतात.',
    'treatment_mr': 'तांबे जीवाणूनाशक फवारणी. रोगट ऊती काढा.',
    'prevention_mr': 'प्रतिरोधक जाती वापरा. वर्षाव सिंचन टाळा.',
    'organic_mr': 'कॉपर हायड्रॉक्साइड फवारणी (३ ग्रॅम/लिटर). लसूण अर्क फवारणी.',
    'chemical_mr': 'कॉपर ऑक्सीक्लोराइड 50WP @ ३ ग्रॅम/लिटर + स्ट्रेप्टोमायसिन @ २०० ppm.',
    'biological_mr': 'Bacillus subtilis पर्णीय उपचार.',
    'cultural_mr': 'रोगमुक्त बियाणे वापरा. ओल्या शेतात काम टाळा.',
  },
  'common_rust': {
    'summary': 'Orange-brown pustules on both leaf surfaces.',
    'treatment': 'Apply fungicide early. Remove severely infected plants.',
    'prevention': 'Plant resistant hybrids.',
    'organic': 'Neem oil 5ml/L spray. Sulfur dust in early stages.',
    'chemical': 'Propiconazole 25EC @1ml/L or Tebuconazole @1ml/L.',
    'biological': 'Trichoderma harzianum foliar application.',
    'cultural': 'Plant rust-resistant varieties. Early planting helps avoid peak rust season.',
    'summary_mr': 'दोन्ही पानांच्या पृष्ठभागावर नारंगी-तपकिरी फोड.',
    'treatment_mr': 'लवकर बुरशीनाशक वापरा. जास्त रोगट झाडे काढा.',
    'prevention_mr': 'प्रतिरोधक संकरित जाती लावा.',
    'organic_mr': 'निम तेल ५ मिली/लिटर फवारा. सुरुवातीच्या अवस्थेत गंधक धूळ.',
    'chemical_mr': 'प्रोपिकोनाझोल 25EC @ १ मिली/लिटर किंवा टेब्युकोनाझोल @ १ मिली/लिटर.',
    'biological_mr': 'ट्रायकोडर्मा हार्झियानम पर्णीय उपचार.',
    'cultural_mr': 'गंज-प्रतिरोधक जाती लावा. लवकर लागवड करा.',
  },
  'northern_leaf_blight': {
    'summary': 'Long gray-green lesions on leaves.',
    'treatment': 'Apply foliar fungicide. Remove crop debris.',
    'prevention': 'Use resistant varieties. Practice crop rotation.',
    'organic': 'Spray Bordeaux mixture (1%). Remove infected leaves promptly.',
    'chemical': 'Propiconazole 25EC @1ml/L or Azoxystrobin @1ml/L every 14 days.',
    'biological': 'Bacillus subtilis bioagent spray.',
    'cultural': 'Deep plow to bury crop residue. Avoid dense planting.',
    'summary_mr': 'पानांवर लांब राखाडी-हिरवे व्रण.',
    'treatment_mr': 'पर्णीय बुरशीनाशक वापरा. पीक अवशेष काढा.',
    'prevention_mr': 'प्रतिरोधक जाती वापरा. पीक फेर करा.',
    'organic_mr': 'बोर्डो मिश्रण (१%) फवारा. रोगट पाने लगेच काढा.',
    'chemical_mr': 'प्रोपिकोनाझोल 25EC @ १ मिली/लिटर दर १४ दिवसांनी.',
    'biological_mr': 'Bacillus subtilis जैविक एजंट फवारणी.',
    'cultural_mr': 'पीक अवशेष गाडण्यासाठी खोल नांगरणी. दाट लागवड टाळा.',
  },
  'spider_mites': {
    'summary': 'Tiny mites causing yellow stippling on leaves.',
    'treatment': 'Apply miticide or neem oil spray.',
    'prevention': 'Keep plants well watered. Avoid dusty conditions.',
    'organic': 'Neem oil 5ml/L + soap 2ml/L. Strong water spray to dislodge mites.',
    'chemical': 'Abamectin 1.8EC @0.5ml/L or Spiromesifen 22.9SC @0.5ml/L.',
    'biological': 'Introduce predatory mites (Phytoseiulus persimilis).',
    'cultural': 'Avoid water stress. Control dust. Remove heavily infested leaves.',
    'summary_mr': 'लहान माइट्समुळे पानांवर पिवळे डाग.',
    'treatment_mr': 'माइटनाशक किंवा निम तेल फवारणी करा.',
    'prevention_mr': 'झाडांना पुरेसे पाणी द्या. धुळीच्या परिस्थिती टाळा.',
    'organic_mr': 'निम तेल ५ मिली/लिटर + साबण २ मिली/लिटर.',
    'chemical_mr': 'अबामेक्टिन 1.8EC @ ०.५ मिली/लिटर.',
    'biological_mr': 'परभक्षी माइट्स (Phytoseiulus persimilis) सोडा.',
    'cultural_mr': 'पाण्याचा ताण टाळा. धूळ नियंत्रित करा.',
  },
  'yellow_leaf_curl_virus': {
    'summary': 'Virus causing yellowing and leaf curling.',
    'treatment': 'No cure. Remove infected plants.',
    'prevention': 'Control whitefly vectors. Use resistant varieties.',
    'organic': 'Yellow sticky traps for whitefly. Reflective mulch.',
    'chemical': 'Imidacloprid 17.8SL @0.3ml/L to control whitefly.',
    'biological': 'Beauveria bassiana spray for whitefly control.',
    'cultural': 'Use virus-free transplants. Install insect nets in nursery.',
    'summary_mr': 'विषाणूमुळे पिवळेपणा आणि पानांचे कुरळणे.',
    'treatment_mr': 'कोणताही उपचार नाही. रोगट झाडे काढा.',
    'prevention_mr': 'पांढरी माशी नियंत्रित करा. प्रतिरोधक जाती वापरा.',
    'organic_mr': 'पांढऱ्या माशीसाठी पिवळे चिकट सापळे.',
    'chemical_mr': 'पांढरी माशी नियंत्रणासाठी इमिडाक्लोप्रिड 17.8SL @ ०.३ मिली/लिटर.',
    'biological_mr': 'पांढऱ्या माशी नियंत्रणासाठी Beauveria bassiana फवारणी.',
    'cultural_mr': 'विषाणूमुक्त रोपे वापरा. रोपवाटिकेत कीटक जाळी बसवा.',
  },
  'mosaic_virus': {
    'summary': 'Virus causing mosaic yellow-green pattern.',
    'treatment': 'No cure. Remove infected plants promptly.',
    'prevention': 'Control aphids. Disinfect tools.',
    'organic': 'Mineral oil spray to prevent aphid transmission.',
    'chemical': 'Thiamethoxam 25WG @0.5g/L to control aphid vectors.',
    'biological': 'Ladybugs and lacewings to control aphids.',
    'cultural': 'Use certified disease-free seeds. Sanitize tools with bleach.',
    'summary_mr': 'विषाणूमुळे मोझेक पिवळा-हिरवा नमुना.',
    'treatment_mr': 'कोणताही उपचार नाही. रोगट झाडे लगेच काढा.',
    'prevention_mr': 'माव्यांना नियंत्रित करा. साधने निर्जंतुक करा.',
    'organic_mr': 'माव्यांचा प्रसार रोखण्यासाठी खनिज तेल फवारणी.',
    'chemical_mr': 'माव्यांच्या नियंत्रणासाठी थायमेथोक्सम 25WG @ ०.५ ग्रॅम/लिटर.',
    'biological_mr': 'माव्यांच्या नियंत्रणासाठी लेडीबग आणि लेसविंग सोडा.',
    'cultural_mr': 'प्रमाणित रोगमुक्त बियाणे वापरा.',
  },
  'leaf_mold': {
    'summary': 'Yellow spots above, olive-green mold below leaves.',
    'treatment': 'Improve ventilation. Apply fungicide.',
    'prevention': 'Reduce humidity. Space plants well.',
    'organic': 'Baking soda spray (10g/L). Remove lower leaves to improve air flow.',
    'chemical': 'Chlorothalonil 75WP @2g/L or Difenoconazole @0.5ml/L.',
    'biological': 'Trichoderma asperellum soil application.',
    'cultural': 'Prune for airflow. Avoid wetting foliage. Use drip irrigation.',
    'summary_mr': 'वरून पिवळे डाग, खालून जैतूनी हिरवी बुरशी.',
    'treatment_mr': 'हवा खेळती ठेवा. बुरशीनाशक वापरा.',
    'prevention_mr': 'आर्द्रता कमी करा. झाडांमध्ये योग्य अंतर ठेवा.',
    'organic_mr': 'बेकिंग सोडा फवारणी (१० ग्रॅम/लिटर).',
    'chemical_mr': 'क्लोरोथॅलोनिल 75WP @ २ ग्रॅम/लिटर.',
    'biological_mr': 'ट्रायकोडर्मा asperellum माती उपचार.',
    'cultural_mr': 'हवा प्रवाहासाठी छाटणी. पाने भिजवणे टाळा.',
  },
  'septoria_leaf_spot': {
    'summary': 'Small circular spots with dark borders.',
    'treatment': 'Apply fungicide. Remove lower infected leaves.',
    'prevention': 'Avoid wetting leaves. Crop rotation.',
    'organic': 'Copper oxychloride spray. Remove infected lower leaves.',
    'chemical': 'Mancozeb 75WP @2.5g/L or Chlorothalonil 75WP @2g/L every 7 days.',
    'biological': 'Bacillus subtilis foliar spray.',
    'cultural': 'Mulch to prevent soil splash. Stake plants to keep off ground.',
    'summary_mr': 'गडद सीमांसह लहान गोलाकार डाग.',
    'treatment_mr': 'बुरशीनाशक वापरा. खालची रोगट पाने काढा.',
    'prevention_mr': 'पाने भिजवणे टाळा. पीक फेर करा.',
    'organic_mr': 'कॉपर ऑक्सीक्लोराइड फवारणी.',
    'chemical_mr': 'मॅन्कोझेब 75WP @ २.५ ग्रॅम/लिटर दर ७ दिवसांनी.',
    'biological_mr': 'Bacillus subtilis पर्णीय फवारणी.',
    'cultural_mr': 'माती उडण्यापासून रोखण्यासाठी आच्छादन.',
  },
};

// ─── Crop definitions ──────────────────────────────────────────────────────────
class Crop {
  final String name;
  final String emoji;
  final Color color;
  final List<String> classKeys;
  const Crop({required this.name, required this.emoji, required this.color, required this.classKeys});
}

const List<Crop> kCrops = [
  Crop(name: 'Apple',      emoji: '🍎', color: Color(0xFFE53935), classKeys: ['Apple']),
  Crop(name: 'Blueberry',  emoji: '🫐', color: Color(0xFF5E35B1), classKeys: ['Blueberry']),
  Crop(name: 'Cherry',     emoji: '🍒', color: Color(0xFFC62828), classKeys: ['Cherry']),
  Crop(name: 'Corn',       emoji: '🌽', color: Color(0xFFF9A825), classKeys: ['Corn', 'maize']),
  Crop(name: 'Grape',      emoji: '🍇', color: Color(0xFF6A1B9A), classKeys: ['Grape']),
  Crop(name: 'Orange',     emoji: '🍊', color: Color(0xFFEF6C00), classKeys: ['Orange']),
  Crop(name: 'Peach',      emoji: '🍑', color: Color(0xFFFF7043), classKeys: ['Peach']),
  Crop(name: 'Pepper',     emoji: '🫑', color: Color(0xFF2E7D32), classKeys: ['Pepper']),
  Crop(name: 'Potato',     emoji: '🥔', color: Color(0xFF795548), classKeys: ['Potato']),
  Crop(name: 'Raspberry',  emoji: '🍓', color: Color(0xFFAD1457), classKeys: ['Raspberry']),
  Crop(name: 'Soybean',    emoji: '🫘', color: Color(0xFF558B2F), classKeys: ['Soybean']),
  Crop(name: 'Squash',     emoji: '🎃', color: Color(0xFFE65100), classKeys: ['Squash']),
  Crop(name: 'Strawberry', emoji: '🍓', color: Color(0xFFD81B60), classKeys: ['Strawberry']),
  Crop(name: 'Tomato',     emoji: '🍅', color: Color(0xFFC62828), classKeys: ['Tomato']),
];

// ─── App ───────────────────────────────────────────────────────────────────────
class PlantDiseaseApp extends StatefulWidget {
  const PlantDiseaseApp({super.key});
  @override
  State<PlantDiseaseApp> createState() => _PlantDiseaseAppState();
}

class _PlantDiseaseAppState extends State<PlantDiseaseApp> {
  String _languageCode = 'en';
  @override
  void initState() { super.initState(); _loadLanguage(); }
  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _languageCode = prefs.getString('language') ?? 'en');
  }
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Plant Doctor',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)), useMaterial3: true),
    home: _AppLoader(onLanguageChange: (code) => setState(() => _languageCode = code), languageCode: _languageCode),
  );
}

class _AppLoader extends StatefulWidget {
  final String languageCode;
  final Function(String) onLanguageChange;
  const _AppLoader({required this.languageCode, required this.onLanguageChange});
  @override
  State<_AppLoader> createState() => _AppLoaderState();
}

class _AppLoaderState extends State<_AppLoader> {
  List<String> _classNames = [];
  Interpreter? _interpreter;
  bool _loaded = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final json = await rootBundle.loadString('assets/model/class_names.json');
      _classNames = (jsonDecode(json) as List).map((e) => e.toString()).toList();
      final opts = InterpreterOptions()..threads = 2;
      _interpreter = await Interpreter.fromAsset('assets/model/plant_disease_model.tflite', options: opts);
      setState(() => _loaded = true);
    } catch (e) {
      setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        backgroundColor: Color(0xFFF1F8E9),
        body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('🌿', style: TextStyle(fontSize: 64)),
          SizedBox(height: 16),
          CircularProgressIndicator(color: Color(0xFF2E7D32)),
          SizedBox(height: 12),
          Text('Loading Plant Doctor...', style: TextStyle(color: Color(0xFF2E7D32))),
        ])),
      );
    }
    return HomeScreen(
      scanWidget: CropSelectScreen(
        classNames: _classNames,
        interpreter: _interpreter,
        languageCode: widget.languageCode,
      ),
    );
  }
}

// ─── Screen 1: Crop Selection (Redesigned) ────────────────────────────────────
class CropSelectScreen extends StatelessWidget {
  final List<String> classNames;
  final Interpreter? interpreter;
  final String languageCode;
  const CropSelectScreen({super.key, required this.classNames, required this.interpreter, required this.languageCode});

  @override
  Widget build(BuildContext context) {
    final modelReady = interpreter != null;
    final loc = AppLocalizations(languageCode);
    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        title: Text(loc.t('scan_leaf'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true, elevation: 0, automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Status + tips bar
          Container(
            color: modelReady ? const Color(0xFF2E7D32) : Colors.orange.shade700,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(children: [
              Icon(modelReady ? Icons.check_circle : Icons.hourglass_empty, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text(modelReady ? loc.t('ai_ready') : loc.t('loading_model'),
                  style: const TextStyle(fontSize: 12, color: Colors.white))),
            ]),
          ),

          // Tips card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50, borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('💡', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(loc.t('tips_title'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text('${loc.t('tip1')}  ${loc.t('tip2')}',
                      style: const TextStyle(fontSize: 11, color: Colors.black54)),
                ])),
              ]),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(children: [
              Expanded(child: Text(loc.t('which_crop'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)))),
              Text('${kCrops.length} crops', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
            ]),
          ),
          Text(loc.t('select_crop_hint'),
              style: const TextStyle(fontSize: 12, color: Colors.grey), textAlign: TextAlign.center),
          const SizedBox(height: 8),

          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, childAspectRatio: 0.95, crossAxisSpacing: 12, mainAxisSpacing: 12),
              itemCount: kCrops.length,
              itemBuilder: (context, i) {
                final crop = kCrops[i];
                return GestureDetector(
                  onTap: modelReady ? () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => DetectionScreen(crop: crop, allClassNames: classNames, interpreter: interpreter!, languageCode: languageCode))) : null,
                  child: Container(
                    decoration: BoxDecoration(
                      color: modelReady ? crop.color.withOpacity(0.08) : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: modelReady ? crop.color.withOpacity(0.35) : Colors.grey.shade300, width: 1.5),
                      boxShadow: modelReady ? [BoxShadow(color: crop.color.withOpacity(0.08), blurRadius: 6, offset: const Offset(0, 2))] : [],
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(crop.emoji, style: const TextStyle(fontSize: 34)),
                      const SizedBox(height: 6),
                      Text(crop.name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                          color: modelReady ? crop.color.withOpacity(0.9) : Colors.grey),
                          textAlign: TextAlign.center),
                    ]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Screen 2: Detection (Redesigned) ─────────────────────────────────────────
class DetectionScreen extends StatefulWidget {
  final Crop crop;
  final List<String> allClassNames;
  final Interpreter interpreter;
  final String languageCode;
  const DetectionScreen({super.key, required this.crop, required this.allClassNames, required this.interpreter, required this.languageCode});
  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen> {
  File? _image;
  bool _isLoading = false;
  List<_Prediction> _predictions = [];
  bool _lowConfidence = false;
  bool _saved = false;
  int _solutionTab = 0;

  late final List<int> _cropIndices;
  late final List<String> _cropClassNames;
  static const double kConfThreshold = 0.45;
  late FlutterTts _tts;

  @override
  void initState() {
    super.initState();
    _tts = FlutterTts();
    _tts.setLanguage(widget.languageCode == 'mr' ? 'mr-IN' : 'en-IN');
    _tts.setSpeechRate(0.45);
    _cropIndices = [];
    _cropClassNames = [];
    for (int i = 0; i < widget.allClassNames.length; i++) {
      final name = widget.allClassNames[i].toLowerCase();
      for (final key in widget.crop.classKeys) {
        if (name.contains(key.toLowerCase())) { _cropIndices.add(i); _cropClassNames.add(widget.allClassNames[i]); break; }
      }
    }
  }

  @override
  void dispose() { _tts.stop(); super.dispose(); }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(source: source, maxWidth: 1024, maxHeight: 1024, imageQuality: 90);
    if (picked != null) {
      setState(() { _image = File(picked.path); _predictions = []; _lowConfidence = false; _saved = false; });
      await _runInference();
    }
  }

  Future<void> _runInference() async {
    setState(() => _isLoading = true);
    try {
      final bytes = await _image!.readAsBytes();
      img.Image? original = img.decodeImage(bytes);
      if (original == null) throw Exception('Cannot decode image');
      final resized = img.copyResize(original, width: 224, height: 224);

      final input = List.generate(1, (_) => List.generate(224, (y) => List.generate(224, (x) => List.generate(3, (c) {
        final p = resized.getPixel(x, y);
        if (c == 0) return p.r / 255.0;
        if (c == 1) return p.g / 255.0;
        return p.b / 255.0;
      }))));

      final outputShape = widget.interpreter.getOutputTensor(0).shape;
      final output = List.generate(outputShape[0], (_) => outputShape.length >= 2 ? List.filled(outputShape[1], 0.0) : 0.0);
      widget.interpreter.run(input, output);

      List<double> allProbs;
      if (outputShape.length >= 2) {
        allProbs = (output[0] as List).map((e) => (e as num).toDouble()).toList();
      } else {
        allProbs = output.map((e) => (e as num).toDouble()).toList();
      }

      final cropProbs = _cropIndices.map((idx) => idx < allProbs.length ? allProbs[idx] : 0.0).toList();
      final sum = cropProbs.fold(0.0, (a, b) => a + b);
      final normalizedProbs = sum > 0 ? cropProbs.map((p) => p / sum).toList() : cropProbs;
      final indexed = List.generate(normalizedProbs.length, (i) => MapEntry(i, normalizedProbs[i]));
      indexed.sort((a, b) => b.value.compareTo(a.value));

      final preds = indexed.take(3).map((e) {
        final className = e.key < _cropClassNames.length ? _cropClassNames[e.key] : 'Unknown';
        return _Prediction(label: _formatClassName(className), rawKey: className.toLowerCase(), confidence: e.value);
      }).toList();

      final topConf = preds.isNotEmpty ? preds[0].confidence : 0.0;
      setState(() { _predictions = preds; _lowConfidence = topConf < kConfThreshold; _isLoading = false; });

      if (preds.isNotEmpty && !_saved) {
        final top = preds[0];
        final isHealthy = top.label.toLowerCase().contains('healthy');
        final result = ScanResult(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          cropName: widget.crop.name, cropEmoji: widget.crop.emoji,
          diseaseName: top.label, confidence: top.confidence,
          isHealthy: isHealthy, scannedAt: DateTime.now(), imagePath: _image?.path,
        );
        await StorageService.saveResult(result);
        _saved = true;
      }

      if (!_lowConfidence && preds.isNotEmpty) {
        final top = preds[0];
        final isMr = widget.languageCode == 'mr';
        _tts.speak(isMr
            ? '${widget.crop.name} पानाचे विश्लेषण पूर्ण. ${top.label}'
            : '${widget.crop.name} leaf analysis complete. Detected: ${top.label}');
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _shareReport() {
    if (_predictions.isEmpty) return;
    final top = _predictions[0];
    final isHealthy = top.label.toLowerCase().contains('healthy');
    final score = _healthScore(isHealthy, top.confidence);
    final info = _getDiseaseInfo(top.rawKey);
    final buf = StringBuffer();
    buf.writeln('🌿 Plant Health Report — Plant Doctor App');
    buf.writeln('📅 ${DateFormat('dd MMM yyyy, h:mm a').format(DateTime.now())}');
    buf.writeln('');
    buf.writeln('🌱 Crop: ${widget.crop.name} ${widget.crop.emoji}');
    buf.writeln('🔬 Diagnosis: ${top.label}');
    buf.writeln('💯 Health Score: $score/100 (${_healthGrade(score)})');
    buf.writeln('📊 Confidence: ${(top.confidence * 100).toStringAsFixed(1)}%');
    if (info != null) {
      buf.writeln('');
      buf.writeln('📋 Summary: ${info['summary']}');
      buf.writeln('💊 Treatment: ${info['treatment']}');
      buf.writeln('🛡️ Prevention: ${info['prevention']}');
      buf.writeln('🌿 Organic: ${info['organic']}');
      buf.writeln('🧪 Chemical: ${info['chemical']}');
    }
    buf.writeln('');
    buf.writeln('From Plant Doctor App');
    Share.share(buf.toString(), subject: '${widget.crop.name} Health Report');
  }

  String _formatClassName(String raw) {
    final parts = raw.split('___');
    return (parts.length == 2 ? parts[1] : raw).replaceAll('_', ' ').trim();
  }

  Map<String, dynamic>? _getDiseaseInfo(String rawKey) {
    for (final entry in kDiseaseInfo.entries) {
      if (rawKey.contains(entry.key)) return entry.value;
    }
    if (rawKey.contains('healthy')) return kDiseaseInfo['healthy'];
    return null;
  }

  int _healthScore(bool isHealthy, double conf) {
    if (isHealthy) return (60 + (conf * 40)).round().clamp(60, 100);
    return (100 - (conf * 60)).round().clamp(20, 60);
  }

  String _healthGrade(int score) {
    if (score >= 85) return 'Excellent';
    if (score >= 70) return 'Good';
    if (score >= 55) return 'Fair';
    return 'Needs Attention';
  }

  @override
  Widget build(BuildContext context) {
    final crop = widget.crop;
    final loc = AppLocalizations(widget.languageCode);
    final isMr = widget.languageCode == 'mr';

    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: crop.color,
        title: Text('${crop.emoji} ${crop.name}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          if (_predictions.isNotEmpty && !_lowConfidence)
            IconButton(icon: const Icon(Icons.share, color: Colors.white), onPressed: _shareReport, tooltip: 'Share Report'),
          if (_predictions.isNotEmpty && !_lowConfidence)
            IconButton(
              icon: const Icon(Icons.volume_up, color: Colors.white),
              onPressed: () {
                final top = _predictions[0];
                final score = _healthScore(top.label.toLowerCase().contains('healthy'), top.confidence);
                _tts.speak(isMr ? 'आरोग्य गुण $score. ${top.label}' : 'Health score $score. ${top.label}');
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Image picker card — redesigned
            Container(
              width: double.infinity,
              height: 240,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: crop.color.withOpacity(0.35), width: 2),
                boxShadow: [BoxShadow(color: crop.color.withOpacity(0.1), blurRadius: 16, offset: const Offset(0, 4))],
              ),
              child: _image != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(fit: StackFit.expand, children: [
                        Image.file(_image!, fit: BoxFit.cover),
                        Positioned(bottom: 10, right: 10,
                          child: GestureDetector(
                            onTap: () => _showPicker(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.camera_alt, color: Colors.white, size: 14),
                                SizedBox(width: 4),
                                Text('Retake', style: TextStyle(color: Colors.white, fontSize: 12)),
                              ]),
                            ),
                          ),
                        ),
                      ]),
                    )
                  : GestureDetector(
                      onTap: () => _showPicker(context),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Container(
                          width: 80, height: 80,
                          decoration: BoxDecoration(color: crop.color.withOpacity(0.1), shape: BoxShape.circle),
                          child: Center(child: Text(crop.emoji, style: const TextStyle(fontSize: 44))),
                        ),
                        const SizedBox(height: 12),
                        Text(loc.t('tap_to_photo'), style: TextStyle(color: crop.color, fontSize: 15, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text('${crop.name} ${loc.t('leaf')}', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                      ]),
                    ),
            ),

            const SizedBox(height: 14),

            // Camera / Gallery buttons
            Row(children: [
              Expanded(child: ElevatedButton.icon(
                onPressed: _isLoading ? null : () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt, size: 18),
                label: Text(loc.t('camera')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: crop.color, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              )),
              const SizedBox(width: 10),
              Expanded(child: OutlinedButton.icon(
                onPressed: _isLoading ? null : () => _pickImage(ImageSource.gallery),
                icon: Icon(Icons.photo_library, size: 18, color: crop.color),
                label: Text(loc.t('gallery'), style: TextStyle(color: crop.color)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: crop.color),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              )),
            ]),

            const SizedBox(height: 18),

            if (_isLoading) ...[
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  CircularProgressIndicator(color: crop.color, strokeWidth: 3),
                  const SizedBox(height: 12),
                  Text(loc.t('analyzing'),
                      style: TextStyle(color: crop.color, fontWeight: FontWeight.w500)),
                ]),
              ),
            ],

            if (!_isLoading && _image != null && _predictions.isEmpty && !_isLoading)
              _buildTipsCard(loc),

            if (!_isLoading && _lowConfidence && _predictions.isNotEmpty)
              _buildLowConfCard(loc),

            if (!_isLoading && _predictions.isNotEmpty && !_lowConfidence)
              _buildResultsCard(crop, loc, isMr),
          ],
        ),
      ),
    );
  }

  Widget _buildTipsCard(AppLocalizations loc) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.blue.shade200)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Icon(Icons.lightbulb, color: Colors.amber, size: 18), const SizedBox(width: 6),
        Text(loc.t('tips_title'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))]),
      const SizedBox(height: 8),
      for (final tip in [loc.t('tip1'), loc.t('tip2'), loc.t('tip3'), loc.t('tip4')])
        Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(tip, style: const TextStyle(fontSize: 13))),
    ]),
  );

  Widget _buildLowConfCard(AppLocalizations loc) => Container(
    width: double.infinity, padding: const EdgeInsets.all(16), margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.shade300, width: 1.5)),
    child: Column(children: [
      const Icon(Icons.help_outline, color: Colors.orange, size: 40),
      const SizedBox(height: 10),
      Text(loc.t('low_conf_title'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.orange)),
      const SizedBox(height: 6),
      Text(loc.t('low_conf_body'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 13)),
      const SizedBox(height: 14),
      ElevatedButton.icon(
        onPressed: () => _showPicker(context),
        icon: const Icon(Icons.refresh), label: Text(loc.t('try_again')),
        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
      ),
    ]),
  );

  Widget _buildResultsCard(Crop crop, AppLocalizations loc, bool isMr) {
    final top = _predictions[0];
    final isHealthy = top.label.toLowerCase().contains('healthy');
    final score = _healthScore(isHealthy, top.confidence);
    final info = _getDiseaseInfo(top.rawKey);
    final scoreColor = score >= 70 ? Colors.green.shade700 : score >= 50 ? Colors.orange.shade700 : Colors.red.shade700;
    final scoreGrade = _healthGrade(score);

    return Column(
      children: [
        // Health Score card
        Container(
          width: double.infinity, padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(loc.t('health_score'), style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500)),
              Row(children: [
                GestureDetector(
                  onTap: _shareReport,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(color: const Color(0xFF2E7D32).withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.share, size: 14, color: Color(0xFF2E7D32)),
                      SizedBox(width: 4),
                      Text('Share', style: TextStyle(fontSize: 12, color: Color(0xFF2E7D32), fontWeight: FontWeight.bold)),
                    ]),
                  ),
                ),
              ]),
            ]),
            const SizedBox(height: 16),
            SizedBox(
              width: 120, height: 120,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(width: 120, height: 120,
                    child: CircularProgressIndicator(value: score / 100, strokeWidth: 10,
                        backgroundColor: Colors.grey.shade200, valueColor: AlwaysStoppedAnimation(scoreColor))),
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('$score', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: scoreColor)),
                  Text('/100', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                ]),
              ]),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(color: scoreColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Text(scoreGrade, style: TextStyle(color: scoreColor, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            const SizedBox(height: 6),
            Text(top.label, style: const TextStyle(fontSize: 15, color: Colors.black87, fontWeight: FontWeight.w500)),
            Text(DateFormat('MMM d, yyyy • h:mm a').format(DateTime.now()),
                style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
          ]),
        ),

        const SizedBox(height: 12),

        // Analysis breakdown
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(loc.t('analysis_breakdown'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey)),
            const SizedBox(height: 10),
            for (int i = 0; i < _predictions.length; i++) ...[
              Row(children: [
                Container(width: 22, height: 22,
                    decoration: BoxDecoration(color: i == 0 ? crop.color : Colors.grey.shade300, shape: BoxShape.circle),
                    child: Center(child: Text('${i + 1}', style: TextStyle(color: i == 0 ? Colors.white : Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)))),
                const SizedBox(width: 8),
                Expanded(child: Text(_predictions[i].label, style: TextStyle(fontWeight: i == 0 ? FontWeight.bold : FontWeight.normal, fontSize: 13))),
                Text('${(_predictions[i].confidence * 100).toStringAsFixed(1)}%',
                    style: TextStyle(fontWeight: FontWeight.bold, color: i == 0 ? crop.color : Colors.grey)),
              ]),
              const SizedBox(height: 4),
              ClipRRect(borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: _predictions[i].confidence,
                      backgroundColor: Colors.grey.shade200, color: i == 0 ? crop.color : Colors.grey.shade400, minHeight: 6)),
              if (i < _predictions.length - 1) const SizedBox(height: 10),
            ],
          ]),
        ),

        if (info != null) ...[
          const SizedBox(height: 12),
          _buildSolutionsCard(info, isHealthy, crop, loc, isMr),
        ],

        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: ElevatedButton.icon(
            onPressed: () => _showPicker(context),
            icon: const Icon(Icons.refresh), label: Text(loc.t('analyze_another')),
            style: ElevatedButton.styleFrom(backgroundColor: crop.color, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          )),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: _shareReport,
            icon: const Icon(Icons.share),
            label: const Text('Report'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white, foregroundColor: const Color(0xFF2E7D32),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              side: const BorderSide(color: Color(0xFF2E7D32)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ]),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildSolutionsCard(Map<String, dynamic> info, bool isHealthy, Crop crop, AppLocalizations loc, bool isMr) {
    final tabs = [
      {'key': 'treatment', 'label': loc.t('recommended_action'), 'icon': '💊', 'color': Colors.blue},
      {'key': 'organic', 'label': loc.t('organic_solution'), 'icon': '🌿', 'color': Colors.green},
      {'key': 'chemical', 'label': loc.t('chemical_solution'), 'icon': '🧪', 'color': Colors.purple},
      {'key': 'biological', 'label': loc.t('biological_solution'), 'icon': '🦠', 'color': Colors.teal},
      {'key': 'cultural', 'label': loc.t('cultural_solution'), 'icon': '🌾', 'color': Colors.orange},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isHealthy ? Colors.green.shade50 : Colors.amber.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isHealthy ? Colors.green.shade200 : Colors.amber.shade300),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(isHealthy ? Icons.eco : Icons.medical_services,
              color: isHealthy ? Colors.green : Colors.amber.shade800, size: 18),
          const SizedBox(width: 6),
          Text(isHealthy ? loc.t('care_recommendations') : loc.t('treatment_guide'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.volume_up, size: 18),
            padding: EdgeInsets.zero, constraints: const BoxConstraints(),
            onPressed: () {
              final content = isMr
                  ? (info['${tabs[_solutionTab]['key']}_mr'] ?? info[tabs[_solutionTab]['key']] ?? '')
                  : (info[tabs[_solutionTab]['key']] ?? '');
              _tts.speak(content.toString());
            },
            color: const Color(0xFF2E7D32),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.share, size: 18),
            padding: EdgeInsets.zero, constraints: const BoxConstraints(),
            onPressed: _shareReport,
            color: const Color(0xFF2E7D32),
          ),
        ]),
        const SizedBox(height: 6),
        Text(isMr ? (info['summary_mr'] ?? info['summary'] ?? '') : (info['summary'] ?? ''),
            style: const TextStyle(fontSize: 13, color: Colors.black54, fontStyle: FontStyle.italic)),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(tabs.length, (i) => GestureDetector(
              onTap: () => setState(() => _solutionTab = i),
              child: Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _solutionTab == i ? (tabs[i]['color'] as Color).withOpacity(0.15) : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _solutionTab == i ? (tabs[i]['color'] as Color) : Colors.grey.shade300),
                ),
                child: Text(
                  '${tabs[i]['icon']} ${(tabs[i]['label'] as String).split(' ').take(2).join(' ')}',
                  style: TextStyle(
                    fontSize: 11, fontWeight: _solutionTab == i ? FontWeight.bold : FontWeight.normal,
                    color: _solutionTab == i ? (tabs[i]['color'] as Color) : Colors.grey.shade600,
                  ),
                ),
              ),
            )),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity, padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(12),
            border: Border.all(color: (tabs[_solutionTab]['color'] as Color).withOpacity(0.3)),
          ),
          child: Text(
            isMr
                ? (info['${tabs[_solutionTab]['key']}_mr'] ?? info[tabs[_solutionTab]['key']] ?? '').toString()
                : (info[tabs[_solutionTab]['key']] ?? '').toString(),
            style: const TextStyle(fontSize: 13, height: 1.5, color: Colors.black87),
          ),
        ),
        const SizedBox(height: 8),
        _infoRow(loc.t('prevention'),
            isMr ? (info['prevention_mr'] ?? info['prevention'] ?? '').toString() : (info['prevention'] ?? '').toString()),
      ]),
    );
  }

  Widget _infoRow(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
    const SizedBox(height: 2),
    Text(value, style: const TextStyle(fontSize: 13, color: Colors.black87)),
  ]);

  void _showPicker(BuildContext context) {
    final loc = AppLocalizations(widget.languageCode);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
        ListTile(leading: Icon(Icons.camera_alt, color: widget.crop.color), title: Text(loc.t('camera')),
            onTap: () { Navigator.pop(context); _pickImage(ImageSource.camera); }),
        ListTile(leading: Icon(Icons.photo_library, color: widget.crop.color), title: Text(loc.t('gallery')),
            onTap: () { Navigator.pop(context); _pickImage(ImageSource.gallery); }),
        const SizedBox(height: 8),
      ])),
    );
  }
}

class _Prediction {
  final String label;
  final String rawKey;
  final double confidence;
  const _Prediction({required this.label, required this.rawKey, required this.confidence});
}