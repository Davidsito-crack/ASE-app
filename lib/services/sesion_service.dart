class SesionService {
  // Se guarda en RAM. Si matas la app, esto vuelve a ser null.
  static String? llaveMaestra;

  static bool get estaAutenticado => llaveMaestra != null && llaveMaestra!.isNotEmpty;

  static void limpiar() => llaveMaestra = null;
}