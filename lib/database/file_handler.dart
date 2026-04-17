import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class FileHandler {
  // Save a media file to app documents directory
  static Future<String> saveMediaToFile(Uint8List bytes, String mediaType) async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final String uuid = const Uuid().v4();
    final String filename = '$timestamp-$uuid';
    
    // Determine file extension based on media type
    String extension = '.jpg';
    if (mediaType == 'video') {
      extension = '.mp4';
    } else if (mediaType == 'audio') {
      extension = '.mp3';
    }
    
    final String filePath = '${directory.path}/chat_media/$filename$extension';
    
    // Create directory if it doesn't exist
    final Directory mediaDir = Directory('${directory.path}/chat_media');
    if (!await mediaDir.exists()) {
      await mediaDir.create(recursive: true);
    }
    
    // Write bytes to file
    final File file = File(filePath);
    await file.writeAsBytes(bytes);
    
    return filePath;
  }
  
  // Get a widget for displaying the media based on the media type and path
  static Widget? getMediaWidget(String? mediaPath, String? mediaType) {
    if (mediaPath == null || mediaType == null) return null;
    
    final File file = File(mediaPath);
    if (!file.existsSync()) return null;
    
    if (mediaType == 'image') {
      return Image.file(
        file,
        width: 200,
        height: 200,
        fit: BoxFit.cover,
      );
    } else if (mediaType == 'video') {
      return const Icon(Icons.videocam, size: 50);
    } else if (mediaType == 'audio') {
      return const Icon(Icons.audiotrack, size: 50);
    }
    
    return null;
  }
}