import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'models/leaf_result.dart';

class LeafAnalyzerService {
  static LeafAnalyzerService? _instance;

  Interpreter? _interpreter;
  late List<String> _labels;
  late double _threshold;
  late List<List<double>> _means;
  late List<List<double>> _covInv;
  late Map<String, dynamic> _remedies;
  late Map<String, dynamic> _remediesSw;
  late String _disclaimer;
  int _embeddingOutputIndex = -1;
  int _probsOutputIndex = -1;

  bool _initialized = false;

  LeafAnalyzerService._();

  static LeafAnalyzerService get instance {
    _instance ??= LeafAnalyzerService._();
    return _instance!;
  }

  bool get isInitialized => _initialized;

  Future<void> initialize() async {
    if (_initialized) return;

    _interpreter = await Interpreter.fromAsset('assets/cashewcare.tflite');
    _interpreter!.allocateTensors();

    final labelsStr = await rootBundle.loadString('assets/labels.txt');
    _labels = labelsStr.trim().split('\n').map((l) => l.trim()).toList();

    final paramsStr = await rootBundle.loadString('assets/ood_params.json');
    final params = jsonDecode(paramsStr) as Map<String, dynamic>;

    _threshold = (params['threshold'] as num).toDouble();
    _disclaimer = params['disclaimer'] as String;
    _remedies = params['remedies'] as Map<String, dynamic>;

    _means = (params['means'] as List)
        .map((row) => (row as List).map((v) => (v as num).toDouble()).toList())
        .toList();

    _covInv = (params['cov_inv'] as List)
        .map((row) => (row as List).map((v) => (v as num).toDouble()).toList())
        .toList();

    final swStr = await rootBundle.loadString('assets/remedies_sw.json');
    _remediesSw = jsonDecode(swStr) as Map<String, dynamic>;

    final outputTensors = _interpreter!.getOutputTensors();
    for (var i = 0; i < outputTensors.length; i++) {
      final shape = outputTensors[i].shape;
      final lastDim = shape.last;
      if (lastDim == 5) {
        _probsOutputIndex = i;
      } else if (lastDim == 128) {
        _embeddingOutputIndex = i;
      }
    }

    if (_embeddingOutputIndex == -1 || _probsOutputIndex == -1) {
      throw StateError(
        'cashewcare.tflite: could not find expected output tensors '
        '(need shapes [1,128] and [1,5]). Got: '
        '${outputTensors.map((t) => t.shape).toList()}',
      );
    }

    _initialized = true;
  }

  Future<LeafResult> analyzeImage(String imagePath) async {
    if (!_initialized) await initialize();

    final imageBytes = await File(imagePath).readAsBytes();
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      return LeafResult.rejectedResult(
        message: 'Could not decode image.',
        mahalanobisDistance: double.infinity,
      );
    }

    // Feature 5: image quality gate before inference
    final qualityIssue = _checkQuality(decoded);
    if (qualityIssue != null) {
      return LeafResult.qualityFailedResult(messageKey: qualityIssue);
    }

    final resized = img.copyResize(decoded,
        width: 224, height: 224, interpolation: img.Interpolation.linear);

    final input = Float32List(1 * 224 * 224 * 3);
    var idx = 0;
    for (var y = 0; y < 224; y++) {
      for (var x = 0; x < 224; x++) {
        final pixel = resized.getPixel(x, y);
        // RAW [0,255] RGB — no normalization
        input[idx++] = pixel.r.toDouble();
        input[idx++] = pixel.g.toDouble();
        input[idx++] = pixel.b.toDouble();
      }
    }

    final inputTensor = input.reshape([1, 224, 224, 3]);

    final outputEmbedding = [List<double>.filled(128, 0.0)];
    final outputProbs = [List<double>.filled(5, 0.0)];

    final outputs = <int, Object>{};
    outputs[_embeddingOutputIndex] = outputEmbedding;
    outputs[_probsOutputIndex] = outputProbs;

    _interpreter!.runForMultipleInputs([inputTensor], outputs);

    final probs = List<double>.from(outputProbs[0]);
    final emb = List<double>.from(outputEmbedding[0]);

    final minDist = _computeMinMahalanobis(emb);

    if (minDist > _threshold) {
      return LeafResult.rejectedResult(
        message:
            'Error: No valid cashew leaf detected. Please take a clear picture of a cashew leaf.',
        mahalanobisDistance: minDist,
      );
    }

    int argMax = 0;
    double maxProb = probs[0];
    for (var i = 1; i < probs.length; i++) {
      if (probs[i] > maxProb) {
        maxProb = probs[i];
        argMax = i;
      }
    }

    final disease = _labels[argMax];
    // Map label to remedy key (labels.txt has "leaf miner", remedies use "leaf_miner")
    final remedyKey = disease.replaceAll(' ', '_');
    final remedy = _remedies[remedyKey] as Map<String, dynamic>? ?? {};
    final remedySw = _remediesSw[remedyKey] as Map<String, dynamic>? ?? {};

    return LeafResult.detected(
      disease: disease,
      confidence: maxProb,
      lowConfidence: maxProb < 0.60,
      cause: remedy['cause'] as String? ?? 'Unknown',
      causeSw: remedySw['cause'] as String? ?? 'Haijulikani',
      pesticide: remedy['pesticide'] as String? ?? 'No data',
      pesticideSw: remedySw['pesticide'] as String? ?? 'Hakuna data',
      management: remedy['management'] as String? ?? 'No data',
      managementSw: remedySw['management'] as String? ?? 'Hakuna data',
      disclaimer: _disclaimer,
      mahalanobisDistance: minDist,
    );
  }

  // Feature 5: check brightness and sharpness on a 64×64 downsample.
  // Returns a localization key if a quality issue is found, null if OK.
  String? _checkQuality(img.Image image) {
    final small = img.copyResize(image,
        width: 64, height: 64, interpolation: img.Interpolation.nearest);

    double totalLuminance = 0;
    double totalGradient = 0;
    int count = 0;

    for (var y = 0; y < 63; y++) {
      for (var x = 0; x < 63; x++) {
        final p = small.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();

        totalLuminance += 0.299 * r + 0.587 * g + 0.114 * b;

        final pr = small.getPixel(x + 1, y);
        final pd = small.getPixel(x, y + 1);
        final dx =
            ((pr.r - r).abs() + (pr.g - g).abs() + (pr.b - b).abs()) / 3;
        final dy =
            ((pd.r - r).abs() + (pd.g - g).abs() + (pd.b - b).abs()) / 3;
        totalGradient += (dx + dy) / 2;
        count++;
      }
    }

    final avgLum = totalLuminance / (64 * 64);
    final avgGrad = count > 0 ? totalGradient / count : 0.0;

    if (avgLum < 40) return 'image_too_dark';
    if (avgLum > 235) return 'image_overexposed';
    if (avgGrad < 4) return 'image_too_blurry';
    return null;
  }

  double _computeMinMahalanobis(List<double> emb) {
    double minDist = double.infinity;

    for (var c = 0; c < _means.length; c++) {
      final diff = List<double>.generate(128, (i) => emb[i] - _means[c][i]);

      // covInv · diff
      final covDiff = List<double>.generate(128, (i) {
        double sum = 0;
        for (var j = 0; j < 128; j++) {
          sum += _covInv[i][j] * diff[j];
        }
        return sum;
      });

      // diff^T · (covInv · diff)
      double dist = 0;
      for (var i = 0; i < 128; i++) {
        dist += diff[i] * covDiff[i];
      }

      if (dist < minDist) {
        minDist = dist;
      }
    }

    return minDist;
  }

  void dispose() {
    if (_initialized) {
      _interpreter?.close();
    }
    _interpreter = null;
    _initialized = false;
    _instance = null;
  }
}
