import 'package:di_cqur/core/utils/app_exports.dart';

class UpdateNumbersPage extends StatefulWidget {
  final String simNumber;

  const UpdateNumbersPage({required this.simNumber, super.key});

  @override
  State<UpdateNumbersPage> createState() => _UpdateNumbersPageState();
}

class _UpdateNumbersPageState extends State<UpdateNumbersPage> {
  final _primaryController = TextEditingController();
  final _secondaryController = TextEditingController();
  final _monitoringController = TextEditingController();

  @override
  void dispose() {
    _primaryController.dispose();
    _secondaryController.dispose();
    _monitoringController.dispose();
    super.dispose();
  }

  void _updateNumber(String type, String value) {
    if (value.isEmpty || value.length != 10) {
      context.showError('Please enter a valid 10-digit mobile number');
      return;
    }

    context.showSuccess('$type phone number updated successfully');
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      title: 'Update Registered Numbers',
      subtitle: widget.simNumber,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildSection('Primary Contact', _primaryController),
            const SizedBox(height: 20),
            _buildSection('Secondary Contact', _secondaryController),
            const SizedBox(height: 20),
            _buildSection('Monitoring Number', _monitoringController),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, TextEditingController controller) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            AppTextField(
              controller: controller,
              hintText: '10 digit mobile number',
              prefixIcon: Icons.phone_android_rounded,
              keyboardType: TextInputType.phone,
              maxLength: 10,
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: () => _updateNumber(title, controller.text.trim()),
                child: const Text('Update'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
