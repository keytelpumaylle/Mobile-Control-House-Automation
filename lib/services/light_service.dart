import 'dart:convert';
import 'package:http/http.dart' as http;

class LightService {
  final String apiBaseUrl;

  LightService({required this.apiBaseUrl});

  /// Controla el estado de un foco específico o todos
  /// roomName: "Sala", "cosina", "dormitorio", "todos"
  /// isOn: true para "on", false para "off"
  Future<Map<String, dynamic>> controlLight({
    required String roomName,
    required bool isOn,
  }) async {
    final body = {
      'estado': isOn ? 'on' : 'off',
    };

    final response = await http
        .patch(
          Uri.parse('$apiBaseUrl/led/nombre/${roomName}'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode(body),
        )
        .timeout(Duration(seconds: 10));

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Error del servidor: ${response.statusCode}');
    }
  }

  /// Obtiene el estado de un foco específico por nombre
  /// Ahora maneja tanto respuestas de objeto único como arrays
  Future<Map<String, dynamic>> getLightStatusByRoom(
      {required String roomName}) async {
    final response = await http.get(
      Uri.parse('$apiBaseUrl/led/nombre/${roomName}/status'),
      headers: {'Content-Type': 'application/json'},
    ).timeout(Duration(seconds: 10));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);

      // Si la respuesta es un array, buscar el objeto que coincida con el nombre
      if (data is List) {
        // Buscar la habitación específica en la lista
        for (var led in data) {
          // Comprobar varias posibles claves para el nombre de la sala
          if ((led['nombreSala']?.toLowerCase() == roomName.toLowerCase()) ||
              (led['nombre']?.toLowerCase() == roomName.toLowerCase())) {
            return led;
          }
        }
        // Si no se encontró, devolver el primer elemento con info adicional
        if (data.isNotEmpty) {
          final result = Map<String, dynamic>.from(data[0]);
          result['info'] =
              'Sala específica no encontrada, usando el primer elemento';
          return result;
        }
        throw Exception('No se encontró información para $roomName');
      }
      // Si la respuesta ya es un objeto, devolverlo directamente
      return data;
    } else {
      throw Exception('Error del servidor: ${response.statusCode}');
    }
  }

  /// Método para compatibilidad con código existente
  Future<Map<String, dynamic>> getLightStatus([String? roomName]) async {
    String room = roomName ?? 'Sala';
    return await getLightStatusByRoom(roomName: room);
  }

  /// Enciende un foco específico
  Future<Map<String, dynamic>> turnOnLight({required String roomName}) async {
    return await controlLight(roomName: roomName, isOn: true);
  }

  /// Apaga un foco específico
  Future<Map<String, dynamic>> turnOffLight({required String roomName}) async {
    return await controlLight(roomName: roomName, isOn: false);
  }

  /// Método para compatibilidad con código existente
  Future<Map<String, dynamic>> toggleLight(bool currentState,
      [String? roomName]) async {
    String room = roomName ?? 'Sala';
    return await toggleLightByRoom(roomName: room, currentState: currentState);
  }

  /// Alterna el estado de un foco específico
  Future<Map<String, dynamic>> toggleLightByRoom({
    required String roomName,
    required bool currentState,
  }) async {
    return await controlLight(roomName: roomName, isOn: !currentState);
  }

  /// Obtiene el estado de todos los focos
  /// Devuelve un mapa con claves por sala para facilitar el acceso
  Future<Map<String, dynamic>> getAllLightsStatus() async {
    final response = await http.get(
      Uri.parse('$apiBaseUrl/led/nombre/todos/status'),
      headers: {'Content-Type': 'application/json'},
    ).timeout(Duration(seconds: 10));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);

      // Si la respuesta es un array, convertirla a un mapa para más fácil acceso
      if (data is List) {
        final Map<String, dynamic> result = {
          'lights': data,
          'lightsByRoom': {}
        };

        // Crear un mapa por nombre de sala para facilitar el acceso
        for (var led in data) {
          if (led['nombreSala'] != null) {
            result['lightsByRoom'][led['nombreSala']] = led;
          }
        }

        return result;
      }

      // Si la respuesta ya es un objeto, devolverlo directamente
      return data;
    } else {
      throw Exception('Error del servidor: ${response.statusCode}');
    }
  }

  /// Enciende todos los focos
  Future<Map<String, dynamic>> turnOnAllLights() async {
    return await controlLight(roomName: "todos", isOn: true);
  }

  /// Apaga todos los focos
  Future<Map<String, dynamic>> turnOffAllLights() async {
    return await controlLight(roomName: "todos", isOn: false);
  }

  /// Alterna todos los focos
  Future<Map<String, dynamic>> toggleAllLights(
      {required bool anyLightOn}) async {
    return await controlLight(roomName: "todos", isOn: !anyLightOn);
  }
}
