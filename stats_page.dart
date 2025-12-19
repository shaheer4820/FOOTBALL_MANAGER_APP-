import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_tts/flutter_tts.dart';

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  static const String bgUrl =
      "https://images.unsplash.com/photo-1521412644187-c49fa049e84d?auto=format&fit=crop&w=1600&q=60";

  final FlutterTts _tts = FlutterTts();
  bool _ttsReady = false;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    // Simple defaults
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    setState(() => _ttsReady = true);
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Widget _footballBackground({required Widget child}) {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(image: NetworkImage(bgUrl), fit: BoxFit.cover),
      ),
      child: Container(color: Colors.black.withOpacity(0.55), child: child),
    );
  }

  Future<void> _inc(DocumentReference ref, String field) async {
    await ref.update({field: FieldValue.increment(1)});
  }

  Future<void> _speak(String text) async {
    if (!_ttsReady) return;
    await _tts.stop(); // stop previous speech
    await _tts.speak(text);
  }

  // "AI-like" summary based on your Firestore stats (no billing, no internet)
  String _makeSummary(List<Map<String, dynamic>> players) {
    if (players.isEmpty) return "No players yet. Please add players first.";

    players.sort((a, b) {
      final ga = (a["goals"] ?? 0) as int;
      final gb = (b["goals"] ?? 0) as int;
      return gb.compareTo(ga);
    });

    final top = players.first;
    final name = (top["name"] ?? "Someone").toString();
    final goals = (top["goals"] ?? 0) as int;
    final assists = (top["assists"] ?? 0) as int;

    return "Match summary: $name is the top performer with $goals goals and $assists assists. "
        "Keep the momentum and focus on passing and finishing in the next game.";
  }

  // "AI-like" coach tips (rules)
  String _makeCoachTips(List<Map<String, dynamic>> players) {
    if (players.isEmpty) return "Coach tips: Add players first.";

    int totalGoals = 0;
    int totalAssists = 0;
    int forwards = 0;
    int defenders = 0;
    int midfielders = 0;
    int keepers = 0;

    for (final p in players) {
      totalGoals += (p["goals"] ?? 0) as int;
      totalAssists += (p["assists"] ?? 0) as int;

      final pos = (p["position"] ?? "NA").toString().toUpperCase().trim();
      if (pos == "FW") forwards++;
      if (pos == "DF") defenders++;
      if (pos == "MF") midfielders++;
      if (pos == "GK") keepers++;
    }

    if (totalGoals == 0) {
      return "Coach tips: No goals yet. Practice shooting, and play one forward up front. "
          "Try quick passes and shoot more from inside the box.";
    }

    if (totalAssists == 0 && totalGoals > 0) {
      return "Coach tips: You are scoring but assists are zero. Work on teamwork: passing, crossing, and through balls.";
    }

    if (keepers == 0) {
      return "Coach tips: Add one goalkeeper in your team list. A proper goalie helps organize defense.";
    }

    if (defenders < 2) {
      return "Coach tips: You have too few defenders. Add at least two defenders to reduce chances conceded.";
    }

    if (midfielders == 0) {
      return "Coach tips: Add midfielders to control the match. Midfielders help create assists and keep possession.";
    }

    return "Coach tips: Good balance. Keep pressing, communicate in defense, and rotate players to avoid fatigue.";
  }

  @override
  Widget build(BuildContext context) {
    final playersRef = FirebaseFirestore.instance
        .collection("players")
        .orderBy("goals", descending: true);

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
                        "Stats / Leaderboard",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: playersRef.snapshots(),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return const Center(
                        child: Text(
                          "Error loading stats",
                          style: TextStyle(color: Colors.white),
                        ),
                      );
                    }
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snap.data!.docs;
                    if (docs.isEmpty) {
                      return const Center(
                        child: Text(
                          "Add players to see stats",
                          style: TextStyle(color: Colors.white),
                        ),
                      );
                    }

                    // Convert docs -> simple list for “AI-like” logic
                    final players = docs.map((doc) {
                      final d = doc.data() as Map<String, dynamic>;
                      return {
                        "name": (d["name"] ?? "").toString(),
                        "position": (d["position"] ?? "NA").toString(),
                        "goals": (d["goals"] ?? 0) as int,
                        "assists": (d["assists"] ?? 0) as int,
                      };
                    }).toList();

                    return Column(
                      children: [
                        // Voice AI-like buttons
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    final text = _makeSummary(players);
                                    await _speak(text);
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text("Speaking summary...")),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.record_voice_over),
                                  label: const Text("Speak Summary"),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    final text = _makeCoachTips(players);
                                    await _speak(text);
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text("Speaking coach tips...")),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.campaign),
                                  label: const Text("Speak Coach Tips"),
                                ),
                              ),
                            ],
                          ),
                        ),

                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            itemCount: docs.length,
                            itemBuilder: (context, i) {
                              final doc = docs[i];
                              final d = doc.data() as Map<String, dynamic>;

                              final name = (d["name"] ?? "").toString();
                              final pos = (d["position"] ?? "NA").toString();
                              final jersey = (d["jerseyNo"] ?? 0).toString();
                              final goals = (d["goals"] ?? 0) as int;
                              final assists = (d["assists"] ?? 0) as int;

                              return Card(
                                color: Colors.white.withOpacity(0.9),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      CircleAvatar(child: Text(jersey)),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(name,
                                                style: const TextStyle(fontWeight: FontWeight.w800)),
                                            Text("$pos • Goals: $goals • Assists: $assists"),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        children: [
                                          IconButton(
                                            tooltip: "+ Goal",
                                            onPressed: () => _inc(doc.reference, "goals"),
                                            icon: const Icon(Icons.sports_soccer),
                                          ),
                                          IconButton(
                                            tooltip: "+ Assist",
                                            onPressed: () => _inc(doc.reference, "assists"),
                                            icon: const Icon(Icons.assistant),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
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
