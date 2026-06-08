import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'dart:convert';
import '../../services/api_service.dart';

// --- PANTALLA 1: BUSCADOR Y LISTADO PRINCIPAL ---
class PantallaCheckListPrincipal extends StatefulWidget {
  const PantallaCheckListPrincipal({super.key});
  @override
  State<PantallaCheckListPrincipal> createState() => _PantallaCheckListPrincipalState();
}

class _PantallaCheckListPrincipalState extends State<PantallaCheckListPrincipal> {
  List<dynamic> todasLasPersonas = [];
  List<dynamic> filtrados = [];
  bool cargando = true;
  bool enviandoCorreo = false;

  @override
  void initState() {
    super.initState();
    _traerDatosCheckList();
  }

  Future<void> _traerDatosCheckList() async {
    try {
      final resp = await http.get(Uri.parse('${ApiService.baseUrl}/api/revisiones/bienes'));
      if (resp.statusCode == 200) {
        final List<dynamic> decodedData = jsonDecode(resp.body);
        setState(() {
          todasLasPersonas = decodedData;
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
        filtrados = [];
      } else {
        filtrados = todasLasPersonas.where((p) {
          String nombrePersona = ApiService.limpiarTexto(p['nombre']?.toString() ?? "");
          return nombrePersona.contains(query);
        }).toList();
      }
    });
  }

  void _mostrarListadoCompleto() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.8,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, controller) {
            return Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text("Listado General de CheckLists", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: controller,
                    itemCount: todasLasPersonas.length,
                    itemBuilder: (context, i) {
                      final p = todasLasPersonas[i];
                      bool revisado = p['revision_completa'] == true;
                      return ListTile(
                        title: Text(p['nombre'], style: const TextStyle(fontSize: 14)),
                        trailing: revisado
                            ? const Icon(Icons.check_circle, color: Colors.green)
                            : const Icon(Icons.pending_actions, color: Colors.orange),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(context, MaterialPageRoute(builder: (ctx) => PantallaDispositivosUsuario(persona: p))).then((_) => _traerDatosCheckList());
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- LÓGICA DE REPORTES ---
  Future<void> _obtenerAreasYMostrar() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final resp = await http.get(Uri.parse('${ApiService.baseUrl}/api/revisiones/areas'));
      Navigator.pop(context);

      if (resp.statusCode == 200) {
        List<String> areas = List<String>.from(jsonDecode(resp.body));
        _mostrarSheetSeleccionArea(areas);
      } else {
        _mostrarError("Error al cargar áreas");
      }
    } catch (e) {
      Navigator.pop(context);
      _mostrarError("Error de conexión");
    }
  }

  void _mostrarSheetSeleccionArea(List<String> areas) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text("Selecciona un Área para el Reporte", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.all_inclusive, color: Color(0xFF0D47A1)),
              title: const Text("Todas las áreas", style: TextStyle(fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(context);
                _elegirUsuarioYEnviar("Todas");
              },
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: areas.length,
                itemBuilder: (context, i) {
                  return ListTile(
                    leading: const Icon(Icons.business),
                    title: Text(areas[i]),
                    onTap: () {
                      Navigator.pop(context);
                      _elegirUsuarioYEnviar(areas[i]);
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _elegirUsuarioYEnviar(String areaSeleccionada) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final resp = await http.get(Uri.parse('${ApiService.baseUrl}/api/reporte_impresoras/usuarios_envio'));
      Navigator.pop(context);

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        List usuarios = data['usuarios'] ?? [];
        _mostrarSheetUsuarios(areaSeleccionada, usuarios);
      }
    } catch (e) {
      Navigator.pop(context);
      _mostrarError("No se pudieron cargar los usuarios.");
    }
  }

  void _mostrarSheetUsuarios(String area, List usuarios) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))
            ),
            const SizedBox(height: 20),
            const Text("SELECCIONAR DESTINATARIO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            Text("Reporte de: $area", style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 20),
            Expanded(
              child: usuarios.isEmpty
                  ? const Center(child: Text("No se encontraron usuarios"))
                  : ListView.builder(
                itemCount: usuarios.length,
                itemBuilder: (context, i) {
                  final u = usuarios[i];
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(backgroundColor: Colors.blueGrey, child: Icon(Icons.person, color: Colors.white)),
                      title: Text(u['nombre'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(u['correo'] ?? ''),
                      trailing: const Icon(Icons.send_rounded, color: Colors.blue),
                      onTap: () {
                        Navigator.pop(context);
                        _ejecutarEnvioReporte(area, u['nombre'], u['correo']);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ejecutarEnvioReporte(String area, String nombre, String correo) async {
    setState(() => enviandoCorreo = true);

    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Generando y enviando Excel..."), duration: Duration(seconds: 2))
    );

    try {
      final resp = await http.post(
          Uri.parse('${ApiService.baseUrl}/api/revisiones/enviar_reporte'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            "area": area,
            "nombre": nombre,
            "correo": correo
          })
      );

      if (resp.statusCode == 200) {
        if(mounted){
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("✅ Reporte enviado exitosamente"), backgroundColor: Colors.green));
        }
      } else {
        _mostrarError("Error del servidor: ${resp.body}");
      }
    } catch (e) {
      _mostrarError("Error al enviar el reporte.");
    } finally {
      setState(() => enviandoCorreo = false);
    }
  }

  void _mostrarError(String msg) {
    if(mounted){
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    }
  }

  // --- NUEVO HEADER ESTILO REPORTES ---
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 65, bottom: 25, left: 20, right: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: Column(
        children: [
          const Text("REVISIÓN SEMESTRAL",
              style: TextStyle(
                  color: Colors.grey,
                  letterSpacing: 1.5,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text("CheckLists de Equipos",
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B))),
          const SizedBox(height: 20),
          SizedBox(
            width: 240,
            child: OutlinedButton.icon(
              onPressed: _mostrarListadoCompleto,
              icon: const Icon(Icons.checklist_rtl, size: 18),
              label: const Text("Listado General"),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.blueAccent,
                side: const BorderSide(color: Colors.blueAccent),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: 240,
            child: OutlinedButton.icon(
              onPressed: enviandoCorreo ? null : _obtenerAreasYMostrar,
              icon: enviandoCorreo
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.green))
                  : const Icon(Icons.send, size: 18),
              label: const Text("Enviar Reporte Excel"),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.green,
                side: const BorderSide(color: Colors.green),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      // Eliminamos el AppBar para usar el Header personalizado
      body: Column(
        children: [
          _buildHeader(), // Aquí mandamos llamar el diseño blanco

          const SizedBox(height: 15),

          // Buscador fuera del header, en el área gris
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(15),
              child: TextField(
                onChanged: _filtrar,
                decoration: InputDecoration(
                  hintText: "Buscar persona...",
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF42A5F5)),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          Expanded(
            child: cargando
                ? const Center(child: CircularProgressIndicator())
                : filtrados.isEmpty
                ? const Center(
              child: Text(
                "Busca un nombre para ver sus equipos.",
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: filtrados.length,
              itemBuilder: (context, i) {
                final persona = filtrados[i];
                bool estaCompleto = persona['revision_completa'] == true;

                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.black12)),
                  child: ListTile(
                    title: Text(persona['nombre'] ?? "Sin Nombre", style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("${(persona['equipos'] as List?)?.length ?? 0} equipos asignados"),
                    trailing: estaCompleto
                        ? const Icon(Icons.check_circle, color: Colors.green, size: 28)
                        : const Icon(Icons.arrow_forward_ios, size: 14),
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(
                          builder: (ctx) => PantallaDispositivosUsuario(persona: persona)
                      )).then((value) => _traerDatosCheckList());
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

// --- PANTALLA 2: LISTA DE EQUIPOS DE LA PERSONA ---
class PantallaDispositivosUsuario extends StatelessWidget {
  final Map<String, dynamic> persona;
  const PantallaDispositivosUsuario({super.key, required this.persona});

  @override
  Widget build(BuildContext context) {
    List equipos = persona['equipos'] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(persona['nombre'], style: const TextStyle(fontSize: 16)),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: equipos.length,
        itemBuilder: (context, i) {
          final e = equipos[i];
          bool equipoRevisado = e['revisado'] == true;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: Icon(
                e['descripcion'].toString().toLowerCase().contains('laptop') ? Icons.laptop : Icons.devices_other,
                size: 32,
                color: equipoRevisado ? Colors.green : Colors.grey,
              ),
              title: Text(e['descripcion'] ?? 'Equipo', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text("Clave: ${e['clave']}\nSerie: ${e['serie']}"),
              trailing: equipoRevisado
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : ElevatedButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(
                      builder: (ctx) => PantallaFormularioCheckList(personaNombre: persona['nombre'], equipo: e)
                  )).then((_) => Navigator.pop(context));
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0D47A1)),
                child: const Text("CheckList", style: TextStyle(color: Colors.white)),
              ),
            ),
          );
        },
      ),
    );
  }
}

// --- PANTALLA 3: EL FORMULARIO DE CHECKLIST ---
class PantallaFormularioCheckList extends StatefulWidget {
  final String personaNombre;
  final Map<String, dynamic> equipo;

  const PantallaFormularioCheckList({super.key, required this.personaNombre, required this.equipo});

  @override
  State<PantallaFormularioCheckList> createState() => _PantallaFormularioCheckListState();
}

class _PantallaFormularioCheckListState extends State<PantallaFormularioCheckList> {
  final TextEditingController _obsController = TextEditingController();
  bool isSaving = false;

  // Lista para manejar las imágenes seleccionadas
  final ImagePicker _picker = ImagePicker();
  List<XFile> _imagenesSeleccionadas = [];
  List<String> _imagenesBase64 = []; // Lo que se enviará a Python

  // --- NUEVA LISTA DE CHECKLIST ---
  Map<String, bool> checklist = {
    "Actualizar Windows": false,
    "Recuperar BitLocker": false,
    "Drivers Update": false,
    "Revisar Almacenamiento": false,
    "Antivirus": false,
    "Office 365": false,
    "OneDrive": false,
    "Quitar impresoras Sin Uso": false,
    "Red Inalámbrica": false,
    "Nombre del Equipo": false,
    "Tener Instalado TeamViewer y Actualizado": false,
    "Coincidencia de No. Serie e Inventario": false,
    "Limpieza del Equipo": false,
  };

  // Función para abrir la galería y seleccionar fotos
  Future<void> _seleccionarFotos() async {
    try {
      final List<XFile> imagenes = await _picker.pickMultiImage();
      if (imagenes.isNotEmpty) {
        for (var img in imagenes) {
          final bytes = await img.readAsBytes();
          final base64String = base64Encode(bytes);
          setState(() {
            _imagenesSeleccionadas.add(img);
            _imagenesBase64.add(base64String);
          });
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error al seleccionar imágenes")));
    }
  }

  void _quitarFoto(int index) {
    setState(() {
      _imagenesSeleccionadas.removeAt(index);
      _imagenesBase64.removeAt(index);
    });
  }

  Future<void> _guardarCheckList() async {
    setState(() => isSaving = true);
    try {
      final resp = await http.post(
          Uri.parse('${ApiService.baseUrl}/api/revisiones/guardar'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            "persona": widget.personaNombre,
            "id_bien": widget.equipo['id_bien'],
            "checklist": checklist,
            "observaciones": _obsController.text.trim(),
            "imagenes": _imagenesBase64 // <-- Enviamos la lista de imágenes
          })
      );

      if (resp.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("CheckList guardado exitosamente", style: TextStyle(color: Colors.white)), backgroundColor: Colors.green));
          Navigator.pop(context, true);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error del servidor: ${resp.body}"), backgroundColor: Colors.red));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error de conexión al guardar"), backgroundColor: Colors.red));
      }
    } finally {
      setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Formulario CheckList"),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.equipo['descripcion'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text("Serie: ${widget.equipo['serie']} | Clave: ${widget.equipo['clave']}", style: const TextStyle(color: Colors.grey)),
            const Divider(height: 30),

            const Text("Puntos del CheckList:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),

            ...checklist.keys.map((key) {
              return CheckboxListTile(
                title: Text(key, style: const TextStyle(fontSize: 14)),
                value: checklist[key],
                activeColor: const Color(0xFF0D47A1),
                visualDensity: VisualDensity.compact, // Hace que la lista sea más pegada y cómoda
                onChanged: (bool? value) {
                  setState(() {
                    checklist[key] = value ?? false;
                  });
                },
              );
            }),

            const SizedBox(height: 20),
            const Text("Observaciones extra:", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(
              controller: _obsController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: "Ej. Teclado fallando, cargador trozado...",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),

            const SizedBox(height: 20),
            const Text("Evidencia Fotográfica:", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            // Botón para adjuntar fotos
            OutlinedButton.icon(
              onPressed: _seleccionarFotos,
              icon: const Icon(Icons.add_a_photo, color: Color(0xFF0D47A1)),
              label: const Text("Añadir Fotos", style: TextStyle(color: Color(0xFF0D47A1))),
              style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF0D47A1)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
              ),
            ),

            const SizedBox(height: 15),

            // Cuadrícula dinámica para mostrar las fotos seleccionadas
            if (_imagenesBase64.isNotEmpty)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: List.generate(_imagenesBase64.length, (index) {
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          base64Decode(_imagenesBase64[index]),
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: GestureDetector(
                          onTap: () => _quitarFoto(index),
                          child: Container(
                            decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                            child: const Icon(Icons.close, color: Colors.white, size: 18),
                          ),
                        ),
                      )
                    ],
                  );
                }),
              ),

            const SizedBox(height: 80), // Espacio extra para que el FAB no tape el contenido
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: isSaving ? null : _guardarCheckList,
        backgroundColor: Colors.green,
        icon: isSaving
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.save, color: Colors.white),
        label: const Text("Guardar Revisión", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}