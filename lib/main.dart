import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:audioplayers/audioplayers.dart';

const Map<String, String> DATA_MNEMONICA = {
  "Cuatro de tréboles": "uno",
  "Dos de corazones": "dos",
  "Siete de diamantes": "tres",
  "Tres de tréboles": "cuatro",
  "Cuatro de corazones": "cinco",
  "Seis de diamantes": "seis",
  "As de picas": "siete",
  "Cinco de corazones": "ocho",
  "Nueve de picas": "nueve",
  "Dos de picas": "diez",
  "Reina de corazones": "once",
  "Tres de diamantes": "doce",
  "Reina de tréboles": "trece",
  "Ocho de corazones": "catorce",
  "Seis de picas": "quince",
  "Cinco de picas": "dieciséis",
  "Nueve de corazones": "diecisiete",
  "Rey de tréboles": "dieciocho",
  "Dos de diamantes": "diecinueve",
  "Jota de corazones": "veinte",
  "Tres de picas": "veintiuno",
  "Ocho de picas": "veintidós",
  "Seis de corazones": "veintitrés",
  "Diez de tréboles": "veinticuatro",
  "Cinco de diamantes": "veinticinco",
  "Rey de diamantes": "veintiséis",
  "Dos de tréboles": "veintisiete",
  "Tres de corazones": "veintiocho",
  "Ocho de diamantes": "veintinueve",
  "Cinco de tréboles": "treinta",
  "Rey de picas": "treinta y uno",
  "Jota de diamantes": "treinta y dos",
  "Ocho de tréboles": "treinta y tres",
  "Diez de picas": "treinta y cuatro",
  "Rey de corazones": "treinta y cinco",
  "Jota de tréboles": "treinta y seis",
  "Siete de picas": "treinta y siete",
  "Diez de corazones": "treinta y ocho",
  "As de diamantes": "treinta y nueve",
  "Cuatro de picas": "cuarenta",
  "Siete de corazones": "cuarenta y uno",
  "Cuatro de diamantes": "cuarenta y dos",
  "As de tréboles": "cuarenta y tres",
  "Nueve de tréboles": "cuarenta y cuatro",
  "Jota de picas": "cuarenta y cinco",
  "Reina de diamantes": "cuarenta y seis",
  "Siete de tréboles": "cuarenta y siete",
  "Reina de picas": "cuarenta y ocho",
  "Diez de diamantes": "cuarenta y nueve",
  "Seis de tréboles": "cincuenta",
  "As de corazones": "cincuenta y uno",
  "Nueve de diamantes": "cincuenta y dos",
};

final List<String> LISTA_CARTAS = DATA_MNEMONICA.keys.toList();

void main() => runApp(const MaterialApp(home: JuegoMemoria(), debugShowCheckedModeBanner: false));

class JuegoMemoria extends StatefulWidget {
  const JuegoMemoria({super.key});
  @override
  State<JuegoMemoria> createState() => _JuegoMemoriaState();
}

class _JuegoMemoriaState extends State<JuegoMemoria> {
  bool activo = false;
  bool estaValidando = false;
  String cartaActual = "";
  String numeroLetraActual = "";
  int imagenIndex = 1;
  bool modoMuestraNumero = false;
  String vozUsuario = "";

  final stt.SpeechToText speech = stt.SpeechToText();
  final FlutterTts tts = FlutterTts();
  final AudioPlayer audioPlayer = AudioPlayer();
  final Random random = Random();
  Timer? timeoutTimer;

  @override
  void initState() {
    super.initState();
    _inicializarServicios();
  }

  Future<void> _inicializarServicios() async {
    await speech.initialize();
    await tts.setLanguage("es-ES");
    await tts.setSpeechRate(0.65);
    tts.setCompletionHandler(() {
      if (activo && mounted) _flujoEntradaVoz();
    });
  }

  void toggle() {
    setState(() {
      activo = !activo;
      estaValidando = false;
      vozUsuario = "";
    });
    if (activo) {
      _rondaSiguiente();
    } else {
      _detenerProcesos();
    }
  }

  void _detenerProcesos() {
    timeoutTimer?.cancel();
    tts.stop();
    speech.stop();
    audioPlayer.stop();
  }

  Future<void> _rondaSiguiente() async {
    if (!activo || !mounted) return;
    int rIndex = random.nextInt(LISTA_CARTAS.length);
    setState(() {
      cartaActual = LISTA_CARTAS[rIndex];
      numeroLetraActual = DATA_MNEMONICA[cartaActual]!;
      imagenIndex = rIndex + 1; 
      modoMuestraNumero = random.nextBool();
      estaValidando = false;
      vozUsuario = "";
    });
    await tts.speak(modoMuestraNumero ? numeroLetraActual : cartaActual);
  }

  Future<void> _flujoEntradaVoz() async {
    if (!activo) return;
    await audioPlayer.play(AssetSource('start.mp3'));
    await Future.delayed(const Duration(milliseconds: 450));
    if (!activo || !mounted) return;
    await speech.listen(
      onResult: (result) {
        setState(() => vozUsuario = result.recognizedWords);
        if (result.finalResult) _terminarRondaYValidar(result.recognizedWords);
      },
      listenFor: const Duration(seconds: 7),
      pauseFor: const Duration(seconds: 4),
      localeId: "es-ES",
    );
    timeoutTimer?.cancel();
    timeoutTimer = Timer(const Duration(seconds: 8), () {
      if (activo && !estaValidando) _terminarRondaYValidar(vozUsuario);
    });
  }

  void _terminarRondaYValidar(String texto) async {
    if (estaValidando) return;
    estaValidando = true;
    timeoutTimer?.cancel();
    await speech.stop();
    _validarRespuesta(texto.toLowerCase());
  }

  String _normalizar(String t) {
    return t.toLowerCase()
        .replaceAll(RegExp(r'[áàäâ]'), 'a').replaceAll(RegExp(r'[éèëê]'), 'e')
        .replaceAll(RegExp(r'[íìïî]'), 'i').replaceAll(RegExp(r'[óòöô]'), 'o')
        .replaceAll(RegExp(r'[úùüû]'), 'u')
        .replaceAll("de ", "").replaceAll("el ", "").replaceAll("la ", "")
        .trim();
  }

  Future<void> _validarRespuesta(String dicho) async {
    if (!activo || !mounted) return;
    String limpio = _normalizar(dicho);
    bool correcto = false;
    if (modoMuestraNumero) {
      String objetivo = _normalizar(cartaActual);
      List<String> palabrasTarget = objetivo.split(" ");
      correcto = palabrasTarget.every((p) => limpio.contains(p.replaceAll("de", "").trim()));
    } else {
      String objetivoNum = _normalizar(numeroLetraActual);
      correcto = limpio.contains(objetivoNum) || limpio.contains(imagenIndex.toString());
    }
    if (correcto && limpio.isNotEmpty) {
      await audioPlayer.play(AssetSource('correct.mp3'));
    } else {
      await audioPlayer.play(AssetSource('wrong.mp3'));
    }
    await Future.delayed(const Duration(milliseconds: 1800));
    if (activo && mounted) _rondaSiguiente();
  }

  @override
  void dispose() {
    _detenerProcesos();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center( // Esto centra el contenido horizontalmente
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center, // Esto centra verticalmente
            crossAxisAlignment: CrossAxisAlignment.center, // Esto asegura el centro horizontal de los hijos
            children: [
              // Área de Juego / Título
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (activo) ...[
                      if (modoMuestraNumero)
                        Text("$imagenIndex", 
                          style: const TextStyle(fontSize: 180, fontWeight: FontWeight.bold, color: Colors.blueAccent))
                      else
                        Image.asset('cards/$imagenIndex.png', height: 400, fit: BoxFit.contain, 
                          errorBuilder: (context, error, stackTrace) => Text(cartaActual, style: const TextStyle(fontSize: 30), textAlign: TextAlign.center)),
                      
                      const SizedBox(height: 40),
                      
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          vozUsuario.isEmpty ? "Escuchando..." : '"$vozUsuario"',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 22, color: Colors.blueGrey, fontStyle: FontStyle.italic),
                        ),
                      ),
                    ] else ...[
                      const Text(
                        "MEMORIA\nMNEMÓNICA", 
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blueGrey, letterSpacing: 2),
                      ),
                      const SizedBox(height: 10),
                      const Text("Pulsa inicio para empezar", style: TextStyle(color: Colors.grey)),
                    ],
                  ],
                ),
              ),

              // Botón de Control
              Padding(
                padding: const EdgeInsets.only(bottom: 60),
                child: GestureDetector(
                  onTap: toggle,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 160,
                    width: 160,
                    decoration: BoxDecoration(
                      color: activo ? Colors.red : Colors.blue,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: (activo ? Colors.red : Colors.blue).withOpacity(0.4),
                          blurRadius: 15,
                          spreadRadius: 2,
                          offset: const Offset(0, 5),
                        )
                      ],
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            activo ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 80,
                          ),
                          Text(
                            activo ? "PAUSA" : "INICIO", 
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}