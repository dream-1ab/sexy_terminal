part of 'coding_agent_tab.dart';

class _AgentElicitationForm extends StatefulWidget {
  const _AgentElicitationForm({
    super.key,
    required this.form,
    required this.onAnswer,
  });

  final rpc.Elicitation form;
  final Future<void> Function(Map<String, Object?>?) onAnswer;

  @override
  State<_AgentElicitationForm> createState() => _AgentElicitationFormState();
}

class _AgentElicitationFormState extends State<_AgentElicitationForm> {
  late final Map<String, dynamic> _fields;
  late final Set<String> _required;
  final _values = <String, Object?>{};
  final _inputs = <String, TextEditingController>{};
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final schema = jsonDecode(widget.form.schemaJson) as Map<String, dynamic>;
    _fields = schema['properties'] as Map<String, dynamic>? ?? {};
    _required = (schema['required'] as List? ?? []).whereType<String>().toSet();
    for (final MapEntry(key: id, value: raw) in _fields.entries) {
      if (raw is! Map<String, dynamic>) continue;
      final value = raw['default'];
      if (value != null) _values[id] = value;
      if (raw['type'] == 'boolean') _values[id] ??= false;
      if (raw['type'] == 'array') _values[id] ??= <String>[];
      if (_isTextField(raw)) {
        _inputs[id] = TextEditingController(text: value?.toString());
      }
    }
  }

  @override
  void dispose() {
    for (final input in _inputs.values) {
      input.dispose();
    }
    super.dispose();
  }

  bool _isTextField(Map<String, dynamic> field) =>
      const {'string', 'integer', 'number'}.contains(field['type']) &&
      _choices(field).isEmpty;

  List<({String value, String title, String? description})> _choices(
    Map<String, dynamic> field,
  ) {
    final schema = field['type'] == 'array' ? field['items'] : field;
    if (schema is! Map) return const [];
    return [
      for (final option in (schema['enum'] as List? ?? []).whereType<String>())
        (value: option, title: option, description: null),
      for (final option
          in (schema['oneOf'] as List? ?? schema['anyOf'] as List? ?? []))
        if (option case {'const': final String value})
          (
            value: value,
            title: option['title'] as String? ?? value,
            description: option['description'] as String?,
          ),
    ];
  }

  Future<void> _submit({required bool decline}) async {
    final answers = <String, Object?>{};
    if (!decline) {
      for (final MapEntry(key: id, value: field) in _fields.entries) {
        if (field is! Map<String, dynamic>) continue;
        final text = _inputs[id]?.text;
        final value = switch (field['type']) {
          'integer' when text != null => int.tryParse(text),
          'number' when text != null => double.tryParse(text),
          _ => text ?? _values[id],
        };
        if ((text != null && text.isNotEmpty && value == null) ||
            (value is double && !value.isFinite)) {
          setState(
            () => _error = 'Enter a valid number for ${field['title'] ?? id}.',
          );
          return;
        }
        if (value == null || value == '' || (value is List && value.isEmpty)) {
          if (_required.contains(id)) {
            setState(
              () =>
                  _error = 'Answer ${field['title'] ?? id} before continuing.',
            );
            return;
          }
          continue;
        }
        answers[id] = value;
      }
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onAnswer(decline ? null : answers);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  bool get _canSubmit {
    if (_submitting) return false;
    bool hasAnswer(String id) {
      final value = _inputs[id]?.text.trim() ?? _values[id];
      return value != null &&
          value != '' &&
          (value is! List || value.isNotEmpty);
    }

    return _required.every(hasAnswer) &&
        (_fields.isEmpty || _fields.keys.any(hasAnswer));
  }

  Widget _submitButton() => PushButton(
    controlSize: ControlSize.regular,
    secondary: true,
    onPressed: _canSubmit ? () => _submit(decline: false) : null,
    child: const Text('Submit'),
  );

  Iterable<Widget> _field(
    String id,
    Map<String, dynamic> schema, {
    required bool inlineSubmit,
  }) sync* {
    final title = schema['title'] as String? ?? id;
    final description = schema['description'] as String?;
    final message = widget.form.message.trim();
    final choices = _choices(schema);
    if (title.trim() != message && title.trim() != description?.trim()) {
      yield Text(
        title,
        style: TextStyle(
          color: choices.isEmpty ? _agentMuted : _agentForeground,
          fontWeight: choices.isEmpty ? FontWeight.normal : FontWeight.w600,
        ),
      );
    }
    if (description != null &&
        description.isNotEmpty &&
        description.trim() != message) {
      yield Text(description, style: const TextStyle(color: _agentMuted));
    }
    if (choices.isNotEmpty) {
      final multiple = schema['type'] == 'array';
      final selected = multiple
          ? (_values[id] as List? ?? []).whereType<String>().toSet()
          : {_values[id]};
      yield Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, option) in choices.indexed) ...[
            if (index > 0)
              const SizedBox(
                height: 1,
                child: ColoredBox(color: launcherBorder),
              ),
            _AgentPickerRow(
              selected: selected.contains(option.value),
              showSelectionBorder: false,
              onPressed: _submitting
                  ? null
                  : () => setState(() {
                      if (multiple) {
                        if (!selected.remove(option.value))
                          selected.add(option.value);
                        _values[id] = selected.toList();
                      } else {
                        _values[id] = option.value;
                      }
                    }),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      multiple
                          ? (selected.contains(option.value)
                                ? Icons.check_box_outlined
                                : Icons.check_box_outline_blank)
                          : (selected.contains(option.value)
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked),
                      color: selected.contains(option.value)
                          ? MacosTheme.of(context).primaryColor
                          : _agentMuted,
                      size: 14,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          option.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (option.description case final description?)
                          Text(
                            description,
                            style: const TextStyle(color: _agentMuted),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      );
    } else if (_inputs[id] case final input?) {
      final textField = MacosTextField(
        controller: input,
        enabled: !_submitting,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) {
          if (_canSubmit) unawaited(_submit(decline: false));
        },
      );
      yield inlineSubmit
          ? Row(
              spacing: 6,
              children: [
                Expanded(child: textField),
                _submitButton(),
              ],
            )
          : textField;
    } else if (schema['type'] == 'boolean') {
      yield MacosCheckbox(
        value: _values[id] == true,
        onChanged: _submitting
            ? null
            : (value) => setState(() => _values[id] = value),
      );
    } else {
      yield const Text('Unsupported form field');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lastField = _fields.keys.lastOrNull;
    final inlineSubmit = _inputs.containsKey(lastField);
    final message = widget.form.message.trim();
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 10),
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: launcherPanel,
        border: Border.all(color: launcherBorder),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 5,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Questions',
                  style: MacosTheme.of(context).typography.headline,
                ),
              ),
              _AgentIconButton(
                tooltip: 'Dismiss question',
                icon: const Icon(Icons.close, size: 13, color: _agentMuted),
                onPressed: _submitting ? null : () => _submit(decline: true),
              ),
            ],
          ),
          if (message.isNotEmpty && message != 'Questions')
            Text(message, style: const TextStyle(color: _agentMuted)),
          for (final MapEntry(key: id, value: field) in _fields.entries)
            if (field is Map<String, dynamic>)
              ..._field(
                id,
                field,
                inlineSubmit: inlineSubmit && id == lastField,
              ),
          if (_error case final error?) SelectableText(error),
          if (!inlineSubmit)
            Align(alignment: Alignment.centerRight, child: _submitButton()),
        ],
      ),
    );
  }
}
