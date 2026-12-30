import 'package:flutter/material.dart';

import '../state.dart';
import 'onboarding_body_io.dart'
    if (dart.library.html) 'onboarding_body_web.dart' as body;

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key, required this.state});
  final StudioState state;

  @override
  Widget build(BuildContext context) => body.build(context, state);
}
