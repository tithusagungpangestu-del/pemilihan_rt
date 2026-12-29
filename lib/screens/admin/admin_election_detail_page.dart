import 'package:flutter/material.dart';

import '../../models/candidate_model.dart';
import '../../models/election_model.dart';
import '../../services/election_service.dart';
import '../results_page.dart';

class AdminElectionDetailPage extends StatefulWidget {
  const AdminElectionDetailPage({super.key, required this.electionId});

  final String electionId;

  @override
  State<AdminElectionDetailPage> createState() =>
      _AdminElectionDetailPageState();
}

class _AdminElectionDetailPageState extends State<AdminElectionDetailPage> {
  final _service = ElectionService();
  late final Stream<ElectionModel?> _electionStream;
  late final Stream<List<CandidateModel>> _candidatesStream;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _electionStream = _service.watchElection(widget.electionId);
    _candidatesStream = _service.watchCandidates(widget.electionId);
  }

  Future<void> _showAddCandidateDialog(int nextNumber) async {
    final numController = TextEditingController(text: '$nextNumber');
    final nameController = TextEditingController();
    final visionController = TextEditingController();
    final missionController = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Kandidat'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: numController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nomor Urut'),
              ),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nama Kandidat'),
              ),
              TextField(
                controller: visionController,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Visi'),
              ),
              TextField(
                controller: missionController,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Misi'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (ok == true && nameController.text.trim().isNotEmpty) {
      try {
        await _service.addCandidate(
          electionId: widget.electionId,
          number: int.tryParse(numController.text.trim()) ?? nextNumber,
          name: nameController.text,
          vision: visionController.text,
          mission: missionController.text,
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menambah kandidat: $e')),
        );
      }
    }

    numController.dispose();
    nameController.dispose();
    visionController.dispose();
    missionController.dispose();
  }

  Future<void> _changeStatus(ElectionStatus nextStatus) async {
    setState(() => _isBusy = true);
    try {
      await _service.updateStatus(
        electionId: widget.electionId,
        nextStatus: nextStatus,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal ubah status: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ElectionModel?>(
      stream: _electionStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Pemilihan')),
            body: Center(child: Text('Error: ${snapshot.error}')),
          );
        }
        final election = snapshot.data;
        if (election == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Pemilihan')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final isDraft = election.status == ElectionStatus.draft;
        final isOpen = election.status == ElectionStatus.open;

        return Scaffold(
          appBar: AppBar(
            title: Text(election.title),
            actions: [
              if (isDraft)
                IconButton(
                  tooltip: 'Hapus Draft',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _isBusy
                      ? null
                      : () async {
                          await _service.deleteDraftElection(election.id);
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                        },
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Status: ${election.status.value}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (election.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(election.description),
                      ],
                      const SizedBox(height: 8),
                      Text('Surat suara masuk: ${election.ballotsCount}'),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Tampilkan hasil live'),
                        value: election.showLiveResult,
                        onChanged: _isBusy
                            ? null
                            : (val) => _service.toggleShowLiveResult(
                                  electionId: election.id,
                                  show: val,
                                ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (isDraft)
                            FilledButton(
                              onPressed: _isBusy
                                  ? null
                                  : () => _changeStatus(ElectionStatus.open),
                              child: const Text('Buka Pemilihan (OPEN)'),
                            ),
                          if (isOpen)
                            FilledButton(
                              onPressed: _isBusy
                                  ? null
                                  : () => _changeStatus(ElectionStatus.closed),
                              child: const Text('Tutup Pemilihan (CLOSED)'),
                            ),
                          if (election.status == ElectionStatus.closed ||
                              election.showLiveResult)
                            OutlinedButton.icon(
                              onPressed: _isBusy
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => ResultsPage(
                                            electionId: election.id,
                                            electionTitle: election.title,
                                          ),
                                        ),
                                      );
                                    },
                              icon: const Icon(Icons.bar_chart),
                              label: const Text('Lihat Hasil'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              StreamBuilder<List<CandidateModel>>(
                stream: _candidatesStream,
                builder: (context, candSnap) {
                  final candidates = candSnap.data ?? <CandidateModel>[];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Daftar Kandidat',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (isDraft)
                            TextButton.icon(
                              onPressed: () => _showAddCandidateDialog(
                                candidates.length + 1,
                              ),
                              icon: const Icon(Icons.add),
                              label: const Text('Tambah'),
                            ),
                        ],
                      ),
                      if (candidates.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('Belum ada kandidat.'),
                        )
                      else
                        ...candidates.map(
                          (c) => Card(
                            child: ListTile(
                              leading: CircleAvatar(child: Text('${c.number}')),
                              title: Text(c.name),
                              subtitle: Text(
                                c.vision.isEmpty ? '-' : c.vision,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: isDraft
                                  ? IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () => _service.deleteCandidate(
                                        electionId: election.id,
                                        candidateId: c.id,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
