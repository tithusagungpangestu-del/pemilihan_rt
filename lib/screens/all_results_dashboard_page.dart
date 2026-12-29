import 'package:flutter/material.dart';

import '../models/candidate_model.dart';
import '../models/election_model.dart';
import '../services/election_service.dart';

class AllResultsDashboardPage extends StatefulWidget {
  const AllResultsDashboardPage({super.key});

  @override
  State<AllResultsDashboardPage> createState() =>
      _AllResultsDashboardPageState();
}

class _AllResultsDashboardPageState extends State<AllResultsDashboardPage> {
  final _service = ElectionService();
  late final Stream<List<ElectionModel>> _electionsStream;

  @override
  void initState() {
    super.initState();
    _electionsStream = _service.watchAllElections();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Hasil RT 01 – RT 03'),
      ),
      body: StreamBuilder<List<ElectionModel>>(
        stream: _electionsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Gagal memuat data: ${snapshot.error}'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final elections = snapshot.data!;
          if (elections.isEmpty) {
            return const Center(
              child: Text('Belum ada data pemilihan RT.'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: elections.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              return _ElectionResultCard(
                election: elections[index],
                service: _service,
              );
            },
          );
        },
      ),
    );
  }
}

class _ElectionResultCard extends StatefulWidget {
  const _ElectionResultCard({
    required this.election,
    required this.service,
  });

  final ElectionModel election;
  final ElectionService service;

  @override
  State<_ElectionResultCard> createState() => _ElectionResultCardState();
}

class _ElectionResultCardState extends State<_ElectionResultCard> {
  late final Stream<List<CandidateModel>> _candidatesStream;
  late final Stream<Map<String, int>> _countsStream;

  @override
  void initState() {
    super.initState();
    _candidatesStream = widget.service.watchCandidates(widget.election.id);
    _countsStream = widget.service.watchVoteCounts(widget.election.id);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.election;
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    e.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Chip(
                  label: Text(
                    e.status.value,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            StreamBuilder<Map<String, int>>(
              stream: _countsStream,
              builder: (context, countSnap) {
                if (countSnap.hasError) {
                  return Text(
                    'Hasil belum bisa ditampilkan (${e.status.value}).',
                    style: const TextStyle(color: Colors.grey),
                  );
                }
                final counts = countSnap.data ?? <String, int>{};
                final totalVotes =
                    counts.values.fold<int>(0, (sum, v) => sum + v);

                return StreamBuilder<List<CandidateModel>>(
                  stream: _candidatesStream,
                  builder: (context, candSnap) {
                    if (!candSnap.hasData) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final candidates = [...candSnap.data!];
                    if (candidates.isEmpty) {
                      return const Text('Belum ada kandidat terdaftar.');
                    }

                    candidates.sort((a, b) {
                      final va = counts[a.id] ?? 0;
                      final vb = counts[b.id] ?? 0;
                      return vb.compareTo(va);
                    });

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Suara Masuk: $totalVotes',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.teal,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...candidates.map((c) {
                          final votes = counts[c.id] ?? 0;
                          final pct =
                              totalVotes == 0 ? 0.0 : votes / totalVotes;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'No. ${c.number} — ${c.name}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '$votes suara (${(pct * 100).toStringAsFixed(1)}%)',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: pct,
                                    minHeight: 10,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
