import 'package:flutter/material.dart';

/// Whether the person has asked their device for less movement.
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// The duration to animate with: none at all when movement should be reduced.
Duration motionDuration(
  BuildContext context, [
  Duration duration = const Duration(milliseconds: 220),
]) => reduceMotion(context) ? Duration.zero : duration;

/// The app's page transition, skipped when movement should be reduced.
class CalmPageTransitionsBuilder extends PageTransitionsBuilder {
  const CalmPageTransitionsBuilder(this.inner);

  final PageTransitionsBuilder inner;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => reduceMotion(context)
      ? child
      : inner.buildTransitions(
          route,
          context,
          animation,
          secondaryAnimation,
          child,
        );
}
