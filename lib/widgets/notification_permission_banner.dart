import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_cc/services/auth_service.dart';
import 'package:final_cc/services/messaging_service.dart';

class NotificationPermissionBanner extends StatelessWidget {
  const NotificationPermissionBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return const SizedBox.shrink();
    return Consumer<MessagingService>(
      builder: (context, ms, _) {
        if (ms.access == NotificationAccess.granted) {
          return const SizedBox.shrink();
        }
        final isBlocked = ms.access == NotificationAccess.blocked;
        final color = isBlocked
            ? Colors.red.withValues(alpha: 0.1)
            : Colors.orange.withValues(alpha: 0.1);
        final iconColor = isBlocked ? Colors.red : Colors.orange;
        final title =
            isBlocked ? 'Notifications are blocked' : 'Enable notifications';
        final subtitle = isBlocked
            ? 'Allow notifications in your browser’s Site settings to receive near-expiry alerts.'
            : 'Turn on browser notifications to receive near-expiry stock alerts.';
        return Card(
          elevation: 0,
          color: color,
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.notifications_active, color: iconColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(subtitle),
                      if (ms.lastError != null) ...[
                        const SizedBox(height: 6),
                        Text(ms.lastError!,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                      ]
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (!isBlocked)
                  TextButton.icon(
                    onPressed: () async {
                      final uid = context.read<AuthService>().currentUser?.uid;
                      await context
                          .read<MessagingService>()
                          .requestPermissionFromUser(userId: uid);
                    },
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Enable'),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: () {
                      // We cannot open browser settings programmatically across all browsers.
                      // Show a helpful dialog with instructions.
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Enable notifications in browser'),
                          content: const Text(
                              'Notifications are blocked. Use your browser\'s Site settings to allow notifications for this site, then refresh the page.'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: const Text('OK'),
                            )
                          ],
                        ),
                      );
                    },
                    icon: const Icon(Icons.help_outline),
                    label: const Text('How to enable'),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
