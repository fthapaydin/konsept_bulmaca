import 'dart:async';
import 'dart:io';

/// Gerçek internet erişilebilirliğini kontrol eden hafif bağlantı servisi.
/// Ek native eklenti gerektirmez; testlerde deterministik olarak taklit edilebilir.
abstract class ConnectivityService {
  bool get isOnline;
  Stream<bool> get onStatusChanged;

  Future<bool> checkOnline();
  void startReconnectWatch({Duration interval = const Duration(seconds: 15)});
  void stopReconnectWatch();
  void dispose();
}

/// DNS çözümlemesi üzerinden gerçek internet erişimini doğrulayan servis.
/// Yalnızca çevrimdışı bekleyen senkronizasyon varken düşük maliyetli izleme yapar.
class DnsConnectivityService implements ConnectivityService {
  DnsConnectivityService({
    this.hosts = const ['firestore.googleapis.com', 'clients3.google.com'],
    this.timeout = const Duration(milliseconds: 2500),
  });

  final List<String> hosts;
  final Duration timeout;

  final StreamController<bool> _controller =
      StreamController<bool>.broadcast(sync: true);
  bool _isOnline = true;
  bool _disposed = false;
  Timer? _watchTimer;

  @override
  bool get isOnline => _isOnline;

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  @override
  Future<bool> checkOnline() async {
    if (_disposed) return _isOnline;
    var reachable = false;
    for (final host in hosts) {
      try {
        final result = await InternetAddress.lookup(host).timeout(timeout);
        if (result.isNotEmpty && result.first.rawAddress.isNotEmpty) {
          reachable = true;
          break;
        }
      } catch (_) {
        // Sonraki ana makineyi dene
      }
    }
    _updateStatus(reachable);
    return _isOnline;
  }

  void _updateStatus(bool online) {
    if (_disposed) return;
    if (_isOnline != online) {
      _isOnline = online;
      if (!_controller.isClosed) {
        _controller.add(online);
      }
    }
  }

  @override
  void startReconnectWatch({
    Duration interval = const Duration(seconds: 15),
  }) {
    if (_disposed) return;
    if (_watchTimer != null && _watchTimer!.isActive) return;
    _watchTimer = Timer.periodic(interval, (_) {
      unawaited(checkOnline());
    });
  }

  @override
  void stopReconnectWatch() {
    _watchTimer?.cancel();
    _watchTimer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    stopReconnectWatch();
    _controller.close();
  }
}

/// Testler ve kontrollü çevrimdışı simülasyonlar için sabit/değiştirilebilir servis.
class StaticConnectivityService implements ConnectivityService {
  StaticConnectivityService({bool initialOnline = true})
      : _isOnline = initialOnline;

  final StreamController<bool> _controller =
      StreamController<bool>.broadcast(sync: true);
  bool _isOnline;
  bool _watching = false;

  bool get isWatching => _watching;

  @override
  bool get isOnline => _isOnline;

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  void setOnline(bool online) {
    if (_isOnline == online) return;
    _isOnline = online;
    if (!_controller.isClosed) {
      _controller.add(online);
    }
  }

  @override
  Future<bool> checkOnline() async => _isOnline;

  @override
  void startReconnectWatch({
    Duration interval = const Duration(seconds: 15),
  }) {
    _watching = true;
  }

  @override
  void stopReconnectWatch() {
    _watching = false;
  }

  @override
  void dispose() {
    _watching = false;
    _controller.close();
  }
}
