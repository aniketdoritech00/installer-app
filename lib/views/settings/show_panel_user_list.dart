import 'package:di_cqur/cubits/panel_user_setting/panel_user_setting_cubit.dart';
import 'package:di_cqur/views/settings/widgte/appbar_with_subtitle.dart';
import 'package:di_cqur/widget/site_settings/add_new_user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:page_transition/page_transition.dart';
import 'package:di_cqur/constaints/dropdowns_list.dart';

class ShowPanelUserList extends StatefulWidget {
  final String simNumber;
  final String siteName;
  const ShowPanelUserList({
    super.key,
    required this.simNumber,
    required this.siteName,
  });

  @override
  State<ShowPanelUserList> createState() => _ShowPanelUserListState();
}

class _ShowPanelUserListState extends State<ShowPanelUserList> {
  @override
  void initState() {
    //context.read<PanelUserCubit>().loadUsers(widget.simNumber);
    super.initState();
  }

  // void _showGetUserDialog(BuildContext context) {
  //   showDialog(
  //     context: context,
  //     builder: (dialogContext) => AlertDialog(
  //       title: const Text('Get User Data'),
  //       content: const Text(
  //         'Are you sure you want to retrieve user data from the panel?',
  //       ),
  //       actions: [
  //         TextButton(
  //           onPressed: () => Navigator.pop(dialogContext),
  //           child: const Text('Cancel'),
  //         ),
  //         TextButton(
  //           onPressed: () {
  //             context.read<PanelUserCubit>().sendTestUSPForAllCodes(
  //               simNumber: widget.simNumber,
  //             );
  //             Navigator.pop(dialogContext);
  //           },
  //           child: Text(
  //             'Fetch Data',
  //             style: TextStyle(color: Theme.of(context).colorScheme.primary),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }
  void _showGetUserDialog(
      BuildContext context, {
        required bool isAllCodes,
        int code = 0,
      }) {
    final title = isAllCodes ? 'Get All User Data' : 'Get User Data';
    final message = isAllCodes
        ? 'Are you sure you want to retrieve user data for all codes from the panel?'
        : 'Are you sure you want to retrieve user data for group ${code + 1}?';

    final buttonText = isAllCodes ? 'Fetch All' : 'Fetch User';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final cubit = context.read<PanelUserCubit>();

              if (isAllCodes) {
                cubit.sendTestUSPForAllCodes(simNumber: widget.simNumber);
              } else {
                cubit.sendTestUSPForCode(
                  simNumber: widget.simNumber,
                  code: code.toString(),
                );
              }

              Navigator.pop(dialogContext);
            },
            child: Text(
              buttonText,
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    //final isDark = theme.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: "Panel Users",
          subtitle: widget.siteName,
        ),
        // actions: [
        //   Padding(
        //     padding: const EdgeInsets.only(right: 8),
        //     child: TextButton.icon(
        //       onPressed: () => _showGetUserDialog(context, isAllCodes: true),
        //       icon: const Icon(Icons.manage_accounts, color: Colors.white),
        //       label: const Text(
        //         'Get All',
        //         style: TextStyle(color: Colors.white),
        //       ),
        //     ),
        //   ),
        // ],
        //title: const Text("Panel Users")
      ),
      body: ListView.builder(
        itemCount: DropdownsList.panelUserCodes.length,
        itemBuilder: (context, index) {
          final panelId = DropdownsList.panelUserCodes[index];
          // final user = users[index];
          return Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 10.0,
              horizontal: 10.0,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceVariant.withOpacity(0.5),

                borderRadius: BorderRadius.circular(20),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.verified_user,
                  //color: Colors.white,
                ),
                title: Text(
                  "Panel User Group ${index + 1}", //user.name ?? '',
                  // style: const TextStyle(
                  //   color: Colors.white,
                  //   fontWeight: FontWeight.bold,
                  // ),
                ),
                subtitle: Text(
                  "Each group have 5 users.", //user.phoneNo,
                  // style: TextStyle(
                  //   color: Colors.white70 : Colors.blue.shade900,
                  // ),
                ),
                // trailing: TextButton.icon(
                //   onPressed: () => _showGetUserDialog(
                //     context,
                //     code: panelId,
                //     isAllCodes: false,
                //   ),
                //   icon: const Icon(Icons.manage_accounts),
                //   label: const Text('Get User'),
                // ),
                onTap: () {
                  Navigator.push(
                    context,
                    PageTransition(
                      type: PageTransitionType.rightToLeft,
                      child: AddNewUsersPage(
                        panelId: panelId,
                        simNumber: widget.simNumber,
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
      //  }

      //   return const SizedBox();
      // },
      // ),
      // floatingActionButton: AppFab(
      //   label: "Add panel user",
      //   onPressed: () {
      //     Navigator.push(
      //       context,
      //       PageTransition(
      //         type: PageTransitionType.topToBottom,
      //         child: AddNewUsersPage(simNumber: widget.simNumber),
      //       ),
      //     );
      //   },
      // ),
    );
  }
}

// import 'package:di_cqur/cubits/panel_user_setting/panel_user_setting_cubit.dart';
// import 'package:di_cqur/widget/site_settings/add_new_user.dart';
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:page_transition/page_transition.dart';
//
// import '../../widget/floating_action_button.dart';
//
// class ShowPanelUserList extends StatefulWidget {
//   final String simNumber;
//   const ShowPanelUserList({super.key, required this.simNumber});
//
//   @override
//   State<ShowPanelUserList> createState() => _ShowPanelUserListState();
// }
//
// class _ShowPanelUserListState extends State<ShowPanelUserList> {
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: Text("Panel Users")),
//       body: BlocProvider(
//         create: (context) => PanelUserCubit()..loadUsers(widget.simNumber),
//         child: BlocBuilder<PanelUserCubit, PanelUserState>(
//           builder: (context, state) {
//             if (state is PanelUserLoading) {
//               return const Center(child: CircularProgressIndicator());
//             }
//
//             if (state is PanelUserLoaded) {
//               if (state.users.isEmpty) {
//                 return Center(
//                   child: Container(
//                     margin: const EdgeInsets.symmetric(horizontal: 24),
//                     decoration: BoxDecoration(
//                       // Gradient Blue and White
//                       gradient: LinearGradient(
//                         begin: Alignment.topLeft,
//                         end: Alignment.bottomRight,
//                         colors: [
//                           Colors.blue.shade600,
//                           Colors.blue.shade300,
//                           Colors.white,
//                         ],
//                         stops: const [0.0, 0.5, 1.0],
//                       ),
//                       borderRadius: BorderRadius.circular(20),
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.blue.withOpacity(0.2),
//                           blurRadius: 15,
//                           offset: const Offset(0, 8),
//                         ),
//                       ],
//                     ),
//                     child: Padding(
//                       padding: const EdgeInsets.all(24),
//                       child: Column(
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           const Icon(
//                             Icons.person_off_rounded,
//                             color: Colors.white,
//                             size: 40,
//                           ),
//                           const SizedBox(height: 16),
//                           const Text(
//                             "No User Found",
//                             style: TextStyle(
//                               fontSize: 18,
//                               fontWeight: FontWeight.w700,
//                               color: Colors.white,
//                             ),
//                           ),
//                           const SizedBox(height: 8),
//                           Text(
//                             "Please check your connection or synchronization status.",
//                             textAlign: TextAlign.center,
//                             style: TextStyle(
//                               fontSize: 14,
//                               color: Colors.blue.shade900.withOpacity(0.7),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 );
//               }
//
//               return ListView.builder(
//                 itemCount: state.users.length,
//                 itemBuilder: (context, index) {
//                   final user = state.users[index];
//                   return Padding(
//                     padding: const EdgeInsets.all(10.0),
//                     child: Container(
//                       //margin: const EdgeInsets.symmetric(horizontal: 24),
//                       decoration: BoxDecoration(
//                         // Gradient Blue and White
//                         gradient: LinearGradient(
//                           begin: Alignment.topLeft,
//                           end: Alignment.bottomRight,
//                           colors: [
//                             Colors.blue.shade600,
//                             Colors.blue.shade300,
//                             Colors.white,
//                           ],
//                           stops: const [0.0, 0.5, 1.0],
//                         ),
//                         borderRadius: BorderRadius.circular(20),
//                         boxShadow: [
//                           BoxShadow(
//                             color: Colors.blue.withOpacity(0.2),
//                             blurRadius: 15,
//                             offset: const Offset(0, 8),
//                           ),
//                         ],
//                       ),
//                       child: ListTile(
//                         leading: Icon(Icons.verified_user),
//                         title: Text(user.name ?? ''),
//                         subtitle: Text(user.phoneNo),
//                       ),
//                     ),
//                   );
//                 },
//               );
//             }
//
//             if (state is PanelUserError) {
//               return Center(
//                 child: Container(
//                   margin: const EdgeInsets.symmetric(horizontal: 24),
//                   decoration: BoxDecoration(
//                     // Gradient Blue and White
//                     gradient: LinearGradient(
//                       begin: Alignment.topLeft,
//                       end: Alignment.bottomRight,
//                       colors: [
//                         Colors.blue.shade600,
//                         Colors.blue.shade300,
//                         Colors.white,
//                       ],
//                       stops: const [0.0, 0.5, 1.0],
//                     ),
//                     borderRadius: BorderRadius.circular(20),
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.blue.withOpacity(0.2),
//                         blurRadius: 15,
//                         offset: const Offset(0, 8),
//                       ),
//                     ],
//                   ),
//                   child: Padding(
//                     padding: const EdgeInsets.all(24),
//                     child: Column(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         const Icon(
//                           Icons.person_off_rounded,
//                           color: Colors.white,
//                           size: 40,
//                         ),
//                         const SizedBox(height: 16),
//                         const Text(
//                           "No User Found",
//                           style: TextStyle(
//                             fontSize: 18,
//                             fontWeight: FontWeight.w700,
//                             color: Colors.white,
//                           ),
//                         ),
//                         const SizedBox(height: 8),
//                         Text(
//                           "Please check your connection or synchronization status.",
//                           textAlign: TextAlign.center,
//                           style: TextStyle(
//                             fontSize: 14,
//                             color: Colors.blue.shade900.withOpacity(0.7),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               );
//             }
//
//             return const SizedBox();
//           },
//         ),
//       ),
//
//       floatingActionButton: AppFab(
//         label: "Add panel user",
//         onPressed: () {
//           Navigator.push(
//             context,
//             PageTransition(
//               type: PageTransitionType.topToBottom,
//               child: AddNewUsersPage(simNumber: widget.simNumber),
//             ),
//           );
//         },
//       ),
//     );
//   }
// }
