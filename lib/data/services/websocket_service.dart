import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../core/config/app_config.dart';
import '../models/ws_message.dart';

/// Keeps a live connection to the server so hazards appear on the map the
/// moment somebody reports them, without the user pulling to refresh.
///
/// A normal HTTP request only lets us ask and wait for an answer. A WebSocket
/// stays open, so the server can send us something whenever it likes.
///
/// The server sends every hazard event to every connected app, and the map
/// only draws the ones near the user anyway, so there is nothing to subscribe
/// to and nothing to unsubscribe from.
class WebSocketService {
  WebSocketChannel? _channel;
  Timer? _reconnectTimer;
  int _failedAttempts = 0;

  String? _token;
  bool _isConnected = false;
  bool _isDisposed = false;

  // Broadcast streams let more than one part of the app listen at once.
  final _events = StreamController<WsHazardUpdate>.broadcast();
  final _connection = StreamController<bool>.broadcast();

  /// Hazard events coming in from the server.
  Stream<WsHazardUpdate> get events => _events.stream;

  /// True or false each time we connect or drop, for the status indicator.
  Stream<bool> get connectionState => _connection.stream;

  bool get isConnected => _isConnected;

  /// Opens the connection. The token proves who we are, and goes in the
  /// address because a WebSocket cannot send headers when it opens.
  void connect(String token) {
    if (_isDisposed) return;
    _token = token;
    _openConnection();
  }

  void _openConnection() {
    if (_isDisposed || _token == null) return;

    try {
      final address = Uri.parse('${AppConfig.wsUrl}?token=$_token');
      _channel = WebSocketChannel.connect(address);

      _channel!.ready.then((_) {
        if (_isDisposed) return;
        _isConnected = true;
        _failedAttempts = 0; // a success resets the waiting time
        _connection.add(true);
      }).catchError((_) {
        // The stream listener below reports this, so nothing to do here.
      });

      _channel!.stream.listen(
        _onMessage,
        onError: (_) => _onDisconnected(),
        onDone: _onDisconnected,
      );
    } catch (e) {
      _scheduleReconnect();
    }
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _channel?.sink.close();
    _channel = null;
    _isConnected = false;
    _connection.add(false);
  }

  /// Closes everything for good, when the app shuts down.
  void dispose() {
    _isDisposed = true;
    disconnect();
    _events.close();
    _connection.close();
  }

  void _onMessage(dynamic raw) {
    try {
      final json = jsonDecode(raw as String) as Map<String, dynamic>;

      // Ignore anything that is not a hazard event, so an unexpected
      // message cannot crash the app.
      if (json.containsKey('type') && json.containsKey('hazard')) {
        _events.add(WsHazardUpdate.fromJson(json));
      }
    } catch (e) {
      // A message we cannot read is skipped rather than crashing.
    }
  }

  void _onDisconnected() {
    _isConnected = false;
    _connection.add(false);
    _scheduleReconnect();
  }

  /// Waits before trying again, and waits longer after each failure.
  ///
  /// The wait doubles each time: 2s, 4s, 8s and so on up to a limit. If the
  /// server is down, this stops hundreds of phones hammering it non-stop.
  void _scheduleReconnect() {
    if (_isDisposed) return;
    _reconnectTimer?.cancel();

    final doubling = 1 << _failedAttempts.clamp(0, 5); // 1, 2, 4, 8, 16, 32
    final waitMilliseconds =
        (AppConfig.wsReconnectBaseDelay.inMilliseconds * doubling)
            .clamp(0, AppConfig.wsReconnectMaxDelay.inMilliseconds);

    _failedAttempts++;
    _reconnectTimer =
        Timer(Duration(milliseconds: waitMilliseconds), _openConnection);
  }
}
