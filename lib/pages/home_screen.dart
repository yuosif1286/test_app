import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:test_app/services/auth_service.dart';

class HomeScreen extends StatelessWidget {
  final User user;

  const HomeScreen({super.key, required this.user});

  // Helper method to get phone number
  String? get phoneNumber {
    for (final provider in user.providerData) {
      if (provider.providerId == 'phone') {
        return provider.phoneNumber;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () =>
                Provider.of<AuthService>(context, listen: false).signOut(),
          )
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (user.photoURL != null)
              CircleAvatar(
                radius: 60,
                backgroundImage: NetworkImage(user.photoURL!),
              ),
            const SizedBox(height: 20),
            Text(
              'Welcome, ${user.displayName ?? user.email ?? phoneNumber ?? 'User'}!',
              style: const TextStyle(fontSize: 24),
            ),
            const SizedBox(height: 10),

            // Show email if available
            if (user.email != null) ...[
              Text(
                'Email: ${user.email}',
                style: const TextStyle(fontSize: 18, color: Colors.grey),
              ),
              const SizedBox(height: 10),
            ],

            // Show phone number if available
            if (phoneNumber != null) ...[
              Text(
                'Phone: $phoneNumber',
                style: const TextStyle(fontSize: 18, color: Colors.grey),
              ),
              const SizedBox(height: 10),
            ],

            // Show email verification status
            if (user.email != null) ...[
              if (user.emailVerified)
                const Text(
                  '✓ Email verified',
                  style: TextStyle(color: Colors.green),
                )
              else
                ElevatedButton(
                  child: const Text('Verify Email'),
                  onPressed: () => user.sendEmailVerification(),
                ),
              const SizedBox(height: 20),
            ],

            // Phone verification doesn't require separate verification
            if (phoneNumber != null)
              const Text(
                '✓ Phone verified',
                style: TextStyle(color: Colors.green),
              ),
          ],
        ),
      ),
    );
  }
}
