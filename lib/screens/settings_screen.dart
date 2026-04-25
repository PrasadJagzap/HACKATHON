// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../models/farmer_profile.dart';
import 'farmer_profile_screen.dart';
import 'expense_tracker_screen.dart';

class SettingsScreen extends StatefulWidget {
  final String languageCode;
  final void Function(String) onLanguageChanged;
  final FarmerProfile farmerProfile;
  final void Function(FarmerProfile) onProfileUpdated;

  const SettingsScreen({
    super.key,
    required this.languageCode,
    required this.onLanguageChanged,
    required this.farmerProfile,
    required this.onProfileUpdated,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late String _selectedLanguage;
  late FarmerProfile _profile;

  @override
  void initState() {
    super.initState();
    _selectedLanguage = widget.languageCode;
    _profile = widget.farmerProfile;
  }

  bool get _isMr => _selectedLanguage == 'mr';
  String _t(String en, String mr) => _isMr ? mr : en;

  Future<void> _deleteProfile() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(_t('Delete Farm Profile?', 'शेत प्रोफाइल मिटवायची?')),
        content: Text(_t(
          'This will permanently delete your farm profile. This cannot be undone.',
          'हे तुमची शेत प्रोफाइल कायमची हटवेल. हे पूर्ववत करता येणार नाही.',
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
      final empty = FarmerProfile.empty();
      widget.onProfileUpdated(empty);
      setState(() => _profile = empty);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_t('Profile deleted.', 'प्रोफाइल मिटवली.'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        title: Text(_isMr ? 'सेटिंग्ज' : 'Settings',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),

          // ── Language ──────────────────────────────────────────────────
          _SectionHeader(title: _t('Language', 'भाषा')),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              _LanguageTile(label: '🇬🇧  English', code: 'en', selected: _selectedLanguage == 'en',
                  onTap: () => setState(() => _selectedLanguage = 'en')),
              const Divider(height: 1, indent: 16),
              _LanguageTile(label: '🇮🇳  मराठी', code: 'mr', selected: _selectedLanguage == 'mr',
                  onTap: () => setState(() => _selectedLanguage = 'mr')),
            ]),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _selectedLanguage == widget.languageCode
                  ? null
                  : () => widget.onLanguageChanged(_selectedLanguage),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32), foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(_isMr ? 'भाषा लागू करा' : 'Apply Language'),
            ),
          ),

          const SizedBox(height: 24),

          // ── Farm Profile ──────────────────────────────────────────────
          _SectionHeader(title: _t('Farm Profile', 'शेत प्रोफाइल')),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.agriculture, color: Color(0xFF2E7D32)),
                title: Text(_profile.isEmpty
                    ? _t('Set Up Farm Profile', 'शेत प्रोफाइल तयार करा')
                    : _t('Edit Farm Profile', 'शेत प्रोफाइल संपादित करा')),
                subtitle: _profile.isEmpty
                    ? null
                    : Text(_profile.crops.isEmpty ? '' : _profile.crops.take(3).join(', '),
                        style: const TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FarmerProfileScreen(
                      profile: _profile,
                      onSaved: (p) { widget.onProfileUpdated(p); setState(() => _profile = p); },
                      onDeleted: () {
                        final empty = FarmerProfile.empty();
                        widget.onProfileUpdated(empty);
                        setState(() => _profile = empty);
                      },
                      isOnboarding: _profile.isEmpty,
                      languageCode: _selectedLanguage,
                    ),
                  ),
                ),
              ),
              if (!_profile.isEmpty) ...[
                const Divider(height: 1, indent: 16),
                ListTile(
                  leading: const Icon(Icons.delete_forever, color: Colors.red),
                  title: Text(_t('Delete Farm Profile', 'शेत प्रोफाइल मिटवा'),
                      style: const TextStyle(color: Colors.red)),
                  subtitle: Text(_t('Remove all farm data', 'सर्व शेत डेटा काढा'),
                      style: TextStyle(fontSize: 12, color: Colors.red.shade300)),
                  onTap: _deleteProfile,
                ),
              ],
            ]),
          ),

          const SizedBox(height: 24),

          // ── Expense Tracker ──────────────────────────────────────────
          _SectionHeader(title: _t('Finance', 'वित्त')),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: const Icon(Icons.account_balance_wallet, color: Color(0xFF6A1B9A)),
              title: Text(_t('Farm Expense Tracker', 'शेत खर्च ट्रॅकर')),
              subtitle: Text(_t('Track income, expenses & profit', 'उत्पन्न, खर्च आणि नफा ट्रॅक करा'),
                  style: const TextStyle(fontSize: 12)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => ExpenseTrackerScreen(languageCode: _selectedLanguage))),
            ),
          ),

          const SizedBox(height: 24),

          // ── Notifications ─────────────────────────────────────────────
          _SectionHeader(title: _t('Alerts', 'इशारे')),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              _AlertTile(
                icon: Icons.wb_sunny_outlined, color: Colors.orange,
                title: _t('Weather Alerts', 'हवामान इशारे'),
                subtitle: _t('Extreme temp, rain, humidity warnings', 'अत्यंत तापमान, पाऊस, आर्द्रता इशारे'),
              ),
              const Divider(height: 1, indent: 16),
              _AlertTile(
                icon: Icons.bug_report_outlined, color: Colors.red,
                title: _t('Disease Risk Alerts', 'रोग धोका इशारे'),
                subtitle: _t('High-risk fungal & pest conditions', 'उच्च-जोखीम बुरशी व कीड परिस्थिती'),
              ),
              const Divider(height: 1, indent: 16),
              _AlertTile(
                icon: Icons.trending_up, color: Colors.green,
                title: _t('Market Price Alerts', 'बाजार भाव इशारे'),
                subtitle: _t('Significant price changes for your crops', 'तुमच्या पिकांच्या किमतीतील बदल'),
              ),
            ]),
          ),

          const SizedBox(height: 24),

          // ── Data ──────────────────────────────────────────────────────
          _SectionHeader(title: _t('Data', 'डेटा')),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: Text(_t('Clear All Scan History', 'सर्व स्कॅन इतिहास मिटवा')),
              subtitle: Text(_t('This cannot be undone', 'हे पूर्ववत करता येणार नाही')),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text(_t('Clear History?', 'इतिहास मिटवायचा?')),
                    content: Text(_t('All scan results will be permanently deleted.', 'सर्व स्कॅन परिणाम कायमचे हटवले जातील.')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'रद्द करा'))),
                      TextButton(onPressed: () => Navigator.pop(context, true),
                          child: Text(_t('Clear', 'मिटवा'), style: const TextStyle(color: Colors.red))),
                    ],
                  ),
                );
                if (confirm == true) {
                  await StorageService.clearResults();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(_t('Scan history cleared', 'स्कॅन इतिहास मिटवला'))),
                  );
                  }
                }
              },
            ),
          ),

          const SizedBox(height: 24),

          // ── About ─────────────────────────────────────────────────────
          _SectionHeader(title: _t('About', 'माहिती')),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: const Icon(Icons.eco, color: Color(0xFF2E7D32)),
              title: const Text('Plant Doctor'),
              subtitle: Text(_isMr
                  ? 'आवृत्ती 1.0.0 • AI-शक्तीवर चालणारे वनस्पती आरोग्य विश्लेषण'
                  : 'Version 1.0.0 • AI-powered plant health analysis'),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _AlertTile extends StatefulWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  const _AlertTile({required this.icon, required this.color, required this.title, required this.subtitle});
  @override
  State<_AlertTile> createState() => _AlertTileState();
}

class _AlertTileState extends State<_AlertTile> {
  bool _enabled = true;
  @override
  Widget build(BuildContext context) => SwitchListTile(
    secondary: Icon(widget.icon, color: widget.color),
    title: Text(widget.title, style: const TextStyle(fontSize: 14)),
    subtitle: Text(widget.subtitle, style: const TextStyle(fontSize: 11)),
    value: _enabled,
    activeThumbColor: const Color(0xFF2E7D32),
    onChanged: (v) => setState(() => _enabled = v),
  );
}

class _LanguageTile extends StatelessWidget {
  final String label;
  final String code;
  final bool selected;
  final VoidCallback onTap;
  const _LanguageTile({required this.label, required this.code, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(label, style: const TextStyle(fontSize: 15)),
    trailing: selected
        ? const Icon(Icons.check_circle, color: Color(0xFF2E7D32))
        : const Icon(Icons.radio_button_unchecked, color: Colors.grey),
    onTap: onTap,
  );
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(title.toUpperCase(),
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
  );
}