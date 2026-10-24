/// Serializes an asynchronous raw dump start with owner disposal.
final class TiRawDumpStartReservation {
  bool _reserved = false;

  bool tryReserve({required bool hasActiveDump}) {
    if (_reserved || hasActiveDump) return false;
    _reserved = true;
    return true;
  }

  bool blocksDispose({required bool hasActiveDump}) => _reserved || hasActiveDump;

  void release() {
    _reserved = false;
  }
}

/// Tracks whether the raw dump native handle is reserved for stop or released.
final class TiRawDumpHandleOperationGate {
  bool _stopReserved = false;
  bool _released = false;

  bool get released => _released;
  bool reserveStop() {
    if (_stopReserved || _released) return false;
    _stopReserved = true;
    return true;
  }

  void finishStop({required bool released}) {
    _released = released;
    _stopReserved = false;
  }
}
