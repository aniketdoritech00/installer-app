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
  final VoidCallback? onBackspaceOnEmpty;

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
    this.onBackspaceOnEmpty,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: focusNode,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final dark = theme.brightness == Brightness.dark;
        final value = controller.text;
        final isFocused = focusNode.hasFocus;

        final containerBg = dark
            ? colors.surfaceContainerHigh.commonOpacity(0.45)
            : colors.surface;

        final borderColor = isFocused
            ? color.commonOpacity(0.85)
            : (dark
                ? colors.outlineVariant.commonOpacity(0.3)
                : colors.outlineVariant.commonOpacity(0.5));

        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onSelectBox(value.length.clamp(0, pinLength - 1));
          },
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: containerBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: borderColor,
                width: isFocused ? 2.0 : 1.0,
              ),
              boxShadow: [
                if (isFocused)
                  BoxShadow(
                    color: color.commonOpacity(0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                else if (!dark)
                  BoxShadow(
                    color: Colors.black.commonOpacity(0.025),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CommonContainer(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: color.commonOpacity(dark ? .20 : .12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(icon, color: color, size: 21),
                    ),
                    12.horizontalSpace,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: colors.onSurface,
                            ),
                          ),
                          2.verticalSpace,
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontSize: 12,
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
                        color: colors.onSurfaceVariant,
                        size: 22,
                      ),
                    ),
                  ],
                ),
                16.verticalSpace,
                SizedBox(
                  height: 60,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Opacity(
                          opacity: 0.0,
                          child: Focus(
                            onKeyEvent: (node, event) {
                              if (event is KeyDownEvent &&
                                  event.logicalKey ==
                                      LogicalKeyboardKey.backspace &&
                                  controller.text.isEmpty) {
                                onBackspaceOnEmpty?.call();
                                return KeyEventResult.handled;
                              }
                              return KeyEventResult.ignored;
                            },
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
                              onChanged: onChanged,
                              onSubmitted: (_) => onSubmitted(nextFocus),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: List.generate(pinLength, (index) {
                          final hasValue = index < value.length;
                          final isActive = isFocused && index == activeIndex;

                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: index == pinLength - 1 ? 0 : 10,
                              ),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  onSelectBox(index);
                                },
                                child: _buildDigitBox(
                                  context: context,
                                  colors: colors,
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
                12.verticalSpace,
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: value.length / pinLength,
                          minHeight: 4,
                          backgroundColor: color.commonOpacity(
                            dark ? .15 : .08,
                          ),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                    ),
                    10.horizontalSpace,
                    Text(
                      '${value.length}/$pinLength',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDigitBox({
    required BuildContext context,
    required ColorScheme colors,
    required bool dark,
    required int index,
    required String value,
    required bool isActive,
    required bool hasValue,
  }) {
    BoxDecoration boxDecoration;
    if (isActive) {
      boxDecoration = BoxDecoration(
        color: color.commonOpacity(dark ? 0.24 : 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2.2),
        boxShadow: [
          BoxShadow(
            color: color.commonOpacity(0.35),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      );
    } else if (hasValue) {
      boxDecoration = BoxDecoration(
        color: dark
            ? colors.surfaceContainerHighest.commonOpacity(0.45)
            : colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.commonOpacity(0.55), width: 1.4),
      );
    } else {
      boxDecoration = BoxDecoration(
        color: dark
            ? colors.surfaceContainerHighest.commonOpacity(0.25)
            : colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: dark
              ? colors.outlineVariant.commonOpacity(.35)
              : colors.outlineVariant.commonOpacity(.60),
          width: 1.0,
        ),
      );
    }

    Widget content;
    if (hasValue) {
      content = Text(
        visible ? value[index] : '•',
        style: TextStyle(
          fontSize: visible ? 22 : 28,
          fontWeight: FontWeight.w800,
          color: isActive ? color : colors.onSurface,
        ),
      );
    } else if (isActive) {
      content = CommonContainer(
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
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      height: 60,
      decoration: boxDecoration,
      child: Center(child: content),
    );
  }
}
