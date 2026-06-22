import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:developer' as developer;

/// Helper class to manually extract filter assets and provide paths to the Nosmai SDK.
/// This workaround is needed because nosmai_camera_sdk uses the deprecated AssetManifest.json.
class NosmaiFilterHelper {
  static final List<String> _filterNames = [
    'color_invert',
    'face_filter',
    'prism_filter',
  ];

  /// Extract all filter assets from Flutter assets to the app directory.
  /// Returns a list of filter paths that can be used with the Nosmai SDK.
  static Future<List<String>> extractAndGetFilterPaths() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final filterDir = Directory('${appDir.path}/nosmai_filters');

      if (!await filterDir.exists()) {
        await filterDir.create(recursive: true);
      }

      final extractedPaths = <String>[];

      for (final filterName in _filterNames) {
        developer.log('[NosmaiFilterHelper] Extracting filter: $filterName');

        final targetFilterDir = Directory('${filterDir.path}/$filterName');
        if (!await targetFilterDir.exists()) {
          await targetFilterDir.create(recursive: true);
        }

        final files = [
          '$filterName.nosmai',
          '${filterName}_manifest.json',
          '${filterName}_preview.png',
        ];

        for (final fileName in files) {
          final assetPath = 'assets/nosmai_filters/$filterName/$fileName';
          final targetPath = '${targetFilterDir.path}/$fileName';

          try {
            final byteData = await rootBundle.load(assetPath);
            final bytes = byteData.buffer.asUint8List();
            final file = File(targetPath);
            await file.writeAsBytes(bytes);
            developer.log('[NosmaiFilterHelper]   ok Extracted: $fileName');
          } catch (e) {
            developer.log('[NosmaiFilterHelper]   x Failed to extract $fileName: $e');
          }
        }

        final nosmaiFilePath = '${targetFilterDir.path}/$filterName.nosmai';
        if (await File(nosmaiFilePath).exists()) {
          extractedPaths.add(nosmaiFilePath);
          developer.log('[NosmaiFilterHelper] ok Filter ready: $filterName');
        }
      }

      developer.log(
        '[NosmaiFilterHelper] Extraction complete: ${extractedPaths.length} filters ready',
      );
      return extractedPaths;
    } catch (e, stack) {
      developer.log('[NosmaiFilterHelper] Error extracting filters', error: e, stackTrace: stack);
      return [];
    }
  }
}
