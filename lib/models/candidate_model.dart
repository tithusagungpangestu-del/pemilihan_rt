import 'package:cloud_firestore/cloud_firestore.dart';

class CandidateModel {
  const CandidateModel({
    required this.id,
    required this.number,
    required this.name,
    required this.vision,
    required this.mission,
    this.photoUrl,
  });

  final String id;
  final int number;
  final String name;
  final String vision;
  final String mission;
  final String? photoUrl;

  factory CandidateModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return CandidateModel(
      id: doc.id,
      number: (data['number'] as num?)?.toInt() ?? 0,
      name: (data['name'] as String?) ?? '',
      vision: (data['vision'] as String?) ?? '',
      mission: (data['mission'] as String?) ?? '',
      photoUrl: data['photoUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'number': number,
      'name': name,
      'vision': vision,
      'mission': mission,
      if (photoUrl != null && photoUrl!.isNotEmpty) 'photoUrl': photoUrl,
    };
  }
}
