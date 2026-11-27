import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';
import 'package:di_cqur/screens/panel_users/penal_user/cubits/panel_user_setting_cubit.dart';
import 'package:di_cqur/screens/panel_users/penal_user/widgets/add_user_widget.dart';
import 'package:di_cqur/screens/panel_users/penal_user/widgets/penal_user_add_button.dart';
import 'package:di_cqur/screens/panel_users/penal_user/widgets/penal_user_bottom_action.dart';
import 'package:di_cqur/screens/panel_users/penal_user/widgets/penal_user_header_widget.dart';
import 'package:di_cqur/screens/panel_users/penal_user/widgets/show_user_details.dart';

export 'package:di_cqur/screens/panel_users/models/user_form_model.dart';

class PenalUserScreen extends StatelessWidget {
  final String simNumber;
  final int panelId;

  const PenalUserScreen({
    super.key,
    required this.panelId,
    required this.simNumber,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: sl<PanelUserCubit>(),
      child: _PenalUserScreenView(panelId: panelId, simNumber: simNumber),
    );
  }
}

class _PenalUserScreenView extends StatefulWidget {
  final String simNumber;
  final int panelId;

  const _PenalUserScreenView({
    required this.panelId,
    required this.simNumber,
  });

  @override
  State<_PenalUserScreenView> createState() => _PenalUserScreenViewState();
}

class _PenalUserScreenViewState extends State<_PenalUserScreenView> {
  static const int maxUsers = 5;

  late final PanelUserCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = context.read<PanelUserCubit>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _cubit.initPenalUserScreen(
        simNumber: widget.simNumber,
        panelId: widget.panelId,
      );
    });
  }

  @override
  void dispose() {
    _cubit.disposeForms();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<PanelUserCubit>();

    return StreamBuilder<List<PanelUserModel>>(
      stream: cubit.watchUsers(widget.simNumber),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          cubit.populateFormsFromDbForGroup(
            dbUsers: snapshot.data!,
            panelId: widget.panelId,
          );
        }

        final isInitialLoading = !snapshot.hasData && !cubit.isFormLoadedFromDb;
        final forms = cubit.forms;

        return CustomScaffold(
          title: AppUtils.isUser ? 'Users Details' : 'Add Users',
          body: isInitialLoading
              ? Center(child: CircularProgressIndicator(color: scheme.primary))
              : Stack(
                  children: [
                    Positioned.fill(
                      child: ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 155),
                        children: [
                          if (!AppUtils.isUser) ...[
                            PenalUserHeaderWidget(
                              userCount: forms.length,
                              maxUsers: maxUsers,
                            ),
                            16.verticalSpace,
                          ],
                          Column(
                            children: [
                              for (int index = 0; index < forms.length; index++)
                                TweenAnimationBuilder<double>(
                                  duration: Duration(
                                    milliseconds: 220 + (index * 45),
                                  ),
                                  curve: Curves.easeOutCubic,
                                  tween: Tween<double>(begin: 0.0, end: 1.0),
                                  builder: (context, value, child) {
                                    return Opacity(
                                      opacity: value.clamp(0.0, 1.0),
                                      child: Transform.translate(
                                        offset: Offset(0, 14 * (1 - value)),
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: AppUtils.isUser
                                      ? ShowUserDetails(
                                          index: index,
                                          user: forms[index],
                                          panelId: widget.panelId,
                                        )
                                      : AddUserWidget(
                                          index: index,
                                          user: forms[index],
                                          panelId: widget.panelId,
                                        ),
                                ),
                            ],
                          ),
                          if (forms.length < maxUsers && !AppUtils.isUser) ...[
                            2.verticalSpace,
                            PenalUserAddButton(
                              onTap: () => cubit.addUserFormInCubit(context),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (!AppUtils.isUser)
                      PenalUserBottomActionWidget(
                        userCount: forms.length,
                        maxUsers: maxUsers,
                        isSaving: cubit.isFormSaving,
                        onSave: () async {
                          final success = await cubit.submitGroupUsersFromCubit(
                            simNumber: widget.simNumber,
                            panelId: widget.panelId,
                            context: context,
                          );
                          if (success && context.mounted) {
                            await Future.delayed(
                              const Duration(milliseconds: 500),
                            );
                            if (context.mounted) {
                              Navigator.pop(context);
                            }
                          }
                        },
                      ),
                  ],
                ),
        );
      },
    );
  }
}
