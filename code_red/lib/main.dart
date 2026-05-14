import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import 'package:torch_light/torch_light.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SOSPage(),
    );
  }
}

class SOSPage extends StatefulWidget {
  @override
  _SOSPageState createState() => _SOSPageState();
}

class _SOSPageState extends State<SOSPage> {
  final player = AudioPlayer();

  List<String> contacts = ["6304787978"];

  bool _shakeCooldown = false;

  // 🔊 SIREN
  Future<void> playSiren() async {
    await player.setReleaseMode(ReleaseMode.loop);
    await player.play(AssetSource('siren.mp3'));
  }

  Future<void> stopSiren() async {
    await player.stop();
  }

  // 📍 LOCATION
  Future<Position> getLocation() async {
    LocationPermission permission = await Geolocator.requestPermission();
    return await Geolocator.getCurrentPosition();
  }

  // 📩 SMS
  Future<void> sendSOS() async {
  Position pos = await getLocation();

  String link =
      "https://maps.google.com/?q=${pos.latitude},${pos.longitude}";

  String message =
      "🚨 EMERGENCY! Help me!\nLocation:\n$link";

  for (String number in contacts) {
    final Uri smsUri = Uri.parse(
        "sms:$number?body=${Uri.encodeComponent(message)}");

    await launchUrl(smsUri, mode: LaunchMode.externalApplication);
  }
 }

  // 📞 CALL
  Future<void> makeCall() async {
  final Uri callUri = Uri.parse("tel:${contacts[0]}");

  if (await canLaunchUrl(callUri)) {
    await launchUrl(callUri, mode: LaunchMode.externalApplication);
  }
 }

  // 📳 VIBRATION
  Future<void> vibratePhone() async {
    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(duration: 2000, amplitude: 255);
    }
  }

  // 🔦 FLASH SOS
  Future<void> startFlashSOS() async {
    try {
      for (int i = 0; i < 8; i++) {
        await TorchLight.enableTorch();
        await Future.delayed(Duration(milliseconds: 250));
        await TorchLight.disableTorch();
        await Future.delayed(Duration(milliseconds: 250));
      }
    } catch (e) {
      print("Flash not available");
    }
  }

  // 🚨 TRIGGER SOS
  Future<void> triggerSOS() async {
    await vibratePhone();
    await startFlashSOS();
    await playSiren();
    await sendSOS();
    await makeCall();
  }

  @override
  void initState() {
    super.initState();

    // 📱 SHAKE DETECTION (USING ACCELEROMETER)
    accelerometerEventStream().listen((event) {
      double force = event.x.abs() + event.y.abs() + event.z.abs();

      if (force > 25 && !_shakeCooldown) {
        _shakeCooldown = true;
        triggerSOS();

        Future.delayed(Duration(seconds: 5), () {
          _shakeCooldown = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 🔴 SOS BUTTON
            GestureDetector(
              onTap: triggerSOS,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    "SOS",
                    style: TextStyle(
                      fontSize: 40,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),

            SizedBox(height: 30),

            // ⛔ STOP SIREN
            ElevatedButton(
              onPressed: stopSiren,
              child: Text("STOP SIREN"),
            ),
          ],
        ),
      ),
    );
  }
}