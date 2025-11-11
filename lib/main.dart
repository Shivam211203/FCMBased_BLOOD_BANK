import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:final_cc/theme.dart';
import 'package:final_cc/firebase_options.dart';
import 'package:final_cc/services/auth_service.dart';
import 'package:final_cc/services/firestore_service.dart';
import 'package:final_cc/services/messaging_service.dart';
import 'package:final_cc/models/app_user.dart';
import 'package:final_cc/pages/auth/login_page.dart';
import 'package:final_cc/pages/auth/register_page.dart';
import 'package:final_cc/pages/auth/role_select_page.dart';
import 'package:final_cc/pages/admin/admin_dashboard_page.dart';
import 'pages/user/home_user_page.dart';
import 'package:final_cc/pages/user/donor_profile_page.dart';
import 'package:final_cc/pages/user/donate_page.dart'; // <-- add this file below

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // optionally handle background msg
}

final _fln = FlutterLocalNotificationsPlugin();
const _channelId = 'alerts';

Future<void> _initLocalNotifications() async {
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const init = InitializationSettings(android: androidInit);
  await _fln.initialize(init);

  const channel = AndroidNotificationChannel(
    _channelId,
    'General Alerts',
    description: 'Server alerts and general notifications',
    importance: Importance.high,
  );
  await _fln
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Local notifications (for foreground banners)
  await _initLocalNotifications();

  // FCM minimal setup
  final fcm = FirebaseMessaging.instance;
  await fcm.requestPermission(alert: true, badge: true, sound: true);
  await fcm.subscribeToTopic('alerts'); // optional broadcast topic
  final token = await fcm.getToken();
  // ignore: avoid_print
  print('FCM token: $token');

  // Foreground: display banner using local notifications
  FirebaseMessaging.onMessage.listen((RemoteMessage m) {
    final n = m.notification;
    if (n != null) {
      _fln.show(
        n.hashCode,
        n.title,
        n.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'General Alerts',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    }
    // also keep your prints for debugging
    // ignore: avoid_print
    print('Foreground message: ${n?.title} | ${n?.body}');
  });

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => AuthService()),
        Provider<FirestoreService>(create: (_) => FirestoreService()),
        ChangeNotifierProvider<MessagingService>(
            create: (_) => MessagingService()),
      ],
      child: MaterialApp(
        title: 'Blood Bank Management',
        debugShowCheckedModeBanner: false,
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: ThemeMode.system,
        routes: {
          LoginPage.routeName: (_) => const LoginPage(),
          RegisterPage.routeName: (_) => const RegisterPage(),
          RoleSelectionPage.routeName: (_) => const RoleSelectionPage(),
          AdminDashboardPage.routeName: (_) => const AdminDashboardPage(),
          UserHomePage.routeName: (_) => const UserHomePage(),
          DonorProfilePage.routeName: (_) => const DonorProfilePage(),
          DonatePage.routeName: (_) => const DonatePage(), // <-- register route
        },
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);
    final messaging = Provider.of<MessagingService>(context, listen: false);

    return StreamBuilder<fb_auth.User?>(
      stream: auth.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final fbUser = snapshot.data;
        if (fbUser == null) {
          return const RoleSelectionPage();
        }
        return FutureBuilder<AppUser?>(
          future: Provider.of<FirestoreService>(context, listen: false)
              .getOrCreateUser(fbUser),
          builder: (context, userSnap) {
            if (userSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                  body: Center(child: CircularProgressIndicator()));
            }
            final appUser = userSnap.data;
            if (appUser == null) return const LoginPage();

            messaging.initForUser(appUser); // idempotent in your service

            switch (appUser.role) {
              case UserRole.admin:
              case UserRole.staff:
                return const AdminDashboardPage();
              case UserRole.donor:
              default:
                return const UserHomePage();
            }
          },
        );
      },
    );
  }
}
