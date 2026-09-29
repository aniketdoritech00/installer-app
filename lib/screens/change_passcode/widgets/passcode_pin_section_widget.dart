import 'package:di_cqur/core/utils/app_exports.dart';

class PasscodePinSectionWidget extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool visible;
  final VoidCallback onToggleVisibility;
  final FocusNode? nextFocus;
  final bool isSaving;
  final int activeIndex;
  final ValueChanged<int> onSelectBox;
  final ValueChanged<String> onChanged;
  final ValueChanged<FocusNode?> onSubmitted;

  static const int pinLength = 4;

  const PasscodePinSectionWidget({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.controller,
    required this.focusNode,
    required this.visible,
    required this.onToggleVisibility,
    required this.nextFocus,
    required this.isSaving,
    required this.activeIndex,
    required this.onSelectBox,
    required this.onChanged,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final value = controller.text;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: dark
            ? theme.colorScheme.surfaceContainerHighest
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: focusNode.hasFocus
              ? color.commonOpacity(0.5)
              : dark
              ? Colors.white.commonOpacity(.08)
              : Colors.grey.shade200,
          width: focusNode.hasFocus ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.commonOpacity(dark ? .18 : .10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              11.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    2.verticalSpace,
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: isSaving ? null : onToggleVisibility,
                icon: Icon(
                  visible
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          15.verticalSpace,
          SizedBox(
            height: 58,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.0,
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      keyboardType: TextInputType.number,
                      textInputAction: nextFocus == null
                          ? TextInputAction.done
                          : TextInputAction.next,
                      maxLength: pinLength,
                      autocorrect: false,
                      enableSuggestions: false,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(pinLength),
                      ],
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        counterText: '',
                      ),
                      onChanged: (text) => onChanged(text),
                      onSubmitted: (_) => onSubmitted(nextFocus),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(pinLength, (index) {
                    final hasValue = index < value.length;
                    final isActive = focusNode.hasFocus && index == activeIndex;

                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: index == pinLength - 1 ? 0 : 9,
                        ),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onSelectBox(index);
                          },
                          child: _buildDigitBox(
                            context: context,
                            dark: dark,
                            index: index,
                            value: value,
                            isActive: isActive,
                            hasValue: hasValue,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          11.verticalSpace,
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: value.length / pinLength,
                    minHeight: 4,
                    backgroundColor: color.commonOpacity(.08),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ),
              9.horizontalSpace,
              Text(
                '${value.length}/$pinLength',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDigitBox({
    required BuildContext context,
    required bool dark,
    required int index,
    required String value,
    required bool isActive,
    required bool hasValue,
  }) {
    final theme = Theme.of(context);

    BoxDecoration boxDecoration;
    if (isActive) {
      boxDecoration = BoxDecoration(
        color: color.commonOpacity(dark ? 0.22 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 2.2),
        boxShadow: [
          BoxShadow(
            color: color.commonOpacity(0.25),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      );
    } else if (hasValue) {
      boxDecoration = BoxDecoration(
        color: dark ? theme.colorScheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.commonOpacity(0.40), width: 1.2),
      );
    } else {
      boxDecoration = BoxDecoration(
        color: dark ? theme.colorScheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: dark ? Colors.white.commonOpacity(.15) : Colors.grey.shade300,
          width: 1.0,
        ),
      );
    }

    Widget content;
    if (hasValue) {
      content = Text(
        visible ? value[index] : '•',
        style: theme.textTheme.titleLarge?.copyWith(
          fontSize: 23,
          fontWeight: FontWeight.w800,
          color: isActive ? color : theme.textTheme.titleLarge?.color,
        ),
      );
    } else if (isActive) {
      content = Container(
        width: 2.5,
        height: 22,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      );
    } else {
      content = const SizedBox.shrink();
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: 58,
      decoration: boxDecoration,
      child: Center(child: content),
    );
  }
}
