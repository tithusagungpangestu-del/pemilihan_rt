import 'package:flutter/material.dart';

import '../models/candidate_model.dart';
import '../services/election_service.dart';

class BoothVotingPage extends StatefulWidget {
  const BoothVotingPage({
    super.key,
    required this.electionId,
    required this.electionTitle,
    required this.rawToken,
  });

  final String electionId;
  final String electionTitle;
  final String rawToken;

  @override
  State<BoothVotingPage> createState() => _BoothVotingPageState();
}

class _BoothVotingPageState extends State<BoothVotingPage> {
  final _service = ElectionService();
  bool _isSubmitting = false;
  bool _voteDone = false;

  Future<void> _confirmAndVote(CandidateModel candidate) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Pilihan'),
        content: Text(
          'Anda memilih:\n\n'
          'No. ${candidate.number} — ${candidate.name}\n\n'
          'Pilihan tidak dapat diubah setelah dikirim.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Kirim Suara'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    setState(() => _isSubmitting = true);

    try {
      await _service.castVote(
        electionId: widget.electionId,
        rawCode: widget.rawToken,
        candidateId: candidate.id,
      );
      if (!mounted) return;
      setState(() => _voteDone = true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim suara: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_voteDone) {
      return PopScope(
        canPop: false,
        child: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 84,
                    color: Colors.teal,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Terima Kasih!',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Suara Anda sudah tersimpan secara anonim.\n'
                    'Silakan serahkan HP kembali kepada panitia.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Kembali ke Panitia'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Bilik Suara — ${widget.electionTitle}'),
          automaticallyImplyLeading: false,
        ),
        body: _isSubmitting
            ? const Center(child: CircularProgressIndicator())
            : StreamBuilder<List<CandidateModel>>(
                stream: _service.watchCandidates(widget.electionId),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final candidates = snapshot.data!;
                  if (candidates.isEmpty) {
                    return const Center(child: Text('Belum ada kandidat.'));
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: candidates.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final c = candidates[index];
                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _confirmAndVote(c),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 26,
                                  child: Text(
                                    '${c.number}',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.name,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (c.vision.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text('Visi: ${c.vision}'),
                                      ],
                                      if (c.mission.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text('Misi: ${c.mission}'),
                                      ],
                                    ],
                                  ),
                                ),
                                const Icon(Icons.how_to_vote),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}
