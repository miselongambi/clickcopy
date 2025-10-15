import 'package:flutter/material.dart';

class UserDetailsScreen extends StatelessWidget {
  final String username;
  final String email;

  const UserDetailsScreen({
    super.key,
    required this.username,
    required this.email,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your Details')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Username:', style: TextStyle(fontWeight: FontWeight.bold)),
            Text(username),
            const SizedBox(height: 16),
            const Text('Email:', style: TextStyle(fontWeight: FontWeight.bold)),
            Text(email),
          ],
        ),
      ),
    );
  }
}