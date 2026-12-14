class Address {
  String label, name, phone, text;
  Address(this.label, this.name, this.phone, this.text);

  Map<String, dynamic> toMap() => {
        'label': label,
        'name': name,
        'phone': phone,
        'text': text,
      };

  factory Address.fromMap(Map<String, dynamic> m) => Address(
        (m['label'] ?? '').toString(),
        (m['name'] ?? '').toString(),
        (m['phone'] ?? '').toString(),
        (m['text'] ?? '').toString(),
      );
}
