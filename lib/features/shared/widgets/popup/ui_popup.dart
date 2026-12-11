import 'package:flutter/material.dart';

void uIDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusGeometry.circular(15)
      ),
      titlePadding: EdgeInsets.only(left: 10, top: 10, right: 10),
      contentPadding: EdgeInsets.all(10),
      backgroundColor: Colors.white,
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

/// Aviso de permiso no otorgado, con botón para ir a la configuración.
/// Si [onOpenSettings] es null (por ejemplo en web) solo muestra el mensaje.
Future<void> uiPermissionDialog(
  BuildContext context, {
  required String title,
  required String message,
  Future<void> Function()? onOpenSettings,
}) {
  return showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      backgroundColor: Colors.white,
      icon: const Icon(Icons.lock_outline, color: Colors.orange, size: 36),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(message, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(onOpenSettings == null ? 'Entendido' : 'Cancelar'),
        ),
        if (onOpenSettings != null)
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await onOpenSettings();
            },
            child: const Text('Abrir configuración'),
          ),
      ],
    ),
  );
}


/// Confirmación de una acción (por ejemplo eliminar). Devuelve true si el usuario acepta.
Future<bool> uiConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Aceptar',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            confirmLabel,
            style: TextStyle(color: destructive ? Colors.red : null),
          ),
        ),
      ],
    ),
  );

  return result == true;
}
