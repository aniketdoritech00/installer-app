import 'package:di_cqur/constants/dropdowns_list.dart';
import 'package:di_cqur/cubits/panel_user_setting/panel_user_setting_cubit.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/widget/site_settings/add_new_user.dart';

// ─────────────────────────────────────────────────────────────────────────────
// 1. LIVE EVENT STREAM SERVICE (Calculates Group from User Index)
// ─────────────────────────────────────────────────────────────────────────────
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

// ─────────────────────────────────────────────────────────────────────────────
// 2. MAIN SCREEN
// ─────────────────────────────────────────────────────────────────────────────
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

class _ShowPanelUserListState extends State<ShowPanelUserList> {
  PanelUserCubit get cubit => context.read<PanelUserCubit>();

  int selectedGroup = 0;

  // 🔴 Key = Group Index, Value = Detail Info Map
  final Map<int, Map<String, dynamic>> _updatedPanelGroups = {};
  StreamSubscription<PanelUserUpdateEvent>? _updateSubscription;

  @override
  void initState() {
    super.initState();
    _listenToLiveSmsUpdates();
  }

  @override
  void dispose() {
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Theme.of(
                context,
              ).colorScheme.primary.commonOpacity(.12),
              child: Icon(
                Icons.cloud_download_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            12.horizontalSpace,
            Expanded(child: Text(fetchAll ? "Fetch All Users" : "Fetch User")),
          ],
        ),
        content: Text(
          fetchAll
              ? "This will retrieve all user groups from the panel."
              : "Retrieve Panel User Group $panelId from the panel?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.download),
            label: Text(fetchAll ? "Fetch All" : "Fetch"),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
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
    }

    Navigator.push(
      context,
      PageTransition(
        type: PageTransitionType.rightToLeft,
        child: AddNewUsersPage(
          panelId: groupIndex,
          simNumber: widget.simNumber,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: false,
        title: AppBarTitleWithSubtitle(
          title: "Panel Users",
          subtitle: widget.siteName,
        ),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              10.verticalSpace,
              Text(
                "Select User",
                style: Theme.of(context).textTheme.titleMedium,
              ),
              10.verticalSpace,
              Row(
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
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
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
              5.verticalSpace,
              Expanded(
                child: ListView.separated(
                  itemCount: DropdownsList.panelUserCodes.length,
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  separatorBuilder: (context, index) => 10.verticalSpace,
                  itemBuilder: (_, index) {
                    final rawCode = DropdownsList.panelUserCodes[index];
                    final groupIndex = (rawCode is int)
                        ? rawCode
                        : (int.tryParse(rawCode.toString()) ?? index);

                    final isLiveUpdated = _updatedPanelGroups.containsKey(
                      groupIndex,
                    );
                    final updateInfo = _updatedPanelGroups[groupIndex];

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: TweenAnimationBuilder<double>(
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
                        child: _PanelUserTile(
                          groupNo: groupIndex,
                          isHighlighted: isLiveUpdated,
                          updatedTime: updateInfo?['time'],
                          updatedUserIndex: updateInfo?['lastUserIndex'],
                          onTap: () => _openUsers(groupIndex),
                          onFetch: () => _showFetchDialog(
                            fetchAll: false,
                            panelId: groupIndex,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. ANIMATED PANEL USER TILE
// ─────────────────────────────────────────────────────────────────────────────
class _PanelUserTile extends StatelessWidget {
  final int groupNo;
  final bool isHighlighted;
  final String? updatedTime;
  final int? updatedUserIndex;
  final VoidCallback onTap;
  final VoidCallback onFetch;

  const _PanelUserTile({
    required this.groupNo,
    required this.onTap,
    required this.onFetch,
    this.isHighlighted = false,
    this.updatedTime,
    this.updatedUserIndex,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlightColor = const Color(0xFF10B981); // Emerald Green

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: isHighlighted
            ? highlightColor.withAlpha(20)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isHighlighted
              ? highlightColor
              : theme.colorScheme.outline.commonOpacity(.15),
          width: isHighlighted ? 2.0 : 1.0,
        ),
        boxShadow: isHighlighted
            ? [
                BoxShadow(
                  color: highlightColor.withAlpha(60),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Icon Avatar
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      colors: isHighlighted
                          ? [highlightColor, highlightColor.withAlpha(180)]
                          : [
                              theme.colorScheme.primary,
                              theme.colorScheme.primaryContainer,
                            ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Icon(
                    isHighlighted ? Icons.bolt_rounded : Icons.groups_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                18.horizontalSpace,

                // Tile Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              "Panel User Group $groupNo",
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (isHighlighted)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: highlightColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                "UPDATED",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                        ],
                      ),
                      4.verticalSpace,
                      Text(
                        isHighlighted && updatedTime != null
                            ? "User $updatedUserIndex updated at $updatedTime"
                            : "Manage and configure up to 5 users in this group.",
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isHighlighted
                              ? highlightColor
                              : theme.colorScheme.onSurfaceVariant,
                          fontWeight: isHighlighted
                              ? FontWeight.w600
                              : FontWeight.normal,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
