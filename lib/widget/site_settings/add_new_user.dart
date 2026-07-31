import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/settings/show_panel_user_list.dart';
import '../../cubits/panel_user_setting/panel_user_setting_cubit.dart';
import '../../db/db_model/settings_model/panel_user_model.dart';

class AddNewUsersPage extends StatefulWidget {
  final String simNumber;
  final int panelId;

  const AddNewUsersPage({
    super.key,
    required this.panelId,
    required this.simNumber,
  });

  @override
  State<AddNewUsersPage> createState() => _AddNewUsersPageState();
}

class _AddNewUsersPageState extends State<AddNewUsersPage> {
  static const int maxUsers = 5;
  final List<UserFormModel> users = [];
  final List<String> userRoles = [
    "DISABLE",
    "ADMIN",
    "ONLY_ARM",
    "ONLY_DISARM",
    'ARM_DISARM',
  ];
  final List<int> numberOptions = [0, 1, 2, 3, 4, 5];

  bool _loadedFromDb = false;
  StreamSubscription<PanelUserUpdateEvent>? _liveUpdateSub;

  /// Every panel owns a fixed block of [maxUsers] panelCode slots:
  ///   panel 0 -> codes 0-4, panel 1 -> codes 5-9, panel 2 -> codes 10-14, ...
  /// Both loading and saving MUST use this same formula, or saved users
  /// will not be found again on the next load (and may collide with
  /// another panel's codes).
  int _blockStart() => widget.panelId * maxUsers;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PanelUserCubit>().loadUsers(widget.simNumber);
    });

    _liveUpdateSub = PanelUserUpdateService().onUserUpdated.listen((event) {
      if (!mounted) return;
      final blockStart = widget.panelId * maxUsers;
      final blockEnd = blockStart + maxUsers - 1;
      if (event.userIndex >= blockStart && event.userIndex <= blockEnd) {
        context.read<PanelUserCubit>().loadUsers(widget.simNumber);
      }
    });
  }

  @override
  void dispose() {
    _liveUpdateSub?.cancel();
    for (final u in users) {
      u.dispose();
    }
    super.dispose();
  }

  void _populateFromDb(List<PanelUserModel> dbUsers) {
    debugPrint('_populateFromDb called');
    final blockStart = widget.panelId * maxUsers;
    final blockEnd = blockStart + maxUsers - 1;

    // Initialize exactly 5 forms (maxUsers)
    final List<UserFormModel> newForms = List.generate(
      maxUsers,
      (index) => UserFormModel(),
    );

    // Map database users to their relative positions (0-4)
    for (final u in dbUsers) {
      if (u.panelCode != null &&
          u.panelCode! >= blockStart &&
          u.panelCode! <= blockEnd) {
        final relativeIndex = u.panelCode! - blockStart;
        if (relativeIndex >= 0 && relativeIndex < maxUsers) {
          final form = newForms[relativeIndex];
          form.name.text = u.name ?? '';
          form.phone.text = u.phoneNo;
          form.userType = (u.userType != null && userRoles.contains(u.userType))
              ? u.userType
              : null;
          form.senderValue = (u.userTypeIndex ?? 0).clamp(0, 5);
          form.receiverValue = (int.tryParse(u.receiverGroup ?? '0') ?? 0)
              .clamp(0, 6);
        }
      }
    }

    setState(() {
      // Dispose old forms to prevent leaks
      for (final u in users) {
        u.dispose();
      }
      users
        ..clear()
        ..addAll(newForms);
      debugPrint('Final users list count: ${users.length}');
    });
  }

  void _addUser() {
    if (users.length >= maxUsers) {
      _showMsg("Maximum $maxUsers users allowed");
      return;
    }
    setState(() => users.add(UserFormModel()));
  }

  void _removeUser(int index) {
    final removed = users[index];
    setState(() => users.removeAt(index));
    removed.dispose();
  }

  bool _validate() {
    for (int i = 0; i < users.length; i++) {
      final u = users[i];
      final hasAnyInput =
          u.name.text.trim().isNotEmpty ||
          u.phone.text.trim().isNotEmpty ||
          u.userType != null;

      // A completely untouched slot is allowed (treated as "no user here").
      if (!hasAnyInput) continue;

      if (u.name.text.trim().isEmpty) {
        _showMsg("Please enter a name for User ${i + 1}");
        return false;
      }
      if (u.phone.text.trim().length != 10) {
        _showMsg("Phone number for User ${i + 1} must be 10 digits");
        return false;
      }
      if (u.userType == null) {
        _showMsg("Please select a role for User ${i + 1}");
        return false;
      }
    }
    return true;
  }

  void _submitUsers() async {
    // for (int i = 0; i < users.length; i++) {
    //   final u = users[i];
    //   if (u.name.text.trim().isEmpty ||
    //       u.phone.text.length != 10 ||
    //       u.userType == null) {
    //     _showMsg("Please fill all fields for User ${i + 1}");
    //     return;
    //   }
    // }

    try {
      final panelCubit = context.read<PanelUserCubit>();

      final List<PanelUserModel> newUsers = users.asMap().entries.map((entry) {
        final position = entry.key; // 0..4 within this block
        final u = entry.value;
        final absoluteIndex = (widget.panelId * maxUsers) + position; // 0..49

        return PanelUserModel(
          panelCode: absoluteIndex,
          // unique per user (DB code_id)
          panelSimNumber: widget.simNumber.trim(),
          name: u.name.text.trim(),
          phoneNo: u.phone.text.trim(),
          userType: widget.panelId == 0 && entry.key == 0
              ? userRoles[1]
              : u.userType,
          userTypeIndex: widget.panelId == 0 && entry.key == 0
              ? 1
              : (userRoles.indexOf((u.userType ?? '0'))).clamp(0, 5),
          receiverGroup: u.receiverValue.toString(),
          createdAt: DateTime.now().toString(),
        );
      }).toList();

      await panelCubit.sendFullUSPForAllCodes(
        userGroupCode: '${_blockStart()}', // unchanged — raw SMS block command
        simNumber: widget.simNumber,
        users: newUsers,
      );
      _showMsg("All users added successfully");
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showMsg("Error saving users: $e");
    }
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(msg)),
          ],
        ),
        backgroundColor: msg.contains("success")
            ? Colors.green
            : Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.fixed,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Color _cardBgColor(BuildContext context, int colorIndex) {
    final scheme = Theme.of(context).colorScheme;
    final List<Color> bases = [
      scheme.primary,
      scheme.secondary,
      Colors.teal,
      Colors.orange,
    ];
    return bases[colorIndex % bases.length].commonOpacity(0.08);
  }

  Color _iconAccentColor(BuildContext context, int colorIndex) {
    final scheme = Theme.of(context).colorScheme;
    final List<Color> accents = [
      scheme.primary,
      scheme.secondary,
      Colors.teal,
      Colors.orange,
    ];
    return accents[colorIndex % accents.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return BlocConsumer<PanelUserCubit, PanelUserState>(
      // Only react to the initial load — ignore states triggered by later actions.
      listenWhen: (prev, curr) => curr is PanelUserLoaded,
      listener: (context, state) {
        if (state is PanelUserLoaded) {
          _loadedFromDb = true;

          _populateFromDb(state.users);
        }
      },
      builder: (context, state) {
        final isLoading = state is PanelUserLoading && !_loadedFromDb;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: true,
            title: const Text(
              "Add New Users",
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            elevation: 0,
            centerTitle: true,
          ),
          body: isLoading
              ? const Center(child: CircularProgressIndicator())
              : SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ListView(
                            children: [
                              15.verticalSpace,
                              Container(
                                margin: EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  color: theme.colorScheme.background,
                                  boxShadow: [
                                    BoxShadow(
                                      color: scheme.shadow.commonOpacity(0.08),
                                      blurRadius: 3,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: scheme.primary.commonOpacity(
                                            0.12,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.group_add_rounded,
                                          color: scheme.primary,
                                          size: 28,
                                        ),
                                      ),
                                      16.horizontalSpace,
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              "Add Team Members",
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: scheme.onSurface,
                                              ),
                                            ),
                                            Text(
                                              "Add up to $maxUsers users at once",
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: scheme.onSurface
                                                    .commonOpacity(0.6),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              15.verticalSpace,

                              // ── User Cards ─────────────────────────────
                              ...users.asMap().entries.map((entry) {
                                final index = entry.key;
                                final user = entry.value;
                                return _userCard(
                                  index: index,
                                  user: user,
                                  onRemove: users.length > 1
                                      ? () => _removeUser(index)
                                      : null,
                                );
                              }),

                              // ── Add Another User Button ────────────────
                              if (users.length < maxUsers)
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  child: Card(
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      side: BorderSide(
                                        color: scheme.primary.commonOpacity(
                                          0.35,
                                        ),
                                        width: 1.5,
                                      ),
                                    ),
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: _addUser,
                                      borderRadius: BorderRadius.circular(16),
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: scheme.primary
                                                    .commonOpacity(0.12),
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                Icons.add_rounded,
                                                color: scheme.primary,
                                                size: 20,
                                              ),
                                            ),
                                            12.horizontalSpace,
                                            Text(
                                              "Add Another User",
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: scheme.primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                              140.verticalSpace,
                            ],
                          ),
                        ),
                        Positioned(
                          bottom: 20,
                          left: 10,
                          right: 10,
                          child: Column(
                            children: [
                              10.verticalSpace,
                              // ── Counter ─────────────────────────────────
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.surface,
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: scheme.shadow.commonOpacity(
                                            0.08,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: RichText(
                                      text: TextSpan(
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: scheme.onSurface.commonOpacity(
                                            0.7,
                                          ),
                                        ),
                                        children: [
                                          TextSpan(
                                            text: '${users.length}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: scheme.primary,
                                            ),
                                          ),
                                          const TextSpan(
                                            text: ' / $maxUsers users added',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              20.verticalSpace,
                              // ── Submit Button ───────────────────────────
                              SizedBox(
                                height: 56,
                                child: ElevatedButton(
                                  onPressed: _submitUsers,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: scheme.primary,
                                    foregroundColor: scheme.onPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    elevation: 2,
                                    shadowColor: scheme.primary.commonOpacity(
                                      0.3,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.check_circle_outline_rounded,
                                      ),
                                      10.horizontalSpace,
                                      const Text(
                                        "Submit Users",
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (users.length > 1) ...[
                                        8.horizontalSpace,
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: scheme.onPrimary
                                                .commonOpacity(0.2),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Text(
                                            users.length.toString(),
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: scheme.onPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _userCard({
    required int index,
    required UserFormModel user,
    VoidCallback? onRemove,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final colorIndex = index % 4;
    final accent = _iconAccentColor(context, colorIndex);
    final cardBg = _cardBgColor(context, colorIndex);

    return Container(
      margin: const EdgeInsets.only(bottom: 15, left: 10, right: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cardBg, scheme.surface],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.commonOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ExpansionTile(
        initiallyExpanded: true,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accent.commonOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: accent.commonOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: Icon(_getUserIcon(index), color: accent, size: 20),
            ),
            16.horizontalSpace,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    // Fixed: was `user.id - 1`, which showed "User -1" for
                    // any newly-added (unsaved) user. Use the card's
                    // position instead, which is always correct.
                    "User ${widget.panelId * maxUsers + index}",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (user.name.text.isNotEmpty)
                    Text(
                      user.name.text,
                      style: TextStyle(
                        fontSize: 14,
                        color: scheme.onSurface.commonOpacity(0.6),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        trailing: onRemove != null
            ? Visibility(
                visible: false,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: scheme.error,
                      size: 20,
                    ),
                    onPressed: onRemove,
                  ),
                ),
              )
            : Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: scheme.surfaceVariant,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_outline_rounded,
                  color: scheme.onSurfaceVariant.commonOpacity(0.5),
                  size: 20,
                ),
              ),
        childrenPadding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
        children: [
          10.verticalSpace,

          // ── Name Field ─────────────────────────────────────────
          TextField(
            controller: user.name,
            decoration: InputDecoration(
              labelText: "Full Name",
              prefixIcon: const Icon(Icons.person_outline_rounded),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: accent, width: 2),
              ),
            ),
          ),
          16.verticalSpace,

          // ── Phone Field ────────────────────────────────────────
          TextField(
            controller: user.phone,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            // Fixed: maxLength alone doesn't stop non-digit characters.
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: "Phone Number",
              prefixIcon: const Icon(Icons.phone_android),
              counterText: "",
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: accent, width: 2),
              ),
            ),
          ),
          16.verticalSpace,

          // ── Role Dropdown ──────────────────────────────────────
          DropdownButtonFormField<String>(
            value: userRoles.contains(user.userType) ? user.userType : null,
            decoration: InputDecoration(
              labelText: "User Role",
              prefixIcon: const Icon(Icons.work_outline_rounded),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: accent, width: 2),
              ),
            ),
            icon: Icon(Icons.arrow_drop_down_rounded, color: accent),
            dropdownColor: scheme.surface,
            borderRadius: BorderRadius.circular(12),
            items: [
              DropdownMenuItem(
                value: "DISABLE",
                child: Row(
                  children: [
                    Icon(
                      Icons.block_outlined,
                      color: scheme.onSurface.commonOpacity(0.5),
                      size: 20,
                    ),
                    12.horizontalSpace,
                    const Text("Disable"),
                  ],
                ),
              ),
              DropdownMenuItem(
                value: "ADMIN",
                child: Row(
                  children: [
                    Icon(
                      Icons.admin_panel_settings_outlined,
                      color: scheme.primary,
                      size: 20,
                    ),
                    12.horizontalSpace,
                    const Text("Admin"),
                  ],
                ),
              ),
              DropdownMenuItem(
                value: "ONLY_ARM",
                child: Row(
                  children: [
                    Icon(
                      Icons.build_outlined,
                      color: scheme.secondary,
                      size: 20,
                    ),
                    12.horizontalSpace,
                    const Text("ONLY ARM"),
                  ],
                ),
              ),
              DropdownMenuItem(
                value: "ONLY_DISARM",
                child: Row(
                  children: [
                    Icon(
                      Icons.build_outlined,
                      color: scheme.secondary,
                      size: 20,
                    ),
                    12.horizontalSpace,
                    const Text("ONLY DISARM"),
                  ],
                ),
              ),
              DropdownMenuItem(
                value: "ARM_DISARM",
                child: Row(
                  children: [
                    Icon(
                      Icons.download_outlined,
                      color: scheme.tertiary,
                      size: 20,
                    ),
                    12.horizontalSpace,
                    const Text("ARM + DISARM"),
                  ],
                ),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                final roleIndex = userRoles.indexOf(value);
                setState(() {
                  user.userType = value;
                  user.senderValue = roleIndex;
                });
              }
            },
          ),
          16.verticalSpace,

          // ── Receiver Group Dropdown ────────────────────────────
          DropdownButtonFormField<int>(
            value: user.receiverValue,
            decoration: InputDecoration(
              labelText: "Selection Level",
              prefixIcon: const Icon(Icons.pin_outlined),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: accent, width: 2),
              ),
            ),
            icon: Icon(Icons.arrow_drop_down_rounded, color: accent),
            dropdownColor: scheme.surface,
            borderRadius: BorderRadius.circular(12),
            items: numberOptions.map((int value) {
              return DropdownMenuItem<int>(
                value: value,
                child: Text(
                  "Group $value",
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              );
            }).toList(),
            onChanged: (int? newValue) {
              if (newValue != null) {
                setState(() => user.receiverValue = newValue);
              }
            },
          ),
        ],
      ),
    );
  }

  IconData _getUserIcon(int index) {
    final icons = [
      Icons.person_outline_rounded,
      Icons.person_2_outlined,
      Icons.person_3_outlined,
      Icons.person_4_outlined,
      Icons.person_outline_rounded,
    ];
    return icons[index % icons.length];
  }
}

/* ---------------- MODEL ---------------- */

class UserFormModel {
  final TextEditingController name = TextEditingController();
  final TextEditingController phone = TextEditingController();
  String? userType;
  int senderValue = 0;
  int receiverValue = 0;
  int id = 0;

  void dispose() {
    name.dispose();
    phone.dispose();
  }
}
