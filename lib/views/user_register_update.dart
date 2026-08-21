import 'package:di_cqur/cubits/user/user_cubit.dart';
import 'package:di_cqur/repository/auth_db_service.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/input_formater.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../db/db_model/user_model.dart';

class UserFormPage extends StatefulWidget {
  final UserModel? user;
  final VoidCallback? onRegistered;

  const UserFormPage({super.key, this.user, this.onRegistered});

  @override
  State<UserFormPage> createState() => _UserFormPageState();
}

class _UserFormPageState extends State<UserFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController nameCtrl;
  late final TextEditingController userIdCtrl;
  late final TextEditingController emailCtrl;
  late final TextEditingController phoneCtrl;
  late final TextEditingController companyCtrl;
  late final TextEditingController addressCtrl;
  late final TextEditingController passwordCtrl;
  late final TextEditingController confirmPasswordCtrl;

  bool _isPasswordHidden = true;
  bool _isConfirmPasswordHidden = true;
  bool _isSaving = false;

  bool get isEdit => widget.user != null;

  @override
  void initState() {
    super.initState();

    final user = widget.user;

    userIdCtrl = TextEditingController(text: user?.userId ?? '');

    nameCtrl = TextEditingController(text: user?.name ?? '');

    emailCtrl = TextEditingController(text: user?.email ?? '');

    phoneCtrl = TextEditingController(text: user?.phoneNo ?? '');

    companyCtrl = TextEditingController(text: user?.company ?? '');

    addressCtrl = TextEditingController(text: user?.address ?? '');

    passwordCtrl = TextEditingController(text: user?.password ?? '');

    confirmPasswordCtrl = TextEditingController(text: user?.password ?? '');
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    userIdCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    companyCtrl.dispose();
    addressCtrl.dispose();
    passwordCtrl.dispose();
    confirmPasswordCtrl.dispose();

    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      _showMessage('Please fill all required fields', isError: true);
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final user = UserModel(
      id: widget.user?.id,
      name: nameCtrl.text.trim(),
      email: emailCtrl.text.trim(),
      phoneNo: phoneCtrl.text.trim(),
      company: companyCtrl.text.trim(),
      address: addressCtrl.text.trim(),
      password: passwordCtrl.text.trim(),
      userId: userIdCtrl.text.trim(),
    );

    try {
      if (!isEdit) {
        await context.read<UserCubit>().addUser(user);

        final saved = await _confirmPasscode();

        if (!saved) {
          if (mounted) {
            setState(() {
              _isSaving = false;
            });
          }
          return;
        }

        widget.onRegistered?.call();

        _showMessage('User added successfully', isError: false);
      } else {
        await context.read<UserCubit>().updateUser(user);

        final saved = await _confirmPasscode();

        if (!saved) {
          if (mounted) {
            setState(() {
              _isSaving = false;
            });
          }
          return;
        }

        _showMessage('User updated successfully', isError: false);
      }

      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to save user: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<bool> _confirmPasscode() async {
    final password = passwordCtrl.text.trim();
    final confirmPassword = confirmPasswordCtrl.text.trim();

    if (password != confirmPassword) {
      _showMessage('Passcodes do not match', isError: true);
      return false;
    }

    await AuthDbService.savePasscodeAndEnableBiometric(password);

    return true;
  }

  void _showMessage(String message, {required bool isError}) {
    if (!mounted) return;

    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Container(
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: scheme.onPrimary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isError ? Icons.error_outline_rounded : Icons.check_rounded,
                  size: 17,
                  color: scheme.onPrimary,
                ),
              ),
              10.horizontalSpace,
              Expanded(
                child: Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          backgroundColor: isError ? scheme.error : Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return CustomScaffold(
      title: isEdit ? 'Edit User' : 'Register User',
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 30),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(scheme),

                  16.verticalSpace,

                  _buildSection(
                    scheme,
                    icon: Icons.person_outline_rounded,
                    title: 'Personal Information',
                    subtitle: 'Basic user details',
                    children: [
                      _buildFormField(
                        controller: nameCtrl,
                        label: 'Full Name',
                        icon: Icons.person_outline_rounded,
                        hintText: 'Enter full name',
                        isRequired: true,
                        keyboardType: TextInputType.text,
                        inputFormatters: FormValidators.textOnlyFormatter,
                      ),
                      10.verticalSpace,
                      _buildFormField(
                        controller: emailCtrl,
                        label: 'Email Address',
                        icon: Icons.email_outlined,
                        hintText: 'Enter email address',
                        isRequired: true,
                        keyboardType: TextInputType.emailAddress,
                        validator: FormValidators.validateEmail,
                        inputFormatters: AppInputFormatters.emailFormatter,
                      ),
                      10.verticalSpace,
                      _buildFormField(
                        controller: phoneCtrl,
                        label: 'Phone Number',
                        icon: Icons.phone_outlined,
                        hintText: 'Enter phone number',
                        isRequired: true,
                        keyboardType: TextInputType.phone,
                        validator: FormValidators.validateMobile,
                        inputFormatters: AppInputFormatters.mobileFormatter,
                      ),
                    ],
                  ),

                  14.verticalSpace,

                  _buildSection(
                    scheme,
                    icon: Icons.business_outlined,
                    title: 'Company & Address',
                    subtitle: 'Organization and location details',
                    children: [
                      _buildFormField(
                        controller: companyCtrl,
                        label: 'Company',
                        icon: Icons.business_outlined,
                        hintText: 'Enter company name',
                        isRequired: false,
                      ),
                      10.verticalSpace,
                      _buildFormField(
                        controller: addressCtrl,
                        label: 'Address',
                        icon: Icons.location_on_outlined,
                        hintText: 'Enter full address',
                        isRequired: false,
                        keyboardType: TextInputType.multiline,
                        maxLines: 3,
                      ),
                    ],
                  ),

                  14.verticalSpace,

                  _buildSection(
                    scheme,
                    icon: Icons.lock_outline_rounded,
                    title: 'Security',
                    subtitle: 'Set your secure passcode',
                    children: [
                      _buildSecurityHint(scheme),

                      12.verticalSpace,

                      _buildFormField(
                        controller: passwordCtrl,
                        label: 'Password',
                        icon: Icons.lock_outline_rounded,
                        hintText: 'Enter password',
                        isRequired: true,
                        obscureText: _isPasswordHidden,
                        keyboardType: TextInputType.number,
                        validator: FormValidators.validatePasscode,
                        inputFormatters: AppInputFormatters.passcodeFormatter,
                        onToggleVisibility: () {
                          setState(() {
                            _isPasswordHidden = !_isPasswordHidden;
                          });
                        },
                      ),

                      10.verticalSpace,

                      _buildFormField(
                        controller: confirmPasswordCtrl,
                        label: 'Confirm Password',
                        icon: Icons.verified_user_outlined,
                        hintText: 'Re-enter password',
                        isRequired: true,
                        obscureText: _isConfirmPasswordHidden,
                        keyboardType: TextInputType.number,
                        validator: FormValidators.validatePasscode,
                        inputFormatters: AppInputFormatters.passcodeFormatter,
                        matchController: passwordCtrl,
                        onToggleVisibility: () {
                          setState(() {
                            _isConfirmPasswordHidden =
                                !_isConfirmPasswordHidden;
                          });
                        },
                      ),
                    ],
                  ),

                  20.verticalSpace,

                  _buildActionButton(scheme),

                  8.verticalSpace,
                ],
              ),
            ),
          ),

          if (_isSaving) _buildLoadingOverlay(scheme),
        ],
      ),
    );
  }

  Widget _buildHeader(ColorScheme scheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary.withValues(alpha: 0.11),
            scheme.primary.withValues(alpha: 0.025),
          ],
        ),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isEdit
                  ? Icons.manage_accounts_rounded
                  : Icons.person_add_alt_1_rounded,
              color: scheme.primary,
              size: 23,
            ),
          ),

          12.horizontalSpace,

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEdit ? 'Update User' : 'Create User',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                3.verticalSpace,

                Text(
                  isEdit
                      ? 'Update user information and security'
                      : 'Add a new user to your system',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    height: 1.35,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.62),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    ColorScheme scheme, {
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: scheme.primary),
              ),

              11.horizontalSpace,

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    2.verticalSpace,

                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 9.5,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.56),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          13.verticalSpace,

          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.24),
          ),

          12.verticalSpace,

          ...children,
        ],
      ),
    );
  }

  Widget _buildSecurityHint(ColorScheme scheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.09)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 17,
            color: scheme.primary.withValues(alpha: 0.75),
          ),

          8.horizontalSpace,

          Expanded(
            child: Text(
              'Use a secure passcode for authentication.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 9.5,
                height: 1.3,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.68),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(ColorScheme scheme) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _submit,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.primary.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isEdit ? Icons.save_rounded : Icons.person_add_alt_1_rounded,
              size: 19,
            ),

            8.horizontalSpace,

            Text(
              isEdit ? 'Update User' : 'Register User',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay(ColorScheme scheme) {
    return Positioned.fill(
      child: AbsorbPointer(
        child: Container(
          color: Colors.black.withValues(alpha: 0.30),
          alignment: Alignment.center,
          child: Container(
            width: 185,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 34,
                  width: 34,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: scheme.primary,
                  ),
                ),

                12.verticalSpace,

                Text(
                  isEdit ? 'Updating user...' : 'Creating user...',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
                ),

                4.verticalSpace,

                Text(
                  'Please wait',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 9.5,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.58),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hintText,
    required bool isRequired,
    bool obscureText = false,
    VoidCallback? onToggleVisibility,
    TextEditingController? matchController,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      minLines: 1,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textInputAction: maxLines > 1
          ? TextInputAction.newline
          : TextInputAction.next,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      decoration: InputDecoration(
        labelText: isRequired ? '$label *' : label,
        hintText: hintText,
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 4, right: 4),
          child: Icon(
            icon,
            size: 19,
            color: scheme.primary.withValues(alpha: 0.70),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 46,
          minHeight: 46,
        ),
        suffixIcon: onToggleVisibility == null
            ? null
            : IconButton(
                splashRadius: 20,
                icon: Icon(
                  obscureText
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 19,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                ),
                onPressed: onToggleVisibility,
              ),
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.22),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 13,
        ),
        labelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
        ),
        hintStyle: TextStyle(
          fontSize: 11,
          color: scheme.onSurfaceVariant.withValues(alpha: 0.40),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.30),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.30),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: scheme.primary.withValues(alpha: 0.70),
            width: 1.2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.error.withValues(alpha: 0.55)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.error, width: 1.2),
        ),
        errorStyle: TextStyle(
          fontSize: 9.5,
          color: scheme.error,
          fontWeight: FontWeight.w500,
        ),
      ),
      validator: (value) {
        if (isRequired && (value == null || value.trim().isEmpty)) {
          return 'Required field';
        }

        if (validator != null) {
          final result = validator(value);

          if (result != null) {
            return result;
          }
        }

        if (matchController != null && value != matchController.text) {
          return 'Passwords do not match';
        }

        return null;
      },
    );
  }
}
