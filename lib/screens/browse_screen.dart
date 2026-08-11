import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_screen.dart';

/// Search and category browsing.
///
/// The eligibility funnel answers "what am I owed"; this answers "what is out
/// there" — for the neighbour, the grown child, the thing you half-remember
/// hearing about. People want to look around, and a funnel with no exits is
/// how you lose them.
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});
  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final searching = _query.trim().isNotEmpty;
    final results = searching ? app.search(_query) : const <Scheme>[];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(app.t('All schemes', 'सर्व योजना'),
                  style: AppText.title(context)),
              const SizedBox(height: 4),
              Text(
                app.t(
                    '${app.schemes.length} schemes we have checked into. Search, or pick a group.',
                    'आम्ही तपासलेल्या ${app.digits('${app.schemes.length}')} योजना. शोधा, किंवा गट निवडा.'),
                style: AppText.label(context),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
                onChanged: (v) => setState(() => _query = v),
                style: AppText.bodyText(context),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: app.t('Search schemes', 'योजना शोधा'),
                  hintStyle: AppText.bodyText(context, color: c.inkSoft),
                  prefixIcon: Icon(Icons.search, color: c.inkSoft),
                  suffixIcon: searching
                      ? IconButton(
                          tooltip: app.t('Clear', 'पुसा'),
                          icon: Icon(Icons.close, color: c.inkSoft),
                          onPressed: () {
                            _controller.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: c.card,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: c.line2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: c.line2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: c.coralDeep, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: searching
              ? _Results(query: _query, results: results)
              : _Categories(),
        ),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  final String query;
  final List<Scheme> results;
  const _Results({required this.query, required this.results});

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: app.t('Nothing found for "$query"', '"$query" साठी काही सापडलं नाही'),
        body: app.t(
            'Try a shorter word, or the name of a group like "farmer" or "pension". '
                'We only have ${app.schemes.length} schemes so far — yours may not be added yet.',
            'लहान शब्द वापरून बघा, किंवा "शेतकरी", "निवृत्ती" असा गट शोधा. '
                'आमच्याकडे सध्या ${app.digits('${app.schemes.length}')} योजनाच आहेत — तुमची अजून जोडलेली नसेल.'),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      itemCount: results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) => SchemeCard(
        scheme: results[i],
        showEligible: app.onboardingComplete && app.isEligible(results[i]),
        onTap: () => Navigator.of(context)
            .push(Motion.route(DetailScreen(scheme: results[i]))),
      ),
    );
  }
}

class _Categories extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final categories = app.categories;
    if (categories.isEmpty) {
      return EmptyState(
        icon: Icons.inbox_outlined,
        title: app.t('No schemes loaded', 'कोणतीही योजना लोड झाली नाही'),
        body: app.t('Something went wrong reading the scheme list.',
            'योजनांची यादी वाचताना काहीतरी चुकलं.'),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 210,
        mainAxisExtent: 132,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: categories.length,
      itemBuilder: (context, i) {
        final category = categories[i];
        final schemes = app.inCategory(category);
        final chip = schemes.first.chipColor;
        return StaggerIn(
          index: i,
          child: PressResponse(
            onTap: () => Navigator.of(context)
                .push(Motion.route(CategoryScreen(category: category))),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.line),
              ),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: c.chip(chip),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(iconForCategory(category),
                        size: 21, color: c.chipOn(chip)),
                  ),
                  const Spacer(),
                  Text(categoryLabel(category),
                      style: AppText.heading(context, size: 16)),
                  const SizedBox(height: 2),
                  Text(
                    app.t('${schemes.length} schemes',
                        '${app.digits('${schemes.length}')} योजना'),
                    style: AppText.label(context),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Every scheme in one category, eligible or not.
class CategoryScreen extends StatelessWidget {
  final String category;
  const CategoryScreen({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final c = AppColors.of(context);
        final schemes = app.inCategory(category);
        return Scaffold(
          appBar: AppBar(
            backgroundColor: c.screen,
            elevation: 0,
            title: Text(categoryLabel(category),
                style: AppText.heading(context, size: 19)),
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: c.ink),
              tooltip: app.t('Back', 'मागे'),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: const [LangToggle()],
          ),
          body: SafeArea(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              itemCount: schemes.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) => StaggerIn(
                index: i,
                child: SchemeCard(
                  scheme: schemes[i],
                  showEligible:
                      app.onboardingComplete && app.isEligible(schemes[i]),
                  onTap: () => Navigator.of(context)
                      .push(Motion.route(DetailScreen(scheme: schemes[i]))),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
