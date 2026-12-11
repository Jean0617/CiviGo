import 'package:civigo/config/app_config/app_config.dart';
import 'package:civigo/config/route_config/route_paths.dart';
import 'package:civigo/features/reports/presentation/providers/incidents_provider.dart';
import 'package:civigo/features/shared/widgets/text/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/utils/utils.dart';
import '../../../shared/widgets/container/form_no_data.dart';
import '../../../shared/widgets/data_table/action_button.dart';
import '../../../shared/widgets/popup/ui_popup.dart';
import '../../../shared/domain/app_error.dart';
import '../../../shared/domain/app_error_entity.dart';
import '../../../shared/presentation/providers/ui_alerts_provider.dart';
import '../../../shared/widgets/data_table/column_config.dart';
import '../../../shared/widgets/data_table/ui_data_table.dart';
import '../../../shared/widgets/text/ui_title_action.dart';
import '../../../shared/widgets/textformfield/ui_text_form_field.dart';
import 'package:intl/intl.dart';

import '../../domain/constants.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../dashboard/presentation/models/menu_item_model.dart';

class IncidentsPage extends ConsumerStatefulWidget {
  const IncidentsPage({super.key});

  @override
  ConsumerState<IncidentsPage> createState() => _UsersPageState();
}

class _UsersPageState extends ConsumerState<IncidentsPage> {

  int totalPages = 5;
  bool isLoading = false;

  List<ColumnConfig<Map<String, dynamic>>> incidentsColumns = [
    
    ColumnConfig<Map<String, dynamic>>(
      width: 180,
      name: 'creacion',
      label: 'Creación',
      builder: (i) => Text(DateFormat('dd MMM yyyy hh:mm a',).format(DateTime.parse(i['created_at']).toLocal())),
    ),

    ColumnConfig<Map<String, dynamic>>(
      width: 120,
      name: 'id',
      label: 'Responsable',
      builder: (i) => Text( entidades.firstWhere((e) => e['id'] == i['designated_entity_id'],orElse: () => {'name':'N/A'},)['name']),
    ),

    ColumnConfig<Map<String, dynamic>>(
      width: 100,
      name: 'priority',
      label: 'Prioridad',
      builder: (i) {
        
        final Map<String, dynamic> item = priority.firstWhere((e) => e['id'] == i['priority']);
        final Color color = item['id'] == 1 ? Colors.grey : item['id'] == 2 ? Colors.orange : Colors.red;
        final IconData icon = item['id'] == 3 || item['id'] == 2? Icons.warning_amber_rounded : Icons.info_outline;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 15,),
              UIText(title: item['name'], color: Colors.white),
            ],
          )
        );
      }
    ),

    ColumnConfig<Map<String, dynamic>>(
      width: 100,
      name: 'state',
      label: 'Estado',
      builder: (i) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: i['state'] == 'pending' ? Colors.grey.withOpacity(0.2) : i['state'] == 'process'? Colors.orange.withOpacity(0.2) : Colors.green.withOpacity(0.2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          i['state'] == 'pending'? 'Pendiente' : i['state'] == 'process'? 'En gestión' : 'Resuelta',
          style: TextStyle(
            color: i['state'] == 'pending' ? Colors.black54 : i['state'] == 'process'? Colors.orange : Colors.green,
          ),
        ),
      ),
    ),

  ];

  @override
  void initState() {
    super.initState();

    Future.microtask((){
      ref.read(incidentsProvider.notifier).getIncidents();
    });
  }

  @override
  void didUpdateWidget(covariant IncidentsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    Future.microtask((){
      ref.read(incidentsProvider.notifier).getIncidents();
    });
  }

  @override
  Widget build(BuildContext context) {
    
    final state = ref.watch(incidentsProvider);
    // Las entidades gestionan incidencias, no las crean
    final canCreate = ref.watch(authProvider).user?.identities?.firstOrNull?.identityData?['role'] != UserRole.entity.name;

    return UnFocusKeyboard(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.only(left: 10.0, right: 10.0, top: 10),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [

                UITitleAction(
                  title: 'INCIDENTES',
                  subTitle: 'Crea y supervisa tus incidencias reportadas.',
                  icon: canCreate ? Icons.campaign_outlined : null,
                  onTap: canCreate ? () => context.pushNamed(RoutePaths.newIncident) : null
                ),

                SizedBox(height: 5),

                Row(
                  spacing: 5,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [

                    Expanded(
                      child: UITextFormField(
                        hintText: 'Buscar por identificación o nombre...',
                        borderRadius: 30,
                        focusBorder: Colors.grey.shade400,
                        suffixIcon: IconButton(
                          icon: Icon(Icons.search),
                          onPressed: () => ref.read(incidentsProvider.notifier).getIncidents(), 
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 20),

                state.isLoading?

                  Column(
                    spacing: 5,
                    children: [
                      
                      SpinKitFadingCircle(
                        color: AppConfig.primaryColor,
                        size: 40,
                      ),

                      UIText(
                        title: 'Cargando...',
                        size: 13,
                      )

                    ],
                  )

                :state.incidents.isEmpty?

                  FormNoData()

                :
                  buildDataTable(state.incidents),
      
                SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool get _isAdmin =>
    ref.read(authProvider).user?.identities?.firstOrNull?.identityData?['role'] == UserRole.admin.name;

  Future<void> _confirmDelete(Map<String, dynamic> incident) async {

    final confirmed = await uiConfirmDialog(
      context,
      title: 'Eliminar reporte',
      message: 'Se eliminará el reporte #${incident['id']} de forma permanente. Esta acción no se puede deshacer.',
      confirmLabel: 'Eliminar',
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    final ok = await ref.read(incidentsProvider.notifier).deleteIncident(incident['id'] as int);

    if (!mounted) return;

    ref.read(uiAlertsProvider.notifier).show(
      ok
        ? AppErrorEntity(type: AppErrorType.success, message: 'Reporte eliminado correctamente.')
        : AppErrorEntity(type: AppErrorType.warning, message: 'No se pudo eliminar el reporte.'),
    );
  }

  UIDataTable<Map<String, dynamic>> buildDataTable(List<Map<String, dynamic>> data) {
    return UIDataTable<Map<String, dynamic>>(
      data: data,
      columns: incidentsColumns,
      totalPages: totalPages,
      isLoading: isLoading,
      onPageChange: (page) {
        ref.read(incidentsProvider.notifier).getIncidents();
      },
      actions: [
        ActionButton<Map<String, dynamic>>(
          icon: Icons.remove_red_eye_outlined,
          color: Colors.blueGrey,
          tooltip: 'Ver incidencia',
          onPressed: (incident) => context.pushNamed(RoutePaths.incidentDetail, pathParameters: {'id': '${incident['id']}'}),
        ),
        // Eliminar: exclusivo del administrador
        if(_isAdmin)
          ActionButton<Map<String, dynamic>>(
            icon: Icons.delete_forever,
            color: Colors.red,
            tooltip: 'Eliminar',
            onPressed: _confirmDelete,
          ),
      ],
    );
  }

}



