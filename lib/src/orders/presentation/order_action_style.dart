import 'package:flutter/material.dart';

String normalizeOrderActionCode(String value) =>
    value.trim().toLowerCase().replaceAll('-', '_');

bool isPrimaryOrderProgressAction(String value) => const {
  'accept',
  'accept_prepare',
  'prepare',
  'start',
  'finish',
}.contains(normalizeOrderActionCode(value));

bool orderActionRequiresConfirmation(String value) => const {
  'cancel',
  'cancel_order',
  'decline',
  'refuse',
  'force_majeure',
  'forcemajeure',
}.contains(normalizeOrderActionCode(value));

IconData orderActionIcon(String value) => switch (normalizeOrderActionCode(
  value,
)) {
  'accept' || 'accept_prepare' => Icons.check_circle_outline,
  'prepare' => Icons.handyman_outlined,
  'start' => Icons.play_arrow_rounded,
  'finish' => Icons.task_alt_outlined,
  'cancel' || 'cancel_order' || 'decline' || 'refuse' => Icons.cancel_outlined,
  'force_majeure' || 'forcemajeure' => Icons.warning_amber_outlined,
  _ => Icons.arrow_forward_rounded,
};
