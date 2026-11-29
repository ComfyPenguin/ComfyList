import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Con Gboard flotante, el IME puede estar visible con un inset inferior de cero.
final androidImeVisibleProvider = StreamProvider<bool>((ref) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return const Stream<bool>.empty();
  }
  return const EventChannel(
    'comfy_list/ime_visibility',
  ).receiveBroadcastStream().cast<bool>();
});

/// Mientras el teclado ocupa pantalla, volver termina la edición en la ruta
/// actual. Android puede ocultarlo por su cuenta y conservar el foco del campo.
class KeyboardBackScope extends ConsumerWidget {
  const KeyboardBackScope({super.key, required this.child});

  final Widget child;

  static bool dismissIfVisible(BuildContext context, WidgetRef ref) {
    if (MediaQuery.viewInsetsOf(context).bottom == 0 &&
        ref.read(androidImeVisibleProvider).value != true) {
      return false;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    return true;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imeVisible = ref.watch(androidImeVisibleProvider).value == true;
    return PopScope<Object?>(
      canPop: !imeVisible && MediaQuery.viewInsetsOf(context).bottom == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) dismissIfVisible(context, ref);
      },
      child: child,
    );
  }
}
