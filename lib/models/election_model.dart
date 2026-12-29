import 'package:cloud_firestore/cloud_firestore.dart';

enum ElectionStatus {
  draft('DRAFT'),
  open('OPEN'),
  closed('CLOSED');

  const ElectionStatus(this.value);
  final String value;

  static ElectionStatus fromString(String? raw) {
    return ElectionStatus.values.firstWhere(
      (s) => s.value == raw,
      orElse: () => ElectionStatus.draft,
    );
  }
}

class ElectionModel {
  const ElectionModel({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.showLiveResult,
    required this.tokensTotal,
    required this.tokensUsed,
    required this.ballotsCount,
    this.createdAt,
    this.openedAt,
    this.closedAt,
  });

  final String id;
  final String title;
  final String description;
  final ElectionStatus status;
  final bool showLiveResult;
  final int tokensTotal;
  final int tokensUsed;
  final int ballotsCount;
  final DateTime? createdAt;
  final DateTime? openedAt;
  final DateTime? closedAt;

  bool get isBalanced => tokensUsed == ballotsCount;

  factory ElectionModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return ElectionModel(
      id: doc.id,
      title: (data['title'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      status: ElectionStatus.fromString(data['status'] as String?),
      showLiveResult: (data['showLiveResult'] as bool?) ?? false,
      tokensTotal: (data['tokensTotal'] as num?)?.toInt() ?? 0,
      tokensUsed: (data['tokensUsed'] as num?)?.toInt() ?? 0,
      ballotsCount: (data['ballotsCount'] as num?)?.toInt() ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      openedAt: (data['openedAt'] as Timestamp?)?.toDate(),
      closedAt: (data['closedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'status': status.value,
      'showLiveResult': showLiveResult,
      'tokensTotal': tokensTotal,
      'tokensUsed': tokensUsed,
      'ballotsCount': ballotsCount,
    };
  }
}
