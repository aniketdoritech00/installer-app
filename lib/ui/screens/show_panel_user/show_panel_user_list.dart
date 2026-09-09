import 'package:di_cqur/constants/dropdowns_list.dart';
import 'package:di_cqur/cubits/panel_user_setting/panel_user_setting_cubit.dart';
import 'package:di_cqur/ui/screens/show_panel_user/widgets/panel_group_view.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/ui/screens/penal_users/penal_user_screen.dart';

class PanelUserUpdateService {
  static final PanelUserUpdateService _instance =
      PanelUserUpdateService._internal();

  factory PanelUserUpdateService() => _instance;

  PanelUserUpdateService._internal();

  final _updateController = StreamController<PanelUserUpdateEvent>.broadcast();

  Stream<PanelUserUpdateEvent> get onUserUpdated => _updateController.stream;

  /// Call this when SMS is received with [userIndex] (e.g., user index 0 to 45)
  void notifyUserUpdated({
    required int userIndex,
    required String updatedTime,
    required String simNumber,
  }) {
    // 💡 Formula: 5 users per group -> userIndex ~/ 5 gives groupIndex
    final int calculatedGroupIndex = userIndex ~/ 5;

    _updateController.add(
      PanelUserUpdateEvent(
        groupIndex: calculatedGroupIndex,
        userIndex: userIndex,
        updatedTime: updatedTime,
        simNumber: simNumber,
      ),
    );
  }

  void dispose() {
    _updateController.close();
  }
}

class PanelUserUpdateEvent {
  final int groupIndex; // Group Index (0, 1, 2, ...)
  final int userIndex; // Original User Index received in SMS
  final String updatedTime;
  final String simNumber;

  PanelUserUpdateEvent({
    required this.groupIndex,
    required this.userIndex,
    required this.updatedTime,
    required this.simNumber,
  });
}

class ShowPanelUserList extends StatefulWidget {
  final String simNumber;
  final String siteName;

  const ShowPanelUserList({
    super.key,
    required this.simNumber,
    required this.siteName,
  });

  @override
  State<ShowPanelUserList> createState() => _ShowPanelUserListState();
}

class _ShowPanelUserListState extends State<ShowPanelUserList>
    with WidgetsBindingObserver {
  PanelUserCubit get cubit => context.read<PanelUserCubit>();

  int selectedGroup = 0;

  // 🔴 Key = Group Index, Value = Detail Info Map
  final Map<int, Map<String, dynamic>> _updatedPanelGroups = {};
  StreamSubscription<PanelUserUpdateEvent>? _updateSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPersistedUpdates();
    _listenToLiveSmsUpdates();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint(
        "🚀 [ShowPanelUserList] Resumed - Refreshing updates from SharedPreferences",
      );
      _loadPersistedUpdates();
    }
  }

  Future<void> _loadPersistedUpdates() async {
    try {
      // Ensure we have latest values if modified in background
      await AppPreferences.reload();

      final jsonStr = await AppPreferences.getUpdatedUserGroups(
        widget.simNumber,
      );
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(jsonStr);
        decoded.forEach((key, value) {
          _updatedPanelGroups[int.parse(key)] = Map<String, dynamic>.from(
            value,
          );
        });
        if (mounted) setState(() {});
      }
    } catch (e) {
      debugPrint("Error loading persisted updates: $e");
    }
  }

  Future<void> _saveUpdates() async {
    try {
      final Map<String, dynamic> toSave = {};
      _updatedPanelGroups.forEach((key, value) {
        toSave[key.toString()] = value;
      });
      await AppPreferences.setUpdatedUserGroups(
        widget.simNumber,
        jsonEncode(toSave),
      );
    } catch (e) {
      debugPrint("Error saving updates: $e");
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _updateSubscription?.cancel();
    super.dispose();
  }

  /// SMS updates ko listen karna
  void _listenToLiveSmsUpdates() {
    _updateSubscription = PanelUserUpdateService().onUserUpdated.listen((
      event,
    ) {
      if (event.simNumber != widget.simNumber) {
        return;
      }
      debugPrint(
        "🔥 Live SMS Event for User Index: ${event.userIndex} -> Mapped to Group: ${event.groupIndex}",
      );

      if (!mounted) return;

      _updatedPanelGroups[event.groupIndex] = {
        'time': event.updatedTime,
        'lastUserIndex': event.userIndex,
      };
      setState(() {});
    });
  }

  Future<void> _showFetchDialog({
    required bool fetchAll,
    int panelId = 0,
  }) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: fetchAll ? "Fetch All Users" : "Fetch User",
      message: fetchAll
          ? "This will retrieve all user groups from the panel. This will send multiple SMS messages."
          : "Retrieve Panel User Group $panelId from the panel? This will send an SMS to the device.",
      okText: fetchAll ? "Fetch All" : "Fetch Now",
      icon: Icons.cloud_download_rounded,
    );

    if (confirmed != true) return;

    if (fetchAll) {
      cubit.sendTestUSPForAllCodes(simNumber: widget.simNumber);
    } else {
      cubit.sendTestUSPForCode(
        simNumber: widget.simNumber,
        code: panelId.toString(),
        context: context,
      );
    }
  }

  void _openUsers(int groupIndex) {
    if (_updatedPanelGroups.containsKey(groupIndex)) {
      setState(() {
        _updatedPanelGroups.remove(groupIndex);
      });
      _saveUpdates();
    }

    Navigator.push(
      context,
      PageTransition(
        type: PageTransitionType.rightToLeft,
        child: PenalUserScreen(
          panelId: groupIndex,
          simNumber: widget.simNumber,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CustomScaffold(
      title: 'Panel Users',
      subtitle: widget.siteName,
      centerTitle: false,
      actions: [
        // IconButton(
        //   onPressed: () => _showFetchDialog(fetchAll: true),
        //   icon: const Icon(Icons.cloud_download_rounded),
        //   tooltip: "Fetch All User Groups",
        // ),
        // 10.horizontalSpace,
      ],
      body: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: 16.horizontal,
            child: Text(
              "Select User",
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          10.verticalSpace,
          Padding(
            padding: 16.horizontal,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Theme.of(
                          context,
                        ).colorScheme.outline.commonOpacity(0.2),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: selectedGroup,
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        borderRadius: BorderRadius.circular(16),
                        items: List.generate(46, (index) {
                          return DropdownMenuItem(
                            value: index,
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.primaryContainer,
                                  child: Text(
                                    index.toString().padLeft(2, '0'),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                12.horizontalSpace,
                                const Text(
                                  "Panel User",
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          );
                        }),
                        onChanged: (value) {
                          setState(() {
                            selectedGroup = value!;
                          });
                        },
                      ),
                    ),
                  ),
                ),
                10.horizontalSpace,
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () {
                    _showFetchDialog(fetchAll: false, panelId: selectedGroup);
                  },
                  icon: const Icon(Icons.download_rounded),
                  label: const Text("Fetch"),
                ),
              ],
            ),
          ),
          5.verticalSpace,
          Expanded(
            child: ListView.separated(
              itemCount: DropdownsList.panelUserCodes.length,
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 15),
              separatorBuilder: (context, index) => 10.verticalSpace,
              itemBuilder: (_, index) {
                final rawCode = DropdownsList.panelUserCodes[index];

                final isLiveUpdated = _updatedPanelGroups.containsKey(rawCode);
                final updateInfo = _updatedPanelGroups[rawCode];

                return TweenAnimationBuilder<double>(
                  duration: Duration(milliseconds: 250 + (index * 60)),
                  tween: Tween(begin: 0, end: 1),
                  curve: Curves.easeOut,
                  builder: (_, value, child) {
                    return Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, 25 * (1 - value)),
                        child: child,
                      ),
                    );
                  },
                  child: PanelGroupView(
                    groupNo: rawCode,
                    isHighlighted: isLiveUpdated,
                    updatedTime: updateInfo?['time'],
                    updatedUserIndex: updateInfo?['lastUserIndex'],
                    onTap: () => _openUsers(rawCode),
                    onFetch: () =>
                        _showFetchDialog(fetchAll: false, panelId: rawCode),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
