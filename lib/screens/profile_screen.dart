import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_screen.dart';

/// The active person's answers and papers, both editable, with eligibility
/// recomputed the moment anything changes.
///
/// This is also the fix for the old one-way funnel: an answer given in a hurry
/// during onboarding is no longer locked in forever.
class ProfileScreen extends StatefulWidget {
  final bool startAtDocuments;
  const ProfileScreen({super.key, this.startAtDocuments = false});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _scroll = ScrollController();
  final _documentsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.startAtDocuments) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _documentsKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx,
              duration: Motion.duration(context, Motion.slow),
              curve: Curves.easeOutCubic);
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final c = AppColors.of(context);
        // Every paper any scheme in the catalogue asks for, so a tick made here
        // is ready before the user ever opens that scheme.
        final allDocs = app.documents.values.toList();

        return Scaffold(
          appBar: AppBar(
            backgroundColor: c.screen,
            elevation: 0,
            title: Text(app.t('Your details', 'तुमची माहिती'),
                style: AppText.heading(context, size: 19)),
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: c.ink),
              tooltip: app.t('Back', 'मागे'),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: const [LangToggle()],
          ),
          body: SafeArea(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                Text(
                  app.t(
                      'These answers decide what you are shown. They never leave this phone.',
                      'या उत्तरांवरून तुम्हाला काय दाखवायचं ते ठरतं. ती हा फोन सोडून कुठेही जात नाहीत.'),
                  style: AppText.bodyText(context),
                ),
                const SizedBox(height: 22),
                SectionLabel(app.t('Your answers', 'तुमची उत्तरं')),
                const SizedBox(height: 12),
                for (final q in app.questions) _AnswerRow(question: q),
                const SizedBox(height: 26),
                SectionLabel(
                  app.t('Your papers', 'तुमची कागदपत्रं'),
                  key: _documentsKey,
                ),
                const SizedBox(height: 4),
                Text(
                  app.t(
                      'Tick what you already have. We will count it for every scheme that asks for it.',
                      'तुमच्याकडे जे आहे ते खूण करा. जिथे जिथे ते लागतं तिथे आम्ही ते धरू.'),
                  style: AppText.label(context),
                ),
                const SizedBox(height: 12),
                for (final d in allDocs) DocumentTile(doc: d),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One question, its current answer, and a sheet to change it. Changing an
/// answer recomputes eligibility straight away.
class _AnswerRow extends StatelessWidget {
  final Question question;
  const _AnswerRow({required this.question});

  String _current() {
    final v = app.profile[question.field];
    if (question.isMulti) {
      final selected = (v as List?)?.cast<String>() ?? const [];
      if (selected.isEmpty) return '';
      return selected.map(_labelFor).join(', ');
    }
    return v is String ? _labelFor(v) : '';
  }

  String _labelFor(String value) {
    for (final o in question.options) {
      if (o.value == value) return app.tr(o.label);
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final current = _current();
    final answered = current.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PressResponse(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _edit(context),
        child: Container(
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.line),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.tr(question.text), style: AppText.label(context)),
                    const SizedBox(height: 4),
                    Text(
                      answered
                          ? current
                          : app.t('Not answered', 'उत्तर दिलेलं नाही'),
                      style: AppText.bodyText(context,
                          color: answered ? c.ink : c.coralDeep),
                    ),
                  ],
                ),
              ),
              Icon(Icons.edit_outlined, size: 20, color: c.inkSoft),
            ],
          ),
        ),
      ),
    );
  }

  void _edit(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.of(context).screen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _EditSheet(question: question),
    );
  }
}

class _EditSheet extends StatefulWidget {
  final Question question;
  const _EditSheet({required this.question});
  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  String _query = '';

  /// Matched against both languages, so someone typing "Pune" on a Marathi
  /// phone still finds पुणे.
  List<Option> get _visible {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.question.options;
    return widget.question.options
        .where((o) => '${o.label['en']} ${o.label['mr']}'
            .toLowerCase()
            .contains(q))
        .toList();
  }

  void _pickSingle(String value) {
    app.answer(widget.question.field, value);
    app.computeEligible();
    Navigator.of(context).pop();
  }

  void _toggleMulti(String value) {
    final current =
        (app.profile[widget.question.field] as List?)?.cast<String>() ?? [];
    final next = [...current];
    if (value == 'none') {
      next
        ..clear()
        ..add('none');
    } else {
      next.remove('none');
      next.contains(value) ? next.remove(value) : next.add(value);
    }
    app.answer(widget.question.field, next);
    app.computeEligible();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final q = widget.question;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(app.tr(q.text), style: AppText.heading(context, size: 19)),
            const SizedBox(height: 16),
            // Scrolling 36 districts to find your own is miserable. Typing is a
            // shortcut, never the only way in — the whole list is still there.
            if (q.isLongList) ...[
              TextField(
                style: AppText.bodyText(context, size: 17),
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search, color: c.inkSoft),
                  hintText: app.t('Search', 'शोधा'),
                  hintStyle:
                      AppText.bodyText(context, size: 17, color: c.inkSoft),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide(color: c.line2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide(color: c.fill, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final o in _visible)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _Option(
                          label: app.tr(o.label),
                          selected: q.isMulti
                              ? ((app.profile[q.field] as List?)
                                      ?.contains(o.value) ??
                                  false)
                              : app.profile[q.field] == o.value,
                          multi: q.isMulti,
                          onTap: () => q.isMulti
                              ? _toggleMulti(o.value)
                              : _pickSingle(o.value),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (q.isMulti) ...[
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: PillButton(
                  label: app.t('Done', 'झालं'),
                  trailing: null,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              app.t('Changing this updates your schemes right away.',
                  'हे बदलल्यावर तुमच्या योजना लगेच बदलतात.'),
              style: AppText.micro(context, color: c.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  final String label;
  final bool selected, multi;
  final VoidCallback onTap;
  const _Option({
    required this.label,
    required this.selected,
    required this.multi,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: !multi,
      checked: multi ? selected : null,
      selected: multi ? null : selected,
      child: Material(
        color: selected ? c.fill : Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: kTapTarget),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: selected ? c.fill : c.line2),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(label,
                      style: AppText.bodyText(context,
                          color: selected ? c.onFill : c.ink2)),
                ),
                if (selected) Icon(Icons.check, size: 20, color: c.onFill),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kept here so ProfileScreen and the detail screen build the same tile.
class SchemeLink extends StatelessWidget {
  final Scheme scheme;
  const SchemeLink({super.key, required this.scheme});
  @override
  Widget build(BuildContext context) => SchemeCard(
        scheme: scheme,
        onTap: () => Navigator.of(context)
            .push(Motion.route(DetailScreen(scheme: scheme))),
      );
}
