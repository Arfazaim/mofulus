import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/account_models.dart';

IconData iconForAccountType(AccountType type) {
  return switch (type) {
    AccountType.bank => LucideIcons.landmark,
    AccountType.ewallet => LucideIcons.smartphone,
    AccountType.cash => LucideIcons.wallet,
  };
}
