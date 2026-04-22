import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../services/api_service.dart';

class PantallaAsignaciones extends StatefulWidget {
  const PantallaAsignaciones({super.key});
  @override
  State<PantallaAsignaciones> createState() => _PantallaAsignacionesState();
}

class _PantallaAsignacionesState extends State<PantallaAsignaciones> {
  List<dynamic> todasLasAsignaciones = [];
  List<dynamic> filtrados = [];
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    _traerAsignaciones();
  }

  Future<void> _traerAsignaciones() async {
    try {
      final resp = await http.get(
          Uri.parse('${ApiService.baseUrl}/api/asignaciones'))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final dynamic decodedData = jsonDecode(resp.body);
        List<dynamic> listaFinal = [];
        if (decodedData is List) {
          listaFinal = decodedData;
        } else if (decodedData is Map) {
          decodedData.forEach((nombre, equipos) {
            listaFinal.add({
              "nombre": nombre,
              "equipos": equipos is List ? equipos : [equipos]
            });
          });
        }
        setState(() {
          todasLasAsignaciones = listaFinal;
          filtrados = listaFinal;
          cargando = false;
        });
      }
    } catch (e) {
      setState(() => cargando = false);
    }
  }

  void _filtrar(String q) {
    String query = ApiService.limpiarTexto(q);
    setState(() {
      if (query.isEmpty) {
        filtrados = todasLasAsignaciones;
      } else {
        filtrados = todasLasAsignaciones.where((p) {
          String nombrePersona = ApiService.limpiarTexto(
              p['nombre']?.toString() ?? "");
          return nombrePersona.contains(query);
        }).toList();
      }
    });
  }

  // Header idéntico al de Passwords para consistencia total
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      // 65 de top para librar el notch/cámara
      padding: const EdgeInsets.only(top: 65, bottom: 30, left: 20, right: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: const Column(
        children: [
          Text("EQUIPOS",
              style: TextStyle(
                  color: Colors.grey,
                  letterSpacing: 1.5,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text("Asignaciones",
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      // Sin SafeArea para que el header blanco toque la parte superior de la pantalla
      body: Column(
        children: [
          _buildHeader(),

          // Buscador con el mismo estilo y pegado al header (padding reducido)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(15),
              child: TextField(
                onChanged: _filtrar,
                style: const TextStyle(color: Colors.black87),
                decoration: InputDecoration(
                  hintText: "Buscar Persona",
                  hintStyle: const TextStyle(color: Colors.grey),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF42A5F5)),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: Color(0xFF42A5F5), width: 1),
                  ),
                ),
              ),
            ),
          ),

          Expanded(
            child: cargando
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: filtrados.length,
              itemBuilder: (context, i) {
                final persona = filtrados[i];
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Colors.black12)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF0D47A1),
                      child: Text(
                          persona['nombre'] != null && persona['nombre'].isNotEmpty
                              ? persona['nombre'][0].toUpperCase()
                              : "?",
                          style: const TextStyle(color: Colors.white)
                      ),
                    ),
                    title: Text(persona['nombre'] ?? "Sin Nombre",
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("${(persona['equipos'] as List?)?.length ?? 0} equipos asignados"),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (ctx) => PantallaDetalleAsignacion(persona: persona))),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class PantallaDetalleAsignacion extends StatelessWidget {
  final Map<String, dynamic> persona;
  const PantallaDetalleAsignacion({super.key, required this.persona});

  @override
  Widget build(BuildContext context) {
    List equipos = persona['equipos'] ?? [];
    return Scaffold(
      appBar: AppBar(
          title: Text(persona['nombre']),
          backgroundColor: const Color(0xFF0D47A1),
          foregroundColor: Colors.white
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: equipos.length,
        itemBuilder: (context, i) {
          final e = equipos[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 15),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(e['clave'] ?? 'S/C', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                      const Icon(Icons.devices, color: Colors.grey),
                    ],
                  ),
                  const Divider(),
                  Text(e['descripcion'] ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Text("Modelo: ${e['modelo']}"),
                  Text("Serie: ${e['serie']}"),
                  const SizedBox(height: 10),
                  Text("Asignado: ${e['fecha_asignacion']}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}