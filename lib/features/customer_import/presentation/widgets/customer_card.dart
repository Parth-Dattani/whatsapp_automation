import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../domain/entities/customer.dart';

class CustomerCard extends StatelessWidget {
  const CustomerCard({
    super.key,
    required this.index,
    required this.customer,
    required this.onSendWhatsApp,
    required this.onTap,
  });

  final int index;
  final Customer customer;
  final VoidCallback onSendWhatsApp;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ListTile(
          leading: CircleAvatar(
            child: Text('${index + 1}'),
          ),
          title: Text(customer.name),
          subtitle: Text(
            'City: ${customer.city}\nMobile: ${customer.mobile}',
          ),
          isThreeLine: true,
          trailing: ElevatedButton(
            onPressed: onSendWhatsApp,
            child: const Text(AppStrings.sendWhatsApp),
          ),
        ),
      ),
    );
  }
}
