import 'package:di_cqur/core/utils/app_exports.dart';

class PasscodeKeypad extends StatelessWidget {
  final bool enabled;
  final bool hasDigits;
  final ValueChanged<String> onNumberTap;
  final VoidCallback onDeleteTap;
  final bool isSmallScreen;

  const PasscodeKeypad({
    super.key,
    required this.enabled,
    required this.hasDigits,
    required this.onNumberTap,
    required this.onDeleteTap,
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) {
    final horizontalSpacing = isSmallScreen ? 16.0 : 22.0;
    final verticalSpacing = isSmallScreen ? 10.0 : 14.0;
    final childAspectRatio = isSmallScreen ? 1.25 : 1.1;

    Widget buildButtonSlot(Widget child) {
      return Expanded(
        child: AspectRatio(
          aspectRatio: childAspectRatio,
          child: child,
        ),
      );
    }

    Widget buildRow(Widget left, Widget center, Widget right) {
      return Row(
        children: [
          buildButtonSlot(left),
          SizedBox(width: horizontalSpacing),
          buildButtonSlot(center),
          SizedBox(width: horizontalSpacing),
          buildButtonSlot(right),
        ],
      );
    }

    return CommonContainer(
      padding: EdgeInsets.fromLTRB(
        isSmallScreen ? 24 : 32,
        4,
        isSmallScreen ? 24 : 32,
        isSmallScreen ? 12 : 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          buildRow(
            _CircularNumberButton(
              label: '1',
              enabled: enabled,
              onTap: () => onNumberTap('1'),
            ),
            _CircularNumberButton(
              label: '2',
              enabled: enabled,
              onTap: () => onNumberTap('2'),
            ),
            _CircularNumberButton(
              label: '3',
              enabled: enabled,
              onTap: () => onNumberTap('3'),
            ),
          ),
          SizedBox(height: verticalSpacing),
          buildRow(
            _CircularNumberButton(
              label: '4',
              enabled: enabled,
              onTap: () => onNumberTap('4'),
            ),
            _CircularNumberButton(
              label: '5',
              enabled: enabled,
              onTap: () => onNumberTap('5'),
            ),
            _CircularNumberButton(
              label: '6',
              enabled: enabled,
              onTap: () => onNumberTap('6'),
            ),
          ),
          SizedBox(height: verticalSpacing),
          buildRow(
            _CircularNumberButton(
              label: '7',
              enabled: enabled,
              onTap: () => onNumberTap('7'),
            ),
            _CircularNumberButton(
              label: '8',
              enabled: enabled,
              onTap: () => onNumberTap('8'),
            ),
            _CircularNumberButton(
              label: '9',
              enabled: enabled,
              onTap: () => onNumberTap('9'),
            ),
          ),
          SizedBox(height: verticalSpacing),
          buildRow(
            const SizedBox.shrink(),
            _CircularNumberButton(
              label: '0',
              enabled: enabled,
              onTap: () => onNumberTap('0'),
            ),
            _CircularNumberButton(
              icon: Icons.backspace_outlined,
              enabled: enabled && hasDigits,
              onTap: onDeleteTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircularNumberButton extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool enabled;

  const _CircularNumberButton({
    this.label,
    this.icon,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: enabled ? onTap : null,
        customBorder: const CircleBorder(),
        splashColor: colors.primary.withValues(alpha: 0.15),
        highlightColor: colors.primary.withValues(alpha: 0.08),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: enabled
                ? colors.surfaceContainerHighest.withValues(alpha: 0.55)
                : colors.surfaceContainerHighest.withValues(alpha: 0.18),
            border: Border.all(
              color: colors.outlineVariant.withValues(
                alpha: enabled ? 0.5 : 0.12,
              ),
              width: 1.2,
            ),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: colors.shadow.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: label != null
                ? Text(
                    label!,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: enabled
                          ? colors.onSurface
                          : colors.onSurfaceVariant.withValues(alpha: 0.3),
                    ),
                  )
                : Icon(
                    icon,
                    size: 22,
                    color: enabled
                        ? colors.onSurfaceVariant
                        : colors.onSurfaceVariant.withValues(alpha: 0.3),
                  ),
          ),
        ),
      ),
    );
  }
}
