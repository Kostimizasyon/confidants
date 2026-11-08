import 'package:flutter_contacts/flutter_contacts.dart';
import '../data_models/contact_item.dart';

class ContactService {
  static final ContactService instance = ContactService();

  Future<bool> requestContactPermission() async {
    final status =
        await FlutterContacts.permissions.request(PermissionType.read);
    return status == PermissionStatus.granted ||
        status == PermissionStatus.limited;
  }

  Future<List<ContactItem>> fetchDeviceContacts() async {
    final hasPermission = await requestContactPermission();
    if (!hasPermission) return const [];

    final contacts = await FlutterContacts.getAll(
      properties: {ContactProperty.name, ContactProperty.phone, ContactProperty.email},
    );

    final items = <ContactItem>[];
    for (final contact in contacts) {
      if (contact.phones.isEmpty) continue;
      final primaryPhone = contact.phones.first.number.trim();
      if (primaryPhone.isEmpty) continue;

      final displayName = (contact.displayName ?? '').trim().isNotEmpty
          ? contact.displayName!.trim()
          : primaryPhone;
      final primaryEmail = contact.emails.isNotEmpty
          ? contact.emails.first.address.trim()
          : null;

      items.add(
        ContactItem(
          displayName: displayName,
          phoneNumber: primaryPhone,
          email: (primaryEmail != null && primaryEmail.isNotEmpty)
              ? primaryEmail
              : null,
        ),
      );
    }

    return items;
  }

  Future<bool> insertDeviceContact({
    required String name,
    required String phoneNumber,
    String? email,
    String? notes,
  }) async {
    try {
      final status =
          await FlutterContacts.permissions.request(PermissionType.readWrite);
      if (status != PermissionStatus.granted) return false;

      final trimmedName = name.trim();
      final lastSpace = trimmedName.lastIndexOf(' ');
      final contactName = lastSpace > 0
          ? Name(
              first: trimmedName.substring(0, lastSpace),
              last: trimmedName.substring(lastSpace + 1),
            )
          : Name(first: trimmedName);

      final contact = Contact(
        name: contactName,
        phones: phoneNumber.trim().isNotEmpty
            ? [Phone(number: phoneNumber.trim())]
            : const [],
        emails: (email != null && email.trim().isNotEmpty)
            ? [Email(address: email.trim())]
            : const [],
        notes: (notes != null && notes.trim().isNotEmpty)
            ? [Note(note: notes.trim())]
            : const [],
      );

      await FlutterContacts.create(contact);
      return true;
    } catch (_) {
      return false;
    }
  }
}
