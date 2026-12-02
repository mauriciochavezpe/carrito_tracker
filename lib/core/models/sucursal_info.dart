import '../constants.dart';

class SucursalInfo {
  final int pkSucursal;
  final String nombre;
  final String code;

  const SucursalInfo({
    required this.pkSucursal,
    required this.nombre,
    required this.code,
  });

  static SucursalInfo fromJson(Map<String, dynamic> j) {
    final pk = toIntLoose(j["pk_Sucursal"] ?? j["pkSucursal"] ?? j["pk"]);
    final nombre = str(j["nombre"] ?? j["Nombre"]);
    final code = str(j["code"] ?? j["Code"] ?? j["codigo"]);
    return SucursalInfo(pkSucursal: pk, nombre: nombre, code: code);
  }
}
