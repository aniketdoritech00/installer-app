
import 'package:di_cqur/core/utils/app_utils.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';

class SiteLookup {
  static final SiteRepository siteRepository = SiteRepository();

  static Future<bool> isSiteEnabled(String sender) async {
    final senderClean = AppUtils.cleanPhoneNumber(sender);
    final site = await siteRepository.getByPhone(senderClean);
    if (site == null) return false;
    return site.isEnable == 1;
  }
}
