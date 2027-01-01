import 'package:flutter/material.dart';

abstract class WorkspaceTab {
  const WorkspaceTab();

  String get id;
  String get title;
  IconData get icon;

  Widget buildPane(BuildContext context);

  List<Widget> buildActions(BuildContext context) => const [];
}
