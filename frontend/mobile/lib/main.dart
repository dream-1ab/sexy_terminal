import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:provider/provider.dart';
import 'package:sexy_terminal/state/app_state.dart';
import 'package:sexy_terminal/daemon/connection.dart';

import 'transport/bridge/frb_generated.dart';
import 'transport/in_app_ssh_transporter.dart';
import 'ui/pages/launcher_page.dart';

import 'transport/ssh_credentials.dart';

Future<void>? _bridge;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState(
    includeLocal: false,
    themeAsset: 'packages/sexy_terminal/assets/gogh_themes.json',
    connectionFactory: (profile) =>
        DaemonConnection(profile, sshTransporter: _mobileTransport(profile)),
  );
  runApp(SexyTerminalMobile(state: state, initialize: state.initialize()));
}

InAppSSHTransporter _mobileTransport(ConnectionProfile profile) {
  Future<Map<String, dynamic>>? identity;
  Future<Map<String, dynamic>> load() =>
      identity ??= credentials.read(key: credentialKey(profile)).then((value) {
        if (value == null)
          throw StateError(
            'Edit this connection to add its SSH key and host fingerprint.',
          );
        return jsonDecode(value) as Map<String, dynamic>;
      });
  return InAppSSHTransporter(
    host: profile.host,
    port: profile.port ?? 22,
    user: profile.username,
    loadHostFingerprint: () async => (await load())['fingerprint'] as String,
    loadPrivateKey: () async {
      final saved = await load();
      await (_bridge ??=
          RustLib.init(
            externalLibrary: Platform.isAndroid
                ? ExternalLibrary.open('libsexy_terminal_ssh.so')
                : ExternalLibrary.open(
                    '${File(Platform.resolvedExecutable).parent.path}/Frameworks/SexyTerminalSSH.framework/SexyTerminalSSH',
                  ),
          ).onError((Object error, stack) {
            _bridge = null;
            Error.throwWithStackTrace(error, stack);
          }));
      return (
        key: saved['key'] as String,
        passphrase: saved['passphrase'] as String?,
      );
    },
  );
}

class SexyTerminalMobile extends StatelessWidget {
  static const _inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(10)),
    borderSide: BorderSide.none,
  );

  const SexyTerminalMobile({
    super.key,
    required this.state,
    required this.initialize,
  });
  final AppState state;
  final Future<void> initialize;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: state,
    child: MaterialApp(
      title: 'Sexy terminal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xff85b9ff),
          surface: Color(0xff202228),
        ),
        scaffoldBackgroundColor: const Color(0xff15161a),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xff1b1d22),
          elevation: 0,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Color(0xff1b1d22),
          indicatorColor: Color(0xff263b57),
          height: 62,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Color(0xff2a2c34),
          border: _inputBorder,
          enabledBorder: _inputBorder,
          focusedBorder: _inputBorder,
          disabledBorder: _inputBorder,
          errorBorder: _inputBorder,
          focusedErrorBorder: _inputBorder,
        ),
      ),
      home: FutureBuilder<void>(
        future: initialize,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              body: SafeArea(
                child: Center(child: SelectableText('${snapshot.error}')),
              ),
            );
          }
          return snapshot.connectionState == ConnectionState.done
              ? const LauncherPage()
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
        },
      ),
    ),
  );
}
