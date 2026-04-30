import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class PantallaReportes extends StatefulWidget {
  const PantallaReportes({super.key});

  @override
  State<PantallaReportes> createState() => _PantallaReportesState();
}

class _PantallaReportesState extends State<PantallaReportes> {
  String proveedorActual = "Cargando...";
  Map<String, dynamic> impresorasActuales = {};
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    _obtenerDatos();
  }

  Future<void> _obtenerDatos() async {
    setState(() => cargando = true);
    final data = await ApiService.obtenerImpresoras();

    setState(() {
      proveedorActual = data['proveedor'] ?? "Sin Proveedor";
      impresorasActuales = data['impresoras'] is Map ? data['impresoras'] : {};
      cargando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    List<String> nombresImpresoras = impresorasActuales.keys.toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          _buildHeader(),
          Expanded(
            child: nombresImpresoras.isEmpty
                ? const Center(child: Text("No hay impresoras configuradas"))
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: nombresImpresoras.length + 1,
              itemBuilder: (context, i) {
                if (i == nombresImpresoras.length) {
                  return Column(
                    children: [
                      _buildBotonCambiar(),
                      const SizedBox(height: 80),
                    ],
                  );
                }

                String nombre = nombresImpresoras[i];
                var datos = impresorasActuales[nombre];
                return _buildCardImpresora(nombre, datos);
              },
            ),
          ),
        ],
      ),
    );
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
      child: Column(
        children: [
          const Text("PROVEEDOR ACTUAL",
              style: TextStyle(
                  color: Colors.grey,
                  letterSpacing: 1.5,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(proveedorActual,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B))),
          const SizedBox(height: 20),
          SizedBox(
            width: 220,
            child: OutlinedButton.icon(
              onPressed: () => _verFlujoMeses(),
              icon: const Icon(Icons.history_edu_rounded, size: 18),
              label: const Text("Reportes"),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.blueAccent,
                side: const BorderSide(color: Colors.blueAccent),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _pantallaSeleccionarUsuario() async {
    try {
      final response = await http.get(Uri.parse('${ApiService.baseUrl}/api/reporte_impresoras/usuarios_envio'));
      if (response.statusCode != 200) return;

      final data = jsonDecode(response.body);
      List<dynamic> usuarios = data['usuarios'] ?? [];

      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
        builder: (context) => Container(
          height: MediaQuery.of(context).size.height * 0.6,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 20),
              const Text("SELECCIONAR DESTINATARIO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              const SizedBox(height: 20),
              Expanded(
                child: usuarios.isEmpty
                    ? const Center(child: Text("No se encontraron usuarios"))
                    : ListView.builder(
                  itemCount: usuarios.length,
                  itemBuilder: (context, i) {
                    final user = usuarios[i];
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(backgroundColor: Colors.blueGrey, child: Icon(Icons.person, color: Colors.white)),
                        title: Text(user['nombre'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(user['correo'] ?? ''),
                        trailing: const Icon(Icons.send_rounded, color: Colors.blue),
                        onTap: () {
                          Navigator.pop(context);
                          _enviarReporte(user['nombre'], user['correo']);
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("❌ Error de conexión con el servidor")));
    }
  }

  // --- NUEVA FUNCIÓN: Enviar el reporte ---
  void _enviarReporte(String nombre, String correo) async {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Enviando reporte a $nombre...")));

    try {
      final resp = await http.post(
        Uri.parse('${ApiService.baseUrl}/api/reporte_impresoras/enviar_excel'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"nombre": nombre, "correo": correo}),
      );

      if (resp.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(backgroundColor: Colors.green, content: Text("✅ Correo enviado con éxito"))
        );

        // Esperamos un segundo para que lea el mensaje y cerramos todo
        await Future.delayed(const Duration(seconds: 1));
        if (!mounted) return;

        // Esto cierra el modal de selección de usuario Y el modal de meses
        Navigator.of(context).popUntil((route) => route.isFirst);
        // Nota: Si esta pantalla no es la primera de tu app, usa:
        // Navigator.pop(context); // Cierra usuarios
        // Navigator.pop(context); // Cierra meses
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("❌ El servidor no pudo enviar el correo")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("❌ Error de red al intentar enviar")));
    }
  }

  // --- PASO 1: SELECCIONAR MES (CON EL BOTÓN DE ENVÍO) ---
  void _verFlujoMeses() async {
    List<dynamic> meses = await ApiService.obtenerMesesDisponibles();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 20),
            const Text("1. SELECCIONAR MES", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 20),

            // BOTÓN DE ENVÍO DE REPORTE GENERAL
            ElevatedButton.icon(
              onPressed: () => _pantallaSeleccionarUsuario(),
              icon: const Icon(Icons.email_outlined),
              label: const Text("ENVIAR REPORTE GENERAL (EXCEL)", style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E293B),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))
              ),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 10),

            Expanded(
              child: meses.isEmpty
                  ? const Center(child: Text("No hay reportes registrados aún"))
                  : ListView.builder(
                itemCount: meses.length,
                itemBuilder: (context, i) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const Icon(Icons.calendar_month, color: Colors.blue),
                    title: Text(meses[i], style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.pop(context);
                      _mostrarImpresorasDelMes(meses[i]);
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- PASO 2: SELECCIONAR IMPRESORA DEL MES ---
  void _mostrarImpresorasDelMes(String mesAno) async {
    List<dynamic> impresoras =
    await ApiService.obtenerImpresorasConReportes(mesAno);
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text("2. IMPRESORAS EN $mesAno",
                style:
                const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 20),
            Expanded(
              child: ListView.builder(
                itemCount: impresoras.length,
                itemBuilder: (context, i) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.print, color: Colors.orange),
                    title: Text(impresoras[i]),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.pop(context);
                      _mostrarReportesFinales(mesAno, impresoras[i]);
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- PASO 3: VER REPORTES ESPECÍFICOS ---
  void _mostrarReportesFinales(String mesAno, String nombreImp) async {
    List<dynamic> reportes =
    await ApiService.obtenerReportesFinales(mesAno, nombreImp);
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF8FAFC),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        child: Column(
          children: [
            Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 20),
            Text("$nombreImp - $mesAno",
                style:
                const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            const SizedBox(height: 15),
            Expanded(
              child: ListView.builder(
                itemCount: reportes.length,
                itemBuilder: (context, i) {
                  final r = reportes[i];
                  return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                        side: BorderSide(color: Colors.grey[200]!)),
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(r['fecha'] ?? '',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blueAccent)),
                              Text("Folio: ${r['folio']}",
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const Divider(height: 25),
                          _itemDetalleReporte(
                              "FALLA REPORTADA", r['falla'], Colors.redAccent),
                          const SizedBox(height: 12),
                          _itemDetalleReporte(
                              "ACCIÓN CORRECTIVA", r['accion'], Colors.green),
                        ],
                      ),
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

  Widget _itemDetalleReporte(String titulo, String? contenido, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo,
            style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: color,
                letterSpacing: 1)),
        const SizedBox(height: 4),
        Text(contenido ?? 'Sin descripción',
            style: const TextStyle(
                fontSize: 14, color: Colors.black87, height: 1.3)),
      ],
    );
  }

  Widget _buildCardImpresora(String nombre, dynamic datos) {
    String tipo = datos['tipo'] ?? "B/N";
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: const BorderSide(color: Color(0xFFE2E8F0))),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
          tipo == "Color" ? Colors.orange.withOpacity(0.1) : const Color(0xFFF1F5F9),
          child: Icon(Icons.print_rounded,
              color: tipo == "Color" ? Colors.orange : const Color(0xFF0D47A1)),
        ),
        title: Text(nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text("Serie: ${datos['serie_actual'] ?? 'S/N'}"),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
        onTap: () => _mostrarMenuOpciones(nombre, datos), // CAMBIADO AQUÍ
      ),
    );
  }

  // NUEVO: Menú de opciones "¿Qué desea hacer?"
  void _mostrarMenuOpciones(String nombre, dynamic datos) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        height: 250,
        child: Column(
          children: [
            Text("¿Qué desea hacer con $nombre?",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 25),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      _abrirFormularioReporte(nombre, datos);
                    },
                    child: _itemMenuBoton(Icons.assignment_add, "Generar\nReporte", Colors.blueAccent),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      _dialogoCambiarImpresora(nombre);
                    },
                    child: _itemMenuBoton(Icons.sync_alt_rounded, "Cambiar\nImpresora", Colors.orange),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _itemMenuBoton(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.3))),
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 8),
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  // NUEVO: Diálogo para cambiar nombre y serial de equipo específico
  void _dialogoCambiarImpresora(String nombreViejo) {
    final TextEditingController nameCtrl = TextEditingController(text: nombreViejo);
    final TextEditingController serieCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 25, right: 25, top: 25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("ACTUALIZAR EQUIPO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 20),
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: "Nombre del área/equipo", border: OutlineInputBorder())
            ),
            const SizedBox(height: 15),
            TextField(
                controller: serieCtrl,
                decoration: const InputDecoration(labelText: "Nuevo Número de Serie", border: OutlineInputBorder())
            ),
            const SizedBox(height: 25),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 55),
                  backgroundColor: Colors.green
              ),
              onPressed: () async {
                if (serieCtrl.text.isEmpty || nameCtrl.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("⚠️ Por favor llena todos los campos"))
                  );
                  return;
                }

                bool ok = await ApiService.cambiarEquipoEspecifico(
                    nombreViejo,
                    nameCtrl.text,
                    serieCtrl.text
                );

                if (ok) {
                  if (!mounted) return;

                  // SOLUCIÓN: Usamos el Navigator del contexto raíz o cerramos con cuidado.
                  // Primero cerramos el modal actual (el formulario de actualización)
                  Navigator.of(context).pop();

                  // Agregamos un pequeño delay o simplemente refrescamos.
                  // Si quieres cerrar también el menú de opciones previo:
                  // Navigator.of(context).pop();

                  await _obtenerDatos(); // Refresca la lista de la pantalla principal

                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(backgroundColor: Colors.green, content: Text("✅ Equipo actualizado"))
                  );
                }
              },
              child: const Text("GUARDAR CAMBIOS", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _abrirFormularioReporte(String nombre, dynamic datos) {
    final TextEditingController folioCtrl = TextEditingController();
    final TextEditingController fallaCtrl = TextEditingController();
    final TextEditingController accionCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              top: 20,
              left: 20,
              right: 20),
          child: ListView(
            controller: scrollController,
            children: [
              Center(
                child: Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 20),
              Text("Levantar Reporte: $nombre",
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 20)),
              const SizedBox(height: 8),
              Text("Serial: ${datos['serie_actual']}",
                  style: const TextStyle(
                      color: Color(0xFF0D47A1), fontWeight: FontWeight.bold)),
              const SizedBox(height: 25),
              TextField(
                  controller: folioCtrl,
                  decoration: const InputDecoration(
                      labelText: "Folio manual",
                      prefixIcon: Icon(Icons.tag),
                      border: OutlineInputBorder())),
              const SizedBox(height: 15),
              TextField(
                  controller: fallaCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: "Falla Reportada",
                      alignLabelWithHint: true,
                      border: OutlineInputBorder())),
              const SizedBox(height: 15),
              TextField(
                  controller: accionCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: "Acción Correctiva",
                      alignLabelWithHint: true,
                      border: OutlineInputBorder())),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: () async {
                  if (fallaCtrl.text.isEmpty || accionCtrl.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("⚠️ Por favor llena los campos")));
                    return;
                  }
                  final reporte = {
                    "nombre_impresora": nombre,
                    "fecha": DateTime.now().toString().split(' ')[0],
                    "folio": folioCtrl.text,
                    "serial": datos['serie_actual'],
                    "falla": fallaCtrl.text,
                    "accion": accionCtrl.text
                  };
                  bool ok = await ApiService.guardarReporte(reporte);
                  if (ok) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("✅ Reporte guardado")));
                  }
                },
                icon: const Icon(Icons.save),
                label: const Text("GUARDAR REPORTE",
                    style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 55),
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15))),
              ),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBotonCambiar() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: SizedBox(
        width: double.infinity,
        height: 55,
        child: ElevatedButton(
          onPressed: () => _comenzarConfiguracion(),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFFAD99),
            foregroundColor: Colors.black87,
            elevation: 0,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
          child: const Text("CAMBIAR PROVEEDOR",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ),
      ),
    );
  }

  void _comenzarConfiguracion() {
    String nombreProveedor = "";
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              top: 20,
              left: 20,
              right: 20),
          child: ListView(
            controller: scrollController,
            children: [
              const Text("Paso 1: Nuevo Proveedor",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 20),
              TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                      labelText: "Nombre de la empresa",
                      prefixIcon: Icon(Icons.business),
                      border: OutlineInputBorder()),
                  onChanged: (v) => nombreProveedor = v),
              const SizedBox(height: 30),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 55),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                onPressed: () {
                  if (nombreProveedor.isEmpty) return;
                  Navigator.pop(context);
                  _pedirCantidades(nombreProveedor);
                },
                child: const Text("SIGUIENTE"),
              ),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  void _pedirCantidades(String nombre) {
    int bn = 0;
    int col = 0;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              top: 20,
              left: 20,
              right: 20),
          child: ListView(
            controller: scrollController,
            children: [
              Text("Configurando: $nombre",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 20),
              TextField(
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: "¿Cuántas B/N?",
                      prefixIcon: Icon(Icons.print),
                      border: OutlineInputBorder()),
                  onChanged: (v) => bn = int.tryParse(v) ?? 0),
              const SizedBox(height: 15),
              TextField(
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: "¿Cuántas a Color?",
                      prefixIcon: Icon(Icons.palette),
                      border: OutlineInputBorder()),
                  onChanged: (v) => col = int.tryParse(v) ?? 0),
              const SizedBox(height: 30),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 55),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                onPressed: () {
                  Navigator.pop(context);
                  _pedirNombresEspecificos(nombre, bn, col);
                },
                child: const Text("CONFIGURAR EQUIPOS"),
              ),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  void _pedirNombresEspecificos(String nombreProv, int nBN, int nCol) {
    List<TextEditingController> namesBN = List.generate(nBN, (i) => TextEditingController());
    List<TextEditingController> seriesBN = List.generate(nBN, (i) => TextEditingController());
    List<TextEditingController> namesCol = List.generate(nCol, (i) => TextEditingController());
    List<TextEditingController> seriesCol = List.generate(nCol, (i) => TextEditingController());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              top: 20,
              left: 20,
              right: 20),
          child: Column(
            children: [
              const Text("Configuración de Flota",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 15),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    if (nBN > 0) ...[
                      const Text("BLANCO Y NEGRO",
                          style: TextStyle(fontWeight: FontWeight.w800, color: Colors.blue)),
                      ...List.generate(nBN, (i) => Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(children: [
                          Expanded(child: TextField(controller: namesBN[i], decoration: const InputDecoration(hintText: "Nombre", border: OutlineInputBorder()))),
                          const SizedBox(width: 10),
                          Expanded(child: TextField(controller: seriesBN[i], decoration: const InputDecoration(hintText: "Serial", border: OutlineInputBorder()))),
                        ]),
                      )),
                    ],
                    if (nCol > 0) ...[
                      const SizedBox(height: 25),
                      const Text("COLOR",
                          style: TextStyle(fontWeight: FontWeight.w800, color: Colors.orange)),
                      ...List.generate(nCol, (i) => Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(children: [
                          Expanded(child: TextField(controller: namesCol[i], decoration: const InputDecoration(hintText: "Nombre", border: OutlineInputBorder()))),
                          const SizedBox(width: 10),
                          Expanded(child: TextField(controller: seriesCol[i], decoration: const InputDecoration(hintText: "Serial", border: OutlineInputBorder()))),
                        ]),
                      )),
                    ],
                    const SizedBox(height: 30),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 55),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                      onPressed: () async {
                        List<Map<String, String>> listaBN = [];
                        for (int i = 0; i < nBN; i++) {
                          if (namesBN[i].text.isNotEmpty) {
                            listaBN.add({"nombre": namesBN[i].text, "serial": seriesBN[i].text});
                          }
                        }
                        List<Map<String, String>> listaCol = [];
                        for (int i = 0; i < nCol; i++) {
                          if (namesCol[i].text.isNotEmpty) {
                            listaCol.add({"nombre": namesCol[i].text, "serial": seriesCol[i].text});
                          }
                        }

                        bool ok = await ApiService.cambiarProveedor(nombreProv, listaBN, listaCol);
                        if (ok) {
                          if (mounted) {
                            Navigator.of(context).pop();
                            await _obtenerDatos();
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(backgroundColor: Colors.green, content: Text("✅ Guardado")));
                          }
                        }
                      },
                      child: const Text("FINALIZAR Y GUARDAR"),
                    ),
                    const SizedBox(height: 60),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}