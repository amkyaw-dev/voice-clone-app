// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';

const String _viewType = 'amkyaw-intro-motion';
bool _registered = false;

/// Get Started screen: the provider's intro motion file plays full-bleed in
/// clean mode and Flutter draws the Get Started pill over its bottom safe zone.
Widget build(BuildContext context, StudioState state) {
  if (!_registered) {
    _registered = true;
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      return html.IFrameElement()
        ..src = 'intro_motion.html?clean=1'
        ..setAttribute('allow', 'autoplay')
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.pointerEvents = 'none';
    });
  }

  return Scaffold(
    backgroundColor: const Color(0xFF050506),
    body: Center(
      child: SizedBox(
        width: 430,
        child: Stack(
          fit: StackFit.expand,
          children: [
            HtmlElementView(viewType: _viewType),
            Positioned(
              left: 20,
              right: 20,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: PillButton(
                    label: state.t('onboarding.start'),
                    icon: Icons.arrow_forward_rounded,
                    onTap: state.finishOnboarding,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
