import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../backend/cloudinary_service.dart';
import '../../leaf_ai/models/leaf_result.dart';

class FeedbackService {
  FeedbackService._();
  static final instance = FeedbackService._();

  final _firestore = FirebaseFirestore.instance;

  Future<void> submitPositive({
    required String uid,
    required LeafResult result,
  }) async {
    await _firestore.collection('feedback').add({
      'uid': uid,
      'disease': result.disease,
      'confidence': result.confidence,
      'isCorrect': true,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<void> submitNegative({
    required String uid,
    required LeafResult result,
    required String reason,
    String? imageLocalPath,
  }) async {
    String? imageUrl;
    if (imageLocalPath != null && imageLocalPath.isNotEmpty) {
      try {
        imageUrl = await CloudinaryService.instance
            .uploadImage(imageLocalPath, folder: 'cashewcare_feedback');
      } catch (_) {
        // Image upload failure must not block feedback submission.
      }
    }

    await _firestore.collection('feedback').add({
      'uid': uid,
      'disease': result.disease,
      'confidence': result.confidence,
      'isCorrect': false,
      'reason': reason,
      'imageUrl': imageUrl,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}
