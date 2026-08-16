import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';

/// Checks every 15 seconds whether our backend server is alive.
///
/// main.dart watches this and shows the maintenance screen when it is false,
/// so a server that is down looks like a clear message rather than a map
/// that silently fails to load anything.
final backendHealthProvider = StreamProvider<bool>((ref) async* {
  Future<bool> isServerUp() async {
    try {
      final response = await http
          .get(Uri.parse('${AppConfig.baseUrl}/health'))
          .timeout(const Duration(seconds: 3));

      return response.statusCode == 200;
    } catch (e) {
      // No internet, server down, or took too long — all mean "not up".
      return false;
    }
  }

  // Check once immediately, so the app does not wait 15 seconds to start.
  yield await isServerUp();

  // Then keep checking. `yield` sends each new answer to whoever is watching.
  await for (final _ in Stream.periodic(const Duration(seconds: 15))) {
    yield await isServerUp();
  }
});
