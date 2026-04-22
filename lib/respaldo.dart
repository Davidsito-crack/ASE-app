import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:encrypt/encrypt.dart' as enc;
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

void main() => runApp(MaterialApp(
  home: const MenuPrincipal(),
  debugShowCheckedModeBanner: false,
  theme: ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0D47A1)),
  ),
));

// --- MENÚ PRINCIPAL CON SIDEBAR ---
class MenuPrincipal extends StatefulWidget {
  const MenuPrincipal({super.key});

  @override
  State<MenuPrincipal> createState() => _MenuPrincipalState();
}

class _MenuPrincipalState extends State<MenuPrincipal> {
  int _selectedIndex = 0;

  final List<Map<String, dynamic>> _destinos = [
    {"titulo": "Inicio", "icono": Icons.dashboard_rounded},
    {"titulo": "Asignaciones", "icono": Icons.person_search_rounded, "endpoint": "api/asignaciones"},
    {"titulo": "Tóneres", "icono": Icons.print_rounded, "endpoint": "api/toners"},
    {"titulo": "Discos", "icono": Icons.storage_rounded, "endpoint": "api/discos"},
    {"titulo": "Bóveda", "icono": Icons.security_rounded },
    {"titulo": "Reportes", "icono": Icons.assignment_late_rounded, "endpoint": "api/historico"},
  ];

  Widget _obtenerContenidoActual() {
    switch (_selectedIndex) {
      case 0:
        return _buildEscritorioInicio();
      case 1:
        return const PantallaAsignaciones(); // Llamada a la clase corregida
      case 4:
        return const PantallaPasswords();
      default:
        return PantallaLista(
          key: ValueKey(_destinos[_selectedIndex]['titulo']),
          titulo: _destinos[_selectedIndex]['titulo'],
          endpoint: _destinos[_selectedIndex]['endpoint'],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Row(
        children: [
          NavigationRail(
            backgroundColor: const Color(0xFF0D47A1),
            selectedIndex: _selectedIndex,
            labelType: NavigationRailLabelType.all,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            leading: const Column(
              children: [
                SizedBox(height: 50),
                Icon(Icons.bolt, color: Colors.white, size: 35),
                SizedBox(height: 50),
              ],
            ),
            unselectedIconTheme: const IconThemeData(color: Colors.white54, size: 28),
            selectedIconTheme: const IconThemeData(color: Colors.white, size: 32),
            unselectedLabelTextStyle: const TextStyle(color: Colors.white54, fontSize: 11),
            selectedLabelTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
            destinations: _destinos.map((d) {
              return NavigationRailDestination(
                icon: Icon(d["icono"]),
                label: Text(d["titulo"]),
              );
            }).toList(),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _obtenerContenidoActual(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEscritorioInicio() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text("Soporte Técnico", style: TextStyle(fontSize: 14, color: Color(0xFF64748B), fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              const Text("ASE MÉXICO", style: TextStyle(fontSize: 32, color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
              const SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }
}

// --- PANTALLA ASIGNACIONES (CORREGIDA AFUERA) ---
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
      final resp = await http.get(Uri.parse('http://10.10.0.40:3005/api/asignaciones'))
          .timeout(const Duration(seconds: 10));

      if (resp.statusCode == 200) {
        final dynamic decodedData = jsonDecode(resp.body);
        List<dynamic> listaFinal = [];

        // CASO A: El JSON es una Lista [ {...}, {...} ] -> Como lo espera tu JS
        if (decodedData is List) {
          listaFinal = decodedData;
        }
        // CASO B: El JSON es un Mapa { "Persona": [...], "Persona2": [...] } -> Como el de la Bóveda
        else if (decodedData is Map) {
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

        debugPrint("✅ Carga exitosa. Registros encontrados: ${listaFinal.length}");
      }
    } catch (e) {
      debugPrint("❌ Error cargando asignaciones: $e");
      setState(() => cargando = false);
    }
  }

  void _filtrar(String q) {
    // Función para limpiar acentos igual que en tu JS
    String limpiar(String texto) {
      var conAcentos = 'áéíóúÁÉÍÓÚüÜñÑ';
      var sinAcentos = 'aeiouAEIOUuUnN';
      String salida = texto.toLowerCase();
      for (int i = 0; i < conAcentos.length; i++) {
        salida = salida.replaceAll(conAcentos[i], sinAcentos[i]);
      }
      return salida.trim();
    }

    String query = limpiar(q);

    setState(() {
      if (query.isEmpty) {
        filtrados = todasLasAsignaciones;
      } else {
        filtrados = todasLasAsignaciones.where((p) {
          // Buscamos en la llave 'nombre' (asegúrate que sea minúscula en el JSON)
          String nombrePersona = limpiar(p['nombre']?.toString() ?? "");
          return nombrePersona.contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text("Asignaciones", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D47A1),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(15),
              child: TextField(
                onChanged: _filtrar,
                decoration: InputDecoration(
                  hintText: "Buscar empleado...",
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                ),
              ),
            ),
          ),
          Expanded(
            child: cargando
                ? const Center(child: CircularProgressIndicator())
                : filtrados.isEmpty
                ? const Center(child: Text("No se encontraron resultados")) // <--- Para saber si la lista está vacía
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filtrados.length,
              itemBuilder: (context, i) {
                final persona = filtrados[i];
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFFE2E8F0))
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF0D47A1),
                      child: Text(persona['nombre'] != null && persona['nombre'].isNotEmpty
                          ? persona['nombre'][0].toUpperCase()
                          : "?", style: const TextStyle(color: Colors.white)),
                    ),
                    title: Text(persona['nombre'] ?? "Sin Nombre", style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("${(persona['equipos'] as List?)?.length ?? 0} equipos asignados"),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (ctx) => PantallaDetalleAsignacion(persona: persona))
                    ),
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
      appBar: AppBar(title: Text(persona['nombre']), backgroundColor: const Color(0xFF0D47A1), foregroundColor: Colors.white),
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

// Registros de Toner
Future<void> registrarMovimientoToner({
  required String codigo,
  required int cantidad,
  required String tipo, // 'entrada' o 'salida'
  String depto = "Soporte Móvil",
}) async {
  final url = Uri.parse('http://10.10.0.40:3005/api/toners/movil/actualizar');

  try {
    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "codigo": codigo,
        "cantidad": cantidad,
        "tipo": tipo,
        "fecha": DateTime.now().toString().split(' ')[0], // YYYY-MM-DD
        "departamento": depto
      }),
    );

    if (response.statusCode == 200) {
      print("✅ Actualización exitosa");
      // Aquí podrías recargar la lista de tóneres en la App
    }
  } catch (e) {
    print("❌ Error de conexión: $e");
  }
}

// Pantalla de Bóveda de Passwords
class PantallaPasswords extends StatefulWidget {
  const PantallaPasswords({super.key});
  @override
  State<PantallaPasswords> createState() => _PantallaPasswordsState();
}

class _PantallaPasswordsState extends State<PantallaPasswords> {
  Map<String, dynamic> todosLosPasswords = {};
  List<dynamic> resultadosBusqueda = [];
  bool cargando = true;

  @override
  void initState() { super.initState(); sincronizarYMostrar(); }

  String obtenerEtiqueta(String licencia) {
    String t = licencia.toLowerCase();
    if (t.contains("office") || t.contains("365")) return "OFFICE";
    if (t.contains("adobe")) return "ADOBE";
    if (t.contains("dominio")) return "DOMINIO";
    if (t.contains("autocad")) return "AUTOCAD";
    if (t.contains("exchange")) return "EXCHANGE";
    if (t.contains("impresora")) return "IMPRESORA B/N";
    return "OTRO";
  }

  Future<void> sincronizarYMostrar() async {
    try {
      final url = Uri.parse('http://10.10.0.40:3005/api/descargar_passwords?t=${DateTime.now().millisecondsSinceEpoch}');
      final respuesta = await http.get(url).timeout(const Duration(seconds: 10));
      if (respuesta.statusCode == 200) {
        final Map<String, dynamic> decoded = jsonDecode(respuesta.body);
        setState(() {
          todosLosPasswords = decoded;
          List<dynamic> listaParaPantalla = [];
          todosLosPasswords.forEach((nombre, cuentas) { if (cuentas is List) listaParaPantalla.addAll(cuentas); });
          resultadosBusqueda = listaParaPantalla;
          cargando = false;
        });
      }
    } catch (e) { setState(() => cargando = false); }
  }

  void _filtrar(String q) {
    // Función para limpiar acentos (Agregada para que busque Ángel como Angel)
    String limpiar(String texto) {
      var conAcentos = 'áéíóúÁÉÍÓÚüÜñÑ';
      var sinAcentos = 'aeiouAEIOUuUnN';
      String salida = texto.toLowerCase();
      for (int i = 0; i < conAcentos.length; i++) {
        salida = salida.replaceAll(conAcentos[i], sinAcentos[i]);
      }
      return salida.trim();
    }

    String query = limpiar(q);
    List<dynamic> temp = [];

    todosLosPasswords.forEach((nombre, lista) {
      // Normalizamos el nombre de la llave (empleado) para comparar
      String nombreNormalizado = limpiar(nombre ?? "");

      if (query.isEmpty || nombreNormalizado.contains(query)) {
        if (lista is List) temp.addAll(lista);
      }
    });
    setState(() => resultadosBusqueda = temp);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(title: const Text("Bóveda Segura", style: TextStyle(color: Colors.white)), backgroundColor: const Color(0xFF1E293B), iconTheme: const IconThemeData(color: Colors.white)),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: const Color(0xFF1E293B),
            child: TextField(
              onChanged: _filtrar,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Buscar por nombre...",
                hintStyle: const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(Icons.search, color: Colors.white38),
                filled: true,
                fillColor: Colors.white10,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: cargando ? const Center(child: CircularProgressIndicator()) : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: resultadosBusqueda.length,
              itemBuilder: (context, i) {
                final item = resultadosBusqueda[i];
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.black12)),
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(item['empleado'] ?? "Sin Nombre", style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(obtenerEtiqueta(item['licencia'] ?? "")),
                    trailing: const Icon(Icons.lock_outline, size: 18),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (ctx) => PantallaDetallePassword(item: item))),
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

// Pantalla de Detalles del Password
class PantallaDetallePassword extends StatefulWidget {
  final Map<String, dynamic> item;
  const PantallaDetallePassword({super.key, required this.item});
  @override State<PantallaDetallePassword> createState() => _PantallaDetallePasswordState();
}

class _PantallaDetallePasswordState extends State<PantallaDetallePassword> {
  final TextEditingController _passController = TextEditingController();
  String passwordRevelado = "";
  bool revelado = false;

  void _intentarDescifrar() {
    try {
      var key = enc.Key(Uint8List.fromList(sha256.convert(utf8.encode(_passController.text.trim())).bytes));
      Uint8List raw = base64Decode(widget.item['password']);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
      final dec = encrypter.decrypt(enc.Encrypted(raw.sublist(16)), iv: enc.IV(raw.sublist(0, 16)));
      setState(() { passwordRevelado = dec; revelado = true; });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("❌ Llave incorrecta"), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: const Color(0xFF0D47A1), iconTheme: const IconThemeData(color: Colors.white)),
      body: Column(
        children: [
          Container(
            width: double.infinity, padding: const EdgeInsets.all(32),
            color: const Color(0xFF0D47A1),
            child: Column(children: [
              const Icon(Icons.security, color: Colors.white, size: 60),
              const SizedBox(height: 16),
              Text(widget.item['empleado'] ?? "Sin Nombre", style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("Usuario: ${widget.item['usuario'] ?? 'N/A'}", style: const TextStyle(fontSize: 16, color: Colors.blueGrey)),
              const SizedBox(height: 30),
              if (!revelado) ...[
                TextField(controller: _passController, obscureText: true, decoration: const InputDecoration(labelText: "Llave Maestra", border: OutlineInputBorder())),
                const SizedBox(height: 20),
                SizedBox(width: double.infinity, height: 50, child: ElevatedButton(onPressed: _intentarDescifrar, style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white), child: const Text("DESCIFRAR"))),
              ] else ...[
                const Text("PASSWORD:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                SelectableText(passwordRevelado, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 2)),
              ],
            ]),
          )
        ],
      ),
    );
  }
}

// Pantalla Principal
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
      final resp = await http.get(Uri.parse('http://10.10.0.40:3005/${widget.endpoint}')).timeout(const Duration(seconds: 10));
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