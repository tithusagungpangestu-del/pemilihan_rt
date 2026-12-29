import 'package:flutter/material.dart';

import '../models/candidate_model.dart';
import '../services/election_service.dart';

class ResultsPage extends StatefulWidget {
  const ResultsPage({
    super.key,
    required this.electionId,
    required this.electionTitle,
  });

  final String electionId;
  final String electionTitle;

  @override
  State<ResultsPage> createState() => _ResultsPageState();
}

class _ResultsPageState extends State<ResultsPage> {
  final _service = ElectionService();
  late Future<Map<String, int>> _countsFuture;

  @override
  void initState() {
    super.initState();
    _countsFuture = _service.fetchVoteCounts(widget.electionId);
  }

  void _reload() {
    setState(() {
      _countsFuture = _service.fetchVoteCounts(widget.electionId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Hasil — ${widget.electionTitle}'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, int>>(
        future: _countsFuture,
        builder: (context, countSnap) {
          if (countSnap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Hasil belum bisa dibuka.\n'
                  'Pastikan status pemilihan CLOSED atau "Tampilkan hasil live" aktif.\n\n'
                  'Detail: ${countSnap.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!countSnap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final counts = countSnap.data!;
          final totalVotes =
              counts.values.fold<int>(0, (sum, val) => sum + val);

          return StreamBuilder<List<CandidateModel>>(
            stream: _service.watchCandidates(widget.electionId),
            builder: (context, candSnap) {
              if (!candSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final candidates = candSnap.data!;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Total Suara Masuk: $totalVotes',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...candidates.map((c) {
                    final votes = counts[c.id] ?? 0;
                    final pct = totalVotes == 0 ? 0.0 : votes / totalVotes;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No. ${c.number} — ${c.name}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            LinearProgressIndicator(value: pct),
                            const SizedBox(height: 6),
                            Text(
                              '$votes suara (${(pct * 100).toStringAsFixed(1)}%)',
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
