import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sexy_terminal/daemon/connection.dart';

const credentials = FlutterSecureStorage();

String credentialKey(ConnectionProfile profile) =>
    jsonEncode([profile.host, profile.port ?? 22, profile.username]);
