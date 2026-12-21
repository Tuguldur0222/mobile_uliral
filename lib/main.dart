import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const CargoApp());
}

class CargoApp extends StatelessWidget {
  const CargoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Миний Карго',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blue),
      home: Scaffold(
        appBar: AppBar(title: const Text('Миний Карго')),
        body: const Center(child: Text('Ачаа бүртгэл, хяналт')),
      ),
    );
  }
}
