import '../constants.dart';

class VehicleInfo {
  final String codigoUnidad;
  final String placa;
  final String tipoUnidad;
  final int driverEmpId;
  final int pkSucursal;

  const VehicleInfo({
    required this.codigoUnidad,
    required this.placa,
    required this.tipoUnidad,
    required this.driverEmpId,
    required this.pkSucursal,
  });

  Map<String, dynamic> toJson() => {
        "codigoUnidad": codigoUnidad,
        "placa": placa,
        "tipoUnidad": tipoUnidad,
        "driverEmpId": driverEmpId,
        "pkSucursal": pkSucursal,
      };

  static VehicleInfo fromJson(Map<String, dynamic> j) => VehicleInfo(
        codigoUnidad: str(j["codigoUnidad"]),
        placa: str(j["placa"]),
        tipoUnidad: str(j["tipoUnidad"]),
        driverEmpId: toIntLoose(j["driverEmpId"]),
        pkSucursal: toIntLoose(j["pkSucursal"]),
      );
}
