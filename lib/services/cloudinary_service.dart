import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class CloudinaryUploadResult {
  final String secureUrl;
  final String publicId;
  final String assetId;
  final int? version;

  CloudinaryUploadResult({
    required this.secureUrl,
    required this.publicId,
    required this.assetId,
    this.version,
  });

  factory CloudinaryUploadResult.fromJson(Map<String, dynamic> json) {
    return CloudinaryUploadResult(
      secureUrl: (json['secure_url'] ?? '') as String,
      publicId: (json['public_id'] ?? '') as String,
      assetId: (json['asset_id'] ?? '') as String,
      version: json['version'] is int
          ? json['version'] as int
          : int.tryParse('${json['version'] ?? ''}'),
    );
  }
}

class CloudinaryService {
  static const String cloudName = 'dnwnqvxvv';
  static const String uploadPreset = 'aduu_preset';

  static Uri get _uploadUri =>
      Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');

  static Future<CloudinaryUploadResult> uploadHorseImage({
    required File file,
    required String uid,
    required String horseId,
  }) async {
    final request = http.MultipartRequest('POST', _uploadUri)
      ..fields['upload_preset'] = uploadPreset
      ..fields['folder'] = 'horses/$uid'
      ..fields['public_id'] = horseId
      ..fields['resource_type'] = 'image'
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();

    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception('Cloudinary upload failed (${streamed.statusCode}): $body');
    }

    final data = jsonDecode(body) as Map<String, dynamic>;
    return CloudinaryUploadResult.fromJson(data);
  }
}