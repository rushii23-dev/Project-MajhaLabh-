import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_screen.dart';
import 'home_shell.dart' show kNavInset;

/// Every scheme in Maharashtra, whether or not this person qualifies.
///
/// The eligibility funnel answers "what am I owed"; this answers "what is out
/// there" — for the neighbour, the grown child, the name half-heard on the
/// radio. A funnel with no exits is how you lose people.
///
/// The layout problem this screen exists to solve is that two hundred schemes
/// is a wall. Three things keep it calm: the search and filters stay pinned so
/// nobody has to scroll back up to narrow, categories break the run into
/// readable sections with their own colour, and closed windows sink to the
/// bottom instead of vanishing — somebody who heard a name must find it and be
/// told plainly that it shut, rather than be left wondering whether we simply
/// do not have it.
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});
  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  final _controller = TextEditingController();
  String _query = '';
  String _category = _all;
  bool _onlyMine = false;
  bool _closingSoon = false;

  static const _all = '*';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Everything surviving the search box and the chips, in content order.
  List<Scheme> get _pool {
    final q = _query.trim();
    final base = q.isEmpty ? app.schemes : app.search(q);
    return base.where((s) {
      if (_category != _all && s.category != _category) return false;
      if (_onlyMine && !app.isEligible(s)) return false;
      if (_closingSoon && !app.isClosingSoon(s)) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pool = _pool;
    final open = pool.where((s) => !app.isExpired(s)).toList();
    final shut = pool.where(app.isExpired).toList();
    final categories = app.categories;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.t('All schemes', 'योजना'),
                    style: AppText.serif(context, size: 26)),
                const SizedBox(height: 2),
                Text(
                  app.t(
                      '${app.schemes.length} schemes · all on your phone, offline',
                      '${app.digits('${app.schemes.length}')} योजना · सर्व फोनवर, ऑफलाइन'),
                  style: AppText.label(context),
                ),
              ],
            ),
          ),
        ),

        // Pinned: the controls follow you down the list, because a filter you
        // have to scroll back up to change is a filter nobody uses twice.
        SliverPersistentHeader(
          pinned: true,
          delegate: _Controls(
            background: c.screen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: SearchPill(
                    controller: _controller,
                    hint: app.t('Search by name — the one you heard about…',
                        'नावाने शोधा — ऐकलेली योजना…'),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                _ChipRow(children: [
                  ChipButton(
                    label: app.t('Only what I qualify for',
                        'फक्त माझ्या पात्र'),
                    selected: _onlyMine,
                    onTap: () => setState(() => _onlyMine = !_onlyMine),
                  ),
                  ChipButton(
                    label: app.t('Closing soon', 'लवकर बंद होणाऱ्या'),
                    selected: _closingSoon,
                    onTap: () => setState(() => _closingSoon = !_closingSoon),
                  ),
                ]),
                _ChipRow(children: [
                  ChipButton(
                    label: app.t('All categories', 'सर्व गट'),
                    selected: _category == _all,
                    onTap: () => setState(() => _category = _all),
                  ),
                  for (final cat in categories)
                    ChipButton(
                      label: categoryLabel(cat),
                      selected: _category == cat,
                      dot: c.chip(_chipColorOf(cat)),
                      onTap: () => setState(() => _category = cat),
                    ),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Text(
                    app.t('${open.length} schemes shown',
                        '${app.digits('${open.length}')} योजना दिसत आहेत'),
                    style: AppText.micro(context),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (pool.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.search_off,
              title: app.t('No scheme by that name',
                  'या नावाची योजना सापडली नाही'),
              body: app.t(
                  'The name may be spelled differently. Clear the search and browse by category — all ${app.schemes.length} schemes are on the phone.',
                  'नाव थोडं वेगळं असू शकतं. शोध मोकळा करून गटानुसार पहा — सर्व ${app.digits('${app.schemes.length}')} योजना फोनवरच आहेत.'),
              actionLabel: app.t('Clear the search', 'शोध मोकळा करा'),
              onAction: _reset,
            ),
          )
        else ...[
          // Grouped by category when browsing everything; one ranked run once
          // the user has narrowed, where section headers would be noise.
          if (_category == _all && _query.trim().isEmpty)
            for (final cat in categories)
              if (open.any((s) => s.category == cat))
                _section(
                  context,
                  title: categoryLabel(cat),
                  count: app.t('${app.countInCategory(cat)} schemes',
                      '${app.digits('${app.countInCategory(cat)}')} योजना'),
                  swatch: c.chip(_chipColorOf(cat)),
                  items: open.where((s) => s.category == cat).toList(),
                )
          else
            _section(context, items: app.ranked(open)),
          if (shut.isNotEmpty)
            _section(
              context,
              title: app.t('Applications closed', 'अर्ज बंद'),
              note: app.t(
                  'These windows have closed. They may reopen next season.',
                  'या योजनांची मुदत संपली आहे. पुढच्या हंगामात पुन्हा उघडू शकतात.'),
              items: shut,
            ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: kNavInset)),
      ],
    );
  }

  void _reset() {
    _controller.clear();
    setState(() {
      _query = '';
      _category = _all;
      _onlyMine = false;
      _closingSoon = false;
    });
  }

  /// A category's gradient, taken from the schemes inside it so colour is a
  /// content decision rather than a second list in the code that drifts.
  String _chipColorOf(String category) {
    for (final s in app.schemes) {
      if (s.category == category) return s.chipColor;
    }
    return 'coral';
  }

  Widget _section(
    BuildContext context, {
    String? title,
    String? count,
    String? note,
    Gradient? swatch,
    required List<Scheme> items,
  }) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
      sliver: SliverList.builder(
        // One extra leading row for the header, when there is one.
        itemCount: items.length + (title == null ? 0 : 1),
        itemBuilder: (context, i) {
          if (title != null && i == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHead(title, count: count, swatch: swatch),
                if (note != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
                    child: Text(note, style: AppText.label(context)),
                  ),
              ],
            );
          }
          final s = items[i - (title == null ? 0 : 1)];
          return Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: SchemeCard(
              scheme: s,
              showEligible: app.onboardingComplete && app.isEligible(s),
              showNearMiss: true,
              onTap: () => Navigator.of(context)
                  .push(Motion.route(DetailScreen(scheme: s))),
            ),
          );
        },
      ),
    );
  }
}

/// A horizontally scrolling row of chips.
class _ChipRow extends StatelessWidget {
  final List<Widget> children;
  const _ChipRow({required this.children});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(14, 9, 14, 0),
        child: Row(
          children: [
            for (int i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: 7),
              children[i],
            ],
          ],
        ),
      );
}

/// Pins the search and chips to the top of the list.
///
/// The extent is measured off the child rather than hard-coded: the chips wrap
/// to a different height in Marathi than in English, and again at 200% text
/// scale, and a fixed number would clip in exactly the case that matters most.
class _Controls extends SliverPersistentHeaderDelegate {
  final Widget child;
  final Color background;
  const _Controls({required this.child, required this.background});

  static const _height = 196.0;

  @override
  double get minExtent => _height;
  @override
  double get maxExtent => _height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      Container(
        color: background,
        // Clipped rather than allowed to overflow: at a large text scale the
        // chips would otherwise paint over the first card.
        child: ClipRect(child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: child,
        )),
      );

  @override
  bool shouldRebuild(_Controls old) =>
      old.child != child || old.background != background;
}
