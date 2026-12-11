import 'package:url_launcher/url_launcher.dart';

// Opens the phone dialer or WhatsApp. Returns false when it cannot.
class ContactLauncher {
  /// Digits only, with country code. A local number starting with 0 is
  /// assumed to be Malaysian (0123456789 -> 60123456789).
  static String toInternational(String phone) {
    var d = phone.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('00')) {
      d = d.substring(2);
    } else if (d.startsWith('0')) {
      d = '60${d.substring(1)}';
    }
    return d;
  }

  static Future<bool> call(String phone) {
    final clean = phone.replaceAll(RegExp(r'[^\d+]'), '');
    return _open(Uri(scheme: 'tel', path: clean));
  }

  static Future<bool> whatsApp(String phone) =>
      _open(Uri.parse('https://wa.me/${toInternational(phone)}'));

  static Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
