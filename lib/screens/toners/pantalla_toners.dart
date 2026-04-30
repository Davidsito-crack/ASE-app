import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class PantallaToners extends StatefulWidget {
  @override
  _PantallaTonersState createState() => _PantallaTonersState();
}

class _PantallaTonersState extends State<PantallaToners> {
  List<dynamic> toners = [];
  bool cargando = true;
  String workingYear = "2026";

  Map<String, Color> mapColores = {
    'Negro': Colors.black,
    'Cian': Colors.cyan,
    'Magenta': Colors.pink,
    'Amarillo': Colors.yellow[600]!,
  };

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => cargando = true);
    try {
      final data = await ApiService.obtenerCatalogoToners();
      setState(() {
        toners = data;
        cargando = false;
      });
    } catch (e) {
      setState(() => cargando = false);
    }
  }

  // --- LÓGICA DE REPORTES Y EXCEL ---

  void _seleccionarTipoReporte() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 20),
            const Text("¿QUÉ REPORTE DESEA GENERAR?", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 25),
            Row(
              children: [
                _botonTipo("ENTRADAS", Colors.green, "entrada"),
                const SizedBox(width: 10),
                _botonTipo("SALIDAS", Colors.orange, "salida"),
                const SizedBox(width: 10),
                _botonTipo("AMBOS", Colors.blue, "ambos"),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _botonTipo(String label, Color color, String tipoKey) {
    return Expanded(
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 12)
        ),
        onPressed: () {
          Navigator.pop(context);
          _pantallaSeleccionarUsuario(tipoKey);
        },
        child: FittedBox(child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold))),
      ),
    );
  }

  void _pantallaSeleccionarUsuario(String tipoReporte) async {
    try {
      final response = await http.get(Uri.parse('${ApiService.baseUrl}/api/reporte_impresoras/usuarios_envio'));
      if (response.statusCode != 200) return;
      final data = jsonDecode(response.body);
      List<dynamic> usuarios = data['usuarios'] ?? [];

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
        builder: (context) => Container(
          height: MediaQuery.of(context).size.height * 0.6,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Text("SELECCIONAR DESTINATARIO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              const SizedBox(height: 20),
              Expanded(
                child: usuarios.isEmpty
                    ? const Center(child: Text("No hay usuarios registrados"))
                    : ListView.builder(
                  itemCount: usuarios.length,
                  itemBuilder: (context, i) {
                    final user = usuarios[i];
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.person)),
                        title: Text(user['nombre'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(user['correo'] ?? ''),
                        trailing: const Icon(Icons.send_rounded, color: Colors.blue),
                        onTap: () {
                          Navigator.pop(context);
                          _enviarReporteExcel(user['nombre'], user['correo'], tipoReporte);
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
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("❌ Error conectando")));
    }
  }

  void _enviarReporteExcel(String nombre, String correo, String tipo) async {
    try {
      final resp = await http.post(
        Uri.parse('${ApiService.baseUrl}/api/toners/movil/enviar_excel'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"nombre": nombre, "correo": correo, "tipo": tipo}),
      );
      if (resp.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.green, content: Text("✅ Correo enviado")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("❌ Error de red")));
    }
  }

  // --- MOVIMIENTOS ---

  void _gestionarMovimiento(Map toner, String tipo) {
    TextEditingController _cantidadController = TextEditingController();
    String? departamentoSeleccionado;
    final List<String> departamentos = [
      'Auditoría Especial de Cumplimiento Financiero I', 'Auditoría Especial de Cumplimiento Financiero II',
      'Auditoría Especial de Desempeño', 'Auditoría Especial de Obra Pública',
      'Auditoría Especial Forense', 'Coordinación de Investigaciones I',
      'Coordinación de Investigaciones II', 'Coordinación de Tecnologías de la Información',
      'Despacho del Auditor Superior', 'Dirección General de Administración y Finanzas',
      'Dirección General Jurídica', 'Secretaría Técnica'
    ];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Text(tipo.toUpperCase(), textAlign: TextAlign.center),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(toner['nombre'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                if (tipo == 'Salida') ...[
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: "Departamento Destino", border: OutlineInputBorder()),
                    items: departamentos.map((d) => DropdownMenuItem(value: d, child: Text(d, style: const TextStyle(fontSize: 11)))).toList(),
                    onChanged: (v) => setStateDialog(() => departamentoSeleccionado = v),
                  ),
                  const SizedBox(height: 15),
                ],
                TextField(
                  controller: _cantidadController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: "Cantidad", border: const OutlineInputBorder(), prefixIcon: Icon(tipo == 'Entrada' ? Icons.add : Icons.remove)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
            ElevatedButton(
              onPressed: () async {
                int cant = int.tryParse(_cantidadController.text) ?? 0;
                bool deptoOk = (tipo == 'Entrada') || (tipo == 'Salida' && departamentoSeleccionado != null);
                if (cant > 0 && deptoOk) {
                  final ok = await ApiService.movimientoToner({
                    "codigo": toner['codigo'], "cantidad": cant, "tipo": tipo.toLowerCase(),
                    "departamento": tipo == 'Salida' ? departamentoSeleccionado : "ALMACÉN"
                  });
                  if (ok) { Navigator.pop(context); _cargarDatos(); }
                }
              },
              child: const Text("Confirmar"),
            )
          ],
        ),
      ),
    );
  }

  void _mostrarOpciones(Map toner) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(toner['nombre'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const Divider(),
            ListTile(leading: const Icon(Icons.add_circle, color: Colors.green), title: const Text("Registrar Entrada"), onTap: () { Navigator.pop(context); _gestionarMovimiento(toner, "Entrada"); }),
            ListTile(leading: const Icon(Icons.remove_circle, color: Colors.orange), title: const Text("Registrar Salida"), onTap: () { Navigator.pop(context); _gestionarMovimiento(toner, "Salida"); }),
          ],
        ),
      ),
    );
  }

  void _abrirFormularioAgregar() {
    final _formKey = GlobalKey<FormState>();
    String codigo = '', nombre = '', colorSeleccionado = 'Negro';
    double precio = 0; int actual = 0;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Nuevo Tóner", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),
              TextFormField(decoration: const InputDecoration(labelText: "Código"), onChanged: (v) => codigo = v, validator: (v) => v!.isEmpty ? "Requerido" : null),
              TextFormField(decoration: const InputDecoration(labelText: "Nombre"), onChanged: (v) => nombre = v, validator: (v) => v!.isEmpty ? "Requerido" : null),
              DropdownButtonFormField<String>(
                value: colorSeleccionado,
                decoration: const InputDecoration(labelText: "Color"),
                items: ['Negro', 'Cian', 'Magenta', 'Amarillo'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => colorSeleccionado = v!,
              ),
              Row(
                children: [
                  Expanded(child: TextFormField(decoration: const InputDecoration(labelText: "Precio"), keyboardType: TextInputType.number, onChanged: (v) => precio = double.tryParse(v) ?? 0)),
                  const SizedBox(width: 15),
                  Expanded(child: TextFormField(decoration: const InputDecoration(labelText: "Stock Inicial"), keyboardType: TextInputType.number, onChanged: (v) => actual = int.tryParse(v) ?? 0)),
                ],
              ),
              const SizedBox(height: 25),
              ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    final ok = await ApiService.agregarToner({
                      "codigo": codigo, "nombre": nombre, "color": colorSeleccionado,
                      "precio": precio, "actual": actual, "entradas": 0, "salidas": 0
                    });
                    if (ok) { Navigator.pop(context); _cargarDatos(); }
                  }
                },
                child: const Text("Guardar Tóner"),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // --- LÓGICA DE CIERRE DE AÑO ---

  void _confirmarCierreAno() {
    TextEditingController _passController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("CERRAR AÑO", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _passController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: "Contraseña de Seguridad",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCELAR")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () async {
              if (_passController.text == "ASE2026") {
                Navigator.pop(context);
                _ejecutarCierreServidor(_passController.text);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("❌ Contraseña Incorrecta"))
                );
              }
            },
            child: const Text("CERRAR AÑO", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  Future<void> _ejecutarCierreServidor(String pass) async {
    setState(() => cargando = true);
    try {
      final response = await http.post(
        Uri.parse('${ApiService.baseUrl}/api/toners/movil/cerrar_ano'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"password": pass}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          workingYear = data['nuevo_ano'];
        });
        await _cargarDatos();
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(backgroundColor: Colors.green, content: Text("✅ ${data['mensaje']}"))
        );
      } else {
        await _cargarDatos();
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("❌ No se pudo cerrar el año en el servidor"))
        );
      }
    } catch (e) {
      setState(() => cargando = false);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("❌ Error de conexión"))
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: cargando
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: toners.length,
              itemBuilder: (context, i) => _buildCardToner(toners[i]),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _abrirFormularioAgregar,
        backgroundColor: const Color(0xFF1E293B),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 65, bottom: 30, left: 20, right: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: Column(
        children: [
          const Text("GESTIÓN DE TÓNERS", style: TextStyle(color: Colors.grey, letterSpacing: 1.5, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text("Inventario General", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                  child: _headerBoton(Icons.summarize_rounded, "REPORTE", Colors.blueAccent, () => _seleccionarTipoReporte())
              ),
              const SizedBox(width: 10),
              Expanded(
                  child: _headerBoton(Icons.calendar_month, "AÑO: $workingYear", Colors.blueGrey, () => _confirmarCierreAno())
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerBoton(IconData icon, String label, Color color, VoidCallback tap) {
    return OutlinedButton.icon(
      onPressed: tap,
      icon: Icon(icon, size: 16),
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withOpacity(0.5)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      ),
    );
  }

  Widget _buildCardToner(dynamic t) {
    String colorJson = t['color'] ?? 'Negro';
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: const BorderSide(color: Color(0xFFE2E8F0))),
      child: ListTile(
        onTap: () => _mostrarOpciones(t),
        leading: CircleAvatar(backgroundColor: mapColores[colorJson] ?? Colors.grey, radius: 12),
        title: Text(t['nombre'], style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text("Code: ${t['codigo']}\nStock: ${t['actual']}"),
        trailing: Text("\$${t['precio']}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
      ),
    );
  }
}