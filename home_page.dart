import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'players_page.dart';
import 'matches_page.dart';
import 'stats_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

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

  @override
  Widget build(BuildContext context) {
    final playersRef = FirebaseFirestore.instance.collection("players");
    final matchesRef = FirebaseFirestore.instance
        .collection("matches")
        .orderBy("matchDate", descending: false)
        .limit(1);

    return Scaffold(
      body: _footballBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        "Dashboard",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: "Logout",
                      onPressed: () => FirebaseAuth.instance.signOut(),
                      icon: const Icon(Icons.logout, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Quick stats cards
                Row(
                  children: [
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: playersRef.snapshots(),
                        builder: (context, snap) {
                          final count = snap.data?.docs.length ?? 0;
                          return _statCard("Players", "$count");
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance.collection("matches").snapshots(),
                        builder: (context, snap) {
                          final count = snap.data?.docs.length ?? 0;
                          return _statCard("Matches", "$count");
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Next match
                StreamBuilder<QuerySnapshot>(
                  stream: matchesRef.snapshots(),
                  builder: (context, snap) {
                    String title = "Next Match";
                    String subtitle = "No match added yet";
                    if (snap.hasData && snap.data!.docs.isNotEmpty) {
                      final m = snap.data!.docs.first.data() as Map<String, dynamic>;
                      final opp = (m["opponent"] ?? "Opponent").toString();
                      final venue = (m["venue"] ?? "Venue").toString();
                      final dt = (m["matchDate"] as Timestamp?)?.toDate();
                      subtitle = "${dt ?? ""}\n$opp • $venue";
                    }
                    return Card(
                      color: Colors.white.withOpacity(0.9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: ListTile(
                        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(subtitle),
                        trailing: const Icon(Icons.sports_soccer),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 12),

                // Navigation buttons
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    children: [
                      _navTile(
                        context,
                        title: "Players",
                        icon: Icons.group,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const PlayersPage()),
                        ),
                      ),
                      _navTile(
                        context,
                        title: "Matches",
                        icon: Icons.event,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const MatchesPage()),
                        ),
                      ),
                      _navTile(
                        context,
                        title: "Stats",
                        icon: Icons.leaderboard,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const StatsPage()),
                        ),
                      ),
                      _navTile(
                        context,
                        title: "Add Quick Player",
                        icon: Icons.person_add,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const PlayersPage(autoOpenAdd: true)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statCard(String label, String value) {
    return Card(
      color: Colors.white.withOpacity(0.9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }

  Widget _navTile(BuildContext context,
      {required String title, required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Card(
        color: Colors.white.withOpacity(0.9),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 34),
                const SizedBox(height: 10),
                Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
