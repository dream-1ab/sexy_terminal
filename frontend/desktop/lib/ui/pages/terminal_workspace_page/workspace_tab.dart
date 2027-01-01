import 'package:dock_panel/dock_panel.dart';
import 'package:flutter/widgets.dart';

import '../../widgets/app_context_menu.dart';

abstract class WorkspaceTab {
  String get id;
  String get title;
  IconData get icon;
  bool get closable => true;
  bool get hasContextMenu => false;

  Widget buildContent(BuildContext context);
  List<AppContextMenuAction> buildContextMenu(BuildContext context) => const [];

  DockPanel buildPanel(VoidCallback close) => DockPanel(
    id: id,
    title: title,
    icon: icon,
    closable: closable,
    onClose: closable ? close : null,
    builder: buildContent,
  );

  void close(BuildContext context, VoidCallback remove) => remove();
}
