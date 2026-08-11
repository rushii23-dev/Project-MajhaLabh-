import 'package:flutter/material.dart';
import '../app_state.dart';
import '../link.dart';
import '../models.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';

/// One scheme in full.
///
/// This screen has to answer eight questions for someone who has never filled a
/// government form, in this order:
///   1 What do I get?          5 Where do I apply?
///   2 Am I eligible?          6 By when?
///   3 What papers do I need?  7 Who runs it?
///   4 How do I apply?         8 How do I know this is real?
///
/// Everything here is in service of those. If a thing on this screen doesn't
/// answer one of them, it shouldn't be here.
class DetailScreen extends StatelessWidget {
  final Scheme scheme;
  const DetailScreen({super.key, required this.scheme});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final c = AppColors.of(context);
        final steps = app.trList(scheme.applySteps);
        final docs = app.documentsFor(scheme);
        final criteria = app.onboardingComplete ? app.criteriaFor(scheme) : const <Criterion>[];
        final eligible = criteria.isNotEmpty && criteria.every((x) => x.met);

        return Scaffold(
          appBar: AppBar(
            backgroundColor: c.screen,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: c.ink),
              tooltip: app.t('Back', 'मागे'),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: [
              SaveButton(schemeId: scheme.id),
              IconButton(
                icon: Icon(Icons.share_outlined, color: c.ink),
                tooltip: app.t('Share on WhatsApp', 'व्हॉट्सअ‍ॅपवर पाठवा'),
                onPressed: () => Link.shareToWhatsApp(context, scheme),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // 1 — What do I get? Loudest thing on the screen.
                _Header(scheme: scheme),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 6 — By when? Above the summary on purpose: if the
                      // window has shut, that changes what everything below
                      // this line means.
                      if (scheme.applicationDeadline != null) ...[
                        _DeadlineBanner(scheme: scheme),
                        const SizedBox(height: 18),
                      ],
                      Text(app.tr(scheme.summary),
                          style: AppText.bodyText(context, size: 17)),

                      // 2 — Am I eligible?
                      if (criteria.isNotEmpty) ...[
                        const SizedBox(height: 26),
                        _Eligibility(criteria: criteria, eligible: eligible),
                      ],

                      // 3 — What papers do I need?
                      if (docs.isNotEmpty) ...[
                        const SizedBox(height: 26),
                        _Papers(scheme: scheme, docs: docs),
                      ],

                      // 4 & 5 — How and where do I apply?
                      const SizedBox(height: 26),
                      SectionLabel(app.t('How to apply', 'अर्ज कसा करायचा')),
                      const SizedBox(height: 4),
                      Text(_modeLine(scheme.applicationMode),
                          style: AppText.label(context)),
                      const SizedBox(height: 14),
                      for (int i = 0; i < steps.length; i++)
                        _Step(n: i + 1, text: steps[i]),
                      const SizedBox(height: 8),
                      _ApplyActions(scheme: scheme),

                      // 7 — Where am I in this?
                      const SizedBox(height: 26),
                      _StatusPicker(scheme: scheme),

                      // 7 & 8 — Who runs it, and how do I know this is real?
                      const SizedBox(height: 26),
                      _Receipt(scheme: scheme),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _modeLine(ApplicationMode mode) => switch (mode) {
        ApplicationMode.online =>
          app.t('Apply online.', 'ऑनलाइन अर्ज करता येतो.'),
        ApplicationMode.offline => app.t(
            'You have to apply in person at an office.',
            'कार्यालयात जाऊन अर्ज करावा लागतो.'),
        ApplicationMode.both => app.t(
            'Apply online, or in person at an office — either works.',
            'ऑनलाइन किंवा कार्यालयात — दोन्ही चालतं.'),
      };
}

class _Header extends StatelessWidget {
  final Scheme scheme;
  const _Header({required this.scheme});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: c.chip(scheme.chipColor),
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(app.tr(scheme.benefit),
              style: TextStyle(
                  fontFamily: AppText.display,
                  fontSize: 28,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: c.chipInk)),
          const SizedBox(height: 8),
          Text(app.tr(scheme.name),
              style: TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: c.chipInkSoft)),
          // Rule 3: where the payout varies, say so where the number is, not in
          // a footnote nobody reads.
          if (scheme.valueIsEstimate) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.info_outline, size: 15, color: c.chipInkFaint),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    app.t('Approximate — the exact amount varies. Verify on the official site.',
                        'अंदाजे — नेमकी रक्कम बदलते. अधिकृत संकेतस्थळावर खात्री करा.'),
                    style: TextStyle(
                        fontSize: 13, height: 1.4, color: c.chipInkFaint),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Question 2, answered against *this user's* answers rather than in the
/// abstract. A cross with the reason beside it is more useful than a green
/// "eligible" badge, because the rules change and the user can see which one
/// they are up against.
class _Eligibility extends StatelessWidget {
  final List<Criterion> criteria;
  final bool eligible;
  const _Eligibility({required this.criteria, required this.eligible});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(app.t('Are you eligible?', 'तुम्ही पात्र आहात का?')),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.line),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(eligible ? Icons.check_circle : Icons.info_outline,
                      size: 22, color: eligible ? c.sageDeep : c.coralDeep),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      eligible
                          ? app.t('You meet every condition.',
                              'तुम्ही सर्व अटी पूर्ण करता.')
                          : app.t('You do not meet every condition yet.',
                              'तुम्ही अजून सर्व अटी पूर्ण करत नाही.'),
                      style: AppText.heading(context, size: 16),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              for (final x in criteria) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(x.met ? Icons.check : Icons.close,
                          size: 18, color: x.met ? c.sageDeep : c.coralDeep),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(x.allowedLabels.join(', '),
                              style: AppText.bodyText(context, size: 16)),
                          const SizedBox(height: 2),
                          Text(
                            x.userLabel == null
                                ? app.t('You have not answered this yet',
                                    'तुम्ही याचं उत्तर दिलेलं नाही')
                                : app.t('Your answer: ${x.userLabel}',
                                    'तुमचं उत्तर: ${x.userLabel}'),
                            style: AppText.label(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (!eligible)
                Text(
                  app.t(
                      'Rules change by government notification. If you think this is wrong, check the official link below.',
                      'सरकारी अधिसूचनेनुसार नियम बदलतात. तुम्हाला हे चुकीचं वाटत असेल तर खालील अधिकृत दुव्यावर तपासा.'),
                  style: AppText.micro(context),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Question 3, as a checklist that remembers. A tick here counts for every
/// other scheme that wants the same paper.
class _Papers extends StatelessWidget {
  final Scheme scheme;
  final List<DocumentDef> docs;
  const _Papers({required this.scheme, required this.docs});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final held = app.documentsHeldFor(scheme);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(app.t('Papers you need', 'लागणारी कागदपत्रं')),
        const SizedBox(height: 4),
        Text(
          held == docs.length
              ? app.t('You have all of them.', 'तुमच्याकडे सर्व आहेत.')
              : app.t('You have $held of ${docs.length}.',
                  '${app.digits('${docs.length}')} पैकी ${app.digits('$held')} तुमच्याकडे आहेत.'),
          style: AppText.label(context,
              color: held == docs.length ? c.sageDeep : c.inkSoft),
        ),
        const SizedBox(height: 12),
        for (final d in docs) DocumentTile(doc: d),
      ],
    );
  }
}

/// A paper, what it is, and where to get it. Tapping the row toggles "I have
/// this"; tapping the (?) explains the term, because "domicile certificate"
/// means nothing to most of the people this app is written for.
class DocumentTile extends StatefulWidget {
  final DocumentDef doc;
  const DocumentTile({super.key, required this.doc});
  @override
  State<DocumentTile> createState() => _DocumentTileState();
}

class _DocumentTileState extends State<DocumentTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final have = app.hasDocument(widget.doc.id);
    final help = app.tr(widget.doc.help);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: have ? c.sageDeep.withValues(alpha: 0.10) : c.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: have ? c.sageDeep.withValues(alpha: 0.35) : c.line),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => app.toggleDocument(widget.doc.id),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
                      child: Row(
                        children: [
                          Semantics(
                            checked: have,
                            label: app.tr(widget.doc.label),
                            child: Icon(
                              have
                                  ? Icons.check_box
                                  : Icons.check_box_outline_blank,
                              color: have ? c.sageDeep : c.inkSoft,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(app.tr(widget.doc.label),
                                style: AppText.bodyText(context)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  iconSize: 20,
                  constraints: const BoxConstraints(
                      minWidth: kTapTarget, minHeight: kTapTarget),
                  tooltip: app.t('What is this?', 'हे काय आहे?'),
                  onPressed: () => setState(() => _open = !_open),
                  icon: Icon(
                      _open ? Icons.expand_less : Icons.help_outline,
                      color: c.inkSoft),
                ),
              ],
            ),
            AnimatedCrossFade(
              duration: Motion.duration(context, Motion.normal),
              crossFadeState:
                  _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              firstChild: const SizedBox(width: double.infinity),
              secondChild: Padding(
                padding: const EdgeInsets.fromLTRB(50, 0, 16, 14),
                child: Text(help, style: AppText.label(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final int n;
  final String text;
  const _Step({required this.n, required this.text});
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.fill, shape: BoxShape.circle),
            child: Text(app.digits('$n'),
                style: TextStyle(
                    color: c.onFill,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: AppText.bodyText(context))),
        ],
      ),
    );
  }
}

class _ApplyActions extends StatelessWidget {
  final Scheme scheme;
  const _ApplyActions({required this.scheme});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: PillButton(
            label: app.t('Open the official site', 'अधिकृत संकेतस्थळ उघडा'),
            trailing: Icons.north_east,
            onTap: () => Link.open(context, scheme.officialUrl),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: PillButton(
            label: app.t('Send on WhatsApp', 'व्हॉट्सअ‍ॅपवर पाठवा'),
            trailing: null,
            color: c.whatsapp,
            labelColor: Colors.white,
            onTap: () => Link.shareToWhatsApp(context, scheme),
          ),
        ),
      ],
    );
  }
}

/// Where the user has got to. Set by hand — nothing here reads a government
/// system, and the app must not imply that it does.
class _StatusPicker extends StatelessWidget {
  final Scheme scheme;
  const _StatusPicker({required this.scheme});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final current = app.statusOf(scheme.id);
    const options = [
      ApplicationStatus.interested,
      ApplicationStatus.applied,
      ApplicationStatus.received,
      ApplicationStatus.rejected,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(app.t('Where are you with this?', 'तुमचं यावर काय झालं?')),
        const SizedBox(height: 4),
        Text(
          app.t('Only you see this. It is for your own tracking.',
              'हे फक्त तुम्हालाच दिसतं. तुमच्या स्वतःच्या नोंदीसाठी.'),
          style: AppText.label(context),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in options)
              ChoiceChip(
                label: Text(statusLabel(s)),
                labelStyle: AppText.bodyText(context,
                    size: 15,
                    color: current == s ? c.onFill : c.ink2),
                selected: current == s,
                showCheckmark: false,
                backgroundColor: c.card,
                selectedColor: c.fill,
                side: BorderSide(color: current == s ? c.fill : c.line2),
                onSelected: (on) => app.setStatus(
                    scheme.id, on ? s : ApplicationStatus.none),
              ),
          ],
        ),
      ],
    );
  }
}

/// Question 8. Who runs it, who to phone, where the numbers came from, and when
/// a human last checked them.
///
/// When nobody has checked yet, this says so in plain words. An app that tells
/// poor people they are owed money does not get to imply a verification it
/// never did.
class _Receipt extends StatelessWidget {
  final Scheme scheme;
  const _Receipt({required this.scheme});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final verified = scheme.lastVerified;
    // Formatted once so the branches below read as sentences rather than as
    // null-assertions. Empty only in the branch that never mentions a date.
    final on = verified == null ? '' : app.formatDate(verified);
    final source = app.tr(scheme.sourceNote);

    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.line),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(app.t('How do you know this is real?', 'हे खरं आहे हे कसं कळेल?'),
              style: AppText.heading(context, size: 16)),
          const SizedBox(height: 12),
          // The app's confidence in its own figures decays with the calendar.
          // A tick earned eighteen months ago is not a tick.
          switch (app.freshnessOf(scheme)) {
            Freshness.fresh => _Line(
                icon: Icons.verified_outlined,
                color: c.sageDeep,
                text: app.t(
                    'Last checked against the official site on $on.',
                    'अधिकृत संकेतस्थळाशी शेवटची पडताळणी $on रोजी.'),
              ),
            Freshness.ageing => _Line(
                icon: Icons.update_outlined,
                color: c.coralDeep,
                text: app.t(
                    'Checked on $on — over six months ago. Amounts and limits change with the budget, so confirm the figure on the official link before you apply.',
                    '$on रोजी पडताळलं — सहा महिन्यांहून जुनं. अर्थसंकल्पानुसार रक्कम व मर्यादा बदलतात, त्यामुळे अर्ज करण्यापूर्वी अधिकृत दुव्यावर आकडा तपासा.'),
              ),
            Freshness.stale when verified != null => _Line(
                icon: Icons.info_outline,
                color: c.coralDeep,
                text: app.t(
                    'Last checked on $on, more than a year ago. Treat every figure here as out of date until you have seen it on the official site.',
                    '$on रोजी शेवटचं पडताळलं — वर्षाहून जुनं. अधिकृत संकेतस्थळावर बघेपर्यंत इथला प्रत्येक आकडा जुना समजा.'),
              ),
            Freshness.stale => _Line(
                icon: Icons.info_outline,
                color: c.coralDeep,
                text: app.t(
                    'This has not yet been re-checked against the official site. Confirm on the official link above before you apply.',
                    'ही माहिती अद्याप अधिकृत संकेतस्थळाशी पडताळलेली नाही. अर्ज करण्यापूर्वी वरील अधिकृत दुव्यावर खात्री करा.'),
              ),
          },
          if (source.isNotEmpty) ...[
            const SizedBox(height: 10),
            _Line(icon: Icons.source_outlined, color: c.inkSoft, text: source),
          ],
          const SizedBox(height: 10),
          _Line(
              icon: Icons.account_balance_outlined,
              color: c.inkSoft,
              text: app.tr(scheme.department)),
          if (scheme.helpline != null) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: () => Link.dial(context, scheme.helpline!),
              child: _Line(
                icon: Icons.call_outlined,
                color: c.coralDeep,
                text: app.t('Helpline ${scheme.helpline!}',
                    'मदत क्रमांक ${app.digits(scheme.helpline!)}'),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Link.reportError(context, scheme),
              style: TextButton.styleFrom(
                foregroundColor: c.inkSoft,
                minimumSize: const Size(0, kTapTarget),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.flag_outlined, size: 17),
              label: Text(
                  app.t('Something here is wrong', 'इथे काहीतरी चुकीचं आहे'),
                  style: AppText.label(context)),
            ),
          ),
          Divider(color: c.line, height: 20),
          Text(
            app.t(
                'MajhaLabh is an independent guide, not a government body. The department decides your application, not this app.',
                'MajhaLabh हे स्वतंत्र मार्गदर्शक अ‍ॅप आहे — कोणत्याही सरकारी विभागाशी संबंधित नाही. अंतिम निर्णय संबंधित विभागाचा असतो.'),
            style: AppText.micro(context),
          ),
        ],
      ),
    );
  }
}

/// Question 6 — by when?
///
/// Three different answers, and the difference between them is the difference
/// between a useful morning and a wasted one. A window that has already shut
/// must never look like one that is merely approaching.
class _DeadlineBanner extends StatelessWidget {
  final Scheme scheme;
  const _DeadlineBanner({required this.scheme});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final date = scheme.applicationDeadline!;
    final expired = app.isExpired(scheme);
    final soon = app.isClosingSoon(scheme);
    final left = scheme.daysLeftOn(app.today) ?? 0;

    // Closed is stated in grey, not alarm-coral: there is nothing left to do
    // about it, and shouting at someone helps them none.
    final tone = expired ? c.inkSoft : (soon ? c.coralDeep : c.ink2);

    final (icon, message) = switch ((expired, soon)) {
      (true, _) => (
          Icons.event_busy_outlined,
          app.t(
              'Applications closed on ${app.formatDate(date)}. This scheme may open again — check the official site before you travel anywhere.',
              '${app.formatDate(date)} रोजी अर्ज बंद झाले. ही योजना पुन्हा सुरू होऊ शकते — कुठेही जाण्यापूर्वी अधिकृत संकेतस्थळावर बघा.')
        ),
      (false, true) => (
          Icons.timelapse_outlined,
          left == 0
              ? app.t('Today is the last day to apply.',
                  'अर्ज करण्याचा आजचा शेवटचा दिवस.')
              : app.t(
                  'Last date to apply — ${app.formatDate(date)}. That is ${app.digits('$left')} days away.',
                  'अर्जाची शेवटची तारीख — ${app.formatDate(date)}. आणखी ${app.digits('$left')} दिवस.')
        ),
      _ => (
          Icons.event_outlined,
          app.t('Last date to apply — ${app.formatDate(date)}',
              'अर्जाची शेवटची तारीख — ${app.formatDate(date)}')
        ),
    };

    return Container(
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tone.withValues(alpha: 0.35)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: tone),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: AppText.bodyText(context, size: 16, color: tone)),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _Line({required this.icon, required this.color, required this.text});
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 9),
        Expanded(child: Text(text, style: AppText.label(context))),
      ],
    );
  }
}
