import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_reader/components.dart';

// void toastMessage(BuildContext context, String message) {
//   ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
// }

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const MeterScreen(),
    );
  }
}

class MeterScreen extends StatefulWidget {
  const MeterScreen({super.key});

  @override
  State<MeterScreen> createState() => _MeterScreenState();
}

class _MeterScreenState extends State<MeterScreen> {
  double? previousReading;
  double? currentReading;
  double? usage;
  bool loading = false;
  List<dynamic> readings = [];

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    loadStoredData();
  }

  // Loads both previous persistence variables on start up
  Future<void> loadStoredData() async {
    final prefs = await SharedPreferences.getInstance();
    String? data = prefs.getString("history");
    setState(() {
      previousReading = prefs.getDouble("previous_reading");
      currentReading = prefs.getDouble("current_reading");
      if (data != null) {
        readings = jsonDecode(data);
      }
      // Calculate usage if both fields contain values
      if (currentReading != null && previousReading != null) {
        usage = currentReading! - previousReading!;
      }
    });
  }

  // Shifts values dynamically and adds item to JSON history tracker
  Future<void> processAndSaveNewReading(double scannedValue) async {
    final prefs = await SharedPreferences.getInstance();
    List<dynamic> history = [];
    String? data = prefs.getString("history");

    if (data != null) {
      history = jsonDecode(data);
    }

    history.add({
      "value": scannedValue,
      "time": DateTime.now().toString(),
    });

    setState(() {
      // Logic shift: Old current becomes the previous value
      previousReading = currentReading;
      // Newly scanned value becomes the current value
      currentReading = scannedValue;

      // Calculate usage differences
      if (previousReading != null) {
        usage = currentReading! - previousReading!;
      } else {
        usage = 0.0; // Handled during absolute first scan behavior
      }

      readings = history;
    });

    // Save tracking configuration persistently state
    await prefs.setString("history", jsonEncode(history));
    await prefs.setDouble("current_reading", currentReading!);
    if (previousReading != null) {
      await prefs.setDouble("previous_reading", previousReading!);
    }
  }

  Future<void> clearReadings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove("previous_reading");
    await prefs.remove("current_reading");
    await prefs.remove("history");
    setState(() {
      previousReading = null;
      currentReading = null;
      readings = [];
      usage = null;
    });
    // toastMessage(context, "All historical logs cleared!");
    FlutterToastMSG(context, "All logs cleared!");

  }

  Future<void> scanMeter() async {
    setState(() => loading = true);

    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.camera);
      if (image == null) {
        setState(() => loading = false);
        return;
      }

      final inputImage = InputImage.fromFilePath(image.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);

      double? detectedValue;

      for (TextBlock block in recognizedText.blocks) {
        for (TextLine line in block.lines) {
          final RegExp numRegex = RegExp(r'\d+(\.\d+)?');
          final Match? match = numRegex.firstMatch(line.text);

          if (match != null) {
            detectedValue = double.tryParse(match.group(0)!);
            if (detectedValue != null) break;
          }
        }
        if (detectedValue != null) break;
      }

      textRecognizer.close();

      if (detectedValue != null) {
        // Trigger data logic updates pipeline
        await processAndSaveNewReading(detectedValue);
        // toastMessage(context, "Meter scanned successfully!");
        FlutterToastMSG(context, "Meter scanned successfully!");
      } else {
        // toastMessage(context, "Could not extract a valid number from the meter.");
        FlutterToastMSG(context, "Could not extract a valid number from the meter.");
      }
    } catch (e) {
      // toastMessage(context, "Error scanning meter: $e");
      FlutterToastMSG(context, "Error scanning meter: $e");
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {


    return Scaffold(
      appBar: AppBar(
        title: const Text("Smart Meter Reader", style: TextStyle(color: Colors.white),),
        centerTitle: true,
        iconTheme: IconThemeData(
          color: Colors.white,
        ),
        backgroundColor: Color(0xff006100),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: () async {
              await showDialog(context: context, builder: (context){
                return AlertDialog(
                  title: Text("Clear all data!"),
                  content: Text("Are your sure you want to delete all readings and history?"),
                  actions: [
                    TextButton(onPressed: (){
                      Navigator.pop(context);
                    }, child: Text("Cancel")),
                    TextButton(onPressed: (){
                      clearReadings();
                      Navigator.pop(context);
                    }, child: Text("Clear")),

                  ],
                );
              });
            },
          )
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: Color(0xff006100),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [

                        Text("Previous: ${previousReading ?? 'N/A'}", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white),),
                        Text("Current: ${currentReading ?? 'N/A'}", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white),),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Text("Difference: ${usage != null ? usage!.toStringAsFixed(2) : 'N/A'}", style:  TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text("Scanned Reading Logs:", style: TextStyle(fontWeight: FontWeight.bold)),

            Expanded(
              child: readings.isEmpty ? const Center(child: Text("No layout records saved yet.")) :
              ListView.builder(
                itemCount: readings.length,
                itemBuilder: (context, index) {
                  final item = readings[index];
                  return ListTile(
                    leading: const Icon(Icons.history),
                    title: Text("Reading Value: ${item['value']}"),
                    subtitle: Text("${item['time']}".substring(0, 16)),
                  );
                },
              ),
            ),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xff006100),
                ),
                onPressed: scanMeter,
                icon: const Icon(Icons.camera_alt, color: Colors.white,),
                label: const Text("Scan Meter Reading", style: TextStyle(color: Colors.white),),
              ),
            )
          ],
        ),
      ),
    );
  }
}


