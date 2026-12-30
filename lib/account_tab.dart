import 'package:flutter/material.dart';

import 'common.dart';
import 'main.dart' show kBorder, kCard;

class AccountTab extends StatelessWidget {
  final String name;
  const AccountTab({super.key, required this.name});

  Future<void> logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تسجيل الخروج؟'),
        content: const Text('ستحتاج لتسجيل الدخول مرة أخرى لاستخدام حسابك.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('خروج')),
        ],
      ),
    );
    if (ok != true) return;
    await sb.auth.signOut();
    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final email = sb.auth.currentUser?.email ?? '';
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 30),
        const Center(
          child: CircleAvatar(
            radius: 44,
            backgroundColor: kCard,
            child: Icon(Icons.person, size: 44),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(name,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
        Center(
          child: Text(email,
              textDirection: TextDirection.ltr,
              style: const TextStyle(color: Colors.white60)),
        ),
        const SizedBox(height: 28),
        Container(
          decoration: BoxDecoration(
              color: kCard,
              border: Border.all(color: kBorder),
              borderRadius: BorderRadius.circular(18)),
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text('تسجيل الخروج'),
            subtitle: const Text('للخروج من هذا الحساب أو إنشاء حساب جديد'),
            onTap: () => logout(context),
          ),
        ),
      ],
    );
  }
}
