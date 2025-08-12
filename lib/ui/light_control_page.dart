import 'package:domotica/services/light_service.dart';
import 'package:flutter/material.dart';

class ThreeLightsControlPage extends StatefulWidget {
  @override
  _ThreeLightsControlPageState createState() => _ThreeLightsControlPageState();
}

class _ThreeLightsControlPageState extends State<ThreeLightsControlPage>
    with TickerProviderStateMixin {
  // ✅ URL CORRECTA ACTUALIZADA
  final LightService _lightService =
      LightService(apiBaseUrl: "http://192.168.18.93:3001");

  // Estado para cada foco
  List<bool> lightsStatus = [false, false, false];
  List<bool> lightsLoading = [false, false, false];
  List<String> lightsNames = ['sala', 'cocina', 'dormitorio'];

  // Nombres exactos de tu API (importante que coincidan con los valores en 'nombreSala' de la respuesta)
  List<String> roomApiNames = ['sala', 'cocina', 'dormitorio'];

  List<String> statusMessages = [
    'Desconectado',
    'Desconectado',
    'Desconectado'
  ];

  // Mapa para almacenar todos los datos de los focos
  Map<String, dynamic> allLightsData = {};

  late List<AnimationController> _animationControllers;
  late List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();

    // Inicializar controladores de animación para cada foco
    _animationControllers = List.generate(
        3,
        (index) => AnimationController(
              duration: Duration(milliseconds: 300),
              vsync: this,
            ));

    _animations = _animationControllers
        .map((controller) => Tween<double>(begin: 0.9, end: 1.1).animate(
              CurvedAnimation(parent: controller, curve: Curves.easeInOut),
            ))
        .toList();

    getAllLightsStatus();
  }

  @override
  void dispose() {
    for (var controller in _animationControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  // Obtener estados de todos los focos a la vez
  Future<void> getAllLightsStatus() async {
    // Marcar todos como cargando
    setState(() {
      for (int i = 0; i < 3; i++) {
        lightsLoading[i] = true;
        statusMessages[i] = "Obteniendo estado...";
      }
    });

    try {
      // Obtener todos los estados en una sola llamada
      final data = await _lightService.getAllLightsStatus();

      setState(() {
        // Guardar los datos completos
        allLightsData = data;

        // Actualizar el estado de cada luz
        if (data['lights'] is List) {
          final lights = data['lights'] as List;

          for (int i = 0; i < roomApiNames.length; i++) {
            // Buscar la luz correspondiente en la lista
            bool found = false;
            for (var light in lights) {
              if (light['nombreSala']?.toLowerCase() ==
                  roomApiNames[i].toLowerCase()) {
                lightsStatus[i] = light['estado'] == 'on';
                statusMessages[i] = lightsStatus[i]
                    ? "${lightsNames[i]} encendido"
                    : "${lightsNames[i]} apagado";
                found = true;
                break;
              }
            }

            if (!found) {
              statusMessages[i] = "No se encontró ${lightsNames[i]}";
            }
          }
        }
      });
    } catch (e) {
      setState(() {
        for (int i = 0; i < 3; i++) {
          statusMessages[i] = "Error de conexión";
        }
      });
      _showErrorSnackBar("No se pudo obtener el estado de los focos");
    } finally {
      setState(() {
        for (int i = 0; i < 3; i++) {
          lightsLoading[i] = false;
        }
      });
    }
  }

  // Obtener el estado de un foco específico
  Future<void> getLightStatus(int lightIndex) async {
    setState(() {
      lightsLoading[lightIndex] = true;
      statusMessages[lightIndex] = "Obteniendo estado...";
    });

    try {
      final data = await _lightService.getLightStatusByRoom(
          roomName: roomApiNames[lightIndex]);

      setState(() {
        // Verificar el formato 'estado' que devuelve la API
        bool isOn = data['estado'] == 'on';
        lightsStatus[lightIndex] = isOn;
        statusMessages[lightIndex] = lightsStatus[lightIndex]
            ? "${lightsNames[lightIndex]} encendido"
            : "${lightsNames[lightIndex]} apagado";
      });
    } catch (e) {
      setState(() => statusMessages[lightIndex] = "Error de conexión");
      _showErrorSnackBar(
          "No se pudo obtener el estado de ${lightsNames[lightIndex]}");
    } finally {
      setState(() => lightsLoading[lightIndex] = false);
    }
  }

  Future<void> toggleLight(int lightIndex) async {
    setState(() {
      lightsLoading[lightIndex] = true;
      statusMessages[lightIndex] =
          lightsStatus[lightIndex] ? "Apagando..." : "Encendiendo...";
    });

    try {
      final data = await _lightService.toggleLightByRoom(
        roomName: roomApiNames[lightIndex],
        currentState: lightsStatus[lightIndex],
      );

      setState(() {
        // Verificar el formato 'estado' que devuelve la API
        bool isOn = data['estado'] == 'on';
        lightsStatus[lightIndex] = isOn;
        statusMessages[lightIndex] = lightsStatus[lightIndex]
            ? "${lightsNames[lightIndex]} encendido"
            : "${lightsNames[lightIndex]} apagado";
      });

      _animationControllers[lightIndex]
          .forward()
          .then((_) => _animationControllers[lightIndex].reverse());

      _showSuccessSnackBar(lightsStatus[lightIndex]
          ? "${lightsNames[lightIndex]} encendido exitosamente"
          : "${lightsNames[lightIndex]} apagado exitosamente");
    } catch (e) {
      setState(() => statusMessages[lightIndex] = "Error de conexión");
      _showErrorSnackBar(
          "No se pudo cambiar el estado de ${lightsNames[lightIndex]}");
    } finally {
      setState(() => lightsLoading[lightIndex] = false);
    }
  }

  Future<void> toggleAllLights() async {
    bool anyLightOn = lightsStatus.any((status) => status);

    // Marcar todos como cargando
    setState(() {
      for (int i = 0; i < 3; i++) {
        lightsLoading[i] = true;
        statusMessages[i] = anyLightOn ? "Apagando..." : "Encendiendo...";
      }
    });

    try {
      final data = await _lightService.toggleAllLights(anyLightOn: anyLightOn);

      // Después de cambiar todos, obtener los nuevos estados
      await getAllLightsStatus();

      // Animar todos los focos
      for (var controller in _animationControllers) {
        controller.forward().then((_) => controller.reverse());
      }

      _showSuccessSnackBar(anyLightOn
          ? "Todos los focos apagados exitosamente"
          : "Todos los focos encendidos exitosamente");
    } catch (e) {
      setState(() {
        for (int i = 0; i < 3; i++) {
          statusMessages[i] = "Error de conexión";
        }
      });
      _showErrorSnackBar("No se pudo cambiar el estado de todos los focos");
    } finally {
      setState(() {
        for (int i = 0; i < 3; i++) {
          lightsLoading[i] = false;
        }
      });
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(message),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2)),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3)),
    );
  }

  Widget buildLightCard(int lightIndex) {
    bool isOn = lightsStatus[lightIndex];
    bool isLoading = lightsLoading[lightIndex];

    return AnimatedBuilder(
      animation: _animations[lightIndex],
      builder: (context, child) {
        return Transform.scale(
          scale: _animations[lightIndex].value,
          child: Container(
            height: 200, // Altura fija para evitar problemas de layout
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isOn ? Colors.yellow[100] : Colors.grey[200],
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: isOn ? Colors.yellow[400]! : Colors.grey[400]!,
                  width: 2),
              boxShadow: isOn
                  ? [
                      BoxShadow(
                          color: Colors.yellow.withOpacity(0.3),
                          blurRadius: 15,
                          spreadRadius: 2)
                    ]
                  : [
                      BoxShadow(
                          color: Colors.grey.withOpacity(0.2),
                          blurRadius: 5,
                          spreadRadius: 1)
                    ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icono del foco
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isOn ? Colors.yellow[300] : Colors.grey[300],
                  ),
                  child: Icon(
                    isOn ? Icons.lightbulb : Icons.lightbulb_outline,
                    size: 30,
                    color: isOn ? Colors.orange[800] : Colors.grey[600],
                  ),
                ),
                SizedBox(height: 12),

                // Nombre del foco
                Text(
                  lightsNames[lightIndex],
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isOn ? Colors.orange[800] : Colors.grey[700],
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 6),

                // Estado del foco
                Flexible(
                  child: Text(
                    statusMessages[lightIndex],
                    style: TextStyle(
                      fontSize: 11,
                      color: isOn ? Colors.orange[600] : Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(height: 12),

                // Botón de control
                SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : () => toggleLight(lightIndex),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isOn ? Colors.red[400] : Colors.green[400],
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    ),
                    child: isLoading
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white)),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isOn ? Icons.power_off : Icons.power,
                                color: Colors.white,
                                size: 14,
                              ),
                              SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  isOn ? 'OFF' : 'ON',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool anyLightOn = lightsStatus.any((status) => status);
    bool anyLoading = lightsLoading.any((loading) => loading);

    return Scaffold(
      backgroundColor: anyLightOn ? Colors.yellow[50] : Colors.grey[100],
      appBar: AppBar(
        title: Text('Control de Focos',
            style: TextStyle(color: anyLightOn ? Colors.black : Colors.white)),
        backgroundColor: anyLightOn ? Colors.yellow[300] : Colors.grey[800],
        actions: [
          IconButton(
            icon: Icon(Icons.refresh,
                color: anyLightOn ? Colors.black : Colors.white),
            onPressed: anyLoading ? null : getAllLightsStatus,
          )
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            // Título principal
            Text(
              'Control Individual',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: anyLightOn ? Colors.orange[800] : Colors.grey[700],
              ),
            ),
            SizedBox(height: 20),

            // Grid de focos
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Primera fila - 2 focos
                    Row(
                      children: [
                        Expanded(child: buildLightCard(0)),
                        SizedBox(width: 15),
                        Expanded(child: buildLightCard(1)),
                      ],
                    ),
                    SizedBox(height: 15),
                    // Segunda fila - 1 foco centrado
                    Row(
                      children: [
                        Expanded(flex: 1, child: Container()),
                        Expanded(flex: 2, child: buildLightCard(2)),
                        Expanded(flex: 1, child: Container()),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 20),

            // Control maestro
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: anyLightOn ? Colors.orange[100] : Colors.blue[100],
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                    color: anyLightOn ? Colors.orange[300]! : Colors.blue[300]!,
                    width: 2),
              ),
              child: Column(
                children: [
                  Text(
                    'Control Maestro',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: anyLightOn ? Colors.orange[800] : Colors.blue[800],
                    ),
                  ),
                  SizedBox(height: 15),
                  ElevatedButton(
                    onPressed: anyLoading ? null : toggleAllLights,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          anyLightOn ? Colors.red[500] : Colors.green[500],
                      padding:
                          EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                    ),
                    child: anyLoading
                        ? CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white))
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                anyLightOn ? Icons.power_off : Icons.power,
                                color: Colors.white,
                              ),
                              SizedBox(width: 10),
                              Text(
                                anyLightOn ? 'APAGAR TODO' : 'ENCENDER TODO',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
