
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'mappls_repository.dart';
import 'navigation_provider.dart';
import 'navigation_screen.dart';


void main() {

  WidgetsFlutterBinding.ensureInitialized();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {

  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {

    return ChangeNotifierProvider(

      create: (_) => NavigationProvider(
        MapplsRepository(),
      ),

      child: MaterialApp(

        debugShowCheckedModeBanner: false,

        title: 'Mappls Navigation',

        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: Colors.blue,
        ),

        home: const NavigationScreen(),
      ),
    );
  }
}
