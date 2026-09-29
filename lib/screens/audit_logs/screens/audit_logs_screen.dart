import 'package:di_cqur/domain/entities/audit_log_entity.dart';
import 'package:di_cqur/screens/audit_logs/cubits/audit_log_cubit.dart';
import 'package:di_cqur/core/utils/app_exports.dart';

class AuditLogsPage extends StatefulWidget {
  const AuditLogsPage({super.key});

  @override
  State<AuditLogsPage> createState() => _AuditLogsPageState();
}

class _AuditLogsPageState extends State<AuditLogsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'All';
  final List<String> _statusFilters = ['All', 'Success', 'Failed', 'Pending'];
  final Set<int> _expandedCards = {};
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuditLogCubit>().loadLogs();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleCardExpansion(int index) {
    setState(() {
      if (_expandedCards.contains(index)) {
        _expandedCards.remove(index);
      } else {
        _expandedCards.add(index);
      }
    });
  }

  List<AuditLogEntity> _filterLogs(List<AuditLogEntity> logs) {
    return logs.where((log) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          log.siteName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          log.userName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          log.smsCommandText.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesStatus =
          _selectedFilter == 'All' ||
          log.commandStatus.toLowerCase() == _selectedFilter.toLowerCase();

      return matchesSearch && matchesStatus;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return CustomScaffold(
      title: 'Audit Logs',
      subtitle: 'System activity & SMS audit history',
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => context.read<AuditLogCubit>().loadLogs(),
          tooltip: 'Refresh',
        ),
      ],
      body: BlocBuilder<AuditLogCubit, AuditLogState>(
        builder: (context, state) {
          if (state is AuditLogLoading) {
            return Center(
              child: CircularProgressIndicator(color: scheme.primary),
            );
          }

          if (state is AuditLogError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline_rounded,
                      size: 48, color: scheme.error),
                  16.verticalSpace,
                  Text(state.message, style: theme.textTheme.titleMedium),
                  16.verticalSpace,
                  ElevatedButton(
                    onPressed: () => context.read<AuditLogCubit>().loadLogs(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state is AuditLogLoaded) {
            final filteredLogs = _filterLogs(state.logs);

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: AppTextField(
                    hintText: 'Search site, user, or command...',
                    controller: _searchController,
                    prefixIcon: Icons.search_rounded,
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val.trim();
                      });
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _statusFilters.map((filter) {
                        final isSelected = _selectedFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(filter),
                            selected: isSelected,
                            onSelected: (_) {
                              setState(() {
                                _selectedFilter = filter;
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                12.verticalSpace,
                Expanded(
                  child: filteredLogs.isEmpty
                      ? const Center(child: Text('No audit logs found'))
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          itemCount: filteredLogs.length,
                          separatorBuilder: (_, __) => 8.verticalSpace,
                          itemBuilder: (context, index) {
                            final log = filteredLogs[index];
                            final isExpanded = _expandedCards.contains(index);

                            return Card(
                              margin: EdgeInsets.zero,
                              child: ListTile(
                                onTap: () => _toggleCardExpansion(index),
                                title: Text(log.siteName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    4.verticalSpace,
                                    Text('Action: ${log.action} • User: ${log.userName}'),
                                    4.verticalSpace,
                                    Text('Command: ${log.smsCommandText}'),
                                    if (isExpanded) ...[
                                      8.verticalSpace,
                                      Text('Response: ${log.smsResponseText}'),
                                      4.verticalSpace,
                                      Text('Remark: ${log.remark}'),
                                      4.verticalSpace,
                                      Text('Timestamp: ${log.timestamp}'),
                                    ],
                                  ],
                                ),
                                trailing: Icon(
                                  isExpanded
                                      ? Icons.expand_less_rounded
                                      : Icons.expand_more_rounded,
                                ),
                              ),
                            );
                          },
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
}
