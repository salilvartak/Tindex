import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../deck/deck_screen.dart';
import '../profile/profile_screen.dart';
import '../saved/saved_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // IndexedStack keeps the deck (and any in-flight card animation) alive
          // while you look at another tab.
          IndexedStack(index: _tab, children: const [DeckScreen(), SavedScreen(), ProfileScreen()]),
          Positioned(
            left: 24,
            right: 24,
            bottom: 18 + MediaQuery.paddingOf(context).bottom,
            child: _PillNav(index: _tab, onSelect: (i) => setState(() => _tab = i)),
          ),
        ],
      ),
    );
  }
}

class _PillNav extends StatelessWidget {
  const _PillNav({required this.index, required this.onSelect});
  final int index;
  final ValueChanged<int> onSelect;

  static const _items = [
    (Icons.style_outlined, Icons.style, 'Discover'),
    (Icons.bookmark_border_rounded, Icons.bookmark_rounded, 'Saved'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'You'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return Container(
      height: 64,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: c.pill,
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [BoxShadow(color: Color(0x47111114), blurRadius: 30, offset: Offset(0, 10))],
      ),
      child: Row(
        children: [
          for (final (i, (icon, activeIcon, label)) in _items.indexed)
            Expanded(
              child: Semantics(
                selected: i == index,
                button: true,
                label: label,
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    decoration: BoxDecoration(
                      color: i == index ? c.pillActive : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          i == index ? activeIcon : icon,
                          size: 22,
                          color: i == index ? (i == 1 ? c.accent : c.pillActiveText) : c.pillInactive,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          label,
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: i == index ? FontWeight.w600 : FontWeight.w500,
                            color: i == index ? c.pillActiveText : c.pillInactive,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
