import 'package:url_launcher/url_launcher.dart';

import '../../domain/services.dart';

/// Opens links in the browser or the matching app. This is the only file
/// that imports url_launcher.
class UrlLauncherLinkOpener implements LinkOpener {
  const UrlLauncherLinkOpener();

  @override
  Future<bool> open(Uri link) async {
    try {
      return await launchUrl(link, mode: LaunchMode.externalApplication);
    } on Exception {
      return false;
    }
  }
}
