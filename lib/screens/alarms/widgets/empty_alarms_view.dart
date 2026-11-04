import 'package:di_cqur/core/utils/app_exports.dart';

class EmptyAlarmsView extends StatelessWidget {
  const EmptyAlarmsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CommonContainer(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.green.commonOpacity(0.06),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: CommonContainer(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    color: Colors.green.commonOpacity(0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.green.commonOpacity(0.1),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.verified_user_rounded,
                    size: 44,
                    color: Colors.green,
                  ),
                ),
              ),
            ),
            32.verticalSpace,
            Text(
              "Your System is Secure",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).colorScheme.onSurface,
                    letterSpacing: -0.5,
                  ),
            ),
            12.verticalSpace,
            Text(
              "No emergency alerts or unauthorized activities detected at this time.",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurfaceVariant
                        .commonOpacity(0.7),
                    height: 1.5,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
