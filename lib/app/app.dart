import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/app/auth_gate.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/features/attendance/services/attendance_service.dart';
import 'package:flutter_application_1/features/attendance/services/firebase/firebase_attendance_service.dart';
import 'package:flutter_application_1/features/attendance/viewmodels/scanner_viewmodel.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/chat/services/chat_service.dart';
import 'package:flutter_application_1/features/chat/services/firebase/firebase_chat_service.dart';
import 'package:flutter_application_1/features/namelist/services/firebase/firebase_namelist_service.dart';
import 'package:flutter_application_1/features/namelist/services/namelist_service.dart';
import 'package:flutter_application_1/features/auth/services/firebase/firebase_auth_service.dart';
import 'package:flutter_application_1/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:flutter_application_1/features/exams/services/exam_service.dart';
import 'package:flutter_application_1/features/exams/services/firebase/firebase_exam_service.dart';
import 'package:flutter_application_1/features/exams/viewmodels/exam_viewmodel.dart';
import 'package:flutter_application_1/features/exams/viewmodels/session_viewmodel.dart';
import 'package:flutter_application_1/features/profile/services/firebase/firebase_user_service.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';
import 'package:flutter_application_1/features/profile/viewmodels/profile_viewmodel.dart';

/// Composition root: the ONLY place that knows which implementation
/// (Firebase / REST / Mock) backs each service interface.
class ExamGuardApp extends StatelessWidget {
  const ExamGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Services (typed as interfaces, swap implementations here)
        Provider<UserService>(create: (_) => FirebaseUserService()),
        Provider<AuthService>(
          create: (ctx) => FirebaseAuthService(ctx.read<UserService>()),
        ),
        Provider<ExamService>(create: (_) => FirebaseExamService()),
        Provider<AttendanceService>(create: (_) => FirebaseAttendanceService()),
        Provider<NamelistService>(create: (_) => FirebaseNamelistService()),
        Provider<ChatService>(create: (_) => FirebaseChatService()),

        // ViewModels
        ChangeNotifierProvider<AuthViewModel>(
          lazy: false,
          create: (ctx) => AuthViewModel(ctx.read<AuthService>()),
        ),
        ChangeNotifierProvider<ProfileViewModel>(
          lazy: false,
          create: (ctx) => ProfileViewModel(
            ctx.read<UserService>(),
            ctx.read<AuthService>(),
          ),
        ),
        ChangeNotifierProvider<SessionViewModel>(
          lazy: false,
          create: (ctx) => SessionViewModel(
            ctx.read<ExamService>(),
            ctx.read<AuthService>(),
            ctx.read<UserService>(),
            ctx.read<NamelistService>(),
          ),
        ),
        ChangeNotifierProvider<ExamViewModel>(
          create: (ctx) => ExamViewModel(
            ctx.read<AttendanceService>(),
            ctx.read<NamelistService>(),
          ),
        ),
        ChangeNotifierProvider<ScannerViewModel>(
          create: (ctx) => ScannerViewModel(
            auth: ctx.read<AuthService>(),
            users: ctx.read<UserService>(),
            exams: ctx.read<ExamService>(),
            attendance: ctx.read<AttendanceService>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'ExamGuard',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const AuthGate(),
      ),
    );
  }
}
