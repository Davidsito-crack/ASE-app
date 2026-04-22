import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:encrypt/encrypt.dart' as enc;
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'dart:typed_data';
import '../../services/api_service.dart';
import '../../services/sesion_service.dart';
const String MASTER_KEY = "f0K3gbRQLesZti60hDIPs0LLZDfepOD3";
const String PASSWORD_VISIBLE = "ASE2026";

class PantallaPasswords extends StatefulWidget {
  const PantallaPasswords({super.key});
  @override
  State<PantallaPasswords> createState() => _PantallaPasswordsState();
}

class _PantallaPasswordsState extends State<PantallaPasswords> {
  Map<String, dynamic> todosLosPasswords = {};
  List<String> nombresFiltrados = [];
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    sincronizarYMostrar();
  }

  @override
  void dispose() {
    SesionService.limpiar();
    super.dispose();
  }

  Future<void> sincronizarYMostrar() async {
    try {
      final url = Uri.parse('${ApiService.baseUrl}/api/descargar_passwords?t=${DateTime.now().millisecondsSinceEpoch}');
      final respuesta = await http.get(url).timeout(const Duration(seconds: 10));

      if (respuesta.statusCode == 200) {
        final Map<String, dynamic> rawData = jsonDecode(respuesta.body);
        Map<String, List<dynamic>> unificados = {};

        // Función para limpiar y estandarizar
        String norm(String t) => ApiService.limpiarTexto(t).toLowerCase().trim();

        rawData.forEach((nombreOriginal, cuentas) {
          String actualNorm = norm(nombreOriginal);
          String? llaveEncontrada;

          // Buscamos si ya existe una llave que coincida para agrupar
          for (var existente in unificados.keys) {
            String existenteNorm = norm(existente);
            if (existenteNorm.contains(actualNorm) || actualNorm.contains(existenteNorm)) {
              llaveEncontrada = existente;
              break;
            }
          }

          if (llaveEncontrada != null) {
            unificados[llaveEncontrada]!.addAll(List<dynamic>.from(cuentas));
            if (nombreOriginal.length > llaveEncontrada.length) {
              final cuentasTemporales = unificados.remove(llaveEncontrada);
              unificados[nombreOriginal] = cuentasTemporales!;
            }
          } else {
            unificados[nombreOriginal] = List<dynamic>.from(cuentas);
          }
        });

        // --- 🔥 AQUÍ ESTÁ EL ORDENAMIENTO ALFABÉTICO ---
        // Extraemos los nombres (keys) a una lista
        List<String> listaOrdenada = unificados.keys.toList();

        // Los ordenamos de A-Z (usando limpiarTexto para que ignore acentos)
        listaOrdenada.sort((a, b) {
          return ApiService.limpiarTexto(a).compareTo(ApiService.limpiarTexto(b));
        });

        setState(() {
          todosLosPasswords = unificados;
          nombresFiltrados = listaOrdenada; // <--- La lista ya viene en orden
          cargando = false;
        });
      }
    } catch (e) {
      print("Error en sincronizarYMostrar: $e");
      setState(() => cargando = false);
    }
  }

  void _filtrar(String q) {
    String query = ApiService.limpiarTexto(q);
    setState(() {
      nombresFiltrados = todosLosPasswords.keys.where((nombre) {
        return query.isEmpty || ApiService.limpiarTexto(nombre).contains(query);
      }).toList();
    });
  }

  Future<String?> _mostrarDialogoLlave(BuildContext context) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Column(
          children: [
            Icon(Icons.lock_person_rounded, size: 50, color: Color(0xFF0D47A1)),
            SizedBox(height: 10),
            Text("Bóveda Protegida", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Ingresa la llave maestra para desencriptar los accesos.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey[600])
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller,
              obscureText: true,
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.key_rounded),
                labelText: "Llave Maestra",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("CANCELAR", style: TextStyle(color: Colors.grey[600]))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0D47A1), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text("DESBLOQUEAR"),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      // Padding de 65 para librar la cámara como en Reportes
      padding: const EdgeInsets.only(top: 65, bottom: 30, left: 20, right: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: const Column(
        children: [
          Text("CONTRASEÑAS",
              style: TextStyle(
                  color: Colors.grey,
                  letterSpacing: 1.5,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text("Bóveda",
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
      // Quitamos el AppBar para usar el header personalizado
      body: Column(
        children: [
          _buildHeader(), // Inyectamos el diseño que te gusta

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
                    borderSide:
                    const BorderSide(color: Color(0xFF42A5F5), width: 1),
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
              itemCount: nombresFiltrados.length,
              itemBuilder: (context, i) {
                final nombre = nombresFiltrados[i];
                final cuentas = todosLosPasswords[nombre] as List;
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Colors.black12)),
                  child: ListTile(
                    leading: const CircleAvatar(
                        backgroundColor: Color(0xFF0D47A1),
                        child: Icon(Icons.person, color: Colors.white)),
                    title: Text(nombre,
                        style:
                        const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("${cuentas.length} cuentas registradas"),
                    trailing:
                    const Icon(Icons.arrow_forward_ios, size: 14),
                    onTap: () async {
                      if (!SesionService.estaAutenticado) {
                        String? pass = await _mostrarDialogoLlave(context);
                        if (pass != null && pass.isNotEmpty)
                          SesionService.llaveMaestra = pass;
                        else
                          return;
                      }
                      if (context.mounted) {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (ctx) => PantallaDetallePersona(
                                    nombre: nombre, cuentas: cuentas)));
                      }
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

class PantallaDetallePersona extends StatelessWidget {
  final String nombre;
  final List<dynamic> cuentas;
  const PantallaDetallePersona({super.key, required this.nombre, required this.cuentas});

  @override
  Widget build(BuildContext context) {
    // Buscar el nombre de Office para el título, si no, usar el que viene
    String tituloLimpio = nombre;
    try {
      final officeAcc = cuentas.firstWhere((c) => c['licencia'].toString().toLowerCase().contains('office'), orElse: () => null);
      if (officeAcc != null) tituloLimpio = officeAcc['empleado'];
    } catch (_) {}

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(backgroundColor: const Color(0xFF0D47A1), iconTheme: const IconThemeData(color: Colors.white)),
      body: Column(
        children: [
          Container(
            width: double.infinity, padding: const EdgeInsets.all(32),
            color: const Color(0xFF0D47A1),
            child: Column(children: [
              const Icon(Icons.shield_rounded, color: Colors.white, size: 50),
              const SizedBox(height: 12),
              Text(tituloLimpio, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            ]),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: cuentas.length,
              itemBuilder: (context, i) => ItemPasswordCifrado(item: cuentas[i]),
            ),
          ),
        ],
      ),
    );
  }
}

class ItemPasswordCifrado extends StatefulWidget {
  final Map<String, dynamic> item;
  const ItemPasswordCifrado({super.key, required this.item});
  @override
  State<ItemPasswordCifrado> createState() => _ItemPasswordCifradoState();
}

class _ItemPasswordCifradoState extends State<ItemPasswordCifrado> {
  String passRevelado = "";
  bool error = false;

  @override
  void initState() {
    super.initState();
    _descifrar();
  }

  void _descifrar() {
    try {
      // 1. Verificar que tengamos una llave ingresada
      if (SesionService.llaveMaestra == null || SesionService.llaveMaestra!.isEmpty) {
        return;
      }

      String input = SesionService.llaveMaestra!.trim();

      // 2. Validación de la contraseña de acceso (La que el usuario digita)
      if (input != PASSWORD_VISIBLE) {
        print("❌ La contraseña digitada no coincide con PASSWORD_VISIBLE");
        setState(() => error = true);
        return;
      }

      // 3. Preparar la llave Maestra REAL para AES (La que definiste en Python)
      // Importante: El hash debe ser idéntico al que usaste en Python para 'key_app'
      final keyBytes = sha256.convert(utf8.encode(MASTER_KEY)).bytes;
      final key = enc.Key(Uint8List.fromList(keyBytes));

      // 4. Decodificar el Base64 que viene del servidor
      Uint8List raw = base64Decode(widget.item['password']);

      // 5. Extraer IV (primeros 16 bytes) y el cuerpo cifrado
      final iv = enc.IV(raw.sublist(0, 16));
      final cipherBytes = raw.sublist(16);

      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

      // 6. Desencriptar
      final decrypted = encrypter.decrypt(
        enc.Encrypted(cipherBytes),
        iv: iv,
      );

      setState(() {
        passRevelado = decrypted;
        error = false;
      });

    } catch (e) {
      print("❌ ERROR CRÍTICO DESENCRIPTANDO: $e");
      setState(() => error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (error) {
      return const Text("❌ Error al descifrar", style: TextStyle(color: Colors.red));
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.black12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.label_important_outline, size: 16, color: Colors.blue[800]),
              const SizedBox(width: 8),
              Text(widget.item['licencia'].toString().toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue[900], fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          Text("Usuario: ${widget.item['usuario']}", style: const TextStyle(color: Colors.blueGrey, fontSize: 14)),
          const SizedBox(height: 15),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: passRevelado));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("✅ Copiado"), behavior: SnackBarBehavior.floating, width: 150));
            },
            child: Container(
              width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: Colors.green.withOpacity(0.05), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.green.withOpacity(0.2))),
              child: Column(
                children: [
                  Text(passRevelado, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  const Text("Toca para copiar", style: TextStyle(fontSize: 10, color: Colors.grey, fontStyle: FontStyle.italic)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}