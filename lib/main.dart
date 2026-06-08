import 'package:flutter/material.dart';
import 'screens/carga/pantalla_carga.dart';

void main() => runApp(MaterialApp(
  home: const PantallaVerificacionVersion(), // Aquí le decimos que arranque primero con la validación
  debugShowCheckedModeBanner: false,
  theme: ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0D47A1)),
  ),
));