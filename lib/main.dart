import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nosmai_camera_sdk/nosmai_camera_sdk.dart';
import 'app_config.dart';
import 'livekit_streaming_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nosmai LiveKit Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _busy = false;

  Future<void> _startStreaming() async {
    setState(() => _busy = true);
    try {
      // Initialize the Nosmai SDK once before streaming.
      if (!NosmaiFlutter.instance.isInitialized) {
        await NosmaiFlutter.initialize(AppConfig.nosmaiLicenseKey);
      }
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LiveKitStreamingScreen()),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nosmai LiveKit Demo')),
      body: Center(
        child: _busy
            ? const CircularProgressIndicator()
            : ElevatedButton.icon(
                onPressed: _startStreaming,
                icon: const Icon(Icons.videocam),
                label: const Text('Start LiveKit Streaming'),
              ),
      ),
    );
  }
}
