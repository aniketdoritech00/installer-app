import 'package:di_cqur/ui/screens/commands/widgets/command_empty_view.dart';
import 'package:di_cqur/ui/screens/commands/widgets/command_error_item.dart';
import 'package:di_cqur/ui/screens/commands/widgets/command_log_item.dart';
import 'package:intl/intl.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/db/db_model/command_log_model.dart';
import 'package:di_cqur/repository/site_repo.dart';

enum DateFilterOption { all, today, last7Days, custom }

class CommandLogScreen extends StatefulWidget {
  final String mobileNo;

  const CommandLogScreen({super.key, required this.mobileNo});

  @override
  State<CommandLogScreen> createState() => _CommandLogScreenState();
}

class _CommandLogScreenState extends State<CommandLogScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Map<String, String> _deviceNameCache = {};

  DateFilterOption _selectedFilter = DateFilterOption.all;
  DateTimeRange? _customDateRange;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    context.read<CommandLogCubit>().loadLogs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Pre-fetch device names to avoid async flashes during list renders
  Future<void> _preloadDeviceNames(List<CommandLog> logs) async {
    final uniquePhones = logs.map((e) => e.phoneNo).toSet();
    for (final phone in uniquePhones) {
      if (!_deviceNameCache.containsKey(phone)) {
        final name = await SiteRepository.getDeviceNameByPhone(phone);
        if (mounted && name != null) {
          setState(() {
            _deviceNameCache[phone] = name;
          });
        }
      }
    }
  }

  List<CommandLog> _applyFilters(List<CommandLog> rawLogs) {
    final targetMobile = widget.mobileNo.replaceAll(RegExp(r'\D'), '');

    return rawLogs.reversed.where((log) {
      // 0. MOBILE NUMBER FILTER
      final logPhone = log.phoneNo.replaceAll(RegExp(r'\D'), '');
      if (logPhone != targetMobile && log.phoneNo != widget.mobileNo) {
        return false;
      }

      // 1. Text Search Filter
      final deviceName = _deviceNameCache[log.phoneNo] ?? '';
      final matchesQuery =
          _searchQuery.isEmpty ||
          log.command.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          log.phoneNo.contains(_searchQuery) ||
          deviceName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          log.status.toLowerCase().contains(_searchQuery.toLowerCase());

      if (!matchesQuery) return false;

      // 2. Date Range Filter
      if (_selectedFilter == DateFilterOption.all) return true;

      try {
        final logDate = DateTime.parse(log.sentAt).toLocal();
        final now = DateTime.now();

        switch (_selectedFilter) {
          case DateFilterOption.today:
            return logDate.year == now.year &&
                logDate.month == now.month &&
                logDate.day == now.day;

          case DateFilterOption.last7Days:
            final sevenDaysAgo = now.subtract(const Duration(days: 7));
            return logDate.isAfter(sevenDaysAgo);

          case DateFilterOption.custom:
            if (_customDateRange == null) return true;
            final start = DateTime(
              _customDateRange!.start.year,
              _customDateRange!.start.month,
              _customDateRange!.start.day,
            );
            final end = DateTime(
              _customDateRange!.end.year,
              _customDateRange!.end.month,
              _customDateRange!.end.day,
              23,
              59,
              59,
            );
            return logDate.isAfter(start) && logDate.isBefore(end);

          default:
            return true;
        }
      } catch (_) {
        return true;
      }
    }).toList();
  }

  Future<void> _selectCustomDateRange(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange:
          _customDateRange ??
          DateTimeRange(
            start: DateTime.now().subtract(const Duration(days: 7)),
            end: DateTime.now(),
          ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: Theme.of(context).colorScheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _customDateRange = picked;
        _selectedFilter = DateFilterOption.custom;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return CustomScaffold(
      title: 'Command Logs',
      body: BlocConsumer<CommandLogCubit, CommandLogState>(
        listener: (context, state) {
          if (state is CommandLogLoaded) {
            _preloadDeviceNames(state.logs);
          }
        },
        builder: (context, state) {
          if (state is CommandLogLoading) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          if (state is CommandLogError) {
            return CommandErrorItem(colors: colors, message: state.message);
          }

          if (state is CommandLogLoaded) {
            final filteredLogs = _applyFilters(state.logs);

            if (state.logs.isEmpty) {
              return CommandEmptyView(
                colors: colors,
                title: 'No Command Logs Available',
                subtitle:
                    'Executed commands and their delivery status will appear here in real-time.',
              );
            }

            return CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                // 1. SEARCH BOX: Scrolls up and hides naturally
                SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    color: colors.surface,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val),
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
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: colors.surfaceContainerHighest.commonOpacity(
                          0.4,
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ),

                // 2. FILTER CHIPS: Stays PINNED on top while scrolling
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _FilterHeaderDelegate(
                    height: 54.0,
                    child: Container(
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
                              selected: _selectedFilter == DateFilterOption.all,
                              onSelected: () => setState(
                                () => _selectedFilter = DateFilterOption.all,
                              ),
                              colors: colors,
                            ),
                            const SizedBox(width: 8),
                            _buildFilterChip(
                              label: 'Today',
                              selected:
                                  _selectedFilter == DateFilterOption.today,
                              onSelected: () => setState(
                                () => _selectedFilter = DateFilterOption.today,
                              ),
                              colors: colors,
                            ),
                            const SizedBox(width: 8),
                            _buildFilterChip(
                              label: 'Last 7 Days',
                              selected:
                                  _selectedFilter == DateFilterOption.last7Days,
                              onSelected: () => setState(
                                () => _selectedFilter =
                                    DateFilterOption.last7Days,
                              ),
                              colors: colors,
                            ),
                            const SizedBox(width: 8),
                            _buildFilterChip(
                              label: _customDateRange == null
                                  ? 'Custom Range'
                                  : '${DateFormat('MMM dd').format(_customDateRange!.start)} - ${DateFormat('MMM dd').format(_customDateRange!.end)}',
                              selected:
                                  _selectedFilter == DateFilterOption.custom,
                              icon: Icons.calendar_month_rounded,
                              onSelected: () => _selectCustomDateRange(context),
                              colors: colors,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // 3. LOG ITEMS: Scroll underneath the pinned filter header
                if (filteredLogs.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: CommandEmptyView(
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
                          final deviceName = _deviceNameCache[log.phoneNo];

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
        },
      ),
    );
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

// Custom Header Delegate to Pin Filter Chips on Scroll Top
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
