import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import '../../services/api_service.dart';
import '../../menu/menu_principal.dart';

class PantallaVerificacionVersion extends StatefulWidget {
  const PantallaVerificacionVersion({super.key});

  @override
  State<PantallaVerificacionVersion> createState() => _PantallaVerificacionVersionState();
}

class _PantallaVerificacionVersionState extends State<PantallaVerificacionVersion> {
  bool _requiereActualizar = false;
  String _mensajeError = "";
  String _urlDescarga = "";

  @override
  void initState() {
    super.initState();
    _verificarVersion();
  }

  Future<void> _verificarVersion() async {
    try {
      // 1. Obtenemos la versión actual de la App instalada (desde pubspec.yaml)
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      String versionLocal = packageInfo.version; // Ej: "1.0.0"

      // 2. Consultamos la versión mínima permitida en tu API
      final resp = await http.get(Uri.parse('${ApiService.baseUrl}/api/version'));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        String versionMinima = data['version_minima'];
        _urlDescarga = data['url_descarga'] ?? "";

        // 3. Comparamos las versiones
        if (_esVersionMenor(versionLocal, versionMinima)) {
          setState(() {
            _requiereActualizar = true;
          });
        } else {
          _continuarApp();
        }
      } else {
        // Si hay un error temporal en el servidor, lo dejamos pasar por ahora
        _continuarApp();
      }
    } catch (e) {
      // Si no hay internet o no alcanza el server, podemos dejarlo pasar
      // (el login fallará de todos modos si no hay red)
      _continuarApp();
    }
  }

  // Función para comparar versiones como "1.0.0" y "1.0.1"
  bool _esVersionMenor(String local, String minima) {
    List<String> vLocal = local.split('.');
    List<String> vMinima = minima.split('.');

    for (int i = 0; i < 3; i++) {
      int numLocal = int.parse(vLocal.length > i ? vLocal[i] : '0');
      int numMinimo = int.parse(vMinima.length > i ? vMinima[i] : '0');

      if (numLocal < numMinimo) return true;
      if (numLocal > numMinimo) return false;
    }
    return false; // Son exactamente iguales
  }

  void _continuarApp() {
    Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MenuPrincipal()) // <--- Pon aquí el nombre de tu clase principal
    );
  }

  Future<void> _abrirEnlaceDescarga() async {
    final Uri url = Uri.parse(_urlDescarga);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el enlace de descarga'))
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Si requiere actualizar, mostramos la pantalla de bloqueo
    if (_requiereActualizar) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.system_update_rounded, size: 90, color: Colors.orange),
                const SizedBox(height: 20),
                const Text(
                    "Actualización Requerida",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)
                ),
                const SizedBox(height: 15),
                const Text(
                  "Hay una nueva versión de la aplicación disponible. Para evitar conflictos con el servidor, es necesario actualizar para continuar.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
                const SizedBox(height: 40),
                if (_urlDescarga.isNotEmpty)
                  ElevatedButton.icon(
                    onPressed: _abrirEnlaceDescarga,
                    icon: const Icon(Icons.download),
                    label: const Text("DESCARGAR ACTUALIZACIÓN"),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D47A1),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 55),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))
                    ),
                  )
              ],
            ),
          ),
        ),
      );
    }

    // Si aún está comprobando, mostramos un cargando genérico
    return const Scaffold(
      backgroundColor: Color(0xFF0D47A1),
      body: Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );
  }
}