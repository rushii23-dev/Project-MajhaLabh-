import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'app_state.dart';
import 'models.dart';

/// Everything that leaves the app.
///
/// MajhaLabh is a signpost: it never takes an Aadhaar number, a bank detail or
/// an OTP, it sends people to the official portal to do that. So handing off
/// correctly — and failing visibly when the handoff doesn't work — is the one
/// job on this path.
class Link {
  const Link._();

  static Future<void> _go(BuildContext context, Uri uri, String failure) async {
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      ok = false;
    }
    if (ok) return;
    // Never fail silently: someone tapped this because they intend to apply.
    // Show the address so they can write it down or type it themselves.
    messenger.showSnackBar(SnackBar(
      content: Text('$failure\n$uri'),
      duration: const Duration(seconds: 8),
    ));
  }

  static Future<void> open(BuildContext context, String url) => _go(
        context,
        Uri.parse(url),
        app.t('Could not open the website.', 'संकेतस्थळ उघडता आलं नाही.'),
      );

  static Future<void> dial(BuildContext context, String number) => _go(
        context,
        Uri(scheme: 'tel', path: number.replaceAll(RegExp(r'[^0-9+]'), '')),
        app.t('Could not start a call.', 'कॉल सुरू करता आला नाही.'),
      );

  /// Share a scheme as plain Marathi (or English) text.
  ///
  /// WhatsApp is how information actually travels in Maharashtra — a neighbour
  /// forwards this to the person who needs it. The message carries the official
  /// link, and says plainly that MajhaLabh is not the government, because it
  /// will be read far from this app by someone who never installed it.
  static String shareText(Scheme s) {
    final name = app.tr(s.name);
    final benefit = app.tr(s.benefit);
    return app.t(
      '$name\n$benefit\n\nCheck if you are eligible and apply here:\n${s.officialUrl}\n\n'
          'Shared from MajhaLabh — an independent app that helps you find government schemes. '
          'It is not a government body; always confirm on the official site.',
      '$name\n$benefit\n\nतुम्ही पात्र आहात का ते तपासा आणि इथे अर्ज करा:\n${s.officialUrl}\n\n'
          'MajhaLabh वरून पाठवलं — सरकारी योजना शोधण्यास मदत करणारं स्वतंत्र अ‍ॅप. '
          'हे सरकारी विभाग नाही; अधिकृत संकेतस्थळावर नेहमी खात्री करा.',
    );
  }

  static Future<void> shareToWhatsApp(BuildContext context, Scheme s) => _go(
        context,
        Uri.https('wa.me', '/', {'text': shareText(s)}),
        app.t('Could not open WhatsApp.', 'व्हॉट्सअ‍ॅप उघडता आलं नाही.'),
      );

  /// Lets a user report a wrong amount or a dead link. The people who find out
  /// the hard way are the best QA this content will ever get.
  static Future<void> reportError(BuildContext context, Scheme s) => _go(
        context,
        Uri(
          scheme: 'mailto',
          path: 'hello@majhalabh.example',
          queryParameters: {
            'subject': 'MajhaLabh — problem with ${s.id}',
            'body': app.t(
              'What is wrong with this scheme?\n\n\n'
                  '---\nScheme: ${s.id}\nOfficial link: ${s.officialUrl}\n',
              'या योजनेत काय चुकीचं आहे?\n\n\n'
                  '---\nयोजना: ${s.id}\nअधिकृत दुवा: ${s.officialUrl}\n',
            ),
          },
        ),
        app.t('Could not open your email app.', 'ईमेल अ‍ॅप उघडता आलं नाही.'),
      );
}
