// Why a tab shows no picture, in words for the person holding the
// phone: what happened, and what they can do. Where the camera comes back by
// itself the card only says that it waits.
import 'package:material_ui/material_ui.dart';
import 'package:zx_camera/zx_camera.dart';

import 'hub.dart';
import 'look.dart';

/// What keeps the picture away.
enum CameraProblem {
  /// The app may not use the camera.
  permission(
    Icons.lock_outline,
    'Camera access is off',
    'Allow the camera for this app in the settings. The picture comes back '
        'by itself when you return.',
  ),

  /// The camera was unplugged; it comes back when it is plugged in.
  unplugged(
    Icons.power_outlined,
    'The camera was unplugged',
    'Plug it in again. The picture comes back by itself.',
  ),

  /// Another app has the camera.
  inUse(
    Icons.filter_none,
    'Another app is using the camera',
    'Close the other app or stop its camera. The picture comes back by '
        'itself.',
  ),

  /// The phone is too warm.
  hot(
    Icons.thermostat,
    'The camera pauses while the phone cools down',
    'The picture comes back by itself.',
  ),

  /// Another app shares the screen.
  sharing(
    Icons.vertical_split_outlined,
    'The camera pauses while another app shares the screen',
    'The picture comes back by itself.',
  ),

  /// There is no camera to open.
  noCamera(
    Icons.no_photography_outlined,
    'No camera found',
    'Connect a camera, or choose another one in Devices.',
  ),

  /// Anything else.
  failed(
    Icons.error_outline,
    'The camera could not start',
    'Try again. If it keeps happening, restart the camera or the device.',
  );

  const CameraProblem(this.icon, this.title, this.text);

  /// Its picture.
  final IconData icon;

  /// What happened.
  final String title;

  /// What to do.
  final String text;

  /// Whether the camera comes back without the person: no button.
  bool get waits => switch (this) {
    unplugged || inUse || hot || sharing => true,
    _ => false,
  };

  /// The problem of a lane that failed with [error] or is interrupted by
  /// [interruption]; null while nothing keeps the picture away.
  static CameraProblem? of(Object? error, ZxCameraInterruption? interruption) {
    if (error != null) {
      return switch (error) {
        ZxCameraException(code: ZxCameraErrorCode.permissionDenied) =>
          permission,
        ZxCameraException(
          code: ZxCameraErrorCode.notFound || ZxCameraErrorCode.disconnected,
        ) =>
          noCamera,
        // The camera plugin: CameraAccessDenied and its kin.
        _ when '$error'.contains('AccessDenied') => permission,
        _ => failed,
      };
    }
    return switch (interruption) {
      ZxCameraInterruption.disconnected => unplugged,
      ZxCameraInterruption.inUse || ZxCameraInterruption.otherCamera => inUse,
      ZxCameraInterruption.systemPressure => hot,
      ZxCameraInterruption.multitasking => sharing,
      // The app is out of sight: nobody sees the card.
      ZxCameraInterruption.background || null => null,
    };
  }
}

/// The card of the showcase camera on Processors and Devices, while
/// something keeps its picture away.
class ShowcaseProblem extends StatelessWidget {
  /// Creates the card.
  const ShowcaseProblem({super.key, this.gap = 0});

  /// The space under the card, when it shows.
  final double gap;

  @override
  Widget build(BuildContext context) {
    final hub = HubScope.read(context);
    return ValueListenableBuilder(
      valueListenable: hub.showcase,
      builder: (context, state, _) {
        final problem = CameraProblem.of(
          state.error,
          state.status == ZxCameraStatus.interrupted
              ? state.interruption
              : null,
        );
        if (problem == null) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(bottom: gap),
          child: ProblemCard(
            problem: problem,
            details: state.error?.toString(),
            onRetry: hub.retry,
          ),
        );
      },
    );
  }
}

/// The card of [problem] over the empty picture.
class ProblemCard extends StatelessWidget {
  /// Creates the card.
  const ProblemCard({
    super.key,
    required this.problem,
    required this.onRetry,
    this.details,
  });

  /// What keeps the picture away.
  final CameraProblem problem;

  /// Opens the camera anew.
  final VoidCallback onRetry;

  /// The error as it came, for developers: only when [problem] is failed.
  final String? details;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Look.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Look.edge),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Look.zx.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(problem.icon, size: 26, color: Look.zx),
                  ),
                ),
                const SizedBox(height: 12),
                Semantics(
                  header: true,
                  child: Text(
                    problem.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      height: 24 / 18,
                      fontWeight: FontWeight.w600,
                      color: Look.text,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  problem.text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Look.soft,
                  ),
                ),
                const SizedBox(height: 16),
                if (problem.waits)
                  const _Waiting()
                else if (problem == CameraProblem.permission)
                  const _Action(
                    icon: Icons.open_in_new,
                    text: 'Open the settings',
                    onPressed: ZxCamera.openSettings,
                  )
                else
                  _Action(
                    icon: Icons.refresh,
                    text: 'Try again',
                    onPressed: onRetry,
                  ),
                if (problem == CameraProblem.failed && details != null)
                  _Details(details!),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 44,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox.square(
          dimension: 16,
          child: CircularProgressIndicator(strokeWidth: 1.8, color: Look.muted),
        ),
        SizedBox(width: 8),
        Text(
          'Waiting for the camera',
          style: TextStyle(fontSize: 13, color: Look.muted),
        ),
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.text,
    required this.onPressed,
  });

  final IconData icon;
  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 18),
    label: Text(text),
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      backgroundColor: Look.zx,
      foregroundColor: Look.ground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
  );
}

/// The error as it came, folded away.
class _Details extends StatefulWidget {
  const _Details(this.text);

  final String text;

  @override
  State<_Details> createState() => _DetailsState();
}

class _DetailsState extends State<_Details> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 4),
      TextButton(
        onPressed: () => setState(() => _open = !_open),
        style: TextButton.styleFrom(
          foregroundColor: Look.muted,
          minimumSize: const Size.fromHeight(32),
          textStyle: const TextStyle(fontSize: 12),
        ),
        child: Text(_open ? 'Hide the details' : 'Details for developers'),
      ),
      if (_open)
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Look.ground,
            borderRadius: BorderRadius.circular(10),
          ),
          child: SelectableText(
            widget.text,
            style: Txt.number(
              11,
              color: Look.soft,
              weight: FontWeight.w400,
            ).copyWith(height: 16 / 11),
          ),
        ),
    ],
  );
}
