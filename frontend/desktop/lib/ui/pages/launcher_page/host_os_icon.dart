import 'package:flutter/widgets.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class HostOsIcon extends StatelessWidget {
  const HostOsIcon(
    this.operatingSystem, {
    super.key,
    required this.size,
    this.color,
  });

  final String operatingSystem;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => FaIcon(
    _hostOsIcon(operatingSystem),
    size: size,
    color: color,
    semanticLabel: operatingSystem,
  );
}

FaIconData _hostOsIcon(String system) => switch (system.toLowerCase()) {
  final os when os.contains('windows') => FontAwesomeIcons.windows,
  final os
      when os.contains('macos') ||
          os.contains('mac os') ||
          os.contains('darwin') =>
    FontAwesomeIcons.apple,
  final os when os.contains('ubuntu') => FontAwesomeIcons.ubuntu,
  final os when os.contains('debian') => FontAwesomeIcons.debian,
  final os when os.contains('fedora') => FontAwesomeIcons.fedora,
  final os when os.contains('red hat') => FontAwesomeIcons.redhat,
  final os when os.contains('suse') => FontAwesomeIcons.suse,
  final os when os.contains('raspbian') => FontAwesomeIcons.raspberryPi,
  final os when os.contains('freebsd') => FontAwesomeIcons.freebsd,
  final os when os.contains('linux') => FontAwesomeIcons.linux,
  _ => FontAwesomeIcons.computer,
};
