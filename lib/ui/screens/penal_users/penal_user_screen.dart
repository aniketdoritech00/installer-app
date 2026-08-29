import 'dart:ui';
import 'package:di_cqur/ui/screens/penal_users/widgets/add_user_widget.dart';
import 'package:di_cqur/ui/screens/penal_users/widgets/show_user_details.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/ui/screens/show_panel_user/show_panel_user_list.dart';
import '../../../cubits/panel_user_setting/panel_user_setting_cubit.dart';
import '../../../db/db_model/settings_model/panel_user_model.dart';

class PenalUserScreen extends StatefulWidget {
  final String simNumber;
  final int panelId;

  const PenalUserScreen({
    super.key,
    required this.panelId,
    required this.simNumber,
  });

  @override
  State<PenalUserScreen> createState() => _PenalUserScreenState();
}

class _PenalUserScreenState extends State<PenalUserScreen> {
  static const int maxUsers = 5;

  static const List<String> userRoles = [
    'DISABLE',
    'ADMIN',
    'ONLY_ARM',
    'ONLY_DISARM',
    'ARM_DISARM',
  ];

  final List<UserFormModel> users = [];

  StreamSubscription<PanelUserUpdateEvent>? _liveUpdateSub;

  bool _loadedFromDb = false;
  bool _isSaving = false;

  int _blockStart() {
    return widget.panelId * maxUsers;
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<PanelUserCubit>().loadUsers(widget.simNumber);
    });

    _liveUpdateSub = PanelUserUpdateService().onUserUpdated.listen(
      _handleLiveUpdate,
    );
  }

  void _handleLiveUpdate(PanelUserUpdateEvent event) {
    if (!mounted) return;

    final start = _blockStart();
    final end = start + maxUsers - 1;

    if (event.userIndex >= start && event.userIndex <= end) {
      context.read<PanelUserCubit>().loadUsers(widget.simNumber);
    }
  }

  @override
  void dispose() {
    _liveUpdateSub?.cancel();

    for (final user in users) {
      user.dispose();
    }

    super.dispose();
  }

  void _populateFromDb(List<PanelUserModel> dbUsers) {
    final blockStart = _blockStart();
    final blockEnd = blockStart + maxUsers - 1;

    final newForms = List.generate(maxUsers, (_) => UserFormModel());

    for (final dbUser in dbUsers) {
      final code = dbUser.panelCode;

      if (code == null || code < blockStart || code > blockEnd) {
        continue;
      }

      final relativeIndex = code - blockStart;

      if (relativeIndex < 0 || relativeIndex >= maxUsers) {
        continue;
      }

      final form = newForms[relativeIndex];

      form.name.text = dbUser.name ?? '';
      form.phone.text = dbUser.phoneNo;

      if (dbUser.userType != null && userRoles.contains(dbUser.userType)) {
        form.userType = dbUser.userType;
      }

      form.senderValue = (dbUser.userTypeIndex ?? 0).clamp(0, 5);

      form.receiverValue = (int.tryParse(dbUser.receiverGroup ?? '0') ?? 0)
          .clamp(0, 5);
    }

    for (final user in users) {
      user.dispose();
    }

    setState(() {
      users
        ..clear()
        ..addAll(newForms);

      _loadedFromDb = true;
    });
  }

  void _addUser() {
    if (users.length >= maxUsers) {
      _showMessage('Maximum $maxUsers users are allowed.', isError: true);
      return;
    }

    setState(() {
      users.add(UserFormModel());
    });
  }

  bool _hasInput(UserFormModel user) {
    return user.name.text.trim().isNotEmpty ||
        user.phone.text.trim().isNotEmpty ||
        user.userType != null;
  }

  bool _validateUsers() {
    for (int index = 0; index < users.length; index++) {
      final user = users[index];

      if (!_hasInput(user)) {
        continue;
      }

      final name = user.name.text.trim();
      final phone = user.phone.text.trim();

      if (name.isEmpty) {
        _showMessage(
          'Please enter a name for User ${index + 1}.',
          isError: true,
        );
        return false;
      }

      if (phone.length != 10) {
        _showMessage(
          'Phone number for User ${index + 1} must contain 10 digits.',
          isError: true,
        );
        return false;
      }

      if (user.userType == null) {
        _showMessage(
          'Please select a role for User ${index + 1}.',
          isError: true,
        );
        return false;
      }
    }

    return true;
  }

  Future<void> _submitUsers() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();

    if (!_validateUsers()) {
      return;
    }

    final hasUsers = users.any(_hasInput);

    if (!hasUsers) {
      _showMessage('Please add at least one user.', isError: true);
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final panelCubit = context.read<PanelUserCubit>();

      final newUsers = users.asMap().entries.map((entry) {
        final position = entry.key;
        final user = entry.value;

        final absoluteIndex = _blockStart() + position;

        final isPrimaryAdmin = widget.panelId == 0 && position == 0;

        final role = isPrimaryAdmin ? 'ADMIN' : user.userType;

        final roleIndex = isPrimaryAdmin
            ? 1
            : userRoles.indexOf(role ?? 'DISABLE');

        return PanelUserModel(
          panelCode: absoluteIndex,
          panelSimNumber: widget.simNumber.trim(),
          name: user.name.text.trim(),
          phoneNo: user.phone.text.trim(),
          userType: role,
          userTypeIndex: roleIndex.clamp(0, 5),
          receiverGroup: user.receiverValue.toString(),
          createdAt: DateTime.now().toString(),
        );
      }).toList();

      await panelCubit.sendFullUSPForAllCodes(
        userGroupCode: '${_blockStart()}',
        simNumber: widget.simNumber,
        users: newUsers,
      );

      if (!mounted) return;

      _showMessage('Users added successfully.', isSuccess: true);

      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (error) {
      if (!mounted) return;

      _showMessage('Unable to save users. Please try again.', isError: true);

      debugPrint('PenalUserScreen save error: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showMessage(
    String message, {
    bool isError = false,
    bool isSuccess = false,
  }) {
    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          elevation: 4,
          backgroundColor: isError
              ? scheme.error
              : isSuccess
              ? Colors.green.shade600
              : scheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : isSuccess
                    ? Icons.check_circle_outline_rounded
                    : Icons.info_outline_rounded,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return BlocConsumer<PanelUserCubit, PanelUserState>(
      listenWhen: (previous, current) {
        // 🔹 Only listen if the update is for THIS specific SIM number
        final cleanedIncoming = AppPreferences.normalizePhone(current.lastUpdatedPhone ?? '');
        final cleanedCurrent = AppPreferences.normalizePhone(widget.simNumber);
        
        return current is PanelUserLoaded && cleanedIncoming == cleanedCurrent;
      },
      listener: (context, state) {
        if (state is PanelUserLoaded) {
          _populateFromDb(state.users);
        }
      },
      builder: (context, state) {
        final cleanedIncoming = AppPreferences.normalizePhone(state.lastUpdatedPhone ?? '');
        final cleanedCurrent = AppPreferences.normalizePhone(widget.simNumber);
        final isForThisSite = cleanedIncoming == cleanedCurrent;

        final isInitialLoading = state is PanelUserLoading && !_loadedFromDb && isForThisSite;

        return CustomScaffold(
          title: AppUtils.isUser ? 'Users Details' : 'Add Users',
          body: isInitialLoading
              ? Center(child: CircularProgressIndicator(color: scheme.primary))
              : Stack(
                  children: [
                    Positioned.fill(
                      child: ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 155),
                        children: [
                          if (!AppUtils.isUser) ...[
                            _buildHeader(scheme),
                            const SizedBox(height: 16),
                          ],
                          _buildUserList(),
                          if (users.length < maxUsers) ...[
                            const SizedBox(height: 2),
                            _buildAddUserButton(scheme),
                          ],
                        ],
                      ),
                    ),

                    if (!AppUtils.isUser) _buildBottomAction(scheme),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildHeader(ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.045),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              Icons.group_add_rounded,
              color: scheme.primary,
              size: 26,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add Team Members',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Configure up to $maxUsers panel users',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.70),
                  ),
                ),
              ],
            ),
          ),
          _buildCountBadge(scheme),
        ],
      ),
    );
  }

  Widget _buildCountBadge(ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '${users.length}/$maxUsers',
        style: TextStyle(
          color: scheme.primary,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildUserList() {
    return Column(
      children: [
        for (int index = 0; index < users.length; index++)
          AppUtils.isUser
              ? ShowUserDetails(
                  index: index,
                  user: users[index],
                  panelId: widget.panelId,
                )
              : AddUserWidget(
                  index: index,
                  user: users[index],
                  panelId: widget.panelId,
                ),
      ],
    );
  }

  Widget _buildAddUserButton(ColorScheme scheme) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _addUser,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          height: 54,
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.055),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.add_rounded, color: scheme.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                'Add Another User',
                style: TextStyle(
                  color: scheme.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomAction(ColorScheme scheme) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Positioned(
      left: 12,
      right: 12,
      bottom: 12,
      child: SafeArea(
        top: false,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: 74,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: isDark ? 0.72 : 0.78),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: scheme.onSurface.withValues(
                    alpha: isDark ? 0.10 : 0.08,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: scheme.shadow.withValues(
                      alpha: isDark ? 0.22 : 0.10,
                    ),
                    blurRadius: 24,
                    spreadRadius: -4,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _buildGlassUserCount(scheme),
                  const SizedBox(width: 12),
                  Expanded(child: _buildGlassSaveButton(scheme)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassUserCount(ColorScheme scheme) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.people_alt_outlined,
              size: 18,
              color: scheme.primary,
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${users.length}/$maxUsers',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              Text(
                'Users',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGlassSaveButton(ColorScheme scheme) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _submitUsers,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: scheme.primary.withValues(alpha: 0.92),
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.primary.withValues(alpha: 0.45),
          disabledForegroundColor: scheme.onPrimary.withValues(alpha: 0.70),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: animation, child: child),
            );
          },
          child: _isSaving
              ? const SizedBox(
                  key: ValueKey('loading'),
                  height: 21,
                  width: 21,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.3,
                    color: Colors.white,
                  ),
                )
              : const Row(
                  key: ValueKey('save'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_rounded, size: 21),
                    SizedBox(width: 7),
                    Text(
                      'Save Users',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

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
