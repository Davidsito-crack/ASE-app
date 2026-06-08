import 'package:flutter/material.dart';
import '../screens/asignaciones/pantalla_asignaciones.dart';
import '../screens/passwords/pantalla_passwords.dart';
import '../screens/incidencias/pantalla_incidencias.dart';
import '../screens/reportes/pantalla_reportes.dart';
import '../screens/datos/pantalla_datos.dart';
import '../screens/bitlocker/pantalla_bitlocker.dart';
import '../screens/toners/pantalla_toners.dart';
import '../screens/checklist/pantalla_check_list.dart';

class MenuPrincipal extends StatefulWidget {
  const MenuPrincipal({super.key});

  @override
  State<MenuPrincipal> createState() => _MenuPrincipalState();
}

class _MenuPrincipalState extends State<MenuPrincipal> {
  int _selectedIndex = 0;

  final List<Map<String, dynamic>> _destinos = [
    {"titulo": "Inicio", "icono": Icons.dashboard_rounded},
    {"titulo": "Asignaciones", "icono": Icons.person_search_rounded},
    {"titulo": "Bóveda", "icono": Icons.security_rounded},
    {"titulo": "Bitlocker", "icono": Icons.print_outlined},
    {"titulo": "Incidencias", "icono": Icons.assignment_late_rounded},
    {"titulo": "Reportes", "icono": Icons.print_outlined},
    {"titulo": "Toners", "icono": Icons.opacity},
    {"titulo": "Check List", "icono": Icons.fact_check_outlined},
    {"titulo": "Info", "icono": Icons.local_phone},
  ];

  Widget _obtenerContenidoActual() {
    switch (_selectedIndex) {
      case 0:
        return _buildEscritorioInicio();
      case 1:
        return const PantallaAsignaciones();
      case 2:
        return const PantallaPasswords();
      case 3:
        return const PantallaBitlockers();
      case 4:
        return const PantallaIncidencias();
      case 5:
        return const PantallaReportes();
      case 6:
        return PantallaToners();
      case 7:
        return const PantallaCheckListPrincipal();
      case 8:
        return const PantallaConfigDatos();
      default:
        return _buildEscritorioInicio();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Row(
        children: [
          // 🔒 MENÚ LATERAL FIJO
          SizedBox(
            width: 90,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Color(0xFF0D47A1),
                    Color(0xFF1976D2),
                    Color(0xFF42A5F5),
                  ],
                ),
              ),
              child: NavigationRail(
                backgroundColor: Colors.transparent,
                selectedIndex: _selectedIndex,
                labelType: NavigationRailLabelType.all,
                onDestinationSelected: (index) =>
                    setState(() => _selectedIndex = index),
                leading: const Column(
                  children: [
                    SizedBox(height: 50),
                    Icon(Icons.bolt, color: Colors.white, size: 35),
                    SizedBox(height: 50),
                  ],
                ),
                unselectedIconTheme:
                const IconThemeData(color: Colors.white60, size: 28),
                selectedIconTheme:
                const IconThemeData(color: Colors.white, size: 32),
                unselectedLabelTextStyle:
                const TextStyle(color: Colors.white60, fontSize: 11),
                selectedLabelTextStyle: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12),
                destinations: _destinos
                    .map(
                      (d) => NavigationRailDestination(
                    icon: Icon(d["icono"]),
                    label: Text(d["titulo"]),
                  ),
                )
                    .toList(),
              ),
            ),
          ),

          // 📱 CONTENIDO
          Expanded(
            child: _obtenerContenidoActual(),
          ),
        ],
      ),
    );
  }

  Widget _buildEscritorioInicio() {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF64748B).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/ASE.png',
                    width: 280,
                    height: 280,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Text(
                "SOPORTE TÉCNICO",
                style: TextStyle(
                  fontSize: 14,
                  color: const Color(0xFF64748B),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.5,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: 50,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF0D47A1),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}