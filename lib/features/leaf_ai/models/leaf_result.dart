class LeafResult {
  final bool rejected;
  final bool qualityFailed;
  final String? qualityMessageKey;
  final String? disease;
  final double? confidence;
  final bool lowConfidence;
  final String? cause;
  final String? causeSw;
  final String? pesticide;
  final String? pesticideSw;
  final String? management;
  final String? managementSw;
  final String? disclaimer;
  final String? rejectionMessage;
  final double? mahalanobisDistance;

  const LeafResult._({
    required this.rejected,
    this.qualityFailed = false,
    this.qualityMessageKey,
    this.disease,
    this.confidence,
    this.lowConfidence = false,
    this.cause,
    this.causeSw,
    this.pesticide,
    this.pesticideSw,
    this.management,
    this.managementSw,
    this.disclaimer,
    this.rejectionMessage,
    this.mahalanobisDistance,
  });

  factory LeafResult.detected({
    required String disease,
    required double confidence,
    required bool lowConfidence,
    required String cause,
    required String causeSw,
    required String pesticide,
    required String pesticideSw,
    required String management,
    required String managementSw,
    required String disclaimer,
    required double mahalanobisDistance,
  }) {
    return LeafResult._(
      rejected: false,
      disease: disease,
      confidence: confidence,
      lowConfidence: lowConfidence,
      cause: cause,
      causeSw: causeSw,
      pesticide: pesticide,
      pesticideSw: pesticideSw,
      management: management,
      managementSw: managementSw,
      disclaimer: disclaimer,
      mahalanobisDistance: mahalanobisDistance,
    );
  }

  factory LeafResult.rejectedResult({
    required String message,
    required double mahalanobisDistance,
  }) {
    return LeafResult._(
      rejected: true,
      rejectionMessage: message,
      mahalanobisDistance: mahalanobisDistance,
    );
  }

  factory LeafResult.qualityFailedResult({
    required String messageKey,
  }) {
    return LeafResult._(
      rejected: true,
      qualityFailed: true,
      qualityMessageKey: messageKey,
      mahalanobisDistance: 0,
    );
  }

  @override
  String toString() {
    if (rejected) {
      return 'LeafResult(REJECTED qualityFailed=$qualityFailed: ${qualityMessageKey ?? rejectionMessage}, '
          'minDist=$mahalanobisDistance)';
    }
    return 'LeafResult(disease=$disease, confidence=${(confidence! * 100).toStringAsFixed(1)}%, '
        'lowConfidence=$lowConfidence, minDist=$mahalanobisDistance)';
  }
}
