import 'dart:async';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../icons.dart';
import '../strings.dart';
import '../theme.dart';
import 'field.dart';

enum _Camera { opening, refused, missing, ready }

/// The back camera's picture, filling its box. It is only shown: nothing is
/// recorded, and the microphone stays off.
class CameraView extends StatefulWidget {
  const CameraView({super.key});

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> {
  late final AppLifecycleListener _lifecycle;
  CameraController? _controller;
  _Camera _state = _Camera.opening;

  /// Tells an opening that was overtaken by a close.
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: _close,
      onShow: () => unawaited(_open()),
    );
    unawaited(_open());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _attempt++;
    unawaited(_controller?.dispose());
    super.dispose();
  }

  void _close() {
    _attempt++;
    final controller = _controller;
    setState(() {
      _controller = null;
      _state = _Camera.opening;
    });
    unawaited(controller?.dispose());
  }

  Future<void> _open() async {
    final attempt = ++_attempt;
    CameraController? controller;
    var state = _Camera.ready;
    try {
      if (!(await Permission.camera.request()).isGranted) {
        state = _Camera.refused;
      } else {
        final cameras = await availableCameras();
        final back = cameras
            .where((c) => c.lensDirection == CameraLensDirection.back)
            .firstOrNull;
        if (back == null) {
          state = _Camera.missing;
        } else {
          controller = CameraController(
            back,
            ResolutionPreset.high,
            enableAudio: false,
          );
          await controller.initialize();
        }
      }
    } on Exception {
      // The hunt works without a picture, so a camera that fails is no camera.
      unawaited(controller?.dispose());
      controller = null;
      state = _Camera.missing;
    }
    if (!mounted || attempt != _attempt) {
      unawaited(controller?.dispose());
      return;
    }
    setState(() {
      _controller = controller;
      _state = state;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final controller = _controller;
    return switch (_state) {
      _Camera.opening => const ColoredBox(color: Inks.ink),
      _Camera.ready when controller != null => ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: 1000,
            height: 1000 * controller.value.aspectRatio,
            child: CameraPreview(controller),
          ),
        ),
      ),
      _Camera.refused => _Note(
        title: strings.cameraAsk,
        body: strings.cameraAskBody,
        action: strings.openSettings,
        onAction: () => unawaited(openAppSettings()),
      ),
      _ => _Note(title: strings.cameraNone, body: strings.cameraNoneBody),
    };
  }
}

class _Note extends StatelessWidget {
  const _Note({
    required this.title,
    required this.body,
    this.action,
    this.onAction,
  });

  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Inks.ink,
    child: DefaultTextStyle.merge(
      style: const TextStyle(color: Inks.paper),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(pageMargin, 20, pageMargin, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(AppIcons.camera, color: Inks.paper, size: 32),
            const SizedBox(height: 12),
            Text(title, style: AppText.section),
            const SizedBox(height: 6),
            Text(body, style: AppText.body),
            if (action != null)
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Inks.moderate,
                  padding: EdgeInsets.zero,
                ),
                onPressed: onAction,
                child: Text(action!),
              ),
          ],
        ),
      ),
    ),
  );
}
