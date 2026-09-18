import 'package:di_cqur/repository/site_repo.dart';
import 'package:di_cqur/utils/app_utils.dart';

class SiteLookup {
  static final SiteRepository siteRepository = SiteRepository();

  static Future<bool> isSiteEnabled(String sender) async {
    final senderClean = AppUtils.cleanPhoneNumber(sender);
    final site = await siteRepository.getByPhone(senderClean);
    if (site == null) return false;
    return site.isEnable == 1;
  }
}
