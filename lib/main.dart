import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

void main() => runApp(const MaterialApp(home: ScanPage()));

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final controller = MobileScannerController();
  bool busy = false;

  Future<void> show(String text) async {
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('ফলাফল'),
        content: SelectableText(text),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: text)),
            child: const Text('কপি'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('বন্ধ'),
          ),
        ],
      ),
    );
  }

  Future<void> onDetect(BarcodeCapture capture) async {
    if (busy || capture.barcodes.isEmpty) return;
    final text = capture.barcodes.first.rawValue;
    if (text == null) return;
    busy = true;
    await show(text);
    busy = false;
  }

  Future<void> fromGallery() async {
    if (busy) return;
    busy = true;
    try {
      final image =
          await ImagePicker().pickImage(source: ImageSource.gallery);
      if (image != null) {
        final capture = await controller.analyzeImage(image.path);
        final codes = capture?.barcodes ?? [];
        final text = codes.isEmpty ? null : codes.first.rawValue;
        if (mounted) await show(text ?? 'ছবিতে QR কোড পাওয়া যায়নি');
      }
    } catch (e) {
      if (mounted) await show('সমস্যা হয়েছে: $e');
    }
    busy = false;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR Scanner')),
      body: MobileScanner(controller: controller, onDetect: onDetect),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: fromGallery,
        icon: const Icon(Icons.photo),
        label: const Text('গ্যালারি'),
      ),
    );
  }
}                     setState(() {});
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
