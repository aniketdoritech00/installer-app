import 'package:di_cqur/core/utils/app_exports.dart';

class EmptySiteAlertsView extends StatelessWidget {
  const EmptySiteAlertsView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_rounded,
            size: 56,
            color: colors.outlineVariant,
          ),
          14.verticalSpace,
          Text(
            'No Alerts For This Device',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: colors.onSurface,
            ),
          ),
          6.verticalSpace,
          Text(
            'All clear! No security or digital alerts logged.',
            style: TextStyle(
              fontSize: 13,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
