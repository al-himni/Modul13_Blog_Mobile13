import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'config/app_theme.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/auth_state.dart';
import 'cubits/post_cubit.dart';
import 'cubits/post_state.dart';
import 'cubits/theme_cubit.dart';
import 'cubits/connectivity_cubit.dart';
import 'pages/home_page.dart';
import 'services/api_service.dart';
import 'services/local_database.dart';
import 'utils/helpers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) databaseFactory = databaseFactoryFfiWeb;
  await LocalDatabase.instance.database;
  runApp(MyApp(api: ApiService()));
}
class MyApp extends StatelessWidget {
  final ApiService api;
  const MyApp({super.key, required this.api});
  @override Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => AuthCubit(api)..checkLogin()),
      BlocProvider(create: (_) => PostCubit(api)..loadPosts()),
      BlocProvider(create: (_) => ThemeCubit()..load()),
      BlocProvider(create: (_) => ConnectivityCubit()),
    ],
    child: MultiBlocListener(
      listeners: [
        BlocListener<AuthCubit,AuthState>(listenWhen:(a,b)=>b.message!=null,listener:(c,s)=>showMessage(s.message!,isError:s.isError)),
        BlocListener<PostCubit,PostState>(listenWhen:(a,b)=>b.message!=null,listener:(c,s)=>showMessage(s.message!,isError:s.isError)),
        BlocListener<ConnectivityCubit,bool>(listenWhen:(a,b)=>!a&&b,listener:(c,s)=>c.read<PostCubit>().syncPosts()),
      ],
      child: BlocBuilder<ThemeCubit,ThemeMode>(builder:(context,mode)=>MaterialApp(
        title:'Blog Post',debugShowCheckedModeBanner:false,scaffoldMessengerKey:messengerKey,
        theme:AppTheme.light,darkTheme:AppTheme.dark,themeMode:mode,home:const HomePage(),
      )),
    ),
  );
}
