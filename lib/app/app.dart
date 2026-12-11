import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/remote/presentation/remote_screen.dart';
import '../features/remote/state/remote_controller.dart';
import 'theme/app_theme.dart';

class IptvRemoteApp extends StatelessWidget {
  const IptvRemoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RemoteController()..initialize(),
      child: MaterialApp(
        title: 'IPTVnator Remote',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const RemoteScreen(),
      ),
    );
  }
}
