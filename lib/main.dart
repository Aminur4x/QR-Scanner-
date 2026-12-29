import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const orange = Color(0xFFFF661A);
late SharedPreferences prefs;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  runApp(MaterialApp(
    title: 'QR Scanner',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: orange, primary: orange),
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white, centerTitle: true),
    ),
    home: const Shell(),
  ));
}

bool setting(String key, bool def) => prefs.getBool(key) ?? def;

List<Map<String, dynamic>> loadHistory() => (prefs.getStringList('history') ?? [])
    .map((e) => jsonDecode(e) as Map<String, dynamic>)
    .toList();

Future<void> saveHistory(List<Map<String, dynamic>> items) =>
    prefs.setStringList('history', items.map(jsonEncode).toList());

String typeOf(String v) {
  final s = v.toLowerCase();
  if (s.startsWith('http://') || s.startsWith('https://')) return 'Links';
  if (s.startsWith('wifi:')) return 'Wi-Fi';
  return 'Text';
}

Future<void> openLink(String v) =>
    launchUrl(Uri.parse(v), mode: LaunchMode.externalApplication);

void showResult(BuildContext context, String value) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SelectableText(value, maxLines: 8),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            OutlinedButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                Navigator.pop(sheet);
              },
              child: const Text('Copy'),
            ),
            if (typeOf(value) == 'Links')
              FilledButton(
                  onPressed: () => openLink(value),
                  child: const Text('Open link')),
          ]),
        ]),
      ),
    ),
  );
}

Future<void> startScan(BuildContext context) async {
  final value = await Navigator.push<String>(
      context, MaterialPageRoute(builder: (_) => const ScanPage()));
  if (value == null) return;
  if (setting('vibrate', true)) HapticFeedback.vibrate();
  if (setting('sound', true)) SystemSound.play(SystemSoundType.click);
  final items = loadHistory()
    ..insert(0, {'value': value, 'fav': false});
  await saveHistory(items);
  if (setting('autoOpen', false) && typeOf(value) == 'Links') {
    await openLink(value);
  } else if (context.mounted) {
    showResult(context, value);
  }
}

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final controller = MobileScannerController();
  bool done = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Scan QR code'), actions: [
          IconButton(
              icon: const Icon(Icons.flash_on),
              onPressed: controller.toggleTorch),
        ]),
        body: MobileScanner(
          controller: controller,
          onDetect: (capture) {
            if (done || capture.barcodes.isEmpty) return;
            final v = capture.barcodes.first.rawValue;
            if (v == null) return;
            done = true;
            Navigator.pop(context, v);
          },
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;

  Future<void> scan() async {
    await startScan(context);
    if (mounted) setState(() {});
  }

  Widget navItem(int i, IconData icon, String label) => InkWell(
        onTap: () => setState(() => tab = i),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: tab == i ? orange : Colors.grey),
            Text(label,
                style: TextStyle(color: tab == i ? orange : Colors.grey)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(child: tab == 0 ? home() : History(onScan: scan)),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                navItem(0, Icons.home_outlined, 'Home'),
                FloatingActionButton.large(
                  backgroundColor: orange,
                  foregroundColor: Colors.white,
                  shape: const CircleBorder(),
                  onPressed: scan,
                  child: const Icon(Icons.qr_code_scanner),
                ),
                navItem(1, Icons.history, 'History'),
              ],
            ),
          ),
        ),
      );

  Widget home() => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Row(children: [
            const Text('QR Scanner', style: TextStyle(fontSize: 20)),
            const Spacer(),
            IconButton.outlined(
              icon: const Icon(Icons.settings_outlined),
              onPressed: () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const SettingsPage()));
                if (mounted) setState(() {});
              },
            ),
          ]),
          const Spacer(),
          const Text('Scan QR Codes\nInstantly.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          const Text('Fast · Simple · Secure',
              style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              onPressed: scan,
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Scan QR Code'),
            ),
          ),
          const SizedBox(height: 20),
          Card.outlined(
            child: ListTile(
              leading: const Icon(Icons.history),
              title: const Text('Scan History'),
              subtitle: const Text('View your recent scans'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => setState(() => tab = 1),
            ),
          ),
          const Spacer(),
        ]),
      );
}

class History extends StatefulWidget {
  const History({super.key, required this.onScan});
  final VoidCallback onScan;
  @override
  State<History> createState() => _HistoryState();
}

class _HistoryState extends State<History> {
  String filter = 'All', query = '';

  @override
  Widget build(BuildContext context) {
    final all = loadHistory();
    final shown = all.where((e) {
      final v = e['value'] as String;
      final match = filter == 'All' ||
          (filter == 'Favorites' ? e['fav'] == true : typeOf(v) == filter);
      return match && v.toLowerCase().contains(query.toLowerCase());
    }).toList();
    return Column(children: [
      const SizedBox(height: 16),
      const Text('Scan History', style: TextStyle(fontSize: 20)),
      Padding(
        padding: const EdgeInsets.all(20),
        child: TextField(
          onChanged: (t) => setState(() => query = t),
          decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search scans…',
              border: OutlineInputBorder()),
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          for (final f in ['All', 'Favorites', 'Links', 'Text', 'Wi-Fi'])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(f),
                selected: filter == f,
                onSelected: (_) => setState(() => filter = f),
              ),
            ),
        ]),
      ),
      Expanded(
        child: shown.isEmpty
            ? Center(
                child: all.isEmpty
                    ? FilledButton.icon(
                        onPressed: widget.onScan,
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Scan QR Code'))
                    : const Text('No matching scans'))
            : ListView(children: [
                for (final e in shown)
                  ListTile(
                    title: Text(e['value'],
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(typeOf(e['value'])),
                    onTap: () => showResult(context, e['value']),
                    trailing: IconButton(
                      icon: Icon(
                          e['fav'] ? Icons.favorite : Icons.favorite_border,
                          color: orange),
                      onPressed: () async {
                        e['fav'] = !e['fav'];
                        await saveHistory(all);
                        setState(() {});
                      },
                    ),
                  ),
              ]),
      ),
    ]);
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  Widget toggle(String key, bool def, String title, String sub) =>
      SwitchListTile(
        title: Text(title),
        subtitle: Text(sub),
        value: setting(key, def),
        onChanged: (v) async {
          await prefs.setBool(key, v);
          setState(() {});
        },
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(children: [
          toggle('vibrate', true, 'Vibration', 'Haptic feedback on scan'),
          toggle('sound', true, 'Scan Sound', 'Sound feedback on scan'),
          toggle('autoOpen', false, 'Auto-open Links',
              'Open website links after scan'),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Delete scan history'),
            onTap: () async {
              final yes = await showDialog<bool>(
                context: context,
                builder: (d) => AlertDialog(
                  title: const Text('Delete all scans?'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(d, false),
                        child: const Text('Cancel')),
                    TextButton(
                        onPressed: () => Navigator.pop(d, true),
                        child: const Text('Delete')),
                  ],
                ),
              );
              if (yes == true) await prefs.remove('history');
            },
          ),
        ]),
      );
}
