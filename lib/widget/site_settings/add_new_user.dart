import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
  final List<String> userRoles = ["DISABLE", "ADMIN", "INSTALLER", "RECEIVER"];
  final List<int> numberOptions = [0, 1, 2, 3];

  bool _loadedFromDb = false;

  // ── Populate cards from DB users ──────────────────────────────────────────
  // void _populateFromDb(List<PanelUserModel> dbUsers) {
  //   final newForms = dbUsers.where((u) => u.panelCode == widget.panelId).map((
  //     u,
  //   ) {
  //     final form = UserFormModel();
  //     form.name.text = u.name ?? '';
  //     form.phone.text = u.phoneNo ?? '';
  //     form.userType = (u.userType != null && userRoles.contains(u.userType))
  //         ? u.userType
  //         : null;
  //     form.senderValue = u.userTypeIndex ?? 0;
  //     form.receiverValue = int.tryParse(u.receiverGroup ?? '0') ?? 0;
  //     return form;
  //   }).toList();
  //
  //   setState(() {
  //     users
  //       ..clear()
  //       ..addAll(newForms);
  //     // Always keep at least one blank card
  //     if (users.isEmpty) users.add(UserFormModel());
  //   });
  // }
  /// New Added for updated funtionality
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
          userType: u.userType,
          userTypeIndex: userRoles.indexOf(u.userType!),
          receiverGroup: u.receiverValue.toString(),
          createdAt: DateTime.now().toString(),
        );
      }).toList();

      await panelCubit.sendFullUSPForAllCodes(
        userGroupCode: "${widget.panelId}", // unchanged — raw SMS block command
        simNumber: widget.simNumber,
        users: newUsers,
      );
      _showMsg("All users added successfully");
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showMsg("Error saving users: $e");
    }
  }

  /// New Added for updated funtionality
  void _populateFromDb(List<PanelUserModel> dbUsers) {
    debugPrint('_populateFromDb called');
    debugPrint('Total DB users: ${dbUsers.length}');
    debugPrint('Current panelId: ${widget.panelId}');

    final blockStart = widget.panelId * maxUsers;
    final blockEnd = blockStart + maxUsers - 1; // inclusive

    final filteredUsers =
        dbUsers
            .where(
              (u) =>
                  u.panelCode != null &&
                  u.panelCode! >= blockStart &&
                  u.panelCode! <= blockEnd,
            )
            .toList()
          ..sort((a, b) => (a.panelCode ?? 0).compareTo(b.panelCode ?? 0));
    final realUsers = filteredUsers.where((u) {
      final hasName = (u.name ?? '').trim().isNotEmpty;
      final hasPhone = (u.phoneNo).trim().isNotEmpty;
      return hasName || hasPhone;
    }).toList();

    debugPrint(
      'Filtered users (block $blockStart-$blockEnd): ${filteredUsers.length}, '
      'Real (non-blank) users: ${realUsers.length}',
    );

    for (final u in realUsers) {
      debugPrint(
        'User -> panelCode: ${u.panelCode}, '
        'name: ${u.name}, '
        'phone: ${u.phoneNo}, '
        'userType: ${u.userType}, '
        'senderValue: ${u.userTypeIndex}, '
        'receiverGroup: ${u.receiverGroup}',
      );
    }

    final newForms = realUsers.map((u) {
      final form = UserFormModel();
      form.name.text = u.name ?? '';
      form.phone.text = u.phoneNo;
      form.userType = (u.userType != null && userRoles.contains(u.userType))
          ? u.userType
          : null;
      form.senderValue = u.userTypeIndex ?? 0;
      form.receiverValue = int.tryParse(u.receiverGroup ?? '0') ?? 0;
      return form;
    }).toList();

    setState(() {
      users
        ..clear()
        ..addAll(newForms);
      if (users.isEmpty) {
        debugPrint('No real users found, adding blank form');
        users.add(UserFormModel());
      }

      debugPrint('Final users list count: ${users.length}');
    });
  }

  // void _populateFromDb(List<PanelUserModel> dbUsers) {
  //   debugPrint('_populateFromDb called');
  //   debugPrint('Total DB users: ${dbUsers.length}');
  //   debugPrint('Current panelId: ${widget.panelId}');
  //
  //   final blockStart = widget.panelId * maxUsers;
  //   final blockEnd = blockStart + maxUsers - 1; // inclusive
  //
  //   final filteredUsers = dbUsers
  //       .where((u) => u.panelCode != null &&
  //       u.panelCode! >= blockStart &&
  //       u.panelCode! <= blockEnd)
  //       .toList()
  //     ..sort((a, b) => (a.panelCode ?? 0).compareTo(b.panelCode ?? 0));
  //
  //   debugPrint('Filtered users count: ${filteredUsers.length} (block $blockStart-$blockEnd)');
  //
  //   for (final u in filteredUsers) {
  //     debugPrint(
  //       'User -> panelCode: ${u.panelCode}, '
  //           'name: ${u.name}, '
  //           'phone: ${u.phoneNo}, '
  //           'userType: ${u.userType}, '
  //           'senderValue: ${u.userTypeIndex}, '
  //           'receiverGroup: ${u.receiverGroup}',
  //     );
  //   }
  //
  //   final newForms = filteredUsers.map((u) {
  //     final form = UserFormModel();
  //     form.name.text = u.name ?? '';
  //     form.phone.text = u.phoneNo ?? '';
  //     form.userType = (u.userType != null && userRoles.contains(u.userType))
  //         ? u.userType
  //         : null;
  //     form.senderValue = u.userTypeIndex ?? 0;
  //     form.receiverValue = int.tryParse(u.receiverGroup ?? '0') ?? 0;
  //     return form;
  //   }).toList();
  //
  //   setState(() {
  //     users
  //       ..clear()
  //       ..addAll(newForms);
  //
  //     if (users.isEmpty) {
  //       debugPrint('No users found, adding blank form');
  //       users.add(UserFormModel());
  //     }
  //
  //     debugPrint('Final users list count: ${users.length}');
  //   });
  // }
  // void _populateFromDb(List<PanelUserModel> dbUsers) {
  //   debugPrint(' _populateFromDb called');
  //   debugPrint('Total DB users: ${dbUsers.length}');
  //   debugPrint('Current panelId: ${widget.panelId}');
  //   final panelUserId = widget.panelId.toString().padLeft(2, '0');
  //
  //   final filteredUsers = dbUsers
  //       .where((u) => u.panelCode.toString().padLeft(2, '0') == panelUserId)
  //       .toList();
  //
  //   debugPrint('Filtered users count: ${filteredUsers.length}');
  //
  //   for (final u in filteredUsers) {
  //     debugPrint(
  //       'User -> panelCode: ${u.panelCode}, '
  //       'name: ${u.name}, '
  //       'phone: ${u.phoneNo}, '
  //       'userType: ${u.userType}, '
  //       'senderValue: ${u.userTypeIndex}, '
  //       'receiverGroup: ${u.receiverGroup}',
  //     );
  //   }
  //
  //   final newForms = filteredUsers.map((u) {
  //     final form = UserFormModel();
  //
  //     form.name.text = u.name ?? '';
  //     form.phone.text = u.phoneNo ?? '';
  //     form.userType = (u.userType != null && userRoles.contains(u.userType))
  //         ? u.userType
  //         : null;
  //     form.senderValue = u.userTypeIndex ?? 0;
  //     form.receiverValue = int.tryParse(u.receiverGroup ?? '0') ?? 0;
  //
  //     debugPrint(
  //       'Created form -> '
  //       'name: ${form.name.text}, '
  //       'phone: ${form.phone.text}, '
  //       'userType: ${form.userType}, '
  //       'sender: ${form.senderValue}, '
  //       'receiver: ${form.receiverValue}',
  //     );
  //
  //     return form;
  //   }).toList();
  //
  //   setState(() {
  //     users
  //       ..clear()
  //       ..addAll(newForms);
  //
  //     if (users.isEmpty) {
  //       debugPrint('No users found, adding blank form');
  //       users.add(UserFormModel());
  //     }
  //
  //     debugPrint('Final users list count: ${users.length}');
  //   });
  // }

  void _addUser() {
    if (users.length >= maxUsers) {
      _showMsg("Maximum 5 users allowed");
      return;
    }
    setState(() => users.add(UserFormModel()));
  }

  void _removeUser(int index) {
    setState(() => users.removeAt(index));
  }

  // void _submitUsers() async {
  //   for (int i = 0; i < users.length; i++) {
  //     final u = users[i];
  //     if (u.name.text.trim().isEmpty ||
  //         u.phone.text.length != 10 ||
  //         u.userType == null) {
  //       _showMsg("Please fill all fields for User ${i + 1}");
  //       return;
  //     }
  //   }
  //
  //   try {
  //     final panelCubit = context.read<PanelUserCubit>();
  //
  //     final List<PanelUserModel> newUsers = users.map((u) {
  //       return PanelUserModel(
  //         panelCode: widget.panelId,
  //         panelSimNumber: widget.simNumber.trim(),
  //         name: u.name.text.trim(),
  //         phoneNo: u.phone.text.trim(),
  //         userType: u.userType,
  //         userTypeIndex: userRoles.indexOf(u.userType!),
  //         receiverGroup: u.receiverValue.toString(),
  //         createdAt: DateTime.now().toString(),
  //       );
  //     }).toList();
  //
  //     await panelCubit.sendFullUSPForAllCodes(
  //       userGroupCode: "${widget.panelId}",
  //       simNumber: widget.simNumber,
  //       users: newUsers,
  //     );
  //     _showMsg("All users added successfully");
  //     if (mounted) Navigator.pop(context);
  //   } catch (e) {
  //     _showMsg("Error saving users: $e");
  //   }
  // }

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
    return bases[colorIndex % bases.length].withOpacity(0.08);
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
  void initState() {
    super.initState();
    // Trigger DB load as soon as the page mounts
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PanelUserCubit>().loadUsers(widget.simNumber);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return BlocConsumer<PanelUserCubit, PanelUserState>(
      // Only react to the initial load — ignore states triggered by addUsersBulk
      listenWhen: (prev, curr) => !_loadedFromDb && curr is PanelUserLoaded,
      listener: (context, state) {
        // if (state is PanelUserLoaded) {
        //   _loadedFromDb = true;
        //   _populateFromDb(state.users);
        // }
        debugPrint('Listener triggered');
        debugPrint(' State: ${state.runtimeType}');

        if (state is PanelUserLoaded) {
          debugPrint(' PanelUserLoaded received');
          debugPrint('Users count: ${state.users.length}');
          debugPrint('Users: ${state.users}');

          _loadedFromDb = true;
          _populateFromDb(state.users);

          debugPrint('_populateFromDb completed');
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
              : Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        scheme.primary.withOpacity(0.08),
                        scheme.secondary.withOpacity(0.08),
                      ],
                    ),
                  ),
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      // ── Header card ──────────────────────────────────────
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        color: scheme.surface.withOpacity(0.9),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: scheme.primary.withOpacity(0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.group_add_rounded,
                                  color: scheme.primary,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Add Team Members",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Add up to $maxUsers users at once",
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: scheme.onSurface.withOpacity(
                                          0.6,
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

                      const SizedBox(height: 24),

                      // ── User Cards ────────────────────────────────────────
                      ...users.asMap().entries.map((entry) {
                        final index = entry.key;
                        final user = entry.value;
                        // if(user.name.text.isNotEmpty||user.phone.text.isNotEmpty||index == 0) {
                        return _userCard(
                          index: index,
                          user: user,
                          onRemove: users.length > 1
                              ? () => _removeUser(index)
                              : null,
                        );
                        // }
                        // return Container();
                      }),

                      const SizedBox(height: 20),

                      // ── Add Another User Button ───────────────────────────
                      if (users.length < maxUsers)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          child: Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: scheme.primary.withOpacity(0.35),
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
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: scheme.primary.withOpacity(0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.add_rounded,
                                        color: scheme.primary,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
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

                      const SizedBox(height: 32),

                      // ── Counter ───────────────────────────────────────────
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
                                  color: scheme.shadow.withOpacity(0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: RichText(
                              text: TextSpan(
                                style: TextStyle(
                                  fontSize: 14,
                                  color: scheme.onSurface.withOpacity(0.7),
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

                      const SizedBox(height: 24),

                      // ── Submit Button ─────────────────────────────────────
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
                            shadowColor: scheme.primary.withOpacity(0.3),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.check_circle_outline_rounded),
                              const SizedBox(width: 10),
                              const Text(
                                "Submit Users",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (users.length > 1) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.onPrimary.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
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

                      const SizedBox(height: 20),
                    ],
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

    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant, width: 1),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [cardBg, scheme.surface],
          ),
          borderRadius: BorderRadius.circular(20),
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
                  color: accent.withOpacity(0.1),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accent.withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
                child: Icon(_getUserIcon(index), color: accent, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "User ${index + 1}",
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
                          color: scheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          trailing: onRemove != null
              ? Container(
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
                )
              : Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.surfaceVariant,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    color: scheme.onSurfaceVariant.withOpacity(0.5),
                    size: 20,
                  ),
                ),
          childrenPadding: const EdgeInsets.only(
            left: 20,
            right: 20,
            bottom: 20,
          ),
          children: [
            const SizedBox(height: 10),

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
            const SizedBox(height: 16),

            // ── Phone Field ────────────────────────────────────────
            TextField(
              controller: user.phone,
              keyboardType: TextInputType.phone,
              maxLength: 10,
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
            const SizedBox(height: 16),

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
                        color: scheme.onSurface.withOpacity(0.5),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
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
                      const SizedBox(width: 12),
                      const Text("Admin"),
                    ],
                  ),
                ),
                DropdownMenuItem(
                  value: "INSTALLER",
                  child: Row(
                    children: [
                      Icon(
                        Icons.build_outlined,
                        color: scheme.secondary,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      const Text("Installer"),
                    ],
                  ),
                ),
                DropdownMenuItem(
                  value: "RECEIVER",
                  child: Row(
                    children: [
                      Icon(
                        Icons.download_outlined,
                        color: scheme.tertiary,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      const Text("Receiver"),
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
            const SizedBox(height: 16),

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
                  child: Row(
                    children: [
                      // Icon(Icons.numbers_rounded, color: accent, size: 20),
                      // const SizedBox(width: 12),
                      Text(
                        "Receiver group ( $value )",
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ],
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
}
