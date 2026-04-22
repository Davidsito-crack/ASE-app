import 'package:flutter/material.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../services/api_service.dart';
import 'package:flutter/services.dart';
import 'dart:typed_data';

class PantallaBitlockers extends StatefulWidget {
  const PantallaBitlockers({super.key});

  @override
  State<PantallaBitlockers> createState() => _PantallaBitlockersState();
}

class _PantallaBitlockersState extends State<PantallaBitlockers> {
  List<dynamic> _todosLosDatos = [];
  List<dynamic> _datosFiltrados = [];
  bool _accesoConcedido = false;
  bool _cargando = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    final datos = await ApiService.descargarBitlockers();
    setState(() {
      _todosLosDatos = datos;
      _cargando = false;
    });
  }

  void _filtrar(String query) {
    if (query.isEmpty) {
      setState(() => _datosFiltrados = []);
      return;
    }

    final q = ApiService.limpiarTexto(query);
    setState(() {
      _datosFiltrados = _todosLosDatos.where((item) {
        final nom = ApiService.limpiarTexto(item['nombre'] ?? "");
        final id = ApiService.limpiarTexto(item['identificador'] ?? "");
        return nom.contains(q) || id.contains(q);
      }).toList();
    });
  }

  // --- HEADER IDÉNTICO AL DE ASIGNACIONES ---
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
          Text("SEGURIDAD",
              style: TextStyle(
                  color: Colors.grey,
                  letterSpacing: 1.5,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text("Bitlocker",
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
      // QUITAMOS EL APPBAR PARA USAR EL HEADER PERSONALIZADO
      body: Column(
        children: [
          _buildHeader(),

          // BUSCADOR CON EL ESTILO DE ASIGNACIONES (Material + Elevation)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(15),
              child: TextField(
                controller: _searchController,
                onChanged: _filtrar,
                style: const TextStyle(color: Colors.black87),
                decoration: InputDecoration(
                  hintText: "Escriba Nombre o identificador",
                  hintStyle: const TextStyle(color: Colors.grey),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF42A5F5)),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none),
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
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _datosFiltrados.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _datosFiltrados.length,
              itemBuilder: (context, index) {
                final item = _datosFiltrados[index];
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Colors.black12)),
                  child: ListTile(
                    onTap: () => _solicitarAcceso(item),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF0D47A1),
                      child: Text(
                          item['nombre'] != null && item['nombre'].isNotEmpty
                              ? item['nombre'][0].toUpperCase()
                              : "?",
                          style: const TextStyle(color: Colors.white)
                      ),
                    ),
                    title: Text(item['nombre'],
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("ID: ${item['identificador']}"),
                    trailing: const Icon(Icons.lock_outline, color: Colors.grey),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ... (Tus métodos _buildEmptyState, _solicitarAcceso, _desencriptar y _mostrarClave se quedan igual)

  void _solicitarAcceso(dynamic item) {
    if (_accesoConcedido) {
      _mostrarClave(item);
      return;
    }
    final TextEditingController passController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Acceso Restringido"),
        content: TextField(
          controller: passController,
          obscureText: true,
          decoration: const InputDecoration(labelText: "Contraseña"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
          ElevatedButton(
            onPressed: () {
              if (passController.text == "ASE2026\$\$") {
                setState(() => _accesoConcedido = true);
                Navigator.pop(context);
                _mostrarClave(item);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text("Contraseña incorrecta"), backgroundColor: Colors.red));
              }
            },
            child: const Text("Desbloquear"),
          ),
        ],
      ),
    );
  }

  String _desencriptar(String cifradoBase64) {
    try {
      final keyHash = sha256.convert(utf8.encode("ASE2026\$\$")).bytes;
      final key = encrypt.Key(Uint8List.fromList(keyHash));
      final decodedBytes = base64.decode(cifradoBase64);
      final iv = encrypt.IV(decodedBytes.sublist(0, 16));
      final encryptedData = decodedBytes.sublist(16);
      final encrypter = encrypt.Encrypter(encrypt.AES(key, mode: encrypt.AESMode.cbc));
      return encrypter.decrypt(encrypt.Encrypted(encryptedData), iv: iv);
    } catch (e) { return "Error al descifrar"; }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 10),
          Text(_searchController.text.isEmpty ? "Escribe para buscar" : "No hay coincidencias",
              style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  void _mostrarClave(dynamic item) {
    final String claveDesencriptada = _desencriptar(item['clave']);
    Clipboard.setData(ClipboardData(text: claveDesencriptada));
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Clave copiada automáticamente"), duration: Duration(seconds: 2)));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Container(
        padding: const EdgeInsets.fromLTRB(25, 30, 25, 60),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 20),
            Text(item['nombre'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text("ID: ${item['identificador']}", style: TextStyle(color: Colors.grey[600], fontSize: 14)),
            const SizedBox(height: 25),
            const Text("Clave de Recuperación:"),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: claveDesencriptada));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Copiado de nuevo")));
              },
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue.withOpacity(0.3))),
                child: SelectableText(claveDesencriptada, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.blue, letterSpacing: 1.2)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}