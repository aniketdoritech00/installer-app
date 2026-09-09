import 'package:di_cqur/model/common_model.dart';
import 'package:di_cqur/utils/app_exports.dart';

class DropdownsList {
  static const List<String> numberOfZones = ["8", "16", "24", "32", "40"];

  // static const List<int> panelUserCodes = [
  //   00,
  //   01,
  //   02,
  //   03,
  //   04,
  //   05,
  //   06,
  //   07,
  //   08,
  //   09,
  // ];

  static final List<int> panelUserCodes = List.generate(10, (index) => index);
  static const List<PanelTypeInfo> fireGuardOptions = [
    PanelTypeInfo(label: "Select Device Type", icon: "select_type"),
    PanelTypeInfo(label: "Guard NG (GSM)", icon: AppAssets.guardNgLogo),
    PanelTypeInfo(label: "Guard NG (IP)", icon: AppAssets.guardNgLogo),
    // "ETL",
    // "Auto Dialer",
    // "Others",
    // "Select Device Type",
    // "Fire Guard",
    // "Guard Ng V1.6",
    // "Guard Ng V1.9",
    // "ETL",
    // "Auto Dialer",
    // "Others"
  ];

  static const List<String> securityOptions = [
    "Select Protection Type",
    "Caller ID",
    "Passcode",
    "ID-Passcode",
  ];
}
