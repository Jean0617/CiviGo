

import 'package:civigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:civigo/features/dashboard/presentation/models/menu_item_model.dart';
import 'package:civigo/features/reports/presentation/pages/preview_photo.dart';
import 'package:civigo/features/shared/utils/responsive.dart';

import 'package:civigo/features/entities/presentation/pages/entities.dart';
import 'package:civigo/features/reports2/presentation/pages/reports.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../config/route_config/route_paths.dart';
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_body_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/dashboard/presentation/pages/menu_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/map/presentation/pages/map_page.dart';
import '../../features/reports/presentation/pages/analyze_ai_page.dart';
import '../../features/reports/presentation/pages/incident_detail.dart';
import '../../features/reports/presentation/pages/screens.dart';
import '../../features/users/presentation/pages/edit_profile_page.dart';
import '../../features/users/presentation/pages/new_user_page.dart' hide Step2;
import '../../features/users/presentation/pages/users_page.dart';
part 'router_provider.g.dart';

final publicRoutes = [
  RoutePaths.homePath,
  RoutePaths.loginPath,
  RoutePaths.registerPath,
];

@riverpod
GoRouter appRouter(Ref ref) {
  
  final isLogin = ref.watch(
    authProvider.select((s) => s.isLogin),
  );

  final role = ref.watch(
    authProvider.select((s) => s.user?.identities?.firstOrNull?.identityData?['role']),
  );

  return GoRouter(
    initialLocation: RoutePaths.homePath,
    redirect: (context, state) {

      final location = state.matchedLocation;

      // Usuario NO autenticado
      if (!isLogin) {
        print('entro condicoo');
        // Permitir navegar a rutas públicas
        if (publicRoutes.contains(location)) {
          return null;
        }

        // Cualquier otra ruta requiere login
        return RoutePaths.homePath;
      }

      // Usuario autenticado
      if (location == RoutePaths.homePath || 
          location == RoutePaths.loginPath ||
          location == RoutePaths.registerPath
      ) {
        return RoutePaths.dashboardPath;
      }

      // Secciones exclusivas del administrador
      const adminOnly = [
        RoutePaths.usersPath,
        RoutePaths.entitiesPath,
      ];

      if (role != UserRole.admin.name && adminOnly.any(location.startsWith)) {
        return RoutePaths.dashboardPath;
      }

      return null;
    },
    routes: [

      GoRoute(
        name: RoutePaths.home,
        path: RoutePaths.homePath,
        pageBuilder: (context, state) => fadePage(HomePage())
      ),
      
      GoRoute(
        name: RoutePaths.login,
        path: RoutePaths.loginPath,
        pageBuilder: (context, state) => fadePage(AuthPage())
      ),

      GoRoute(
        name: RoutePaths.register,
        path: RoutePaths.registerPath,
        pageBuilder: (context, state) => fadePage(RegisterPage())
      ),

      ShellRoute(
        pageBuilder: (context, state, child) => fadePage(DashboardPage(child: child)),
        routes: [

          GoRoute(
            path: RoutePaths.dashboardPath,
            pageBuilder: (context, state) => fadePage(DashboardBody())
          ),

          GoRoute(
            name: RoutePaths.incidents,
            path: RoutePaths.incidentsPath,
            pageBuilder: (context, state) => fadePage(IncidentsPage()),
          ),

          GoRoute(
            name: RoutePaths.incidentDetail,
            path: RoutePaths.incidentDetailPath,
            pageBuilder: (context, state) { 
              final id = state.pathParameters['id'];
              return fadePage(IncidentDetailPage(id: int.parse( id ?? '-1' )));
            }
          ),

          GoRoute(
            path: RoutePaths.mapIncidentsPath,
            pageBuilder: (context, state) {
              // Si llega desde el detalle de una incidencia, el mapa se centra en ella
              final q = state.uri.queryParameters;
              return fadePage(MapIncidents(
                focusId: int.tryParse(q['id'] ?? ''),
                focusLat: double.tryParse(q['lat'] ?? ''),
                focusLng: double.tryParse(q['lng'] ?? ''),
              ));
            }
          ),

          GoRoute(
            path: RoutePaths.profilePath,
            pageBuilder: (context, state) => fadePage(MenuPage()),
            routes: [
              GoRoute(
                name: RoutePaths.editProfile,
                path: RoutePaths.editProfilePath,
                pageBuilder: (context, state) => fadePage(EditProfilePage()),
              ),
            ],
          ),

          GoRoute(
            path: RoutePaths.usersPath,
            pageBuilder: (context, state) => fadePage(UsersPage()),
            routes: [
              GoRoute(
                name: RoutePaths.newUser,
                path: RoutePaths.newUserPath,
                pageBuilder: (context, state) => fadePage(NewUserPage())
              ),

              GoRoute(
                name: RoutePaths.editUser,
                path: RoutePaths.editUserPath,
                pageBuilder: (context, state) => fadePage(
                  NewUserPage(userId: state.pathParameters['id']),
                ),
              ),
            ]
          ),
          
          GoRoute(
            path: RoutePaths.reportsPath,
            pageBuilder: (context, state) => fadePage(ReportPage()),
          ),

          GoRoute(
            path: RoutePaths.entitiesPath,
            pageBuilder: (context, state) => fadePage(EntitiesPage()),
          ),
        ],
      ),

      GoRoute(
        name: RoutePaths.newIncident,
        path: RoutePaths.newIncidentPath,
        pageBuilder: (context, state) => fadePage(NarrowPage(child: NewIncidentPage())),
        routes: [
          GoRoute(
            name: RoutePaths.photoPreview,
            path: RoutePaths.photoPreviewPath,
            pageBuilder: (context, state) => fadePage(NarrowPage(child: PhotoPreviewPage()))
          ),
          GoRoute(
            name: RoutePaths.analyzeIa,
            path: RoutePaths.analyzeIaPath,
            pageBuilder: (context, state) => fadePage(NarrowPage(child: AnalyzeAiPage()))
          ),
        ]
      ),
    ]
  );
}

CustomTransitionPage fadePage(Widget child) {
  return CustomTransitionPage(
    child: child,
    transitionsBuilder: (_, animation, __, child) {
      return FadeTransition(opacity: animation,child: child);
    },
  );
}