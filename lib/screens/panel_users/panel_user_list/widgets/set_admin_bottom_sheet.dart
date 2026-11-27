import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';

class SetAdminBottomSheet extends StatefulWidget {
  final PanelUserModel? existingAdmin;
  final void Function(String name, String phone) onSubmit;

  const SetAdminBottomSheet({
    super.key,
    this.existingAdmin,
    required this.onSubmit,
  });

  static Future<void> show({
    required BuildContext context,
    PanelUserModel? existingAdmin,
    required void Function(String name, String phone) onSubmit,
  }) {
    return CustomBottomSheet.show(
      context: context,
      child: SetAdminBottomSheet(
        existingAdmin: existingAdmin,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<SetAdminBottomSheet> createState() => _SetAdminBottomSheetState();
}

class _SetAdminBottomSheetState extends State<SetAdminBottomSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingAdmin?.name ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.existingAdmin?.phoneNo ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (_formKey.currentState?.validate() != true) return;
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    Navigator.pop(context);
    widget.onSubmit(name, phone);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CommonContainer(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.primary.commonOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.admin_panel_settings_rounded,
                      color: colors.primary,
                      size: 24,
                    ),
                  ),
                  12.horizontalSpace,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Set Installer",
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        2.verticalSpace,
                        Text(
                          "Configures User Slot 09 as Installer",
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              18.verticalSpace,
              AppFormField(
                controller: _nameController,
                label: "Installer Name",
                hintText: "Enter installer name (e.g. John)",
                icon: Icons.person_outline_rounded,
                isRequired: true,
                requiredErrorMessage: "Please enter a name",
                borderRadius: 14,
              ),
              12.verticalSpace,
              AppFormField(
                controller: _phoneController,
                label: "Mobile Number",
                hintText: "10-digit mobile number",
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                isRequired: true,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                borderRadius: 14,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Please enter a mobile number";
                  }
                  if (value.trim().length != 10) {
                    return "Please enter a valid 10-digit number";
                  }
                  return null;
                },
              ),
              20.verticalSpace,
              SizedBox(
                width: double.infinity,
                child: GlassButton(
                  label: "Installer",
                  icon: Icons.check_circle_rounded,
                  size: GlassButtonSize.medium,
                  borderRadius: BorderRadius.circular(16),
                  onPressed: _handleSubmit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
