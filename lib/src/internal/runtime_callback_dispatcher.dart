import 'dart:ffi';

import 'generated/runtime_bindings.g.dart' as abi;

/// Internal bridge that transfers Runtime-owned callback tasks onto the Dart isolate.
final class TiRtcRuntimeCallbackDispatcher {
  TiRtcRuntimeCallbackDispatcher()
      : _callable = NativeCallable<Void Function(abi.TiCallbackTaskFn, Pointer<Void>, Pointer<Void>)>.listener((
          abi.TiCallbackTaskFn task,
          Pointer<Void> taskData,
          Pointer<Void> _,
        ) {
          final void Function(Pointer<Void>) invoke = task.asFunction();
          invoke(taskData);
        });

  final NativeCallable<Void Function(abi.TiCallbackTaskFn, Pointer<Void>, Pointer<Void>)> _callable;

  abi.TiCallbackDispatchFn get nativeFunction => _callable.nativeFunction;

  void writeTo(abi.TiCallbackDispatcher target) {
    target
      ..dispatch = _callable.nativeFunction
      ..user_data = nullptr;
  }

  void close() {
    _callable.close();
  }
}
