part of '../../tirtc_flutter.dart';

final class _TiRtcVideoTextureView extends StatefulWidget {
  const _TiRtcVideoTextureView({required this.controller});

  final _TiRtcVideoOutputController controller;

  @override
  State<_TiRtcVideoTextureView> createState() => _TiRtcVideoTextureViewState();
}

final class _TiRtcVideoTextureViewState extends State<_TiRtcVideoTextureView> {
  bool _active = false;
  int _activationTicket = 0;

  @override
  void initState() {
    super.initState();
    _scheduleActivateView(widget.controller);
  }

  @override
  void didUpdateWidget(covariant _TiRtcVideoTextureView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) {
      return;
    }
    if (_active) {
      oldWidget.controller.deactivateView();
      _active = false;
    }
    _scheduleActivateView(widget.controller);
  }

  @override
  void dispose() {
    _activationTicket += 1;
    if (_active) {
      widget.controller.deactivateView();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: widget.controller.revision,
      builder: (BuildContext context, int _, Widget? child) {
        final int? textureId = _active ? widget.controller.textureId : null;
        if (textureId == null) {
          return const SizedBox.expand();
        }

        final Size? renderSize = widget.controller.renderSize;
        if (!_hasValidRenderSize(renderSize)) {
          return const SizedBox.expand(
            child: ColoredBox(color: Color(0xFF000000)),
          );
        }

        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size fittedSize = _fitRenderSize(
              renderSize: renderSize!,
              maxWidth: constraints.maxWidth,
              maxHeight: constraints.maxHeight,
            );

            return SizedBox.expand(
              child: Center(
                child: SizedBox(
                  width: fittedSize.width,
                  height: fittedSize.height,
                  child: Texture(textureId: textureId),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Size _fitRenderSize({
    required Size renderSize,
    required double maxWidth,
    required double maxHeight,
  }) {
    if (maxWidth <= 0 || maxHeight <= 0) {
      return renderSize;
    }

    final double widthScale = maxWidth / renderSize.width;
    final double heightScale = maxHeight / renderSize.height;
    final double scale = math.min(widthScale, heightScale);
    return Size(renderSize.width * scale, renderSize.height * scale);
  }

  bool _hasValidRenderSize(Size? renderSize) {
    if (renderSize == null) {
      return false;
    }
    return renderSize.width > 0 && renderSize.height > 0;
  }

  void _scheduleActivateView(_TiRtcVideoOutputController controller) {
    final int ticket = ++_activationTicket;
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted || ticket != _activationTicket || !identical(widget.controller, controller)) {
        return;
      }
      unawaited(_activateView(controller, ticket));
    });
  }

  Future<void> _activateView(_TiRtcVideoOutputController controller, int ticket) async {
    final bool active = await controller.activateView();
    if (!mounted || ticket != _activationTicket || !identical(widget.controller, controller)) {
      if (active) {
        controller.deactivateView();
      }
      return;
    }
    setState(() {
      _active = active;
    });
  }
}
