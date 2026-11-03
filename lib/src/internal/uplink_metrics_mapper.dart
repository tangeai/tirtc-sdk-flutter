import '../public/metrics.dart';
import 'generated/runtime_bindings.g.dart' as abi;

TiRtcUplinkMetricsSnapshot? mapUplinkMetricsSnapshot({
  required int routeState,
  required int sentToTransportFrames,
  required int droppedNoTransportFrames,
  required int droppedNoSubscriberFrames,
  required int droppedTransportRejectedFrames,
}) {
  final TiRtcUplinkRouteState? mappedRoute = switch (routeState) {
    abi.TI_RTC_UPLINK_ROUTE_NOT_BOUND => TiRtcUplinkRouteState.notBound,
    abi.TI_RTC_UPLINK_ROUTE_NO_TRANSPORT => TiRtcUplinkRouteState.noTransport,
    abi.TI_RTC_UPLINK_ROUTE_WAITING_SUBSCRIBER => TiRtcUplinkRouteState.waitingSubscriber,
    abi.TI_RTC_UPLINK_ROUTE_READY => TiRtcUplinkRouteState.ready,
    _ => null,
  };
  if (mappedRoute == null) {
    return null;
  }
  return TiRtcUplinkMetricsSnapshot(
    routeState: mappedRoute,
    sentToTransportFrames: sentToTransportFrames,
    droppedNoTransportFrames: droppedNoTransportFrames,
    droppedNoSubscriberFrames: droppedNoSubscriberFrames,
    droppedTransportRejectedFrames: droppedTransportRejectedFrames,
  );
}
