import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PlayersPage extends StatelessWidget {
  final bool autoOpenAdd;
  const PlayersPage({super.key, this.autoOpenAdd = false});

  static const String bgUrl =
      "https://images.unsplash.com/photo-1521412644187-c49fa049e84d?auto=format&fit=crop&w=1600&q=60";

  Widget _footballBackground({required Widget child}) {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(image: NetworkImage(bgUrl), fit: BoxFit.cover),
      ),
      child: Container(color: Colors.black.withOpacity(0.55), child: child),
    );
  }

  Future<void> _showAddPlayer(BuildContext context) async {
    final name = TextEditingController();
    final pos = TextEditingController();
    final jersey = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return Padding(
          padding: EdgeInsets.only(
            left: 12,
            right: 12,
            bottom: MediaQuery.of(context).viewInsets.bottom + 12,
          ),
          child: Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Add Player", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: "Name", border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: pos,
                    decoration: const InputDecoration(labelText: "Position (FW/MF/DF/GK)", border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: jersey,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Jersey No", border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        final n = name.text.trim();
                        final p = pos.text.trim();
                        final j = int.tryParse(jersey.text.trim()) ?? 0;

                        if (n.isEmpty) return;

                        await FirebaseFirestore.instance.collection("players").add({
                          "name": n,
                          "position": p.isEmpty ? "NA" : p,
                          "jerseyNo": j,
                          "goals": 0,
                          "assists": 0,
                          "createdAt": FieldValue.serverTimestamp(),
                        });

                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text("Save"),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final playersRef = FirebaseFirestore.instance.collection("players").orderBy("createdAt", descending: true);

    // Auto-open add sheet if requested (from Home quick action)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (autoOpenAdd) _showAddPlayer(context);
    });

    return Scaffold(
      body: _footballBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    const Expanded(
                      child: Text(
                        "Players",
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _showAddPlayer(context),
                      icon: const Icon(Icons.add),
                      label: const Text("Add"),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: playersRef.snapshots(),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return const Center(child: Text("Error loading players", style: TextStyle(color: Colors.white)));
                    }
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final docs = snap.data!.docs;
                    if (docs.isEmpty) {
                      return const Center(child: Text("No players yet", style: TextStyle(color: Colors.white)));
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      itemCount: docs.length,
                      itemBuilder: (context, i) {
                        final doc = docs[i];
                        final d = doc.data() as Map<String, dynamic>;

                        final name = (d["name"] ?? "").toString();
                        final pos = (d["position"] ?? "NA").toString();
                        final jersey = (d["jerseyNo"] ?? 0).toString();
                        final goals = (d["goals"] ?? 0).toString();
                        final assists = (d["assists"] ?? 0).toString();

                        return Card(
                          color: Colors.white.withOpacity(0.9),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: ListTile(
                            leading: CircleAvatar(child: Text(jersey)),
                            title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text("$pos • Goals: $goals • Assists: $assists"),
                            trailing: IconButton(
                              tooltip: "Delete",
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => doc.reference.delete(),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
