
import 'package:flutter/material.dart';

void main() {
  runApp(const LuciferOneApp());
}

const ink = Color(0xFF292820);
const muted = Color(0xFF817E73);
const cream = Color(0xFFF8F7F2);
const gold = Color(0xFFB18B55);

class LuciferOneApp extends StatelessWidget {
  const LuciferOneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Lucifer One',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(seedColor: gold),
        fontFamily: 'Arial',
      ),
      home: const LuciferHome(),
    );
  }
}

class LuciferHome extends StatefulWidget {
  const LuciferHome({super.key});

  @override
  State<LuciferHome> createState() => _LuciferHomeState();
}

class _LuciferHomeState extends State<LuciferHome> {
  int selectedIndex = 0;

  final sections = [
    'Home', 'Talk', 'Think', 'Learn', 'Vital', 'Do', 'My Journey'
  ];

  final icons = [
    Icons.home_outlined,
    Icons.chat_bubble_outline,
    Icons.psychology_outlined,
    Icons.lightbulb_outline,
    Icons.favorite_border,
    Icons.task_alt,
    Icons.auto_stories_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 750;

    return Scaffold(
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              backgroundColor: Colors.white,
              selectedIndex: selectedIndex,
              onDestinationSelected: (i) {
                setState(() => selectedIndex = i);
              },
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Icon(Icons.brightness_5_outlined,
                    color: gold, size: 30),
              ),
              destinations: List.generate(
                sections.length,
                (i) => NavigationRailDestination(
                  icon: Icon(icons[i]),
                  label: Text(sections[i]),
                ),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                _topBar(),
                Expanded(
                  child: selectedIndex == 0
                      ? _homeContent()
                      : _sectionContent(sections[selectedIndex]),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: selectedIndex > 4 ? 0 : selectedIndex,
              onDestinationSelected: (i) {
                setState(() => selectedIndex = i);
              },
              destinations: List.generate(
                5,
                (i) => NavigationDestination(
                  icon: Icon(icons[i]),
                  label: sections[i],
                ),
              ),
            ),
    );
  }

  Widget _topBar() {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFECEAE3)),
        ),
      ),
      child: Row(
        children: [
          const Text(
            'LUCIFER ONE',
            style: TextStyle(
              fontSize: 17,
              letterSpacing: 3,
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
          const Spacer(),
          const Icon(Icons.notifications_none, color: muted),
          const SizedBox(width: 22),
          const CircleAvatar(
            radius: 18,
            backgroundColor: Color(0xFFEDE5D7),
            child: Text('S', style: TextStyle(color: ink)),
          ),
        ],
      ),
    );
  }

  Widget _homeContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1050),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 18),
              const Text(
                'A little more clarity. Every day.',
                style: TextStyle(color: muted, fontSize: 15),
              ),
              const SizedBox(height: 8),
              const Text(
                'Welcome to Lucifer One.',
                style: TextStyle(
                  color: ink,
                  fontSize: 34,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0E9DC),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MY AI KNOWS ME.',
                      style: TextStyle(
                        color: gold,
                        fontSize: 12,
                        letterSpacing: 3,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'An Intelligence for Life.',
                      style: TextStyle(
                        color: ink,
                        fontSize: 29,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'A space to think, learn, reflect and move forward.',
                      style: TextStyle(color: muted, fontSize: 15),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() => selectedIndex = 1);
                      },
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('Start a conversation'),
                      style: FilledButton.styleFrom(
                        backgroundColor: ink,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22, vertical: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 34),
              const Text(
                'Your spaces',
                style: TextStyle(
                  color: ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth > 700 ? 3 : 2;
                  return GridView.count(
                    crossAxisCount: columns,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 2.0,
                    children: [
                      _spaceCard('Talk', 'Conversations that understand',
                          Icons.forum_outlined, 1),
                      _spaceCard('Think', 'Explore ideas and decisions',
                          Icons.psychology_outlined, 2),
                      _spaceCard('Learn', 'Discover something new',
                          Icons.menu_book_outlined, 3),
                      _spaceCard('Vital', 'Your health and wellbeing',
                          Icons.favorite_border, 4),
                      _spaceCard('Do', 'Turn intentions into action',
                          Icons.task_alt, 5),
                      _spaceCard('My Journey', 'Your goals and milestones',
                          Icons.auto_stories_outlined, 6),
                    ],
                  );
                },
              ),
              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFECEAE3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.auto_awesome_outlined, color: gold, size: 27),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Your journey starts here',
                              style: TextStyle(
                                  color: ink, fontWeight: FontWeight.w600)),
                          SizedBox(height: 5),
                          Text(
                            'A personal intelligence, shaped around what matters to you.',
                            style: TextStyle(color: muted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _spaceCard(
      String title, String subtitle, IconData icon, int index) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => selectedIndex = index),
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFECEAE3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: gold, size: 25),
            const SizedBox(height: 10),
            Text(title,
                style: const TextStyle(
                    color: ink, fontWeight: FontWeight.w600, fontSize: 15)),
            const SizedBox(height: 4),
            Text(subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: muted, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _sectionContent(String section) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icons[selectedIndex], color: gold, size: 48),
          const SizedBox(height: 18),
          Text(section,
              style: const TextStyle(
                  color: ink, fontSize: 28, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text(
            'This space is being prepared.',
            style: TextStyle(color: muted, fontSize: 15),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () => setState(() => selectedIndex = 0),
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }
}

