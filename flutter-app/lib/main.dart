import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/api.dart';
import 'services/native_accessibility.dart';
import 'state/guide_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final p = await SharedPreferences.getInstance();
  runApp(
    NammaApp(
      url: p.getString('url') ?? 'http://10.0.2.2:8000',
      token: p.getString('token') ?? 'development-token-change-me',
    ),
  );
}

class NammaApp extends StatefulWidget {
  const NammaApp({super.key, required this.url, required this.token});
  final String url, token;
  @override
  State<NammaApp> createState() => _NammaAppState();
}

class _NammaAppState extends State<NammaApp> {
  late GuideController guide;
  late NammaApi api;
  final native = NativeAccessibility();
  bool online = false, accessible = false;
  @override
  void initState() {
    super.initState();
    api = NammaApi(widget.url, widget.token);
    guide = GuideController(api, native)
      ..addListener(() => mounted ? setState(() {}) : null);
    _check();
  }

  Future<void> _check() async {
    final values = await Future.wait<bool>([api.health(), native.enabled]);
    if (mounted) {
      setState(() {
        online = values[0];
        accessible = values[1];
      });
    }
  }

  @override
  void dispose() {
    guide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Namma Guide AI',
    theme: ThemeData(
      useMaterial3: true,
      colorSchemeSeed: const Color(0xff005ac1),
      textTheme: Theme.of(context).textTheme.apply(fontSizeFactor: 1.15),
    ),
    home: Scaffold(
      appBar: AppBar(title: const Text('நம்ம Guide AI')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'உங்கள் குரல் வழிகாட்டி',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      guide.task.isEmpty ? 'தயார்' : guide.task,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text('படி ${guide.step}'),
                    const SizedBox(height: 10),
                    Text(
                      guide.instruction,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (guide.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          guide.error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  label: Text(online ? 'சேவையகம் இணைந்தது' : 'சேவையகம் இல்லை'),
                  avatar: Icon(online ? Icons.cloud_done : Icons.cloud_off),
                ),
                ActionChip(
                  label: Text(
                    accessible
                        ? 'Accessibility தயாராக உள்ளது'
                        : 'Accessibility அனுமதி தேவை',
                  ),
                  onPressed: () async {
                    await native.openSettings();
                    await _check();
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            Center(
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(minimumSize: const Size(220, 80)),
                onPressed: guide.recording
                    ? guide.endRecording
                    : guide.beginRecording,
                icon: Icon(guide.recording ? Icons.stop : Icons.mic, size: 34),
                label: Text(
                  guide.recording ? 'பதிவை நிறுத்து' : 'பேச தொடங்கவும்',
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'விரைவு உதவிகள்',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton(
                  onPressed: () =>
                      guide.startFromText('Ramesh contact கண்டுபிடிக்கணும்'),
                  child: const Text('Contacts தேடல்'),
                ),
                FilledButton(
                  onPressed: () =>
                      guide.startFromText('WhatsApp-ல message அனுப்பணும்'),
                  child: const Text('WhatsApp வழிகாட்டுதல்'),
                ),
                FilledButton(
                  onPressed: () =>
                      guide.startFromText('எனக்கு Rapido book பண்ணணும்'),
                  child: const Text('Rapido வழிகாட்டுதல்'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: guide.repeat,
                    icon: const Icon(Icons.volume_up),
                    label: const Text('மீண்டும்'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: guide.pause,
                    child: const Text('இடைநிறுத்து'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: guide.stop,
                    child: const Text('நிறுத்து'),
                  ),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: () => _settings(context),
              icon: const Icon(Icons.settings),
              label: const Text('Local server settings'),
            ),
          ],
        ),
      ),
    ),
  );
  Future<void> _settings(BuildContext context) async {
    final url = TextEditingController(text: api.url),
        token = TextEditingController(text: api.token);
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Local server'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: url,
              decoration: const InputDecoration(labelText: 'Backend URL'),
            ),
            TextField(
              controller: token,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'API token'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final p = await SharedPreferences.getInstance();
              await p.setString('url', url.text);
              await p.setString('token', token.text);
              api.url = url.text;
              api.token = token.text;
              if (c.mounted) Navigator.pop(c);
              await _check();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
