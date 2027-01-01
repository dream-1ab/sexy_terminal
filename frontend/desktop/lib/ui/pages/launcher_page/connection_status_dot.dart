import 'package:flutter/widgets.dart';

import '../../../state/app_state.dart';

class ConnectionStatusDot extends StatelessWidget {
  const ConnectionStatusDot({super.key, required this.status, this.size = 7});

  final ConnectionStatus status;
  final double size;

  Widget _dot(Color color) => DecoratedBox(
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    child: SizedBox.square(dimension: size),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: status.name,
    child: ConnectionStatusColor(status: status, builder: _dot),
  );
}

class ConnectionStatusColor extends StatelessWidget {
  const ConnectionStatusColor({
    super.key,
    required this.status,
    required this.builder,
  });

  final ConnectionStatus status;
  final Widget Function(Color color) builder;

  static const _red = Color(0xffff5252);
  static const _gray = Color(0xff777777);
  static const _green = Color(0xff78da96);

  @override
  Widget build(BuildContext context) => switch (status) {
    ConnectionStatus.connected => builder(_green),
    ConnectionStatus.disabled => builder(_gray),
    ConnectionStatus.connecting when !MediaQuery.disableAnimationsOf(context) =>
      _ConnectingDot(builder: (red) => builder(red ? _red : _gray)),
    _ => builder(_red),
  };
}

class _ConnectingDot extends StatefulWidget {
  const _ConnectingDot({required this.builder});

  final Widget Function(bool red) builder;

  @override
  State<_ConnectingDot> createState() => _ConnectingDotState();
}

class _ConnectingDotState extends State<_ConnectingDot>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  )..repeat();

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _animation,
    builder: (_, _) => widget.builder(_animation.value < 0.5),
  );
}
