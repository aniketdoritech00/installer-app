import 'package:di_cqur/cubits/user/user_cubit.dart';
import 'package:di_cqur/repository/auth_db_service.dart';
import 'package:di_cqur/utils/input_formater.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../db/db_model/user_model.dart';

class UserFormPage extends StatefulWidget {
  final UserModel? user;
  final VoidCallback? onRegistered;
  const UserFormPage({super.key, this.user , this.onRegistered});

  @override
  State<UserFormPage> createState() => _UserFormPageState();
}

class _UserFormPageState extends State<UserFormPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController nameCtrl;
  late TextEditingController userIdCtrl;
  late TextEditingController emailCtrl;
  late TextEditingController phoneCtrl;
  late TextEditingController companyCtrl;
  late TextEditingController addressCtrl;
  late TextEditingController passwordCtrl;
  late TextEditingController confirmPasswordCtrl;

  bool _isPasswordHidden = true;
  bool _isConfirmPasswordHidden = true;

  @override
  void initState() {
    super.initState();
    userIdCtrl = TextEditingController(text: widget.user?.userId ?? '');
    nameCtrl = TextEditingController(text: widget.user?.name ?? '');
    emailCtrl = TextEditingController(text: widget.user?.email ?? '');
    phoneCtrl = TextEditingController(text: widget.user?.phoneNo ?? '');
    companyCtrl = TextEditingController(text: widget.user?.company ?? '');
    addressCtrl = TextEditingController(text: widget.user?.address ?? '');
    passwordCtrl = TextEditingController(text: widget.user?.password ?? '');
    confirmPasswordCtrl =
        TextEditingController(text: widget.user?.password ?? '');
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    companyCtrl.dispose();
    addressCtrl.dispose();
    passwordCtrl.dispose();
    confirmPasswordCtrl.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) {
      _showMessage('Please fill all required fields', isError: true);
      return;
    }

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
      if (widget.user == null) {
         context.read<UserCubit>().addUser(user);
        // _confirmPasscode();
        //
        // widget.onRegistered?.call();
        // _showMessage('User added successfully', isError: false);
        final saved = await _confirmPasscode();

        if (!saved) return;

        widget.onRegistered?.call();

        _showMessage(
          'User added successfully',
          isError: false,
        );
      } else {
        context.read<UserCubit>().updateUser(user);
        _confirmPasscode();
        _showMessage('User updated successfully', isError: false);
      }

      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      _showMessage('Error: $e', isError: true);
    }
  }
  Future<bool> _confirmPasscode() async {
    if (passwordCtrl.text.trim() != confirmPasswordCtrl.text.trim()) {
      _showMessage('Passcodes do not match', isError: true);
      return false;
    }

    await AuthDbService.savePasscodeAndEnableBiometric(
      passwordCtrl.text.trim(),
    );

    return true;
  }
  // void _confirmPasscode() async {
  //   if (passwordCtrl.text.trim() != confirmPasswordCtrl.text.trim()) {
  //     _showMessage('Passcodes do not match', isError: true);
  //     return;
  //   }
  //   await AuthDbService.savePasscodeAndEnableBiometric(passwordCtrl.text.trim());
  // }

  void _showMessage(String message, {required bool isError}) {
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: theme.colorScheme.onPrimary,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError
            ? theme.colorScheme.error
            : theme.colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.user != null;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(isEdit ? 'Edit User' : 'Register User'),
      ),
      body: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                theme.colorScheme.primary.withOpacity(0.06),
                theme.scaffoldBackgroundColor,
              ],
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    margin: const EdgeInsets.only(bottom: 32),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color:
                          theme.colorScheme.primary.withOpacity(0.15),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor:
                          theme.colorScheme.primary.withOpacity(0.15),
                          child: Icon(
                            isEdit
                                ? Icons.edit_rounded
                                : Icons.person_add_rounded,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            isEdit
                                ? 'Update User Details'
                                : 'Add New User',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                  ),

                  _buildFormField(
                    controller: nameCtrl,
                    label: 'Full Name',
                    icon: Icons.person_outline,
                    hintText: 'Enter full name',
                    isRequired: true,
                    keyboardType: TextInputType.text,
                    inputFormatters: FormValidators.textOnlyFormatter
                  ),

                  const SizedBox(height: 20),

                  _buildFormField(
                    controller: emailCtrl,
                    label: 'Email Address',
                    icon: Icons.email_outlined,
                    hintText: 'Enter email',
                    isRequired: true,
                    keyboardType: TextInputType.emailAddress,
                    validator: FormValidators.validateEmail,
                    inputFormatters: AppInputFormatters.emailFormatter,
                  ),

                  const SizedBox(height: 20),

                  _buildFormField(
                    controller: phoneCtrl,
                    label: 'Phone Number',
                    icon: Icons.phone_outlined,
                    hintText: 'Enter phone',
                    isRequired: true,
                    keyboardType: TextInputType.phone,
                    validator: FormValidators.validateMobile,
                    inputFormatters: AppInputFormatters.mobileFormatter,
                  ),

                  // const SizedBox(height: 20),
                  //
                  // _buildFormField(
                  //   controller: userIdCtrl,
                  //   label: 'User ID',
                  //   icon: Icons.verified_user,
                  //   hintText: 'Enter user ID',
                  //   isRequired: false,
                  // ),

                  const SizedBox(height: 20),

                  _buildFormField(
                    controller: companyCtrl,
                    label: 'Company',
                    icon: Icons.business_outlined,
                    hintText: 'Company name',
                    isRequired: false,
                  ),

                  const SizedBox(height: 20),

                  _buildFormField(
                    controller: addressCtrl,
                    label: 'Address',
                    icon: Icons.location_on_outlined,
                    hintText: 'Full address',
                    keyboardType: TextInputType.multiline,
                    isRequired: false,
                    maxLines: 3,
                  ),

                  const SizedBox(height: 20),

                  _buildFormField(
                    controller: passwordCtrl,
                    label: 'Password',
                    icon: Icons.lock_outline,
                    hintText: 'Enter password',
                    isRequired: true,
                    obscureText: _isPasswordHidden,
                    keyboardType: TextInputType.number,
                    validator: FormValidators.validatePasscode,
                    inputFormatters: AppInputFormatters.passcodeFormatter,
                    onToggleVisibility: () =>
                        setState(() => _isPasswordHidden = !_isPasswordHidden),
                  ),

                  const SizedBox(height: 20),

                  _buildFormField(
                    controller: confirmPasswordCtrl,
                    label: 'Confirm Password',
                    icon: Icons.lock,
                    hintText: 'Re-enter password',
                    isRequired: true,
                    obscureText: _isConfirmPasswordHidden,
                    keyboardType: TextInputType.number,
                    validator: FormValidators.validatePasscode,
                    inputFormatters: AppInputFormatters.passcodeFormatter,
                    matchController: passwordCtrl,
                    onToggleVisibility: () => setState(
                            () => _isConfirmPasswordHidden =
                        !_isConfirmPasswordHidden),
                  ),

                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _submit,
                      child: Text(
                        isEdit ? 'Update User' : 'Register User',
                      ),
                    ),
                  ),
                ],
              ),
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
    final theme = Theme.of(context);

    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      minLines: 1,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: isRequired ? '$label *' : label,
        hintText: hintText,
        prefixIcon: Icon(icon, color: theme.colorScheme.primary),
        suffixIcon: onToggleVisibility == null
            ? null
            : IconButton(
          icon: Icon(
            obscureText
                ? Icons.visibility_off
                : Icons.visibility,
          ),
          onPressed: onToggleVisibility,
        ),
      ),
      validator: (value) {

        /// Required validation
        if (isRequired && (value == null || value.isEmpty)) {
          return 'Required field';
        }

        /// Custom validator (like passcode validation)
        if (validator != null) {
          final result = validator(value);
          if (result != null) return result;
        }

        /// Match password validation
        if (matchController != null && value != matchController.text) {
          return 'Passwords do not match';
        }

        return null;
      },

    );
  }
}