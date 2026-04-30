import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://10.10.0.40:3005';

  static String limpiarTexto(String texto) {
    var conAcentos = 'áéíóúÁÉÍÓÚüÜñÑ';
    var sinAcentos = 'aeiouAEIOUuUnN';
    String salida = texto.toLowerCase();
    for (int i = 0; i < conAcentos.length; i++) {
      salida = salida.replaceAll(conAcentos[i], sinAcentos[i]);
    }
    return salida.trim();
  }

  // Obtener la flota actual ------------------------------------------------------------------
  static Future<Map<String, dynamic>> obtenerImpresoras() async {
    final resp = await http.get(
        Uri.parse('$baseUrl/api/reporte_impresoras/actual'));
    if (resp.statusCode == 200) return jsonDecode(resp.body);
    return {"proveedor": "Error", "impresoras": {}};
  }

  // Nombre y Serial
  static Future<bool> cambiarProveedor(String nombre,
      List<Map<String, String>> bn, List<Map<String, String>> col) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/reporte_impresoras/configurar_flota'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "nombre_proveedor": nombre,
        "impresoras_bn": bn,
        "impresoras_color": col
      }),
    );
    return resp.statusCode == 200;
  }

  static Future<List<dynamic>> obtenerHistorialReportes() async {
    final resp = await http.get(
        Uri.parse('$baseUrl/api/reporte_impresoras/historial_reportes'));
    if (resp.statusCode == 200) return jsonDecode(resp.body);
    return [];
  }

  // Para mandar el reporte de falla al servidor -----------------------------------------------
  static Future<bool> guardarReporte(Map<String, dynamic> reporte) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/reporte_impresoras/subir_reporte'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(reporte),
    );
    return resp.statusCode == 200;
  }

  // Se obtiene reportes por meses -------------------------------------------------------------
  static Future<List<dynamic>> obtenerMesesDisponibles() async {
    final resp = await http.get(
        Uri.parse('$baseUrl/api/reporte_impresoras/meses_disponibles'));
    return resp.statusCode == 200 ? jsonDecode(resp.body) : [];
  }

  static Future<List<dynamic>> obtenerReportesPorMes(String mesAno) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/reporte_impresoras/reportes_por_mes'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"mes_año": mesAno}),
    );
    return resp.statusCode == 200 ? jsonDecode(resp.body) : [];
  }

  // Se obtiene reportes por impresoras ---------------------------------------------------------
  static Future<List<dynamic>> obtenerImpresorasConReportes(
      String mesAno) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/reporte_impresoras/impresoras_con_reportes'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"mes_año": mesAno}),
    );
    return resp.statusCode == 200 ? jsonDecode(resp.body) : [];
  }

  static Future<List<dynamic>> obtenerReportesFinales(String mesAno,
      String nombreImp) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/reporte_impresoras/reportes_especificos'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"mes_año": mesAno, "nombre_impresora": nombreImp}),
    );
    return resp.statusCode == 200 ? jsonDecode(resp.body) : [];
  }

  // NUEVA FUNCIÓN: Cambiar equipo individual
  static Future<bool> cambiarEquipoEspecifico(String nombreViejo,
      String nuevoNombre, String nuevoSerial) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/reporte_impresoras/cambiar_equipo_especifico'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "nombre_impresora": nombreViejo,
          "nuevo_nombre": nuevoNombre,
          "nuevo_serial": nuevoSerial,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // Registro de movimientos de Toner -----------------------------------------------------------
  static Future<bool> registrarMovimientoToner({
    required String codigo,
    required int cantidad,
    required String tipo,
    String depto = "Soporte Móvil",
  }) async {
    final url = Uri.parse('$baseUrl/api/toners/movil/actualizar');
    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "codigo": codigo,
          "cantidad": cantidad,
          "tipo": tipo,
          "fecha": DateTime.now().toString().split(' ')[0],
          "departamento": depto
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // Mostrar datos de teléfonos -----------------------------------------------------------------
  static Future<List<dynamic>> obtenerConfigDatos() async {
    try {
      final resp = await http.get(Uri.parse('$baseUrl/api/config_datos'));
      if (resp.statusCode == 200) return jsonDecode(resp.body);
    } catch (e) {
      print("Error: $e");
    }
    return [];
  }

  // Guardar nuevos datos con contraseña --------------------------------------------------------
  static Future<Map<String, dynamic>> guardarConfigDatos(String pass,
      List<String> datos) async {
    try {
      final resp = await http.post(
        Uri.parse('$baseUrl/api/config_datos'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "password": pass,
          "datos": datos
        }),
      );
      return {"success": resp.statusCode == 200, "body": jsonDecode(resp.body)};
    } catch (e) {
      return {"success": false, "body": "Error de conexión"};
    }
  }

  // Bitlockers ---------------------------------------------------------------------------------
  static Future<List<dynamic>> descargarBitlockers() async {
    try {
      final resp = await http.get(
          Uri.parse('$baseUrl/api/descargar_bitlockers'));
      if (resp.statusCode == 200) return jsonDecode(resp.body);
    } catch (e) {
      print("Error Bitlockers: $e");
    }
    return [];
  }

  static Future<Map<String, dynamic>> getInfoImpresiones() async {
    final resp = await http.get(
        Uri.parse('$baseUrl/api/reporte_impresiones/actual'));
    if (resp.statusCode == 200) return jsonDecode(resp.body);
    return {"proveedor": "Error", "impresoras": []};
  }

  // Gestión de Catálogo de Tóners ---------------------------------------------
  static Future<List<dynamic>> obtenerCatalogoToners() async {
    try {
      final resp = await http.get(
          Uri.parse('$baseUrl/api/toners/movil/catalogo'));
      return resp.statusCode == 200 ? jsonDecode(resp.body) : [];
    } catch (e) {
      return [];
    }
  }

  static Future<bool> agregarToner(Map<String, dynamic> datos) async {
    try {
      final resp = await http.post(
        Uri.parse('$baseUrl/api/toners/movil/agregar'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(datos),
      );
      return resp.statusCode == 201;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> eliminarToner(String codigo) async {
    try {
      final resp = await http.delete(
          Uri.parse('$baseUrl/api/toners/movil/eliminar/$codigo'));
      return resp.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
  static Future<bool> movimientoToner(Map<String, dynamic> datos) async {
    try {
      final resp = await http.post(
        Uri.parse('$baseUrl/api/toners/movil/movimiento'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(datos),
      );
      return resp.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}