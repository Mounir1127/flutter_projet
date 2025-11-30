import 'package:flutter/material.dart';
import 'package:mini_projet/home_page.dart';
import 'package:mini_projet/list_data.dart';
import 'package:mini_projet/login_form.dart';
import 'package:mini_projet/fournisseur_list.dart';
import 'package:mini_projet/add_item_form.dart';
import 'package:mini_projet/add_fournisseur_form.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gestion de Boutique',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const LoginForm(),
        '/home': (context) => const HomePage(),
        '/dataList': (context) => const ListData(),
        '/fournisseurList': (context) => const FournisseurList(),
        '/addItem': (context) => AddItemPage(onItemAdded: () {}),
        '/addFournisseur': (context) => AddFournisseurForm(onFournisseurAdded: () {}),
      },
    );
  }
}