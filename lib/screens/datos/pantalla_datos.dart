import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class PantallaConfigDatos extends StatefulWidget {
  const PantallaConfigDatos({super.key});

  @override
  State<PantallaConfigDatos> createState() => _PantallaConfigDatosState();
}

class _PantallaConfigDatosState extends State<PantallaConfigDatos> {
  List<dynamic> _historial = [];
  bool _cargando = true;

  // Títulos definidos para los 4 datos requeridos
  final List<String> _titulos = [
    "Pass Admin",
    "Pass Acceso",
    "IP Conmutador",
    "IP VLAN"
  ];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  void _cargarDatos() async {
    final data = await ApiService.obtenerConfigDatos();
    setState(() {
      _historial = data;
      _cargando = false;
    });
  }

  // Muestra el historial en un modal (BottomSheet)
  void _verHistorial() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              "Historial de Cambios",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            Expanded(
              child: _historial.length <= 1
                  ? const Center(child: Text("No hay cambios anteriores registrados."))
                  : ListView.builder(
                itemCount: _historial.length - 1,
                itemBuilder: (context, index) {
                  final registro = _historial[index + 1];
                  return Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      side: BorderSide(color: Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(
                        "Fecha: ${registro['fecha']}",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      subtitle: Text(
                        registro['datos'].join(" | "),
                        style: const TextStyle(fontSize: 12),
                      ),
                      leading: const Icon(Icons.history, color: Colors.blueGrey),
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

  void _mostrarDialogoCambio() {
    final TextEditingController passCtrl = TextEditingController();
    final List<TextEditingController> inputs = List.generate(4, (i) => TextEditingController());

    if (_historial.isNotEmpty) {
      List datosActuales = _historial[0]['datos'];
      for (int i = 0; i < 4; i++) {
        if (i < datosActuales.length) inputs[i].text = datosActuales[i].toString();
      }
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Actualizar Datos"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "Contraseña",
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 20),
              ...List.generate(4, (index) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: inputs[index],
                  decoration: InputDecoration(
                    labelText: _titulos[index],
                    border: const OutlineInputBorder(),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              )),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0D47A1)),
            onPressed: () async {
              List<String> nuevosDatos = inputs.map((e) => e.text).toList();
              final res = await ApiService.guardarConfigDatos(passCtrl.text, nuevosDatos);
              if (res['success']) {
                Navigator.pop(context);
                _cargarDatos();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("✅ Información actualizada correctamente")),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("❌ Contraseña incorrecta"), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text("Guardar Cambio", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic>? actual = _historial.isNotEmpty ? _historial[0] : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text("Teléfonos / Conmutador"),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "DATOS ACTUALES",
                  style: TextStyle(fontWeight: FontWeight.w900, color: Colors.blueGrey, fontSize: 13, letterSpacing: 1.2),
                ),
                if(actual != null)
                  Text(
                    "Act: ${actual['fecha'].split(' ')[0]}",
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
              ],
            ),
            const SizedBox(height: 15),
            if (actual != null)
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.3,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                  ),
                  itemCount: 4,
                  itemBuilder: (context, index) {
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          )
                        ],
                      ),
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, size: 18, color: Colors.blue[900]?.withOpacity(0.5)),
                          const SizedBox(height: 8),
                          Text(_titulos[index], style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              actual['datos'][index],
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              )
            else
              const Expanded(child: Center(child: Text("Sin registros en el JSON"))),
          ],
        ),
      ),
      // --- AJUSTE DE BOTONES PARA NO SER TAPADOS ---
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _verHistorial,
                  icon: const Icon(Icons.history, color: Colors.blueGrey),
                  label: const Text("HISTORIAL", style: TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D47A1),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _mostrarDialogoCambio,
                  icon: const Icon(Icons.edit_note),
                  label: const Text("ACTUALIZAR", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}