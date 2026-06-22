// ignore_for_file: use_build_context_synchronously, deprecated_member_use
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:nosmai_camera_sdk/nosmai_camera_sdk.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:nosmai_livekit_bridge/nosmai_livekit_bridge.dart';
import 'app_config.dart';
import 'nosmai_filter_helper.dart';

class LiveKitStreamingScreen extends StatefulWidget {
  const LiveKitStreamingScreen({super.key});

  @override
  State<LiveKitStreamingScreen> createState() => _LiveKitStreamingScreenState();
}

class _LiveKitStreamingScreenState extends State<LiveKitStreamingScreen>
    with WidgetsBindingObserver {
  bool _isPublishing = false;
  String _status = 'Initializing...';
  NosmaiCameraPosition _currentCameraPosition = NosmaiCameraPosition.front;

  // Dart owns both the Room and the LocalVideoTrack; the bridge only attaches a
  // native frame processor that runs Nosmai before the encoder + renderer.
  Room? _room;
  LocalVideoTrack? _localVideoTrack;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeLiveKit();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cleanup();
    super.dispose();
  }

  Future<void> _initializeLiveKit() async {
    try {
      // 1. Permissions
      setState(() => _status = 'Requesting permissions...');
      var cameraStatus = await Permission.camera.status;
      if (cameraStatus.isDenied || cameraStatus.isRestricted) {
        cameraStatus = await Permission.camera.request();
      }
      if (cameraStatus.isPermanentlyDenied) {
        setState(() => _status = 'Camera permanently denied - check Settings');
        _showError('Please enable camera in Settings');
        await openAppSettings();
        return;
      }
      if (!cameraStatus.isGranted) {
        setState(() => _status = 'Camera permission denied');
        _showError('Camera permission is required to stream');
        return;
      }
      await Permission.microphone.request();

      // 2. Verify Nosmai SDK is ready
      if (!NosmaiFlutter.instance.isInitialized) {
        setState(() => _status = 'Nosmai SDK not initialized');
        _showError('Please initialize Nosmai SDK first');
        return;
      }

      // 3. Create the LiveKit camera track (flutter_webrtc manages the camera).
      setState(() => _status = 'Starting camera...');
      final videoTrack = await LocalVideoTrack.createCameraTrack(
        CameraCaptureOptions(
          cameraPosition: _currentCameraPosition == NosmaiCameraPosition.front
              ? CameraPosition.front
              : CameraPosition.back,
        ),
      );
      _localVideoTrack = videoTrack;
      developer.log('[LiveKit] Camera track: ${videoTrack.mediaStreamTrack.id}');

      // 4. Attach Nosmai processing to that track.
      setState(() => _status = 'Attaching Nosmai filters...');
      final trackId = videoTrack.mediaStreamTrack.id;
      if (trackId == null || trackId.isEmpty) {
        throw StateError('Camera track returned no ID');
      }
      await NosmaiLiveKitBridge.attachNosmaiProcessing(
        videoTrackId: trackId,
        isFrontCamera: _currentCameraPosition == NosmaiCameraPosition.front,
      );

      // 5. Connect + publish — normal LiveKit.
      setState(() => _status = 'Connecting to LiveKit...');
      final room = Room();
      _room = room;
      await room.connect(AppConfig.liveKitServerUrl, AppConfig.liveKitToken);
      await room.localParticipant?.publishVideoTrack(videoTrack);
      await room.localParticipant?.setMicrophoneEnabled(true);

      setState(() {
        _isPublishing = true;
        _status = 'Streaming';
      });
    } catch (e, stack) {
      developer.log('[LiveKit] Init failed', error: e, stackTrace: stack);
      setState(() => _status = 'Error: $e');
      _showError('Failed to initialize: $e');
    }
  }

  Future<void> _cleanup() async {
    try {
      await _room?.disconnect();
      _room = null;
      await NosmaiLiveKitBridge.releaseNosmaiProcessing();
      await _localVideoTrack?.stop();
      _localVideoTrack = null;
    } catch (e, stack) {
      developer.log('[LiveKit] Cleanup failed', error: e, stackTrace: stack);
    }
  }

  Future<void> _switchCamera() async {
    try {
      final newPosition = _currentCameraPosition == NosmaiCameraPosition.front
          ? NosmaiCameraPosition.back
          : NosmaiCameraPosition.front;
      final isFront = newPosition == NosmaiCameraPosition.front;

      await _localVideoTrack?.setCameraPosition(
        isFront ? CameraPosition.front : CameraPosition.back,
      );

      // setCameraPosition creates a NEW track on Android — re-attach so filters survive.
      final newTrackId = _localVideoTrack?.mediaStreamTrack.id;
      if (newTrackId != null && newTrackId.isNotEmpty) {
        await NosmaiLiveKitBridge.attachNosmaiProcessing(
          videoTrackId: newTrackId,
          isFrontCamera: isFront,
        );
      }
      await NosmaiLiveKitBridge.updateNosmaiCameraFacing(isFrontCamera: isFront);

      setState(() => _currentCameraPosition = newPosition);
      _showMessage('Camera switched to ${isFront ? "front" : "back"}');
    } catch (e, stack) {
      developer.log('[LiveKit] Camera switch failed', error: e, stackTrace: stack);
      _showError('Failed to switch camera');
    }
  }

  Future<void> _applyFilter() async {
    try {
      final filterPaths = await NosmaiFilterHelper.extractAndGetFilterPaths();
      if (filterPaths.isNotEmpty) {
        await NosmaiFlutter.instance.applyFilter(filterPaths[0]);
        final name = filterPaths[0].split('/').last.replaceAll('.nosmai', '');
        _showMessage('Filter applied: $name');
      } else {
        _showMessage('No filters available');
      }
    } catch (e, stack) {
      developer.log('[LiveKit] Filter apply failed', error: e, stackTrace: stack);
      _showError('Failed to apply filter');
    }
  }

  Future<void> _removeFilters() async {
    try {
      await NosmaiFlutter.instance.removeAllFilters();
      _showMessage('Filters removed');
    } catch (e, stack) {
      developer.log('[LiveKit] Filter remove failed', error: e, stackTrace: stack);
      _showError('Failed to remove filters');
    }
  }

  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.green,
      ));
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (_localVideoTrack != null)
            Positioned.fill(
              child: VideoTrackRenderer(
                _localVideoTrack!,
                mirrorMode: VideoViewMirrorMode.off,
              ),
            )
          else
            const Positioned.fill(child: ColoredBox(color: Colors.black)),

          // Status indicator
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: _isPublishing ? Colors.green : Colors.orange,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _status,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),

          // Controls
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await _cleanup();
                      if (mounted) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.stop_circle, size: 28),
                    label: const Text('End Stream',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildControlButton(
                      icon: Icons.cameraswitch,
                      onTap: _switchCamera,
                      backgroundColor: Colors.white,
                      iconColor: Colors.black,
                    ),
                    _buildControlButton(
                      icon: Icons.filter,
                      onTap: _applyFilter,
                      backgroundColor: Colors.blue,
                    ),
                    _buildControlButton(
                      icon: Icons.filter_none,
                      onTap: _removeFilters,
                      backgroundColor: Colors.orange,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onTap,
    Color backgroundColor = Colors.white,
    Color iconColor = Colors.white,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor, size: 28),
      ),
    );
  }
}
