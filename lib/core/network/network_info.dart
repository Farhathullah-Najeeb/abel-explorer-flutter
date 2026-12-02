import 'package:connectivity_plus/connectivity_plus.dart';

abstract interface class NetworkInfo {
  Future<bool> get isConnected;
  Stream<bool> get onConnectivityChanged;
}

class NetworkInfoImpl implements NetworkInfo {
  NetworkInfoImpl({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  @override
  Future<bool> get isConnected async {
    try {
      var results = await _connectivity.checkConnectivity();
      if (_hasConnection(results)) return true;
      // On iOS cold start, NWPathMonitor may report `none` briefly before
      // emitting the active interface; re-check once after a short yield.
      await Future<void>.delayed(const Duration(milliseconds: 150));
      results = await _connectivity.checkConnectivity();
      return _hasConnection(results);
    } catch (_) {
      return true;
    }
  }

  @override
  Stream<bool> get onConnectivityChanged {
    return _connectivity.onConnectivityChanged.map(_hasConnection).distinct();
  }
}
