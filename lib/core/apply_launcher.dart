import 'package:url_launcher/url_launcher.dart';
import '../models/internship_model.dart';

class ApplyLauncher {
  static Future<void> launchApply(InternshipModel internship) async {
    final target = internship.applyTarget.trim();
    if (target.isEmpty) {
      throw Exception('Target pendaftaran tidak tersedia.');
    }

    final Uri uri;

    switch (internship.applyType.toLowerCase()) {
      case 'email':
        final subject = Uri.encodeComponent(
          'Lamaran Magang - ${internship.position} (${internship.companyName})',
        );
        final body = Uri.encodeComponent(
          'Halo Tim Rekrutmen ${internship.companyName},\n\n'
          'Saya tertarik untuk melamar posisi magang ${internship.position} '
          'yang saya temukan melalui aplikasi magangKu.\n\nTerima kasih.',
        );
        uri = Uri.parse('mailto:$target?subject=$subject&body=$body');
        break;

      case 'whatsapp':
        final cleanPhone = _normalizePhoneNumber(target);
        final text = Uri.encodeComponent(
          'Halo Tim ${internship.companyName}, saya tertarik melamar posisi '
          'magang *${internship.position}* dari aplikasi magangKu.',
        );
        uri = Uri.parse('https://wa.me/$cleanPhone?text=$text');
        break;

      case 'url':
      default:
        final formattedUrl =
            target.startsWith('http://') || target.startsWith('https://')
                ? target
                : 'https://$target';
        uri = Uri.parse(formattedUrl);
        break;
    }

    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!launched) {
      throw Exception(
        'Tidak dapat membuka aplikasi tujuan (${internship.applyType}).',
      );
    }
  }

  static String _normalizePhoneNumber(String raw) {
    final digitsOnly = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.startsWith('0')) {
      return '62${digitsOnly.substring(1)}';
    }
    return digitsOnly;
  }
}