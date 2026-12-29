import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_paths.dart';
import '../core/utils/token_helper.dart';
import '../models/candidate_model.dart';
import '../models/election_model.dart';

class ElectionService {
  ElectionService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<ElectionModel>> watchElections() {
    return _firestore
        .collection(FirestorePaths.elections)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(ElectionModel.fromFirestore).toList(),
        );
  }

  /// Pantau semua pemilihan (RT 01, RT 02, RT 03, dst.) secara real-time.
  Stream<List<ElectionModel>> watchAllElections() {
    return _firestore
        .collection(FirestorePaths.elections)
        .orderBy('title')
        .snapshots()
        .map(
          (snap) => snap.docs.map(ElectionModel.fromFirestore).toList(),
        );
  }

  Stream<ElectionModel?> watchElection(String electionId) {
    return _firestore
        .collection(FirestorePaths.elections)
        .doc(electionId)
        .snapshots()
        .map(
          (doc) => doc.exists ? ElectionModel.fromFirestore(doc) : null,
        );
  }

  Future<String> createElection({
    required String title,
    required String description,
  }) async {
    final docRef = _firestore.collection(FirestorePaths.elections).doc();
    await docRef.set({
      'title': title.trim(),
      'description': description.trim(),
      'status': ElectionStatus.draft.value,
      'showLiveResult': false,
      'tokensTotal': 0,
      'tokensUsed': 0,
      'ballotsCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  Future<void> updateStatus({
    required String electionId,
    required ElectionStatus nextStatus,
  }) async {
    final data = <String, dynamic>{
      'status': nextStatus.value,
      if (nextStatus == ElectionStatus.open)
        'openedAt': FieldValue.serverTimestamp(),
      if (nextStatus == ElectionStatus.closed)
        'closedAt': FieldValue.serverTimestamp(),
    };
    await _firestore
        .collection(FirestorePaths.elections)
        .doc(electionId)
        .update(data);
  }

  Future<void> toggleShowLiveResult({
    required String electionId,
    required bool show,
  }) async {
    await _firestore
        .collection(FirestorePaths.elections)
        .doc(electionId)
        .update({'showLiveResult': show});
  }

  Future<void> deleteDraftElection(String electionId) async {
    await _firestore
        .collection(FirestorePaths.elections)
        .doc(electionId)
        .delete();
  }

  Stream<List<CandidateModel>> watchCandidates(String electionId) {
    return _firestore
        .collection(FirestorePaths.candidatesCol(electionId))
        .orderBy('number')
        .snapshots()
        .map(
          (snap) => snap.docs.map(CandidateModel.fromFirestore).toList(),
        );
  }

  Future<void> addCandidate({
    required String electionId,
    required int number,
    required String name,
    required String vision,
    required String mission,
  }) async {
    await _firestore.collection(FirestorePaths.candidatesCol(electionId)).add({
      'number': number,
      'name': name.trim(),
      'vision': vision.trim(),
      'mission': mission.trim(),
    });
  }

  Future<void> deleteCandidate({
    required String electionId,
    required String candidateId,
  }) async {
    await _firestore
        .collection(FirestorePaths.candidatesCol(electionId))
        .doc(candidateId)
        .delete();
  }

  /// Generate [count] token unik, simpan SHA-256 hash ke Firestore
  /// (50 token per WriteBatch), lalu kembalikan daftar kode asli untuk dicetak/dibagikan.
  Future<List<String>> generateTokens({
    required String electionId,
    required int count,
  }) async {
    final electionRef =
        _firestore.collection(FirestorePaths.elections).doc(electionId);
    final tokensCol = _firestore.collection(FirestorePaths.tokensCol(electionId));

    final generatedCodes = <String>[];
    final seenHashes = <String>{};

    while (generatedCodes.length < count) {
      final raw = TokenHelper.generateCode();
      final hash = TokenHelper.hashToken(electionId: electionId, rawCode: raw);
      if (seenHashes.add(hash)) {
        generatedCodes.add(TokenHelper.formatForPrint(raw));
      }
    }

    const batchSize = 50;
    for (var i = 0; i < generatedCodes.length; i += batchSize) {
      final chunk = generatedCodes.sublist(
        i,
        i + batchSize > generatedCodes.length
            ? generatedCodes.length
            : i + batchSize,
      );

      final batch = _firestore.batch();
      for (final formattedCode in chunk) {
        final hash = TokenHelper.hashToken(
          electionId: electionId,
          rawCode: formattedCode,
        );
        batch.set(tokensCol.doc(hash), {'used': false});
      }
      batch.update(electionRef, {
        'tokensTotal': FieldValue.increment(chunk.length),
      });
      await batch.commit();
    }

    return generatedCodes;
  }

  /// Verifikasi apakah token valid, ada, dan belum pernah dipakai.
  Future<bool> isTokenAvailable({
    required String electionId,
    required String rawCode,
  }) async {
    final hash = TokenHelper.hashToken(electionId: electionId, rawCode: rawCode);
    final doc = await _firestore
        .collection(FirestorePaths.tokensCol(electionId))
        .doc(hash)
        .get();
    if (!doc.exists) return false;
    return doc.data()?['used'] == false;
  }

  /// Pencoblosan atomik (mode token): tandai token terpakai, tambah 1 surat suara anonim,
  /// dan naikkan counter tokensUsed & ballotsCount secara bersamaan.
  Future<void> castVote({
    required String electionId,
    required String rawCode,
    required String candidateId,
  }) async {
    final hash = TokenHelper.hashToken(electionId: electionId, rawCode: rawCode);
    final electionRef =
        _firestore.collection(FirestorePaths.elections).doc(electionId);
    final tokenRef =
        _firestore.collection(FirestorePaths.tokensCol(electionId)).doc(hash);
    final ballotRef =
        _firestore.collection(FirestorePaths.ballotsCol(electionId)).doc();

    final batch = _firestore.batch();
    batch.update(tokenRef, {
      'used': true,
      'usedAt': FieldValue.serverTimestamp(),
    });
    batch.set(ballotRef, {
      'candidateId': candidateId,
      'castAt': FieldValue.serverTimestamp(),
    });
    batch.update(electionRef, {
      'tokensUsed': FieldValue.increment(1),
      'ballotsCount': FieldValue.increment(1),
    });
    await batch.commit();
  }

  /// Hitung perolehan suara per candidateId (sekali ambil).
  Future<Map<String, int>> fetchVoteCounts(String electionId) async {
    final snap = await _firestore
        .collection(FirestorePaths.ballotsCol(electionId))
        .get();
    final counts = <String, int>{};
    for (final doc in snap.docs) {
      final candidateId = doc.data()['candidateId'] as String?;
      if (candidateId != null) {
        counts[candidateId] = (counts[candidateId] ?? 0) + 1;
      }
    }
    return counts;
  }

  /// Pantau perolehan suara per candidateId secara real-time.
  Stream<Map<String, int>> watchVoteCounts(String electionId) {
    return _firestore
        .collection(FirestorePaths.ballotsCol(electionId))
        .snapshots()
        .map((snap) {
      final counts = <String, int>{};
      for (final doc in snap.docs) {
        final candidateId = doc.data()['candidateId'] as String?;
        if (candidateId != null) {
          counts[candidateId] = (counts[candidateId] ?? 0) + 1;
        }
      }
      return counts;
    });
  }

  String _normalizeName(String name) {
    return name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Cek apakah nama sudah pernah memilih di RT ini.
  Future<bool> hasNameVoted({
    required String electionId,
    required String voterName,
  }) async {
    final normalized = _normalizeName(voterName);
    final doc = await _firestore
        .collection(FirestorePaths.elections)
        .doc(electionId)
        .collection('voters')
        .doc(normalized)
        .get();
    return doc.exists;
  }

  /// Simpan suara anonim + catat nama di koleksi voters secara atomik.
  Future<void> castVoteByName({
    required String electionId,
    required String voterName,
    required String candidateId,
  }) async {
    final normalized = _normalizeName(voterName);
    final electionRef =
        _firestore.collection(FirestorePaths.elections).doc(electionId);
    final voterRef = electionRef.collection('voters').doc(normalized);
    final ballotRef =
        _firestore.collection(FirestorePaths.ballotsCol(electionId)).doc();

    final batch = _firestore.batch();
    batch.set(voterRef, {
      'name': voterName.trim(),
      'votedAt': FieldValue.serverTimestamp(),
    });
    batch.set(ballotRef, {
      'candidateId': candidateId,
      'castAt': FieldValue.serverTimestamp(),
    });
    batch.update(electionRef, {
      'ballotsCount': FieldValue.increment(1),
    });
    await batch.commit();
  }
}
