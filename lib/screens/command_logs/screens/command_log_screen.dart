import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/command_logs/cubits/command_log_cubit.dart';
import 'package:di_cqur/screens/command_logs/cubits/command_log_state.dart';
import 'package:di_cqur/screens/command_logs/widgets/command_empty_view.dart';
import 'package:di_cqur/screens/command_logs/widgets/command_error_item.dart';
import 'package:di_cqur/screens/command_logs/widgets/command_log_item.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

class CommandLogScreen extends StatefulWidget {
  final ScreenArgs args;

  CommandLogScreen({super.key, ScreenArgs? args, String? mobileNo})
    : args = args ?? ScreenArgs(simNumber: mobileNo, phoneNo: mobileNo);

  String get mobileNo => args.effectiveSimNumber;

  @override
  State<CommandLogScreen> createState() => _CommandLogScreenState();
}

class _CommandLogScreenState extends State<CommandLogScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    context.read<CommandLogCubit>().loadLogs(mobileNo: widget.mobileNo);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query, CommandLogCubit cubit) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        cubit.updateSearchQuery(query, mobileNo: widget.mobileNo);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocConsumer<CommandLogCubit, CommandLogState>(
      listener: (context, state) {
        if (state is CommandLogLoaded) {
          if (state.errorMessage != null) {
            context.showError(state.errorMessage);
            if (state.errorMessage!.contains('permission')) {
              openAppSettings();
            }
          }
          if (state.successMessage != null) {
            CustomSnackBar.show(
              context,
              message: state.successMessage!,
              title: 'Export Successful',
              status: SnackBarStatus.success,
              duration: const Duration(seconds: 10),
              actionLabel: 'OPEN',
              onAction: state.exportFilePath != null
                  ? () {
                      context.read<CommandLogCubit>().openExportedFile(
                        state.exportFilePath,
                      );
                    }
                  : null,
            );
          }
        }
      },
      builder: (context, state) {
        final cubit = context.read<CommandLogCubit>();
        bool isExporting = false;
        if (state is CommandLogLoaded) {
          isExporting = state.isExporting;
        }

        final String? subtitleName = widget.args.site?.siteName ??
            (widget.mobileNo.isNotEmpty
                ? (state is CommandLogLoaded
                    ? (state.deviceNameCache[widget.mobileNo.trim()] ??
                        state.deviceNameCache[
                            AppUtils.cleanPhoneNumber(widget.mobileNo)])
                    : null)
                : null);

        final bool hasValidSubtitle = subtitleName != null &&
            subtitleName.trim().isNotEmpty &&
            subtitleName.trim().toLowerCase() != 'unknown';

        return CustomScaffold(
          title: 'Command Logs',
          subtitle: hasValidSubtitle ? subtitleName.trim() : null,
          isLoading: isExporting,
          loadingWidget: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              16.verticalSpace,
              Text(
                'Exporting Excel...',
                style: TextStyle(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          actions: [
            if (state is CommandLogLoaded)
              IconButton(
                icon: const Icon(Icons.file_download_rounded),
                tooltip: 'Export Logs',
                onPressed: state.isExporting
                    ? null
                    : () async {
                        final confirmed = await showAppConfirmationDialog(
                          context: context,
                          title: 'Export Logs',
                          message:
                              'Are you sure you want to export these command logs to an Excel file?',
                          okText: 'Export',
                          icon: Icons.download_rounded,
                        );

                        if (confirmed == true) {
                          cubit.exportToExcel(widget.mobileNo);
                        }
                      },
              ),

            5.horizontalSpace,
          ],
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _buildContent(context, state, colors, cubit),
          ),
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    CommandLogState state,
    ColorScheme colors,
    CommandLogCubit cubit,
  ) {
    if (state is CommandLogLoading) {
      return const Center(
        key: ValueKey('loading'),
        child: CircularProgressIndicator(strokeWidth: 3),
      );
    }

    if (state is CommandLogError) {
      return CommandErrorItem(
        key: const ValueKey('error'),
        colors: colors,
        message: state.message,
      );
    }

    if (state is CommandLogLoaded) {
      final filteredLogs = state.filteredLogs;

      if (state.allLogs.isEmpty) {
        return CommandEmptyView(
          key: const ValueKey('empty_all'),
          colors: colors,
          title: 'No Command Logs Available',
          subtitle:
              'Executed commands and their delivery status will appear here in real-time.',
        );
      }

      return CustomScrollView(
        key: const ValueKey('logs_list'),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: CommonContainer(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              color: colors.surface,
              child: TextField(
                controller: _searchController,
                onChanged: (val) => _onSearchChanged(val, cubit),
                decoration: InputDecoration(
                  hintText: 'Search command, device, or status...',
                  hintStyle: TextStyle(
                    color: colors.onSurfaceVariant.commonOpacity(0.6),
                    fontSize: 14,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: colors.onSurfaceVariant,
                    size: 20,
                  ),
                  suffixIcon: state.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            cubit.updateSearchQuery(
                              '',
                              mobileNo: widget.mobileNo,
                            );
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: colors.surfaceContainerHighest.commonOpacity(0.4),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _FilterHeaderDelegate(
              height: 54.0,
              child: CommonContainer(
                color: colors.surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildFilterChip(
                        label: 'All Time',
                        selected: state.selectedFilter == DateFilterOption.all,
                        onSelected: () => cubit.updateFilter(
                          DateFilterOption.all,
                          mobileNo: widget.mobileNo,
                        ),
                        colors: colors,
                      ),
                      8.horizontalSpace,
                      _buildFilterChip(
                        label: 'Today',
                        selected:
                            state.selectedFilter == DateFilterOption.today,
                        onSelected: () => cubit.updateFilter(
                          DateFilterOption.today,
                          mobileNo: widget.mobileNo,
                        ),
                        colors: colors,
                      ),
                      8.horizontalSpace,
                      _buildFilterChip(
                        label: 'Last 7 Days',
                        selected:
                            state.selectedFilter == DateFilterOption.last7Days,
                        onSelected: () => cubit.updateFilter(
                          DateFilterOption.last7Days,
                          mobileNo: widget.mobileNo,
                        ),
                        colors: colors,
                      ),
                      8.horizontalSpace,
                      _buildFilterChip(
                        label: state.customDateRange == null
                            ? 'Custom Range'
                            : '${DateFormat('MMM dd').format(state.customDateRange!.start)} - ${DateFormat('MMM dd').format(state.customDateRange!.end)}',
                        selected:
                            state.selectedFilter == DateFilterOption.custom,
                        icon: Icons.calendar_month_rounded,
                        onSelected: () => cubit.selectCustomDateRange(
                          context,
                          widget.mobileNo,
                        ),
                        colors: colors,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (filteredLogs.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: CommandEmptyView(
                key: const ValueKey('empty_filtered'),
                colors: colors,
                title: 'No Logs Found',
                subtitle:
                    'No command history found for ${widget.mobileNo} with the selected filters.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: 40,
              ),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (index.isOdd) {
                      return const SizedBox(height: 12);
                    }
                    final itemIndex = index ~/ 2;
                    final log = filteredLogs[itemIndex];
                    final phone = log.phoneNo.trim();
                    final cleaned = AppUtils.cleanPhoneNumber(phone);
                    final deviceName = state.deviceNameCache[phone] ??
                        state.deviceNameCache[cleaned] ??
                        state.deviceNameCache[log.phoneNo] ??
                        widget.args.site?.siteName;
                    return CommandLogItem(
                      index: itemIndex,
                      log: log,
                      deviceName: deviceName,
                    );
                  },
                  childCount: filteredLogs.isEmpty
                      ? 0
                      : filteredLogs.length * 2 - 1,
                ),
              ),
            ),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
    required ColorScheme colors,
    IconData? icon,
  }) {
    return FilterChip(
      showCheckmark: false,
      avatar: icon != null
          ? Icon(
              icon,
              size: 16,
              color: selected ? colors.onPrimary : colors.onSurfaceVariant,
            )
          : null,
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          color: selected ? colors.onPrimary : colors.onSurfaceVariant,
        ),
      ),
      selected: selected,
      onSelected: (_) => onSelected(),
      backgroundColor: colors.surfaceContainerHighest.commonOpacity(0.3),
      selectedColor: colors.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    );
  }
}

class _FilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;

  _FilterHeaderDelegate({required this.child, required this.height});

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  double get maxExtent => height;

  @override
  double get minExtent => height;

  @override
  bool shouldRebuild(covariant _FilterHeaderDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.height != height;
  }
}
