part of 'coding_agent_tab.dart';

abstract final class _AgentSessionOptions {
  static Map<String, List<Map<String, dynamic>>> _groupOptions(
    rpc.SessionMetadata? metadata,
  ) {
    final groups = <String, List<Map<String, dynamic>>>{};
    final options = _objects(metadata?.configOptionsJson ?? '');
    for (final option in options) {
      final group = option['category'] == 'model' ? 'model' : 'other';
      (groups[group] ??= []).add(option);
    }
    if (_decode(metadata?.sessionModesJson ?? '')
        case {
          'currentModeId': final String current,
          'availableModes': final List modes,
        }
        when modes.isNotEmpty &&
            !options.any((option) => option['category'] == 'mode')) {
      (groups['other'] ??= []).add({
        'id': 'mode',
        'name': 'Mode',
        'nativeMode': true,
        'currentValue': current,
        'options': [
          for (final mode in modes)
            if (mode case {'id': final String id, 'name': final String name})
              {'value': id, 'name': name},
        ],
      });
    }
    return groups;
  }

  static List<Map<String, dynamic>> _commands(rpc.SessionMetadata? metadata) =>
      _objects(metadata?.availableCommandsJson ?? '')
          .where((command) => command['name'] is String)
          .toList();

  static dynamic _decode(String json) => json.isEmpty ? null : jsonDecode(json);

  static Iterable<Map<String, dynamic>> _objects(String json) {
    final value = _decode(json);
    return value is List ? value.whereType<Map<String, dynamic>>() : const [];
  }

  static Iterable<Map<String, dynamic>> _choices(Object? values) sync* {
    if (values is! List) return;
    for (final value in values.whereType<Map<String, dynamic>>()) {
      if (value['options'] is List) {
        yield* _choices(value['options']);
      } else {
        yield value;
      }
    }
  }
}

class _AgentSettingsList extends StatefulWidget {
  const _AgentSettingsList({
    super.key,
    required this.options,
    required this.canChange,
    required this.onChange,
    required this.expandSingleOption,
    this.onClose,
  });

  final Iterable<Map<String, dynamic>> options;
  final bool canChange;
  final void Function(Map<String, dynamic> option, Object value) onChange;
  final bool expandSingleOption;
  final VoidCallback? onClose;

  @override
  State<_AgentSettingsList> createState() => _AgentSettingsListState();
}

class _AgentSettingsListState extends State<_AgentSettingsList> {
  String? _expanded;

  @override
  void initState() {
    super.initState();
    if (widget.expandSingleOption && widget.options.length == 1) {
      _expanded = widget.options.first['id'] as String?;
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    shrinkWrap: true,
    padding: const EdgeInsets.all(4),
    children: [
      if (widget.onClose case final close?) ...[
        Padding(
          padding: const EdgeInsets.only(left: 8, right: 4),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Session options',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              _AgentPickerRow(
                shrinkWrap: true,
                onPressed: close,
                child: const Text(
                  'Close',
                  style: TextStyle(color: _agentMuted),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 1, child: ColoredBox(color: launcherBorder)),
      ],
      for (final option in widget.options)
        if (option['id'] case final String id) ...[
          ..._rows(option, id),
          if (widget.onClose != null)
            const SizedBox(height: 1, child: ColoredBox(color: launcherBorder)),
        ],
    ],
  );

  Iterable<Widget> _rows(Map<String, dynamic> option, String id) sync* {
    final name = option['name'] as String? ?? id;
    final current = option['currentValue'];
    if (option['type'] == 'boolean' && current is bool) {
      yield Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(name)),
            MacosCheckbox(
              value: current,
              onChanged: widget.canChange
                  ? (value) => widget.onChange(option, value)
                  : null,
            ),
          ],
        ),
      );
      return;
    }
    final choices = _AgentSessionOptions._choices(option['options']).toList();
    if (choices.isEmpty) return;
    final selected = choices
        .where((choice) => choice['value'] == current)
        .firstOrNull;
    final picker = _AgentPickerRow(
      background: const Color(0xff323232),
      onPressed: () => setState(() => _expanded = _expanded == id ? null : id),
      child: Row(
        spacing: 6,
        children: [
          Expanded(
            child: Text(
              selected?['name'] as String? ?? current?.toString() ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Icon(
            _expanded == id
                ? Icons.keyboard_arrow_up
                : Icons.keyboard_arrow_down,
            size: 13,
          ),
        ],
      ),
    );
    yield Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 4, 2),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: picker,
              ),
            ),
          ),
        ],
      ),
    );
    if (_expanded != id) return;
    for (final choice in choices) {
      if (choice['value'] case final String value) {
        yield _AgentPickerRow(
          selected: value == current,
          onPressed: widget.canChange
              ? () {
                  setState(() => _expanded = null);
                  widget.onChange(option, value);
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              choice['name'] as String? ?? value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      }
    }
  }
}

class _AgentPickerRow extends StatefulWidget {
  const _AgentPickerRow({
    required this.child,
    required this.onPressed,
    this.selected = false,
    this.showSelectionBorder = true,
    this.background,
    this.shrinkWrap = false,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final bool selected;
  final bool showSelectionBorder;
  final Color? background;
  final bool shrinkWrap;

  @override
  State<_AgentPickerRow> createState() => _AgentPickerRowState();
}

class _AgentPickerRowState extends State<_AgentPickerRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: widget.onPressed == null
        ? SystemMouseCursors.basic
        : SystemMouseCursors.click,
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    child: Semantics(
      button: true,
      enabled: widget.onPressed != null,
      selected: widget.selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        child: Container(
          alignment: widget.shrinkWrap ? null : Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: widget.selected || (_hovered && widget.onPressed != null)
                ? const Color(0xff3c3d3e)
                : widget.background,
            border: Border.all(
              color: widget.selected && widget.showSelectionBorder
                  ? MacosTheme.of(context).primaryColor
                  : const Color(0x00000000),
            ),
          ),
          child: widget.child,
        ),
      ),
    ),
  );
}
