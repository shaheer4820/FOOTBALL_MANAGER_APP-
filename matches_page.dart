import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MatchesPage extends StatelessWidget {
  const MatchesPage({super.key});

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

  Future<void> _showAddMatch(BuildContext context) async {
    final opp = TextEditingController();
    final venue = TextEditingController();
    DateTime? selected;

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
              child: StatefulBuilder(
                builder: (context, setModalState) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("Add Match", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      TextField(
                        controller: opp,
                        decoration: const InputDecoration(labelText: "Opponent", border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: venue,
                        decoration: const InputDecoration(labelText: "Venue", border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              selected == null ? "Pick match date/time" : selected.toString(),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              final now = DateTime.now();
                              final date = await showDatePicker(
                                context: context,
                                firstDate: now.subtract(const Duration(days: 365)),
                                lastDate: now.add(const Duration(days: 365 * 3)),
                                initialDate: now,
                              );
                              if (date == null) return;

                              final time = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay.fromDateTime(now),
                              );
                              if (time == null) return;

                              final dt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                              setModalState(() => selected = dt);
                            },
                            child: const Text("Pick"),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            final o = opp.text.trim();
                            final v = venue.text.trim();
                            if (o.isEmpty || selected == null) return;

                            await FirebaseFirestore.instance.collection("matches").add({
                              "opponent": o,
                              "venue": v.isEmpty ? "NA" : v,
                              "matchDate": Timestamp.fromDate(selected!),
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
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final matchesRef = FirebaseFirestore.instance
        .collection("matches")
        .orderBy("matchDate", descending: false);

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
                        "Matches",
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _showAddMatch(context),
                      icon: const Icon(Icons.add),
                      label: const Text("Add"),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: matchesRef.snapshots(),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return const Center(child: Text("Error loading matches", style: TextStyle(color: Colors.white)));
                    }
                    if (!snap.hasData) return const Center(child: CircularProgressIndicator());

                    final docs = snap.data!.docs;
                    if (docs.isEmpty) {
                      return const Center(child: Text("No matches yet", style: TextStyle(color: Colors.white)));
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      itemCount: docs.length,
                      itemBuilder: (context, i) {
                        final doc = docs[i];
                        final d = doc.data() as Map<String, dynamic>;
                        final opp = (d["opponent"] ?? "").toString();
                        final venue = (d["venue"] ?? "NA").toString();
                        final dt = (d["matchDate"] as Timestamp?)?.toDate();

                        return Card(
                          color: Colors.white.withOpacity(0.9),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: ListTile(
                            title: Text(opp, style: const TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text("${dt ?? ""}\n$venue"),
                            isThreeLine: true,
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
