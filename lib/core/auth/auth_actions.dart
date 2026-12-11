import 'package:flutter/material.dart';

import 'auth_messages.dart';
import 'auth_scope.dart';

Future<void> signOutAccount(BuildContext context) async {
  final auth = AuthScope.of(context);
  if (auth.isLoading) return;
  try {
    await auth.signOut();
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(authErrorMessage(error))));
    }
  }
}
