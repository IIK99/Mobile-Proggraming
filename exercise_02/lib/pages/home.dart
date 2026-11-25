import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../repositories/auth_repository_impl.dart';
import '../viewmodels/auth_viewmodel.dart';
import 'camera.dart';
import 'location.dart';
import 'notification.dart';
import 'todo_page.dart';

// Pembungkus memasang Provider untuk halaman ini
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthViewModel(AuthRepositoryImpl()),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4, // harus sama dengan jumlah Tab dan jumlah isi TabBarView
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Praktikum Mobile'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => context.read<AuthViewModel>().logout(),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.task), text: 'Tugas'),
              Tab(icon: Icon(Icons.camera_alt), text: 'Kamera'),
              Tab(icon: Icon(Icons.location_on), text: 'GPS'),
              Tab(icon: Icon(Icons.notifications), text: 'Notifikasi'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            TodoPage(),
            CameraPage(),
            LocationPage(),
            NotificationPage(),
          ],
        ),
      ),
    );
  }
}
