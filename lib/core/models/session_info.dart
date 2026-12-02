import '../constants.dart';
import 'vehicle_info.dart';

class SessionInfo {
  final bool loggedIn;
  final int empId;
  final String email;
  final String fullName;

  final List<String> modules;
  final List<VehicleInfo> vehicles;
  final VehicleInfo? selectedVehicle;

  // Sucursal por defecto: la del vehículo seleccionado
  final int pkSucursal;
  final String sucursalNombre;
  final String sucursalCode;

  const SessionInfo({
    required this.loggedIn,
    required this.empId,
    required this.email,
    required this.fullName,
    required this.modules,
    required this.vehicles,
    required this.selectedVehicle,
    required this.pkSucursal,
    required this.sucursalNombre,
    required this.sucursalCode,
  });

  Map<String, dynamic> toJson() => {
        "loggedIn": loggedIn,
        "empId": empId,
        "email": email,
        "fullName": fullName,
        "modules": modules,
        "vehicles": vehicles.map((e) => e.toJson()).toList(),
        "selectedVehicle": selectedVehicle?.toJson(),
        "pkSucursal": pkSucursal,
        "sucursalNombre": sucursalNombre,
        "sucursalCode": sucursalCode,
      };

  static SessionInfo empty() => const SessionInfo(
        loggedIn: false,
        empId: 0,
        email: "",
        fullName: "",
        modules: [],
        vehicles: [],
        selectedVehicle: null,
        pkSucursal: 0,
        sucursalNombre: "",
        sucursalCode: "",
      );

  static SessionInfo fromJson(Map<String, dynamic> j) => SessionInfo(
        loggedIn: j["loggedIn"] == true,
        empId: toIntLoose(j["empId"]),
        email: str(j["email"]),
        fullName: str(j["fullName"]),
        modules: (j["modules"] is List)
            ? (j["modules"] as List)
                .map((e) => str(e))
                .where((e) => e.isNotEmpty)
                .toList()
            : <String>[],
        vehicles: (j["vehicles"] is List)
            ? (j["vehicles"] as List)
                .whereType<Map>()
                .map((e) => VehicleInfo.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : <VehicleInfo>[],
        selectedVehicle: (j["selectedVehicle"] is Map)
            ? VehicleInfo.fromJson(
                Map<String, dynamic>.from(j["selectedVehicle"]))
            : null,
        pkSucursal: toIntLoose(j["pkSucursal"]),
        sucursalNombre: str(j["sucursalNombre"]),
        sucursalCode: str(j["sucursalCode"]),
      );
}

