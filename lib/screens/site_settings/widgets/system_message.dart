import 'package:flutter/material.dart';
import 'package:di_cqur/core/utils/app_exports.dart';

class SendSystemMessagePage extends StatefulWidget {
  final String siteName;
  final int siteId;
  final String simNumber;

  const SendSystemMessagePage({
    super.key,
    required this.siteName,
    required this.siteId,
    required this.simNumber,
  });

  @override
  State<SendSystemMessagePage> createState() => _SendSystemMessagePageState();
}

class _SendSystemMessagePageState extends State<SendSystemMessagePage> {
  final TextEditingController _msgController = TextEditingController();

  @override
  void dispose() {
    _msgController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    if (_msgController.text.trim().isEmpty) {
      context.showError('Please enter a message');
      return;
    }

    context.showSuccess('Message sent to ${widget.simNumber}');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      title: 'Send System Message',
      subtitle: widget.siteName,
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            AppTextField(
              controller: _msgController,
              hintText: 'Enter command or custom SMS payload',
              prefixIcon: Icons.message_rounded,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _sendMessage,
                child: const Text('Send SMS'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
