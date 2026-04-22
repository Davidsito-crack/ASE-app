import 'package:flutter/material.dart';
import 'menu/menu_principal.dart';

void main() => runApp(MaterialApp(
  home: const MenuPrincipal(),
  debugShowCheckedModeBanner: false,
  theme: ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0D47A1)),
  ),
));