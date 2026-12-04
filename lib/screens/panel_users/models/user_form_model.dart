import 'package:material_ui/material_ui.dart';

class UserFormModel {
  final TextEditingController name = TextEditingController();
  final TextEditingController phone = TextEditingController();
  String? userType;
  int senderValue = 0;
  int receiverValue = 0;

  void dispose() {
    name.dispose();
    phone.dispose();
  }
}
