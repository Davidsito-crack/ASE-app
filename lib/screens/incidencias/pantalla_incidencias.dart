import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart'; // Asegúrate de correr 'flutter pub get'
import '../../services/api_service.dart';

class PantallaIncidencias extends StatefulWidget {
  const PantallaIncidencias({super.key});

  @override
  State<PantallaIncidencias> createState() => _PantallaIncidenciasState();
}

class _PantallaIncidenciasState extends State<PantallaIncidencias> {
  List<dynamic> inventario = [];
  List<dynamic> sugerencias = [];
  bool cargando = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarInventario();
  }

  Future<void> _cargarInventario() async {
    try {
      final resp = await http.get(Uri.parse('${ApiService.baseUrl}/api/historico'));
      if (resp.statusCode == 200) {
        setState(() {
          inventario = jsonDecode(resp.body);
          cargando = false;
        });
      }
    } catch (e) {
      setState(() => cargando = false);
    }
  }

  void _buscarEquipo(String query) {
    if (query.isEmpty) {
      setState(() => sugerencias = []);
      return;
    }
    String q = query.toLowerCase();
    setState(() {
      sugerencias = inventario.where((eq) {
        return eq['clave'].toString().toLowerCase().contains(q) ||
            eq['serie'].toString().toLowerCase().contains(q);
      }).toList();
    });
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 65, bottom: 30, left: 20, right: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: const Column(
        children: [
          Text("GESTIÓN",
              style: TextStyle(
                  color: Colors.grey,
                  letterSpacing: 1.5,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text("Incidencias",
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
      // Sin AppBar para que el Header personalizado sea el protagonista
      body: Column(
        children: [
          _buildHeader(),

          // Buscador con espacio para respirar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(15),
              child: TextField(
                controller: _searchController,
                onChanged: _buscarEquipo,
                style: const TextStyle(color: Colors.black87),
                decoration: InputDecoration(
                  hintText: "Escriba Clave o Serial",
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

          if (cargando)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            ),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: sugerencias.length,
              itemBuilder: (context, i) {
                final eq = sugerencias[i];
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  child: ListTile(
                    title: Text(eq['descripcion'] ?? "Sin descripción",
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("Clave: ${eq['clave']} / Serie: ${eq['serie']}"),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(builder: (ctx) => FormularioIncidencia(equipo: eq))
                      );
                    },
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

class FormularioIncidencia extends StatefulWidget {
  final Map<String, dynamic> equipo;
  const FormularioIncidencia({super.key, required this.equipo});

  @override
  State<FormularioIncidencia> createState() => _FormularioIncidenciaState();
}

class _FormularioIncidenciaState extends State<FormularioIncidencia> {
  final _descCtrl = TextEditingController();
  final _reportaCtrl = TextEditingController();
  final _responsableCtrl = TextEditingController();
  DateTime fechaSeleccionada = DateTime.now();

  List<XFile> _fotos = [];
  final ImagePicker _picker = ImagePicker();

  Future<void> _seleccionarFotos() async {
    if (_fotos.length >= 4) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Límite máximo de 4 fotos alcanzado"))
      );
      return;
    }
    final List<XFile> pickedFiles = await _picker.pickMultiImage();
    setState(() {
      _fotos.addAll(pickedFiles);
      if (_fotos.length > 4) _fotos = _fotos.sublist(0, 4);
    });
  }

  Future<void> _guardar() async {
    if (_descCtrl.text.isEmpty || _reportaCtrl.text.isEmpty || _responsableCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Llene todos los campos")));
      return;
    }

    final request = http.MultipartRequest('POST', Uri.parse('${ApiService.baseUrl}/api/guardar_incidencia'));

    String nombreEquipo = widget.equipo['descripcion']?.toString() ?? "";
    if (nombreEquipo.isEmpty) {
      nombreEquipo = "Equipo Clave: ${widget.equipo['clave']}";
    }

    request.fields['clave'] = widget.equipo['clave'].toString();
    request.fields['serie'] = widget.equipo['serie'].toString();
    request.fields['descripcion'] = _descCtrl.text;
    request.fields['reportador'] = _reportaCtrl.text;
    request.fields['responsable'] = _responsableCtrl.text;
    request.fields['fecha'] = fechaSeleccionada.toString().split(' ')[0];
    request.fields['modelo'] = (widget.equipo['descripcion']?.toString().isNotEmpty == true)
        ? widget.equipo['descripcion']
        : (widget.equipo['nombre'] ?? "Equipo Genérico");

    for (var f in _fotos) {
      request.files.add(await http.MultipartFile.fromPath('fotos', f.path));
    }

    try {
      final response = await request.send();
      if (response.statusCode == 200) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("✅ Guardado")));
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Incidencia: ${widget.equipo['clave']}")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(controller: _descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: "Descripción", border: OutlineInputBorder())),
            const SizedBox(height: 20),
            const Text("Fotos (Máximo 4):", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ..._fotos.map((f) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Image.file(File(f.path), width: 80, height: 80, fit: BoxFit.cover),
                    Positioned(
                      right: -10,
                      top: -10,
                      child: GestureDetector(
                        onTap: () => setState(() => _fotos.remove(f)),
                        child: const CircleAvatar(
                          radius: 12,
                          backgroundColor: Colors.red,
                          child: Icon(Icons.close, size: 16, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                )),
                if (_fotos.length < 4)
                  GestureDetector(
                    onTap: _seleccionarFotos,
                    child: Container(
                      width: 80, height: 80,
                      color: Colors.grey[300],
                      child: const Icon(Icons.add_a_photo),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            ListTile(
              title: Text("Fecha: ${fechaSeleccionada.toString().split(' ')[0]}"),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                DateTime? picked = await showDatePicker(context: context, initialDate: fechaSeleccionada, firstDate: DateTime(2024), lastDate: DateTime(2030));
                if (picked != null) setState(() => fechaSeleccionada = picked);
              },
            ),
            TextField(controller: _reportaCtrl, decoration: const InputDecoration(labelText: "Reportó")),
            TextField(controller: _responsableCtrl, decoration: const InputDecoration(labelText: "Responsable")),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity, height: 50,
              child: ElevatedButton(
                onPressed: _guardar,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                child: const Text("GUARDAR"),
              ),
            )
          ],
        ),
      ),
    );
  }
}