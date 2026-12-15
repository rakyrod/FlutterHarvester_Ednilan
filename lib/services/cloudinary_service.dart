import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../config.dart';

/// Uploads harvester photos to Cloudinary (unsigned upload preset).
/// Only the returned image link is saved in Firestore.
class CloudinaryService {
  static bool get isConfigured =>
      !AppConfig.cloudinaryCloudName.startsWith('YOUR_') &&
      !AppConfig.cloudinaryUploadPreset.startsWith('YOUR_');

  static Future<String> uploadImage(XFile file) async {
    if (!isConfigured) {
      throw StateError(
          'Cloudinary is not set up. Add your cloud name and upload preset in lib/config.dart.');
    }
    final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/${AppConfig.cloudinaryCloudName}/image/upload');

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = AppConfig.cloudinaryUploadPreset
      ..fields['folder'] = 'goharvest/harvesters'
      ..files.add(http.MultipartFile.fromBytes(
        'file',
        await file.readAsBytes(), // works on Android, iOS and web
        filename: file.name,
      ));

    final response = await http.Response.fromStream(await request.send());
    if (response.statusCode != 200) {
      throw StateError('Photo upload failed (${response.statusCode}). Please try again.');
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return body['secure_url'] as String;
  }
}
