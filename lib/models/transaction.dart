class Transaction {
  final int id;
  final String type;
  final String category;
  final double amount;
  final String? description;
  final String date;

  Transaction({
    required this.id, required this.type, required this.category,
    required this.amount, this.description, required this.date,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
    id: json['id'],
    type: json['type'],
    category: json['category'],
    amount: double.parse(json['amount'].toString()),
    description: json['description'],
    date: json['date'],
  );
}