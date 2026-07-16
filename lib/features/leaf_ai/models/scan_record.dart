import 'package:hive/hive.dart';

class ScanRecord extends HiveObject {
  String id;
  String uid;
  String localImagePath;
  String? imageUrl;
  String? disease;
  double? confidence;
  bool rejected;
  String? cause;
  String? pesticide;
  String? management;
  String? disclaimer;
  bool synced;
  bool localOnly;
  DateTime createdAt;

  ScanRecord({
    required this.id,
    required this.uid,
    required this.localImagePath,
    this.imageUrl,
    this.disease,
    this.confidence,
    this.rejected = false,
    this.cause,
    this.pesticide,
    this.management,
    this.disclaimer,
    this.synced = false,
    this.localOnly = true,
    required this.createdAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'disease': disease,
      'confidence': confidence,
      'rejected': rejected,
      'imageUrl': imageUrl ?? '',
      'localOnly': false,
      'synced': true,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class ScanRecordAdapter extends TypeAdapter<ScanRecord> {
  @override
  final int typeId = 0;

  @override
  ScanRecord read(BinaryReader reader) {
    final map = reader.readMap().cast<String, dynamic>();
    return ScanRecord(
      id: map['id'] as String,
      uid: map['uid'] as String,
      localImagePath: map['localImagePath'] as String,
      imageUrl: map['imageUrl'] as String?,
      disease: map['disease'] as String?,
      confidence: map['confidence'] as double?,
      rejected: map['rejected'] as bool? ?? false,
      cause: map['cause'] as String?,
      pesticide: map['pesticide'] as String?,
      management: map['management'] as String?,
      disclaimer: map['disclaimer'] as String?,
      synced: map['synced'] as bool? ?? false,
      localOnly: map['localOnly'] as bool? ?? true,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  @override
  void write(BinaryWriter writer, ScanRecord obj) {
    writer.writeMap({
      'id': obj.id,
      'uid': obj.uid,
      'localImagePath': obj.localImagePath,
      'imageUrl': obj.imageUrl,
      'disease': obj.disease,
      'confidence': obj.confidence,
      'rejected': obj.rejected,
      'cause': obj.cause,
      'pesticide': obj.pesticide,
      'management': obj.management,
      'disclaimer': obj.disclaimer,
      'synced': obj.synced,
      'localOnly': obj.localOnly,
      'createdAt': obj.createdAt.toIso8601String(),
    });
  }
}
