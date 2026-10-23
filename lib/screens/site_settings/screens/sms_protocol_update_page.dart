import 'package:di_cqur/core/utils/app_exports.dart';

class SmsProtocolUpdatePage extends StatefulWidget {
  const SmsProtocolUpdatePage({super.key});

  @override
  State<SmsProtocolUpdatePage> createState() => _SmsProtocolUpdatePageState();
}

class _SmsProtocolUpdatePageState extends State<SmsProtocolUpdatePage> {
  String? selectedSmsCode;
  final TextEditingController _templateController = TextEditingController();

  final Map<String, Map<String, dynamic>> smsData = {
    "LOGIN_OTP": {
      "template": "Your OTP is {OTP}. Do not share it.",
      "icon": Icons.lock_outline_rounded,
      "color": Colors.blue,
      "variables": ["{OTP}"],
    },
    "ALERT_POWER_FAIL": {
      "template": "Alert! Power failure at {SITE_NAME}. Time: {TIME}",
      "icon": Icons.power_off_rounded,
      "color": Colors.red,
      "variables": ["{SITE_NAME}", "{TIME}"],
    },
    "ALERT_POWER_RESTORE": {
      "template": "Power restored at {SITE_NAME}. Time: {TIME}",
      "icon": Icons.power_rounded,
      "color": Colors.green,
      "variables": ["{SITE_NAME}", "{TIME}"],
    },
  };

  @override
  void dispose() {
    _templateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      title: 'SMS Protocol Template',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: selectedSmsCode,
              hint: const Text('Select Protocol Event'),
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: smsData.keys.map((code) {
                return DropdownMenuItem(value: code, child: Text(code));
              }).toList(),
              onChanged: (val) {
                setState(() {
                  selectedSmsCode = val;
                  if (val != null) {
                    _templateController.text = smsData[val]!['template'];
                  }
                });
              },
            ),
            const SizedBox(height: 20),
            if (selectedSmsCode != null) ...[
              AppTextField(
                controller: _templateController,
                hintText: 'Edit Template',
                prefixIcon: Icons.code_rounded,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    context.showSuccess('SMS Template updated successfully');
                  },
                  child: const Text('Update Template'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
