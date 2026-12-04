import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:page_transition/page_transition.dart';

const Duration kAppPageTransitionDuration = Duration(milliseconds: 320);
const Duration kAppPageReverseTransitionDuration = Duration(milliseconds: 260);
const Curve kAppPageTransitionCurve = Curves.easeOutCubic;

/// Builds a GoRouter [CustomTransitionPage] with rightToLeftWithFade animation
CustomTransitionPage<T> buildAppTransitionPage<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: kAppPageTransitionDuration,
    reverseTransitionDuration: kAppPageReverseTransitionDuration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return PageTransition<dynamic>(
        type: PageTransitionType.rightToLeftWithFade,
        curve: kAppPageTransitionCurve,
        duration: kAppPageTransitionDuration,
        reverseDuration: kAppPageReverseTransitionDuration,
        child: child,
      ).buildTransitions(context, animation, secondaryAnimation, child);
    },
  );
}

/// Helper for standard [PageTransition] for direct Navigator.push calls
PageTransition<T> buildAppPageTransition<T>({
  required Widget child,
  RouteSettings? settings,
}) {
  return PageTransition<T>(
    type: PageTransitionType.rightToLeftWithFade,
    curve: kAppPageTransitionCurve,
    duration: kAppPageTransitionDuration,
    reverseDuration: kAppPageReverseTransitionDuration,
    settings: settings,
    child: child,
  );
}
