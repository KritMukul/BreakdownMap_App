import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/ws_message.dart';
import '../data/services/websocket_service.dart';
import 'auth_provider.dart';

/// The one WebSocketService the whole app shares.
final websocketServiceProvider = Provider<WebSocketService>((ref) {
  final service = WebSocketService();
  ref.onDispose(() => service.dispose());
  return service;
});

/// Hazard events coming from the server. The hazard provider listens to this
/// and merges each event into the map.
final websocketEventsProvider = Provider<Stream<WsHazardUpdate>>((ref) {
  return ref.watch(websocketServiceProvider).events;
});

/// Whether we are connected right now, for the indicator in the corner.
final isWebsocketConnectedProvider = StreamProvider<bool>((ref) {
  return ref.watch(websocketServiceProvider).connectionState;
});

/// Opens the connection once the user is logged in, and closes it when they
/// log out.
///
/// This provider exists for its side effect rather than its value, so
/// something has to read it once to start it. MapScreen does that when it
/// first appears.
final websocketManagerProvider = Provider<void>((ref) {
  final service = ref.watch(websocketServiceProvider);
  final authState = ref.watch(authStateProvider);

  authState.whenData((user) async {
    if (user == null) {
      service.disconnect();
      return;
    }

    // The server needs the login token to accept the connection.
    final token = await user.getIdToken();
    if (token != null && !service.isConnected) {
      service.connect(token);
    }
  });
});
