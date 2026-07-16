import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class CloudinaryService {
  static CloudinaryService? _instance;
  late CloudinaryPublic _cloudinary;

  CloudinaryService._() {
    _cloudinary = CloudinaryPublic(
      dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '',
      dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ?? '',
      cache: false,
    );
  }

  static CloudinaryService get instance {
    _instance ??= CloudinaryService._();
    return _instance!;
  }

  Future<String> uploadImage(String localImagePath, {String folder = 'cashew_scans'}) async {
    final response = await _cloudinary.uploadFile(
      CloudinaryFile.fromFile(localImagePath, folder: folder),
    );
    return response.secureUrl;
  }
}
