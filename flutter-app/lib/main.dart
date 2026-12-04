import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'services/api.dart';
import 'services/native_accessibility.dart';
import 'state/guide_controller.dart';

const _navy = Color(0xFF102A43);
const _blue = Color(0xFF1769E0);
const _sky = Color(0xFFEAF3FF);
const _mint = Color(0xFFE8F8F1);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  runApp(
    NammaApp(
      url: preferences.getString('url') ?? 'http://10.0.2.2:8000',
      token: preferences.getString('token') ?? 'development-token-change-me',
    ),
  );
}

class NammaApp extends StatefulWidget {
  const NammaApp({super.key, required this.url, required this.token});
  final String url;
  final String token;

  @override
  State<NammaApp> createState() => _NammaAppState();
}

class _NammaAppState extends State<NammaApp> {
  late final GuideController guide;
  late final NammaApi api;
  final native = NativeAccessibility();
  final _navigatorKey = GlobalKey<NavigatorState>();
  bool online = false;
  bool accessible = false;

  @override
  void initState() {
    super.initState();
    api = NammaApi(widget.url, widget.token);
    guide = GuideController(api, native)..addListener(_rebuild);
    _check();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _check() async {
    final values = await Future.wait<bool>([api.health(), native.enabled]);
    if (!mounted) return;
    setState(() {
      online = values[0];
      accessible = values[1];
    });
  }

  @override
  void dispose() {
    guide
      ..removeListener(_rebuild)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Namma Guide AI',
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _blue,
          brightness: Brightness.light,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7FAFF),
        textTheme: Theme.of(context).textTheme.apply(
          bodyColor: _navy,
          displayColor: _navy,
          fontSizeFactor: 1.08,
        ),
      ),
      home: Scaffold(
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: _check,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _Header(onSettings: () => _settings(context)),
                      const SizedBox(height: 18),
                      _ConnectionStrip(
                        online: online,
                        accessible: accessible,
                        onAccessibility: () async {
                          await native.openSettings();
                          await _check();
                        },
                      ),
                      const SizedBox(height: 20),
                      _VoiceCard(
                        recording: guide.recording,
                        onPressed: guide.recording
                            ? guide.endRecording
                            : guide.beginRecording,
                      ),
                      const SizedBox(height: 24),
                      _SectionTitle(
                        title: 'விரைவு உதவிகள்',
                        subtitle: 'ஒரு உதவியைத் தேர்வு செய்யுங்கள்',
                      ),
                      const SizedBox(height: 12),
                      _FeatureCard(
                        icon: Icons.contact_page_rounded,
                        color: const Color(0xFF6D42C5),
                        title: 'தொடர்பு தேடல்',
                        subtitle: 'பெயரைச் சொல்லி Contact-ஐ கண்டுபிடியுங்கள்',
                        onTap: () => guide.startFromText(
                          'Ramesh contact கண்டுபிடிக்கணும்',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _FeatureCard(
                        icon: Icons.chat_bubble_rounded,
                        color: const Color(0xFF168B56),
                        title: 'WhatsApp வழிகாட்டுதல்',
                        subtitle: 'செய்தி அனுப்ப ஒவ்வொரு படியிலும் உதவி',
                        onTap: () => guide.startFromText(
                          'WhatsApp-ல message அனுப்பணும்',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _FeatureCard(
                        icon: Icons.two_wheeler_rounded,
                        color: const Color(0xFFF05A28),
                        title: 'Rapido பயண உதவி',
                        subtitle: 'Pickup மற்றும் destination தேர்வு உதவி',
                        onTap: () =>
                            guide.startFromText('எனக்கு Rapido book பண்ணணும்'),
                      ),
                      const SizedBox(height: 24),
                      _SectionTitle(
                        title: 'தற்போதைய வழிகாட்டுதல்',
                        subtitle: guide.task.isEmpty
                            ? 'உதவியைத் தொடங்க நீங்கள் தயாராக உள்ளீர்கள்'
                            : guide.task,
                      ),
                      const SizedBox(height: 12),
                      _GuidanceCard(guide: guide),
                      const SizedBox(height: 12),
                      _GuidanceActions(guide: guide),
                      const SizedBox(height: 18),
                      OutlinedButton.icon(
                        onPressed: () => _settings(context),
                        icon: const Icon(Icons.tune_rounded),
                        label: const Text('Local server settings'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                          foregroundColor: _navy,
                          side: const BorderSide(color: Color(0xFFD3DFEF)),
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _settings(BuildContext context) async {
    // This State is above MaterialApp. Use its Navigator context so the sheet
    // can always be presented from header and bottom settings controls.
    final navigatorContext = _navigatorKey.currentContext;
    if (navigatorContext == null) return;
    final url = TextEditingController(text: api.url);
    final token = TextEditingController(text: api.token);
    await showModalBottomSheet<void>(
      context: navigatorContext,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          8,
          24,
          MediaQuery.viewInsetsOf(sheetContext).bottom + 28,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: _sky,
                  child: Icon(Icons.lan_rounded, color: _blue),
                ),
                const SizedBox(width: 12),
                Text(
                  'Local server',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'உங்கள் MacBook மற்றும் phone ஒரே Wi-Fi-ல் இருக்க வேண்டும்.',
            ),
            const SizedBox(height: 18),
            TextField(
              controller: url,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Backend URL',
                hintText: 'http://192.168.x.x:8010',
                prefixIcon: Icon(Icons.link_rounded),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: token,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'API token',
                prefixIcon: Icon(Icons.key_rounded),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () async {
                final preferences = await SharedPreferences.getInstance();
                await preferences.setString('url', url.text.trim());
                await preferences.setString('token', token.text.trim());
                api
                  ..url = url.text.trim()
                  ..token = token.text.trim();
                if (sheetContext.mounted) Navigator.pop(sheetContext);
                await _check();
              },
              icon: const Icon(Icons.save_rounded),
              label: const Text('Save and test connection'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onSettings});
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          gradient: const LinearGradient(colors: [_blue, Color(0xFF754CEB)]),
        ),
        child: const Icon(
          Icons.assistant_rounded,
          color: Colors.white,
          size: 30,
        ),
      ),
      const SizedBox(width: 12),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'நம்ம Guide AI',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 2),
            Text('உங்கள் குரல் வழிகாட்டி நண்பன்'),
          ],
        ),
      ),
      IconButton.filledTonal(
        tooltip: 'Settings',
        onPressed: onSettings,
        icon: const Icon(Icons.settings_rounded),
      ),
    ],
  );
}

class _ConnectionStrip extends StatelessWidget {
  const _ConnectionStrip({
    required this.online,
    required this.accessible,
    required this.onAccessibility,
  });
  final bool online;
  final bool accessible;
  final VoidCallback onAccessibility;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x120D2E5E),
          blurRadius: 16,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Row(
      children: [
        _StatusDot(ok: online),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            online ? 'சேவையகம் இணைந்தது' : 'சேவையக இணைப்பு தேவை',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        TextButton.icon(
          onPressed: onAccessibility,
          icon: Icon(
            accessible ? Icons.verified_rounded : Icons.shield_outlined,
            size: 19,
          ),
          label: Text(accessible ? 'தயார்' : 'அனுமதி'),
        ),
      ],
    ),
  );
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.ok});
  final bool ok;
  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(
      color: ok ? const Color(0xFF20A46B) : const Color(0xFFEF9A24),
      shape: BoxShape.circle,
    ),
  );
}

class _VoiceCard extends StatelessWidget {
  const _VoiceCard({required this.recording, required this.onPressed});
  final bool recording;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_blue, Color(0xFF3153B8)],
      ),
      borderRadius: BorderRadius.circular(28),
    ),
    child: Column(
      children: [
        Text(
          recording ? 'நான் கேட்கிறேன்...' : 'எப்படி உதவலாம்?',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 23,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          recording
              ? 'பேசி முடித்ததும் மீண்டும் தொடுங்கள்'
              : 'Tamil அல்லது English-ல் பேசுங்கள்',
          style: const TextStyle(color: Color(0xFFDCEAFF)),
        ),
        const SizedBox(height: 20),
        InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(48),
          child: Ink(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: recording ? const Color(0xFFFFD5D0) : Colors.white,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Icon(
              recording ? Icons.stop_rounded : Icons.mic_rounded,
              size: 42,
              color: recording ? const Color(0xFFC63728) : _blue,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          recording ? 'பதிவை நிறுத்து' : 'பேச தொடங்கவும்',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 3),
      Text(subtitle, style: const TextStyle(color: Color(0xFF5D7189))),
    ],
  );
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Color(0xFF61728A)),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 18,
              color: Color(0xFF8CA0B8),
            ),
          ],
        ),
      ),
    ),
  );
}

class _GuidanceCard extends StatelessWidget {
  const _GuidanceCard({required this.guide});
  final GuideController guide;
  @override
  Widget build(BuildContext context) {
    final hasTask = guide.task.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: hasTask ? _mint : _sky,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: hasTask ? const Color(0xFFBAE9D1) : const Color(0xFFCFE1FA),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: hasTask ? const Color(0xFF20A46B) : _blue,
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasTask ? Icons.navigation_rounded : Icons.lightbulb_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasTask ? 'படி ${guide.step}' : 'உதவி குறிப்பு',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 5),
                Text(
                  guide.instruction,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                if (guide.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      guide.error!,
                      style: const TextStyle(color: Color(0xFFB42318)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuidanceActions extends StatelessWidget {
  const _GuidanceActions({required this.guide});
  final GuideController guide;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _ActionButton(
          icon: Icons.volume_up_rounded,
          label: 'மீண்டும்',
          onTap: guide.repeat,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _ActionButton(
          icon: Icons.pause_rounded,
          label: 'இடைநிறுத்து',
          onTap: guide.pause,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _ActionButton(
          icon: Icons.stop_rounded,
          label: 'நிறுத்து',
          danger: true,
          onTap: guide.stop,
        ),
      ),
    ],
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 62),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      foregroundColor: danger ? const Color(0xFFB42318) : _navy,
      side: BorderSide(
        color: danger ? const Color(0xFFF4C7C3) : const Color(0xFFD3DFEF),
      ),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 21),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}
