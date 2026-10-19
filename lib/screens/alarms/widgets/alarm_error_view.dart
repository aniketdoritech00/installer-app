import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';

class AlarmErrorView extends StatelessWidget {
  final String errorMessage;

  const AlarmErrorView({super.key, required this.errorMessage});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 48,
            color: colors.error,
          ),
          12.verticalSpace,
          Text(
            errorMessage,
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          16.verticalSpace,
          ElevatedButton.icon(
            onPressed: () {
              context.read<AlarmDevicesCubit>().loadSiteSummaries(
                    forceLoading: true,
                  );
            },
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
