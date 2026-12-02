import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../repositories/auth_repository_impl.dart';
import '../repositories/todo_repository_impl.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/todo_viewmodel.dart';
import 'audio_player.dart';
import 'camera.dart';
import 'complete_todo_pages.dart';
import 'location.dart';
import 'notification.dart';
import 'todo_page.dart';
import 'video_player.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthViewModel(AuthRepositoryImpl()),
        ),
        ChangeNotifierProvider(
          create: (_) => TodoViewModel(TodoRepositoryImpl())..loadData(),
        ),
      ],
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 7,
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
            isScrollable: true,
            tabAlignment: TabAlignment.center,
            tabs: [
              Tab(icon: Icon(Icons.task), text: 'Tugas'),
              Tab(icon: Icon(Icons.task_alt), text: 'Selesai'),
              Tab(icon: Icon(Icons.camera_alt), text: 'Kamera'),
              Tab(icon: Icon(Icons.location_on), text: 'GPS & Peta'),
              Tab(icon: Icon(Icons.notifications), text: 'Notifikasi'),
              Tab(icon: Icon(Icons.audio_file), text: 'Audio'),
              Tab(icon: Icon(Icons.video_file), text: 'Video'),
            ],
          ),
        ),
        body: const TabBarView(
          physics: NeverScrollableScrollPhysics(),
          children: [
            TodoPage(),
            CompletedTodoPage(),
            CameraPage(),
            LocationPage(),
            NotificationPage(),
            MusicPlayerPage(),
            VideoPlayerPage(),
          ],
        ),
      ),
    );
  }
}
