import 'package:civigo/config/app_config/app_config.dart';
import 'package:civigo/features/shared/domain/app_error.dart';
import 'package:civigo/features/shared/domain/app_error_entity.dart';
import 'package:civigo/features/shared/presentation/providers/ui_alerts_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../shared/widgets/buttons/ui_button.dart';
import '../../../shared/widgets/text/ui_text.dart';
import '../../../shared/widgets/textformfield/ui_text_form_field.dart';

/// Permite al usuario autenticado actualizar sus propios datos (nombre y contraseña).
/// El correo y el rol no se pueden modificar desde aquí.
class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {

  final _formKey = GlobalKey<FormState>();
  final nameC = TextEditingController();
  final emailC = TextEditingController();
  final passwordC = TextEditingController();
  final repeatPasswordC = TextEditingController();

  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    final data = ref.read(authProvider).user?.identities?.firstOrNull?.identityData;
    nameC.text = (data?['name'] ?? '') as String;
    emailC.text = (data?['email'] ?? ref.read(authProvider).user?.email ?? '') as String;
  }

  @override
  void dispose() {
    nameC.dispose();
    emailC.dispose();
    passwordC.dispose();
    repeatPasswordC.dispose();
    super.dispose();
  }

  void _alert(String message, {AppErrorType type = AppErrorType.warning}) {
    ref.read(uiAlertsProvider.notifier).show(
      AppErrorEntity(type: type, message: message),
    );
  }

  Future<void> _save() async {

    if (isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final pass = passwordC.text;

    if (pass.isNotEmpty && pass.length < 8) {
      _alert('La contraseña debe tener al menos 8 caracteres.');
      return;
    }

    if (pass != repeatPasswordC.text) {
      _alert('Las contraseñas no coinciden.');
      return;
    }

    setState(() => isSaving = true);

    final error = await ref.read(authProvider.notifier).updateProfile(
      name: nameC.text.trim(),
      password: pass,
    );

    if (!mounted) return;
    setState(() => isSaving = false);

    if (error != null) {
      _alert(error);
      return;
    }

    passwordC.clear();
    repeatPasswordC.clear();

    _alert('Tu perfil se actualizó correctamente.', type: AppErrorType.success);

    if (context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leadingWidth: 20,
        automaticallyImplyLeading: false,
        actionsPadding: const EdgeInsets.only(right: 10),
        title: UIButton(
          title: 'Volver',
          fontColor: Colors.black54,
          fontSize: 14.0,
          icon: Icons.arrow_back_ios_new_rounded,
          iconSize: 15,
          colorIcon: Colors.black45,
          bold: true,
          borderRadius: 10,
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
          onPressed: () => context.canPop() ? context.pop() : context.go('/profile'),
        ),
        toolbarHeight: 60,
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [

                  const UIText(title: 'EDITAR PERFIL', color: Colors.black87, size: 25.0, bold: true),
                  const UIText(
                    title: 'Actualiza tu nombre o cambia tu contraseña. Deja la contraseña vacía para conservar la actual.',
                    size: 12,
                    color: Colors.black87,
                  ),

                  const SizedBox(height: 10),

                  UITextFormField(
                    title: 'Nombre completo',
                    hintText: 'Ej: Juan Andrés Pérez',
                    borderRadius: 15,
                    focusBorder: Colors.grey.shade400,
                    controller: nameC,
                    autoValidate: true,
                  ),

                  UITextFormField(
                    title: 'Correo',
                    hintText: 'example@google.com',
                    borderRadius: 15,
                    focusBorder: Colors.grey.shade400,
                    controller: emailC,
                    readOnly: true,
                    fillColor: Colors.grey.shade100,
                  ),

                  UITextFormField(
                    title: 'Nueva contraseña (opcional)',
                    hintText: 'Vacía para conservar la actual',
                    borderRadius: 15,
                    focusBorder: Colors.grey.shade400,
                    isPassword: true,
                    controller: passwordC,
                    isRequired: false,
                    validEqualsText: repeatPasswordC,
                  ),

                  UITextFormField(
                    title: 'Confirmar contraseña',
                    hintText: '*******',
                    borderRadius: 15,
                    focusBorder: Colors.grey.shade400,
                    isPassword: true,
                    controller: repeatPasswordC,
                    isRequired: false,
                    validEqualsText: passwordC,
                  ),

                  const SizedBox(height: 10),

                  SizedBox(
                    width: double.infinity,
                    child: UIButton(
                      background: AppConfig.primaryColor,
                      fontColor: Colors.white,
                      bold: true,
                      isLoading: isSaving,
                      title: 'Guardar cambios',
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
