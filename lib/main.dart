import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const WarframeTabNotifierApp());
}

class WarframeTabNotifierApp extends StatelessWidget {
  const WarframeTabNotifierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'Warframe Tab Notifier', theme: ThemeData(useMaterial3: true), home: const HomePage());
  }
}

class DetectedEvent {
  final DateTime detectedAt;
  final String line;

  DetectedEvent(this.detectedAt, this.line);
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Change this if your Warframe install/log location differs.
  // Default for Warframe EE.log on Windows:
  // C:\Users\<YOU>\AppData\Local\Warframe\EE.log
  late final TextEditingController _pathController;

  final List<DetectedEvent> _events = [];
  final AudioPlayer _player = AudioPlayer();

  Timer? _timer;
  RandomAccessFile? _raf;

  int _offset = 0;
  String _carry = ''; // holds partial line across reads

  // Optional: prevent multiple pings for the same user in a short time
  final Map<String, DateTime> _recentUsers = {};
  final Duration _dedupeWindow = const Duration(seconds: 5);

  bool _watching = false;
  String _status = 'Idle';

  double _volume = 1.0; // 0.0 - 1.0

  @override
  void initState() {
    super.initState();
    final userProfile = Platform.environment['USERPROFILE'] ?? '';
    final defaultPath = userProfile.isNotEmpty
        ? r'$USERPROFILE\AppData\Local\Warframe\EE.log'.replaceFirst(r'$USERPROFILE', userProfile)
        : r'C:\Users\YOURNAME\AppData\Local\Warframe\EE.log';

    _pathController = TextEditingController(text: defaultPath);

    // Preload / set low-latency mode for short SFX
    _player.setReleaseMode(ReleaseMode.stop);
    //_player.setPlayerMode(PlayerMode.lowLatency);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _raf?.close();
    _player.dispose();
    _pathController.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final path = _pathController.text.trim();
    final file = File(path);

    if (!await file.exists()) {
      setState(() => _status = 'File not found: $path');
      return;
    }

    // Open read-only; allow Warframe to keep writing.
    _raf = await file.open(mode: FileMode.read);

    // Start from end so we only react to NEW tabs after you launch the app.
    final len = await _raf!.length();
    _offset = len;
    _carry = '';

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 1000), (_) => _poll());

    setState(() {
      _watching = true;
      _status = 'Watching… (starting at EOF offset $_offset)';
      _events.clear();
      _recentUsers.clear();
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    _timer = null;
    await _raf?.close();
    _raf = null;

    setState(() {
      _watching = false;
      _status = 'Stopped';
    });
  }

  Future<void> _poll() async {
    final raf = _raf;
    if (raf == null) return;

    try {
      final len = await raf.length();

      // If log was truncated/rotated (e.g., Warframe relaunch), reset offset.
      if (len < _offset) {
        _offset = 0;
        _carry = '';
        setState(() => _status = 'Log truncated/reset; resyncing from start');
      }

      if (len == _offset) return;

      await raf.setPosition(_offset);
      final bytesToRead = len - _offset;

      // Read appended bytes.
      final chunk = await raf.read(bytesToRead);
      _offset = len;

      final text = utf8.decode(chunk, allowMalformed: true);
      _processText(text);
    } catch (e) {
      setState(() => _status = 'Error: $e');
    }
  }

  void _processText(String text) {
    final combined = _carry + text;

    // Split on both \n and \r\n, but keep partial last line in _carry.
    final lines = combined.split('\n');

    // If the combined text does NOT end with '\n', last entry is partial.
    final endsWithNewline = combined.endsWith('\n');
    _carry = endsWithNewline ? '' : lines.removeLast();

    for (var line in lines) {
      // Strip trailing \r (from \r\n)
      if (line.endsWith('\r')) line = line.substring(0, line.length - 1);
      if (line.isEmpty) continue;
      _handleLine(line);
    }
  }

  static final RegExp _addTabRegex = RegExp(r'ChatRedux::AddTab:\s+Adding tab with channel name:\s*([^\s]+)');

  void _handleLine(String line) {
    // We only care about the AddTab lines.
    final match = _addTabRegex.firstMatch(line);
    if (match == null) return;

    // Extract the channel token after "channel name:"
    var channel = match.group(1) ?? '';

    // Strip non-printable/control/private-use chars (e.g. )
    channel = channel.replaceAll(RegExp(r'[^\x20-\x7E]'), '');

    // Filter whisper tabs: typically start with "F<username>"
    // (If you want ALL tabs, remove this 'startsWith' check.)
    if (!channel.startsWith('F')) return;

    final user = channel.substring(1);

    // Dedupe within a short window
    final now = DateTime.now();
    final last = _recentUsers[user];
    if (last != null && now.difference(last) < _dedupeWindow) return;
    _recentUsers[user] = now;

    _ping();

    final detectedLine = line.trim();
    setState(() {
      _events.insert(0, DetectedEvent(now, detectedLine));
      _status = 'Detected whisper tab from $user at ${_fmtTime(now)}';
      // Keep list from growing forever
      if (_events.length > 200) _events.removeRange(200, _events.length);
    });
  }

  Future<void> _ping() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/success.mp3'), volume: _volume);
    } catch (_) {
      // If sound fails, keep the app working anyway.
    }
  }

  static String _fmtTime(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final path = _pathController.text.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Warframe EE.log Tab Notifier')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _pathController,
              decoration: const InputDecoration(
                labelText: 'EE.log path',
                hintText: r'C:\Users\<YOU>\AppData\Local\Warframe\EE.log',
                border: OutlineInputBorder(),
              ),
              enabled: !_watching,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: _watching ? null : _start,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start'),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: _watching ? _stop : null,
                  icon: const Icon(Icons.stop),
                  label: const Text('Stop'),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(_status, maxLines: 2, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 12),
            Text('Watching: $path', style: Theme.of(context).textTheme.bodySmall, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 10),
            Expanded(
              child: Card(
                child: _events.isEmpty
                    ? const Center(child: Text('No events yet. Open a new chat tab to test.'))
                    : ListView.separated(
                        itemCount: _events.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final e = _events[i];
                          return ListTile(
                            dense: true,
                            title: Text(e.line),
                            subtitle: Text('Detected at ${_fmtTime(e.detectedAt)}'),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
