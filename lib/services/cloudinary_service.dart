import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

/// Uploads images to Cloudinary via unsigned upload preset
class CloudinaryService {
  CloudinaryService._();
  static final CloudinaryService instance = CloudinaryService._();

  /// Upload a single [File] and return its secure URL
  Future<String> uploadImage(File file, {String folder = 'viewartapp'}) async {
    final uri = Uri.parse(AppConstants.cloudinaryBaseUrl);

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = AppConstants.cloudinaryUploadPreset
      ..fields['folder'] = folder
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();
    if (response.statusCode == 200) {
      final body = await response.stream.bytesToString();
      final json = jsonDecode(body) as Map<String, dynamic>;
      return json['secure_url'] as String;
    }
    final errBody = await response.stream.bytesToString();
    throw Exception(
        'Cloudinary upload failed [${response.statusCode}]: $errBody');
  }

  /// Upload a profile picture and return its URL
  Future<String> uploadProfilePhoto(File file, String userId) =>
      uploadImage(file, folder: 'viewart/profiles/$userId');

  /// Upload artwork images and return list of URLs
  Future<List<String>> uploadArtworkImages(
    List<File> files,
    String artistId,
  ) async {
    final futures = files
        .map((f) => uploadImage(f, folder: 'viewart/artworks/$artistId'));
    return Future.wait(futures);
  }

  /// Upload material images
  Future<List<String>> uploadMaterialImages(List<File> files) async {
    final futures =
        files.map((f) => uploadImage(f, folder: 'viewart/materials'));
    return Future.wait(futures);
  }

  /// Resize transformation helper — injects Cloudinary URL params
  static String resized(
    String url, {
    int w = 400,
    int h = 400,
    String crop = 'fill',
  }) =>
      url.replaceFirst(
          '/upload/', '/upload/w_$w,h_$h,c_$crop,q_auto,f_auto/');
}
