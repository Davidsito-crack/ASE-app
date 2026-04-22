import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../services/api_service.dart';

class PantallaLista extends StatefulWidget {
  final String titulo;
  final String endpoint;
  const PantallaLista({super.key, required this.titulo, required this.endpoint});
  @override State<PantallaLista> createState() => _PantallaListaState();
}

class _PantallaListaState extends State<PantallaLista> {
  List datos = [];
  bool cargando = true;

  @override void initState() { super.initState(); _traerDatos(); }

  Future<void> _traerDatos() async {
    try {
      final resp = await http.get(Uri.parse('${ApiService.baseUrl}/${widget.endpoint}')).timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        var jsonResp = jsonDecode(resp.body);
        if (widget.endpoint == "api/toners") jsonResp = jsonResp[jsonResp['current_working_year']]['lista_toners'];
        setState(() { datos = jsonResp is List ? jsonResp : []; cargando = false; });
      }
    } catch (e) { setState(() => cargando = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.titulo, style: const TextStyle(color: Colors.white)), backgroundColor: const Color(0xFF0D47A1), iconTheme: const IconThemeData(color: Colors.white)),
      body: cargando ? const Center(child: CircularProgressIndicator()) : ListView.builder(
        itemCount: datos.length,
        itemBuilder: (context, i) {
          final item = datos[i];
          return ListTile(title: Text(item['descripcion'] ?? item['nombre'] ?? item['codigo'] ?? 'Sin datos'), subtitle: Text(item['serie'] ?? ''));
        },
      ),
    );
  }
}