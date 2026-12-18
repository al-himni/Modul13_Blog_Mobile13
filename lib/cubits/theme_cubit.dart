import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/local_database.dart';
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit() : super(ThemeMode.light);
  Future<void> load() async { final v=await LocalDatabase.instance.getSetting('theme_mode'); emit(v=='dark'?ThemeMode.dark:ThemeMode.light); }
  Future<void> toggle() async { final next=state==ThemeMode.light?ThemeMode.dark:ThemeMode.light; await LocalDatabase.instance.setSetting('theme_mode', next==ThemeMode.dark?'dark':'light'); emit(next); }
}
